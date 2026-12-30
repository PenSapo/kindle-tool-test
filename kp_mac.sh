#!/usr/bin/env bash
OUT="$PWD/out"; mkdir -p "$OUT"
r(){ echo "$*" | tee -a "$OUT/result.txt"; }
r "Mac $(sw_vers -productVersion) $(uname -m)"
curl -fsSL --retry 3 -o /tmp/KP.pkg https://d3mb67z9ki82yk.cloudfront.net/KindlePreviewer4.pkg; r "ダウンロード 終了コード $?"
pkgutil --check-signature /tmp/KP.pkg > "$OUT/signature.txt" 2>&1
pkgutil --expand /tmp/KP.pkg /tmp/kpx
find /tmp/kpx -name PackageInfo -exec head -c 800 {} \; > "$OUT/packageinfo.txt"
cat /tmp/kpx/Distribution > "$OUT/distribution.txt" 2>/dev/null
find /tmp/kpx -path '*Scripts/*' -type f -size -20k -exec sh -c 'echo "== $1"; cat "$1"' _ {} \; > "$OUT/scripts.txt" 2>/dev/null
installer -pkg /tmp/KP.pkg -target CurrentUserHomeDirectory > "$OUT/install-user.txt" 2>&1; r "管理者の許可なしのインストール 終了コード $?"
ls -d "$HOME/Applications/Kindle"* 2>/dev/null | tee -a "$OUT/result.txt"
APP=$(ls -d "$HOME/Applications/Kindle Previewer 4.app" 2>/dev/null)
if [ -z "$APP" ]; then sudo installer -pkg /tmp/KP.pkg -target / > "$OUT/install-admin.txt" 2>&1; r "管理者の許可ありのインストール 終了コード $?"; APP="/Applications/Kindle Previewer 4.app"; fi
ls -la "$APP/Contents/MacOS" > "$OUT/files.txt" 2>&1
which kindlepreviewer4 kpr4 >> "$OUT/result.txt" 2>&1; ls -la /usr/local/bin 2>/dev/null | grep -i kindle >> "$OUT/result.txt"
/usr/bin/pgrep oahd >/dev/null && r "Rosettaあり" || r "Rosettaなし"
CLI="$APP/Contents/MacOS/KindlePreviewer4CLI"
for b in yoko tate; do
  mkdir -p "$OUT/convert-$b"
  perl -e 'alarm 400; exec @ARGV' "$CLI" "$PWD/sample/$b.epub" --convert --log --qualitychecks --locale ja --output "$OUT/convert-$b" > "$OUT/convert-$b.txt" 2>&1; r "$b 変換 終了コード $?"
done
for b in yoko tate; do
  pkill -x "Kindle Previewer 4" && r "$b の前に終了" ; sleep 5
  "$CLI" "$PWD/sample/$b.epub" --showpreview --locale ja > "$OUT/show-$b.txt" 2>&1 &
  for i in 1 2 3 4; do sleep 25; screencapture -x "$OUT/screen-$b-$i.png"; done
done
ps ax | grep -i "kindle" | grep -v grep > "$OUT/process.txt"
exit 0
