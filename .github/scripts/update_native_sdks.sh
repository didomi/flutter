#!/bin/bash

#----------------------------------------------------------
# Update Android and iOS SDKs version (latest from repos)
#----------------------------------------------------------

# Update android SDK Version
androidVersion=$(curl -s 'https://repo.maven.apache.org/maven2/io/didomi/sdk/android/maven-metadata.xml' | sed -ne '/release/{s/.*<release>\(.*\)<\/release>.*/\1/p;q;}')
if [[ ! $androidVersion =~ ^[0-9]+.[0-9]+.[0-9]+$ ]]; then
  echo "Error while getting android SDK version ($androidVersion)"
  exit 1
fi

echo "Android SDK last version is $androidVersion"

sed -i~ -e "s|io.didomi.sdk:android:[0-9]\{1,2\}.[0-9]\{1,2\}.[0-9]\{1,2\}|io.didomi.sdk:android:$androidVersion|g" android/build.gradle || exit 1

# Update ios SDK Version (Swift Package Manager only)
iOSVersion=$(bash .github/scripts/extract_ios_sdk_last_version.sh)
if [[ ! $iOSVersion =~ ^[0-9]+.[0-9]+.[0-9]+$ ]]; then
  echo "Error while getting ios SDK version ($iOSVersion)"
  exit 1
fi

echo "iOS SDK last version is $iOSVersion"

sed -i~ -e "s|\(didomi-ios-sdk-spm\".*from: \)\"[0-9]\{1,2\}.[0-9]\{1,2\}.[0-9]\{1,2\}\"|\1\"$iOSVersion\"|g" ios/didomi_sdk/Package.swift || exit 1

# Cleanup backup files
find . -type f -name '*~' -delete

# Reload dependencies
flutter pub get || exit 1
