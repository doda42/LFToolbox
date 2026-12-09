% LFTestSummarise.m - Summarise a value for regression comparison
%
% Usage:
%   Summary = LFTestSummarise( Value )
%
% Builds a small, JSON-friendly description of Value that is enough to detect changes:
%   numeric / logical arrays : class, size, min, max, mean, std, 1/50/99th percentiles, NaN and
%                              Inf counts, per-channel means, and a SHA-256 hash of the raw bytes
%   char / string            : the text (truncated to 500 characters) and its hash
%   struct                   : a flat list of named entries, one per leaf field, each summarised
%   cell                     : each element summarised (first 200 elements)
%   function handle          : its text
% Small numeric arrays (up to 64 elements) also store their values directly, so changes in, e.g.,
% calibration parameters show up as numbers rather than only as a changed hash.
%
% Statistics are computed in blocks so that large light fields do not need a double-precision
% copy. Percentiles are computed from a fixed, evenly spaced sample of at most 1e6 elements.
%
% See also: LFTestRecord

% Copyright (c) 2026 Donald G. Dansereau

function Summary = LFTestSummarise( Value )

MaxEntries = 2000;  % cap on leaf entries when flattening structs
Summary = SummariseValue( Value, MaxEntries );

end

%---------------------------------------------------------------------------------------------------
function S = SummariseValue( Value, MaxEntries )

S = struct;
S.Class = class( Value );
S.Size = size( Value );

if( isnumeric(Value) || islogical(Value) )
    S = SummariseArray( Value, S );

