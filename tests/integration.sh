#!/bin/bash
# Integration test: install and run the built package the way FygoOS does,
# then check the socket, the localhost port, External access, the desktop entry
# and an upgrade. Used by the release workflow; also runs in WSL.
#   tests/integration.sh [package.fpk]
set -u
APP=qui PREFIX=/app/qui PORT=17476 SHARE=qui OK="200"
PKG="${1:-dist/qui.fpk}"
W="$(mktemp -d)"
fails=0

check() { # name, expected (regex), actual
  if [[ "$3" =~ ^($2)$ ]]; then echo "ok   $1 ($3)"; else echo "FAIL $1: got '$3', want '$2'"; fails=$((fails + 1)); fi
}
code() { curl -s -m 5 -o /dev/null -w '%{http_code}' "$@"; }
sock() { code --unix-socket "$W/app/app.sock" "$@"; }
dump() { echo "--- error file"; cat "$W/err" 2>/dev/null; echo "--- logs"; tail -n 30 "$W"/var/*.log "$W"/var/*.out 2>/dev/null; }
cleanup() { bash "$W/pkg/cmd/main" stop >/dev/null 2>&1; rm -rf "$W"; }
trap cleanup EXIT

mkdir -p "$W/pkg" "$W/app" "$W/var"
tar -xzf "$PKG" -C "$W/pkg" && tar -xzf "$W/pkg/app.tgz" -C "$W/app" || { echo "FAIL cannot extract $PKG"; exit 1; }
cp "$W/app/ui/config" "$W/entry" # as shipped: no script may change it
export TRIM_APPDEST="$W/app" TRIM_PKGVAR="$W/var" TRIM_TEMP_LOGFILE="$W/err" TRIM_APPNAME="$APP"
if [ -n "$SHARE" ]; then
  mkdir -p "$W/share/$SHARE"
  export TRIM_DATA_SHARE_PATHS="$W/share/$SHARE"
fi
lan="$(hostname -I | awk '{print $1}')"
cmd() { bash "$W/pkg/cmd/$1" "${@:2}" >/dev/null 2>&1; echo $?; }
saved() { tr '\n' ' ' < "$W/var/settings"; }
entry() { cmp -s "$W/entry" "$W/app/ui/config" && echo same || echo changed; }

check "no CRLF in cmd/*" 0 "$(grep -l $'\r' "$W"/pkg/cmd/* | wc -l)"
check "cmd/main is executable" yes "$([ -x "$W/pkg/cmd/main" ] && echo yes || echo no)"

# An upgrade that finds no settings file writes the default ones. With this stub of
# ss, the default port looks free whatever runs on the machine.
mkdir "$W/stub" && printf '#!/bin/sh\n' > "$W/stub/ss" && chmod +x "$W/stub/ss"
check "upgrade without settings: install_callback" 0 "$(PATH="$W/stub:$PATH" TRIM_APP_STATUS=UPGRADE cmd install_callback)"
check "upgrade without settings: default ones" "port_access=false port=7476 " "$(saved)"
rm -f "$W/var/settings"

check install_callback 0 "$(wizard_port=$PORT wizard_port_access=false cmd install_callback)"
check "settings of a new install" "port_access=false port=$PORT " "$(saved)"
r="$(cmd main start)"; check start 0 "$r"; [ "$r" = 0 ] || dump
check status 0 "$(cmd main status)"
sleep 2
check "socket answers" "$OK" "$(sock "http://x$PREFIX/")"
check "localhost port answers" "$OK" "$(code "http://127.0.0.1:$PORT$PREFIX/")"
check "LAN blocked" 000 "$(code "http://$lan:$PORT$PREFIX/")"
check "CSP header" 1 "$(curl -s -m 5 -o /dev/null -D - -H 'Accept: text/html' --unix-socket "$W/app/app.sock" "http://x$PREFIX/" | grep -ci '^content-security-policy:')"
check "shipped desktop entry is a window" 1 "$(grep -c '"type": "iframe"' "$W/entry")"
check "desktop entry as shipped" same "$(entry)"

# wizard_open_mode: a value left from the form of 1.40.0-1, ignored.
check "External access on" 0 "$(wizard_port=$PORT wizard_port_access=true wizard_open_mode=tab cmd config_callback)"
sleep 6
check "LAN open" "$OK" "$(code "http://$lan:$PORT$PREFIX/")"
check "External access on: settings" "port_access=true port=$PORT " "$(saved)"
check "External access on: desktop entry as shipped" same "$(entry)"

check "External access off" 0 "$(wizard_port=$PORT wizard_port_access=false wizard_open_mode=tab cmd config_callback)"
sleep 6
check "LAN closed again" 000 "$(code "http://$lan:$PORT$PREFIX/")"
check "External access off: settings" "port_access=false port=$PORT " "$(saved)"
check "External access off: desktop entry as shipped" same "$(entry)"

check "port 80 refused" 1 "$(wizard_port=80 cmd config_callback)"
echo keep > "$W/target"
mv "$W/var/settings" "$W/settings.bak" && ln -s "$W/target" "$W/var/settings"
check "symlinked settings refused" 1 "$(wizard_port=$PORT cmd config_callback)"
check "symlink target untouched" keep "$(cat "$W/target")"
rm -f "$W/var/settings" && mv "$W/settings.bak" "$W/var/settings"

# Upgrade, in the order of FygoOS: install_callback runs too, without the values of
# the form. The settings of 1.40.0-1, with its browser tab, must not change by a byte.
check "upgrade: stop" 0 "$(cmd main stop)"
printf 'port_access=true\nport=%s\nopen_mode=tab\n' "$PORT" > "$W/var/settings"
cp "$W/var/settings" "$W/settings.old"
printf '{ ".url": { "qui.main": { "type": "url", "protocol": "http", "port": "%s", "url": "/app/qui/" } } }\n' "$PORT" > "$W/app/ui/config"
check "upgrade: old desktop entry is a tab" changed "$(entry)"
tar -xzf "$W/pkg/app.tgz" -C "$W/app"
check "upgrade: install_callback" 0 "$(TRIM_APP_STATUS=UPGRADE cmd install_callback)"
check "upgrade: upgrade_callback" 0 "$(TRIM_APP_STATUS=UPGRADE cmd upgrade_callback)"
check "upgrade: settings unchanged" yes "$(cmp -s "$W/settings.old" "$W/var/settings" && echo yes || echo no)"
check "upgrade: desktop entry as shipped" same "$(entry)"
r="$(cmd main start)"; check "upgrade: start" 0 "$r"; [ "$r" = 0 ] || dump
sleep 2
check "upgrade: same port answers" "$OK" "$(code "http://127.0.0.1:$PORT$PREFIX/")"
check "upgrade: LAN still open" "$OK" "$(code "http://$lan:$PORT$PREFIX/")"
check "save after the upgrade" 0 "$(wizard_port=$PORT wizard_port_access=true wizard_open_mode=tab cmd config_callback)"
check "save after the upgrade: open_mode gone, the rest kept" "port_access=true port=$PORT " "$(saved)"
check "save after the upgrade: desktop entry as shipped" same "$(entry)"
sleep 6
check "save after the upgrade: LAN still open" "$OK" "$(code "http://$lan:$PORT$PREFIX/")"

check stop 0 "$(cmd main stop)"
check "status after stop" 3 "$(cmd main status)"
check "socket removed" no "$([ -e "$W/app/app.sock" ] && echo yes || echo no)"

if [ "$fails" -eq 0 ]; then echo "All checks passed."; else echo "$fails check(s) failed."; exit 1; fi
