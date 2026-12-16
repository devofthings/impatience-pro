#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p Build Release
flags=(-swift-version 5 -import-objc-header Source/Bridge.h -warnings-as-errors)
if [[ "${1:-}" == test ]]; then
    xcrun swiftc "${flags[@]}" -D TESTS Source/*.swift Tests/Check.swift -o Build/check
    exec Build/check "${2:-Source/Voices}"
fi

stage=$(mktemp -d "$PWD/Build/package.XXXXXX")
trap 'rm -rf "$stage"' EXIT
disk="$stage/disk"
app="$disk/Impatience Pro.app"
bin="$app/Contents/MacOS"
resources="$app/Contents/Resources"
mkdir -p "$bin" "$resources" Build/Whip.iconset
cp Source/Info.plist "$app/Contents/"
plutil -lint "$app/Contents/Info.plist"
ditto --noextattr --norsrc Marketplace "$resources/Marketplace"
ditto --noextattr --norsrc Source/Voices "$resources/Voices"
for phrase in es-ES-vamos de-DE-los-jetzt ar-yallah it-IT-dai nl-NL-kom-op; do
    for take in 1 2; do
        test -s "$resources/Voices/$phrase-$take.wav"
    done
done
xcrun swiftc Source/{Drawing,Effects,Motion,Robot,Sound}.swift Tools/Render.swift -o Build/render
Build/render icon
iconutil -c icns Build/Whip.iconset -o "$resources/Whip.icns"
for arch in arm64 x86_64; do
    xcrun swiftc "${flags[@]}" -target "$arch-apple-macosx13.0" -O -whole-module-optimization \
        Source/*.swift -o "$stage/$arch"
done
xcrun lipo -create "$stage/arm64" "$stage/x86_64" -output "$bin/ImpatiencePro"
architectures=$(xcrun lipo -archs "$bin/ImpatiencePro")
echo "Mac architectures: $architectures"
[[ "$architectures" == 'arm64 x86_64' || "$architectures" == 'x86_64 arm64' ]]
codesign --force --sign - --timestamp=none --options runtime "$app"
codesign --verify --strict --deep --all-architectures --verbose=2 "$app"
ln -s /Applications "$disk/Applications"
cp 'Read Me.txt' "$disk/"
hdiutil create -quiet -volname 'Impatience Pro' -srcfolder "$disk" -fs HFS+ -format UDZO "$stage/share.dmg"
hdiutil verify -quiet "$stage/share.dmg"
mv "$stage/share.dmg" 'Release/Impatience Pro.dmg'
echo 'Ready to share: Release/Impatience Pro.dmg'
