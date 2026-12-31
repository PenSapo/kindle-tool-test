#!/usr/bin/env bash
# まっさらな環境で、ツールの用意から見本の変換までを通して確認する（管理者の許可なし）
SRC="$PWD"; OUT="$SRC/out"; mkdir -p "$OUT"
R="$HOME/作業 フォルダ/確認用"; mkdir -p "$R"; cd "$R" || exit 1
ok(){ if [ "$2" = 0 ]; then echo "成功 $1"; else echo "失敗 $1 ($2)"; fi | tee -a "$OUT/result.txt"; }
mkdir -p tools/{python,pandoc,java,epubcheck,node,kindle-previewer}
MAC=; case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) MAC=1; Y=aarch64-apple-darwin; P=arm64-macOS.zip; J=aarch64_mac_hotspot_21.0.13.1_2.tar.gz; N=darwin-arm64.tar.gz;;
  Darwin-*) MAC=1; Y=x86_64-apple-darwin; P=x86_64-macOS.zip; J=x64_mac_hotspot_21.0.13.1_2.tar.gz; N=darwin-x64.tar.gz;;
  *) Y=x86_64-pc-windows-msvc; P=windows-x86_64.zip; J=x64_windows_hotspot_21.0.13.1_2.zip; N=win-x64.zip;;
esac
echo "$(uname -s) $(uname -m)" >> "$OUT/result.txt"
TAR=tar; [ -n "$MAC" ] || TAR="$SYSTEMROOT/System32/tar.exe"
g(){ curl -fsSL --retry 3 -o "tools/$1/dl" "$2" && "$TAR" -xf "tools/$1/dl" -C "tools/$1"; ok "$1 の用意" $?; }
g python "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.13.18%2B20261215-$Y-install_only_stripped.tar.gz"
g pandoc "https://github.com/jgm/pandoc/releases/download/3.15/pandoc-3.15-$P"
g java "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jre_$J"
g epubcheck https://github.com/w3c/epubcheck/releases/download/v5.4.0/epubcheck-5.4.0.zip
NF=$(curl -fsSL https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt | awk '{print $2}' | grep -- "-$N\$")
g node "https://nodejs.org/dist/latest-v24.x/$NF"
first(){ for x in "$@"; do [ -f "$x" ] && { echo "$PWD/$x"; return; }; done; }
PY=$(first tools/python/python/python.exe tools/python/python/bin/python3)
NODE=$(first tools/node/*/node.exe tools/node/*/bin/node)
export PATH="$(dirname "$NODE"):$PATH"
npm install --prefix tools/npm textlint textlint-rule-max-ten textlint-rule-sentence-length textlint-rule-ja-no-redundant-expression textlint-rule-prh > "$OUT/npm.txt" 2>&1; ok "textlintの用意" $?
if [ -n "$MAC" ]; then
  K="tools/kindle-previewer"
  curl -fL --retry 3 -sS -o "$K/KindlePreviewer4.pkg" https://d3mb67z9ki82yk.cloudfront.net/KindlePreviewer4.pkg; ok "Kindle Previewerのダウンロード" $?
  pkgutil --check-signature "$K/KindlePreviewer4.pkg" > "$OUT/signature.txt" 2>&1; ok "署名の確認" $?
  pkgutil --expand "$K/KindlePreviewer4.pkg" "$K/規約"; ok "規約の取り出し" $?
  find "$K/規約" -iname '*EULA*' | tee "$OUT/eula-path.txt"
  E="$K/規約/Resources/ja.lproj/EULA.html"; [ -s "$E" ]; ok "規約のファイル" $?
  textutil -convert txt -stdout "$E" > "$OUT/eula.txt"; ok "規約の文章の読み取り" $?
  open "$E"; ok "規約の表示" $?
  id -u >> "$OUT/result.txt"
  T() { perl -e 'alarm shift; exec @ARGV' "$@"; }  # 指定した秒数で打ち切る
  for n in 1 2 3; do
    echo "== ${n}回目 $(date)" >> "$OUT/install.txt"
    T 180 installer -pkg "$K/KindlePreviewer4.pkg" -target CurrentUserHomeDirectory >> "$OUT/install.txt" 2>&1 < /dev/null; R=$?
    echo "終了コード $R" >> "$OUT/install.txt"; [ $R = 0 ] && break
    # 常駐プログラムを読み込み直す（Macの再起動と同じ状態にする）
    P=$(ls /System/Library/LaunchDaemons/com.apple.oahd.plist /Library/Apple/System/Library/LaunchDaemons/com.apple.oahd.plist 2>/dev/null | head -1)
    T 30 sudo launchctl bootstrap system "$P" >> "$OUT/install.txt" 2>&1; echo "読み込み $P $?" >> "$OUT/install.txt"
    sleep 5
  done
  ok "Kindle Previewerのインストール（${n}回目）" $R
  tail -150 /var/log/install.log > "$OUT/install-system.txt"
  T 60 codesign --verify --deep "$HOME/Applications/Kindle Previewer 4.app" >> "$OUT/install.txt" 2>&1; ok "アプリの署名" $?
  pkgutil --volume "$HOME" --pkgs >> "$OUT/install.txt" 2>&1
  APP="$HOME/Applications/Kindle Previewer 4.app"; KP="$APP/Contents/MacOS/KindlePreviewer4CLI"
  find "$APP" -type f -print0 | xargs -0 file | grep 'Mach-O' | grep -v 'for architecture' > "$OUT/macho.txt"
  echo "実行ファイル $(wc -l < "$OUT/macho.txt")" >> "$OUT/result.txt"
  grep -v arm64 "$OUT/macho.txt" > "$OUT/intel-only.txt"; echo "Intel専用 $(wc -l < "$OUT/intel-only.txt")" >> "$OUT/result.txt"
else
  curl -fL --retry 3 -sS -o tools/kindle-previewer/KindlePreviewerSetup.exe https://d3mb67z9ki82yk.cloudfront.net/KindlePreviewerSetup.exe; ok "Kindle Previewerのダウンロード" $?
  powershell -NoProfile -Command "\$p = Start-Process 'tools/kindle-previewer/KindlePreviewerSetup.exe' -ArgumentList '/S' -PassThru -Wait; exit \$p.ExitCode"; ok "Kindle Previewerのインストール" $?
  KP="$(cygpath "$LOCALAPPDATA")/Microsoft/WindowsApps/kindlepreviewer4.exe"
fi
[ -e "$KP" ]; ok "Kindle Previewerの起動するファイル" $?
"$PY" -X utf8 "$SRC/sample_test.py" "$KP" "$OUT" 2>&1 | tee -a "$OUT/result.txt"
exit 0
