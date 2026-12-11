#!/bin/bash

#----------------------------------------------------------
# Extract iOS SDK version (eg: 1.2.3)
# Returns the iOS SDK current version if match pattern
#----------------------------------------------------------

version=$(sed -n 's|.*didomi-ios-sdk-spm".*from: "\([^"]*\)".*|\1|p' ios/didomi_sdk/Package.swift)
if [[ ! $version =~ ^[0-9]+.[0-9]+.[0-9]+$ ]]; then
  echo "Error while getting iOS version"
  exit 1
fi

echo "$version"
