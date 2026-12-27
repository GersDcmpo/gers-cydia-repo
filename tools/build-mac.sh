#!/bin/bash
# The same job as build.sh, on a Mac with Xcode: repacks MiniDesk, takes Syllabuddy, and rebuilds the Cydia index.
# iPad Remote is kept as it is in debs/. Paths can be changed with MONITOR and SEMESTER.
set -euo pipefail
TOOLS="$(cd "$(dirname "$0")" && pwd)"; REPO="$(dirname "$TOOLS")"; HOMEDIR="$(dirname "$REPO")"
MONITOR="${MONITOR:-$HOMEDIR/Gers-iPad-Display/apps/build/MiniDesk.ipa}"
SEMESTER="${SEMESTER:-$HOMEDIR/ipad-semester-tracker/cydia/semester.deb}"
P="$TOOLS/portable-mini-monitor"; W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
mkdir -p "$W"/{ipa,root/Applications,control,bin}
unzip -q "$MONITOR" -d "$W/ipa"; cp -R "$W/ipa/Payload/Monitor.app" "$W/root/Applications/"
APP="$W/root/Applications/Monitor.app"; rm -rf "$APP/_CodeSignature"
for f in control preinst postinst postrm; do tr -d '\r' < "$P/$f" > "$W/control/$f"; done
tr -d '\r' < "$P/schedule.js" > "$APP/schedule.js"   # not the personal schedule in the .ipa
find "$W/root" "$W/control" -type d -exec chmod 755 {} +; find "$W/root" "$W/control" -type f -exec chmod 644 {} +
chmod 755 "$APP/Monitor" "$W"/control/{preinst,postinst,postrm}
codesign -f -s - --timestamp=none --digest-algorithm=sha1,sha256 -i com.gers.desk --entitlements "$P/entitlements.xml" "$APP" 2>/dev/null
export COPYFILE_DISABLE=1; T=(--format ustar --uid 0 --gid 0 --uname root --gname wheel)
find "$W/root" "$W/control" -exec touch -h -t 202601010000 {} +   # the same input always gives the same file
echo 2.0 > "$W/debian-binary"; touch -t 202601010000 "$W/debian-binary"
for part in control:control data:root; do tar -cf - "${T[@]}" -C "$W/${part#*:}" . | gzip -n > "$W/${part%%:*}.tar.gz"; done
touch -t 202601010000 "$W"/*.tar.gz
tar -cf "$W/monitor.deb" --format ar -C "$W" debian-binary control.tar.gz data.tar.gz
# index.py only uses dpkg-deb to print a package's fields.
printf '#!/bin/bash\ntar -xOf "$2" control.tar.gz | tar -xzOf - ./control\n' > "$W/bin/dpkg-deb"; chmod +x "$W/bin/dpkg-deb"
PATH="$W/bin:$PATH" /usr/bin/python3 "$TOOLS/index.py" "$REPO" "$SEMESTER" "$REPO"/debs/local.ipadremote_*.deb "$W/monitor.deb"
