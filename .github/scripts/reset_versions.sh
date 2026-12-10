#!/bin/bash

#----------------------------------------------------------
# Reset version for testing purpose to 0.0.0
# Flutter version, iOS and Android SDKs will updated
#----------------------------------------------------------

version="0.0.0"

pushd android >/dev/null
sed -i~ -e "s|io.didomi.sdk:android:[0-9]\{1,2\}.[0-9]\{1,2\}.[0-9]\{1,2\}|io.didomi.sdk:android:$version|g" build.gradle || exit 1
sed -i~ -e "s|^version = \"[0-9]\{1,2\}.[0-9]\{1,2\}.[0-9]\{1,2\}\"|version = \"$version\"|g" build.gradle || exit 1
popd >/dev/null

sed -i~ -e "s|\(didomi-ios-sdk-spm\".*from: \)\"[0-9]\{1,2\}.[0-9]\{1,2\}.[0-9]\{1,2\}\"|\1\"$version\"|g" ios/didomi_sdk/Package.swift || exit 1

# Reset Flutter version
sed -i~ -e "s|version: [0-9]\{1,2\}.[0-9]\{1,2\}.[0-9]\{1,2\}|version: $version|g" pubspec.yaml || exit 1
