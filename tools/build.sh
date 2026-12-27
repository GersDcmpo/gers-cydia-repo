#!/bin/bash
# Collects the three iPad packages into this repo and rebuilds the Cydia index.
# Run in WSL:  wsl -d Ubuntu -u builder -- bash ./tools/build.sh
# Expects the projects in their usual places next to this folder.
set -euo pipefail
TOOLS="$(cd "$(dirname "$0")" && pwd)"
REPO="$(dirname "$TOOLS")"
HOMEDIR="$(dirname "$REPO")"
SEMESTER="$HOMEDIR/ipad-semester-tracker/cydia/semester.deb"
REMOTE="$HOMEDIR/ipad-remote/desktop/cydia/ipad-remote.deb"
MONITOR="$HOMEDIR/ipad-display/apps/build/PortableMiniMonitor.ipa"
LDID="$HOME/theos/toolchain/linux/iphone/bin/ldid"
for f in "$SEMESTER" "$REMOTE" "$MONITOR" "$LDID"; do [ -f "$f" ] || { echo "Missing: $f"; exit 1; }; done
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Portable Mini Monitor is built on the Mac as an .ipa. Repack it as a system app,
# without the personal schedule that is bundled in the .ipa.
P="$TOOLS/portable-mini-monitor"
PKG="$WORK/monitor"
mkdir -p "$PKG/DEBIAN" "$PKG/Applications"
python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "$MONITOR" "$WORK/ipa"
cp -r "$WORK/ipa/Payload/Monitor.app" "$PKG/Applications/"
APP="$PKG/Applications/Monitor.app"
rm -rf "$APP/_CodeSignature"
for f in control preinst postinst postrm; do tr -d '\r' < "$P/$f" > "$PKG/DEBIAN/$f"; done
tr -d '\r' < "$P/schedule.js" > "$APP/schedule.js"
tr -d '\r' < "$P/entitlements.xml" > "$WORK/entitlements.xml"
find "$PKG" -type d -exec chmod 755 {} + ; find "$PKG" -type f -exec chmod 644 {} +
chmod 755 "$APP/Monitor" "$PKG/DEBIAN/preinst" "$PKG/DEBIAN/postinst" "$PKG/DEBIAN/postrm"
# iOS 8 checks SHA-1 signatures. The entitlements keep the saved sign-in readable.
"$LDID" "-S$WORK/entitlements.xml" -Hsha1 -Icom.gers.desk "$APP/Monitor"
# Fixed dates, so the same input always gives the same file.
export SOURCE_DATE_EPOCH=1767225600
find "$PKG" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
# The dpkg in Cydia on iOS 8 cannot read xz or zstd packages.
dpkg-deb -Zgzip --root-owner-group -b "$PKG" "$WORK/monitor.deb" > /dev/null

python3 "$TOOLS/index.py" "$REPO" "$SEMESTER" "$REMOTE" "$WORK/monitor.deb"
