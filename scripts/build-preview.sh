#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=13.0
version=0.1.0
mkdir -p dist
work="$(mktemp -d "$PWD/dist/preview.XXXXXX")"
trap 'rm -rf "$work"' EXIT
name="Orca Unlocker Next.app"
app="$work/$name"
bin="$app/Contents/MacOS"
resources="$app/Contents/Resources"
zip="Orca-Unlocker-Next-Library-Preview-$version-macOS.zip"
mkdir -p "$bin" "$resources"

for arch in arm64 x86_64; do
    target="${arch/arm64/aarch64}-apple-darwin"
    cargo build --locked --release --manifest-path helper/Cargo.toml --bin library-scan --target "$target"
    cp "helper/target/$target/release/library-scan" "$work/scan-$arch"
    swiftc -O -parse-as-library -swift-version 6 -target "$arch-apple-macosx13.0" \
        Preview/LibraryPreview.swift Sources/OrcaUnlockerNextApp/ProjectCredits.swift -o "$work/app-$arch"
done
lipo -create "$work"/scan-* -output "$bin/library-scan"
lipo -create "$work"/app-* -output "$bin/OrcaUnlockerNext"
for executable in "$bin"/*; do
    lipo "$executable" -verify_arch arm64
    lipo "$executable" -verify_arch x86_64
done
bash scripts/build-icon.sh icons/orca_icon.png "$work/App.iconset" "$resources/App.icns"
cp LICENSE.md "$resources/"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Orca Unlocker Next</string>
<key>CFBundleDisplayName</key><string>Orca Unlocker Next</string>
<key>CFBundleExecutable</key><string>OrcaUnlockerNext</string>
<key>CFBundleIconFile</key><string>App.icns</string>
<key>CFBundleIdentifier</key><string>com.xavifortes.orcaunlockernext.preview</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHumanReadableCopyright</key><string>Copyright © 2026 MiningOrca. Maintained by XaviFortes.</string>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$bin/library-scan"
codesign --force --sign - "$app"
codesign --verify --strict --deep --all-architectures "$app"
ditto -c -k --keepParent "$app" "$work/$zip"
unzip -tq "$work/$zip"
mv "$work/$zip" dist/
(cd dist && shasum -a 256 "$zip" > "$zip.sha256")
