#!/bin/bash
set -eu
xcodegen generate
xcodebuild -quiet -scheme HomeLayout -configuration Release -destination 'generic/platform=iOS' -derivedDataPath out CODE_SIGNING_ALLOWED=NO build
stage=$(mktemp -d)
mkdir "$stage/Payload"
cp -R out/Build/Products/Release-iphoneos/HomeLayout.app "$stage/Payload/"
dest="$PWD/CC-HomeLayout.ipa"
(cd "$stage" && ditto -c -k --keepParent Payload "$dest")
unzip -tq "$dest"
