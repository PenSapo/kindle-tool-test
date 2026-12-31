#!/usr/bin/env bash
# Rosetta 2 がない状態からの用意を、管理者ではない利用者で確認する（Appleシリコンだけ）
[ "$(uname -m)" = arm64 ] || exit 0
OUT="$PWD/out"; mkdir -p "$OUT"; L="$OUT/rosetta.txt"; exec >> "$L" 2>&1
T() { perl -e 'alarm shift; exec @ARGV' "$@"; }  # 指定した秒数で打ち切る
PS4='+ $(date +%H:%M:%S) '; set -x
sw_vers -productVersion; csrutil status
echo "== 許諾の表示（同意しない場合）"; echo n | T 60 softwareupdate --install-rosetta; echo "終了コード $?"
OAH=/Library/Apple/usr/libexec/oah
T 30 arch -x86_64 /usr/bin/true; echo "最初の状態 $?"
ls -la $OAH /var/db/oah 2>&1 | head; pgrep -l oahd
sudo mv $OAH /Library/Apple/usr/libexec/oah_off; echo "取り外し $?"
sudo pkgutil --forget com.apple.pkg.RosettaUpdateAuto
ls -la /System/Library/LaunchDaemons/*oahd* /Library/Apple/System/Library/LaunchDaemons/ 2>&1; T 20 launchctl print system/com.apple.oahd | grep -E 'path|program|state'
[ "$1" = bootout ] && T 30 sudo launchctl bootout system/com.apple.oahd
[ "$1" = kill ] && sudo pkill -9 oahd
sudo ls -la /var/db/oah | head -5
T 30 arch -x86_64 /usr/bin/true; echo "取り外したあと $?"
T 60 sudo sysadminctl -addUser standarduser -password "$(uuidgen)"; dseditgroup -o checkmember -m standarduser admin
echo "== 一般の利用者"
T 240 sudo -u standarduser -H sh -c 'id -un; cd; sudo -n true; softwareupdate --install-rosetta --agree-to-license < /dev/null'; echo "終了コード $?"
sleep 5; T 30 arch -x86_64 /usr/bin/true; echo "用意したあと $?"; ls $OAH; pgrep -l oahd; T 20 launchctl print system/com.apple.oahd | grep -E 'path|program|state'
exit 0
