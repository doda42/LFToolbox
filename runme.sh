#!/bin/bash

# This script automatically downloads sample dataset, unpacks folder structure into project directory
# Dataset includes white image and camera metadata to decode and run calibration.

DRIVE_LINK_ID="https://drive.google.com/file/d/1S9XtpE6SdUSf5Gcro3VbU8Pzr7vvBP-1/view?usp=share_link" 
DOWNLOAD_FILE="LFCalSample2025.tar.gz" 
download_file() {
  if ! command -v gdown &> /dev/null; then
    echo "gdown is not installed. Installing..."
    pip install gdown
  fi

  gdown --fuzzy "$DRIVE_LINK_ID" --output "$DOWNLOAD_FILE"
  if [ $? -ne 0 ]; then
    echo "Error downloading file."
    return 1
  fi
  return 0
}
unpack_file() {
  if [ -f "$DOWNLOAD_FILE" ]; then
    tar -xzf "$DOWNLOAD_FILE" 
    if [ $? -ne 0 ]; then
    echo "Error extracting tar.gz file."
    return 1
    fi
    rm "$DOWNLOAD_FILE" 
    return 0
  else
    echo "Download file not found."
    return 1
  fi
}

if download_file && unpack_file; then
  echo "Dataset downloaded and unpacked successfully"
else
  echo "Dataset download or unpacking failed."
  exit 1
fi

exit 0