elseif( ischar(Value) || isstring(Value) )
    Txt = char( strjoin( string(Value(:)'), newline ) );
    S.Text = Txt( 1:min(end,500) );
    S.Hash = HashBytes( unicode2native( Txt, 'UTF-8' ) );

elseif( isstruct(Value) )
    Entries = {};
    Entries = FlattenStruct( Value, '', Entries, MaxEntries );
    S.Entries = [Entries{:}];
    if( isempty(S.Entries) )
        S.Entries = [];
    end
    S.Truncated = (length(Entries) >= MaxEntries);

elseif( iscell(Value) )
    NKeep = min( numel(Value), 200 );
    S.Elements = cell( 1, NKeep );
    for( i = 1:NKeep )
        S.Elements{i} = SummariseValue( Value{i}, MaxEntries );
    end

elseif( isa(Value, 'function_handle') )
    S.Text = func2str( Value );

end

end

%---------------------------------------------------------------------------------------------------
function Entries = FlattenStruct( Value, Prefix, Entries, MaxEntries )

for( iElem = 1:numel(Value) )
    if( numel(Value) > 1 )
        ElemPrefix = sprintf( '%s(%d)', Prefix, iElem );
    else
        ElemPrefix = Prefix;
    end
    Names = fieldnames( Value );
    for( iField = 1:length(Names) )
        if( length(Entries) >= MaxEntries )
            return;
        end
        Name = [ElemPrefix, '.', Names{iField}];
        if( isempty(ElemPrefix) )
            Name = Names{iField};
        end
        Field = Value(iElem).(Names{iField});
        if( isstruct(Field) )
            Entries = FlattenStruct( Field, Name, Entries, MaxEntries );
        else
            Entry.Name = Name;
            Entry.Summary = SummariseValue( Field, MaxEntries );
            Entries{end+1} = Entry;
        end
    end
end

end

%---------------------------------------------------------------------------------------------------
function S = SummariseArray( Value, S )

N = numel( Value );
S.NumEl = N;
if( ~isreal(Value) )
    S.IsComplex = true;
    RealPart = SummariseArray( real(Value), struct );
    ImagPart = SummariseArray( imag(Value), struct );
    S.Real = RealPart;
    S.Imag = ImagPart;
    S.Hash = HashArray( Value );
    return;
end

if( N <= 64 )
    S.Values = double( Value(:)' );
end
S.Hash = HashArray( Value );
if( N == 0 )
    return;
end

%---Block-wise min, max, mean, std, NaN / Inf counts---
BlockSize = 1e7;
Sum = 0;
SumSq = 0;
NFinite = 0;
NNaN = 0;
NInf = 0;
Min = inf;
Max = -inf;
for( Start = 1:BlockSize:N )
    Stop = min( N, Start + BlockSize - 1 );
    Block = double( Value(Start:Stop) );
    IsNaN = isnan( Block );
    IsInf = isinf( Block );
    NNaN = NNaN + nnz( IsNaN );
    NInf = NInf + nnz( IsInf );
    Block = Block( ~IsNaN & ~IsInf );
    if( ~isempty(Block) )
        Sum = Sum + sum( Block );
        SumSq = SumSq + sum( Block.^2 );
        NFinite = NFinite + numel( Block );
        Min = min( Min, min(Block) );
        Max = max( Max, max(Block) );
    end
end
S.NaNCount = NNaN;
S.InfCount = NInf;
if( NFinite > 0 )
    Mean = Sum / NFinite;
    S.Min = Min;
    S.Max = Max;
    S.Mean = Mean;
    S.Std = sqrt( max( 0, SumSq / NFinite - Mean^2 ) );
end

%---Percentiles from an evenly spaced sample---
Step = max( 1, floor( N / 1e6 ) );
Sample = double( Value(1:Step:N) );
Sample = sort( Sample( isfinite(Sample) ) );
if( ~isempty(Sample) )
    Idx = max( 1, min( numel(Sample), round( [0.01, 0.5, 0.99] * numel(Sample) ) ) );
    S.Pct_1_50_99 = Sample( Idx );
end

%---Per-channel means, for images and light fields (last dimension of size 2..4)---
Sz = size( Value );
if( length(Sz) >= 3 && Sz(end) >= 2 && Sz(end) <= 4 )
    NChan = Sz(end);
    PerChan = N / NChan;
    ChanMeans = zeros( 1, NChan );
    for( iChan = 1:NChan )
        ChanSum = 0;
        ChanCount = 0;
        Offset = (iChan-1) * PerChan;
        for( Start = 1:BlockSize:PerChan )
            Stop = min( PerChan, Start + BlockSize - 1 );
            Block = double( Value( Offset + (Start:Stop) ) );
            Block = Block( isfinite(Block) );
            ChanSum = ChanSum + sum( Block );
            ChanCount = ChanCount + numel( Block );
        end
        ChanMeans(iChan) = ChanSum / max( 1, ChanCount );
    end
    S.ChannelMeans = ChanMeans;
end

end

%---------------------------------------------------------------------------------------------------
function Hash = HashArray( Value )

if( islogical(Value) )
    Value = uint8( Value );
end
if( ~isreal(Value) )
    Value = [real(Value(:)); imag(Value(:))];
end
Md = java.security.MessageDigest.getInstance( 'SHA-256' );
N = numel( Value );
BlockSize = 1e7;
for( Start = 1:BlockSize:N )
    Stop = min( N, Start + BlockSize - 1 );
    Block = Value(Start:Stop);
    Md.update( typecast( Block(:), 'int8' ) );
end
Hash = BytesToHex( Md.digest() );

end

%---------------------------------------------------------------------------------------------------
function Hash = HashBytes( Bytes )
Md = java.security.MessageDigest.getInstance( 'SHA-256' );
if( ~isempty( Bytes ) )  % an empty array would be passed to Java as an ambiguous argument
    Md.update( typecast( uint8(Bytes(:)), 'int8' ) );
end
Hash = BytesToHex( Md.digest() );
end

%---------------------------------------------------------------------------------------------------
function Hex = BytesToHex( Bytes )
Hex = lower( reshape( dec2hex( typecast( Bytes(:), 'uint8' ), 2 )', 1, [] ) );
end
