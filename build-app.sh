#!/bin/zsh
# Builds "build/Contacts Archiver.app". DEV=1 makes a copy with its own bundle ID, for testing next to the real one.
set -e -o pipefail
cd "$(dirname "$0")"
# Its own scratch folder, so it can run next to `swift test`.
FLAGS=(-c release --product ContactsArchiverApp --scratch-path .build/app)
[[ -n "$UNIVERSAL" ]] && FLAGS+=(--arch arm64 --arch x86_64)
swift build "${FLAGS[@]}"
BIN=$(swift build "${FLAGS[@]}" --show-bin-path)
NAME="Contacts Archiver" BUNDLE=io.github.axialforge.contacts-archiver
[[ -n "$DEV" ]] && { NAME="Contacts Archiver Dev"; BUNDLE=$BUNDLE.dev; }
APP="build/$NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/ContactsArchiverApp" "$APP/Contents/MacOS/ContactsArchiver"
# The debug symbols name every source file with its full path, which has the builder's user name in it.
strip -S "$APP/Contents/MacOS/ContactsArchiver"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
{ echo "Contacts Archiver\n"; cat LICENSE; echo "\n\nSQLCipher\n"; cat Sources/CSQLCipher/LICENSE.md; } > "$APP/Contents/Resources/Licenses.txt"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>$NAME</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE</string>
  <key>CFBundleExecutable</key><string>ContactsArchiver</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.5.1</string>
  <key>CFBundleVersion</key><string>6</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>© 2026 AxialForge</string>
  <key>LSMinimumSystemVersion</key><string>14.4</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSContactsUsageDescription</key><string>Keeps an encrypted history of your contacts on this Mac. Contacts is never changed, and nothing is sent anywhere.</string>
  <key>NSRemovableVolumesUsageDescription</key><string>Only for the encrypted backup of your archive, in the place you choose.</string>
  <key>NSNetworkVolumesUsageDescription</key><string>Only for the encrypted backup of your archive, in the place you choose.</string>
  <key>NSFileProviderDomainUsageDescription</key><string>Only for the encrypted backup of your archive, in the place you choose.</string>
  <key>NSDocumentsFolderUsageDescription</key><string>Only for the encrypted backup of your archive, in the place you choose.</string>
  <key>NSDesktopFolderUsageDescription</key><string>Only for the encrypted backup of your archive, in the place you choose.</string>
  <key>NSDownloadsFolderUsageDescription</key><string>Only for the encrypted backup of your archive, in the place you choose.</string>
</dict></plist>
PLIST
# Always the same identity: macOS ties the Contacts permission and the Keychain item to it.
ID=$(security find-identity -v -p codesigning | awk -F'"' '/Developer ID Application/{print $2; exit}')
[[ -z "$ID" ]] && echo "No Developer ID found: signing ad hoc. macOS will ask for Contacts again after every build."
STAMP=(); [[ -n "$UNIVERSAL" ]] && STAMP=(--timestamp)
codesign --force "${STAMP[@]}" --options runtime --entitlements Config/App.entitlements --sign "${ID:--}" "$APP"
echo "Built $APP"
