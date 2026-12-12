#!/bin/bash
# Removes everything the Wirelight installer added. Run with sudo.
set -euo pipefail
LABEL="io.github.boatngin.wirelight.helper"

if [[ $EUID -ne 0 ]]; then echo "Run with sudo: sudo $0" >&2; exit 1; fi

if [[ -x /usr/local/bin/wgbarctl ]] && /usr/local/bin/wgbarctl ping >/dev/null 2>&1; then
    if grep -q '"interface"' <<< "$(/usr/local/bin/wgbarctl status)"; then
        echo "A tunnel is still connected. Disconnect it in Wirelight first." >&2
        exit 1
    fi
fi

pkill -x Wirelight 2>/dev/null || true
launchctl bootout system/"$LABEL" 2>/dev/null || true
launchctl bootout system/com.thanaboat.wgbar.helper 2>/dev/null || true  # installs from before the rename
rm -f /Library/LaunchDaemons/com.thanaboat.wgbar.helper.plist
rm -f "/Library/LaunchDaemons/$LABEL.plist" /Library/PrivilegedHelperTools/wgbar-helper
rm -rf /Library/PrivilegedHelperTools/wirelight-tools
rm -f /usr/local/bin/wgbarctl /usr/local/share/zsh/site-functions/_wgbarctl /var/run/wgbar.sock /var/log/wgbar-helper.log
rm -rf "/Library/Application Support/WGBar" /Applications/Wirelight.app
for f in /etc/resolver/*; do
    [[ -f "$f" && $(head -1 "$f") == '# managed by wgbar:'* ]] && rm -f "$f"
done
rm -rf /usr/local/share/wirelight
pkgutil --forget io.github.boatngin.wirelight.pkg >/dev/null 2>&1 || true
echo "Wirelight removed. Keychain items (service io.github.boatngin.wirelight) are left in your login keychain."
