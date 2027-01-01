#!/usr/bin/env bash
set -euo pipefail
bridge="$SRCROOT/../../../mobile_ssh"
case "$PLATFORM_NAME" in
  iphoneos) target=aarch64-apple-ios ;;
  iphonesimulator) target=aarch64-apple-ios-sim ;;
  *) exit 0 ;;
esac

library="$bridge/target/$target/release/libsexy_terminal_ssh.dylib"
if [[ ! -f "$library" ]]; then
  echo "error: Build the SSH library with bash mobile_ssh/tool/build.sh $target" >&2
  exit 1
fi

framework="$TARGET_BUILD_DIR/$FRAMEWORKS_FOLDER_PATH/SexyTerminalSSH.framework"
mkdir -p "$framework"
install -m 755 "$library" "$framework/SexyTerminalSSH"
install_name_tool -id "@rpath/SexyTerminalSSH.framework/SexyTerminalSSH" "$framework/SexyTerminalSSH"
cat > "$framework/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.dream-1ab.sexy-terminal.ssh</string>
<key>CFBundleExecutable</key><string>SexyTerminalSSH</string>
<key>CFBundleName</key><string>SexyTerminalSSH</string>
<key>CFBundlePackageType</key><string>FMWK</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
</dict></plist>
PLIST
if [[ "${CODE_SIGNING_ALLOWED:-NO}" == YES ]]; then
  codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$framework"
fi
