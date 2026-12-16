#!/bin/sh
# Builds FieldVisit, installs it on one iPhone simulator and launches it.
#
# Usage: scripts/run.sh ["Simulator name" | UDID]
#
# Without an argument it reuses a booted iPhone simulator, or boots the
# first available one. Pass a name or UDID to choose a specific device.
set -eu

cd "$(dirname "$0")/.."

BUNDLE_ID="local.kowshi.FieldVisit"
DERIVED_DATA="build/DerivedData"
UDID_PATTERN='[0-9A-F]\{8\}-[0-9A-F]\{4\}-[0-9A-F]\{4\}-[0-9A-F]\{4\}-[0-9A-F]\{12\}'

devices="$(xcrun simctl list devices available | grep 'iPhone' || true)"
if [ -z "$devices" ]; then
    echo "No iPhone simulator is installed. Add one in Xcode → Settings → Components." >&2
    exit 1
fi

if [ $# -gt 0 ]; then
    match="$(printf '%s\n' "$devices" | grep -F -e "($1)" -e "    $1 (" | head -n 1 || true)"
    if [ -z "$match" ]; then
        echo "No available iPhone simulator matches \"$1\". Choose one of:" >&2
        printf '%s\n' "$devices" >&2
        exit 1
    fi
else
    match="$(printf '%s\n' "$devices" | grep '(Booted)' | head -n 1 || true)"
    [ -n "$match" ] || match="$(printf '%s\n' "$devices" | head -n 1)"
fi

udid="$(printf '%s\n' "$match" | grep -o "$UDID_PATTERN" | head -n 1)"
name="$(printf '%s\n' "$match" | sed 's/^ *//; s/ (.*//')"
echo "==> Using $name ($udid)"

case "$match" in
    *"(Booted)"*) ;;
    *) xcrun simctl boot "$udid" ;;
esac
open -a Simulator --args -CurrentDeviceUDID "$udid"

echo "==> Building"
xcodebuild -project FieldVisit.xcodeproj -scheme FieldVisit -configuration Debug \
    -destination "id=$udid" -derivedDataPath "$DERIVED_DATA" -quiet build

echo "==> Installing and launching"
xcrun simctl install "$udid" "$DERIVED_DATA/Build/Products/Debug-iphonesimulator/FieldVisit.app"
xcrun simctl launch "$udid" "$BUNDLE_ID"
