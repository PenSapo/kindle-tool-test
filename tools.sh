#!/usr/bin/env bash
# 管理者の許可を使用せず、作業フォルダの中だけにツールを用意して動作を確認する
OUT="$PWD/out"; T="$PWD/tools"; mkdir -p "$OUT" "$T"; cd "$T" || exit 1
ok(){ if [ "$2" = 0 ]; then echo "成功 $1"; else echo "失敗 $1 ($2)"; fi | tee -a "$OUT/result.txt"; }
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) P=arm64-macOS.zip; J=OpenJDK21U-jre_aarch64_mac_hotspot_21.0.13.1_2.tar.gz; N=darwin-arm64.tar.gz;;
  Darwin-*) P=x86_64-macOS.zip; J=OpenJDK21U-jre_x64_mac_hotspot_21.0.13.1_2.tar.gz; N=darwin-x64.tar.gz;;
  *) P=windows-x86_64.zip; J=OpenJDK21U-jre_x64_windows_hotspot_21.0.13.1_2.zip; N=win-x64.zip;;
esac
get(){ curl -fsSL --retry 3 -o "$1" "$2"; }
ex(){ case "$1" in *.zip) if command -v unzip >/dev/null; then unzip -q -o "$1"; else "$SYSTEMROOT/System32/tar.exe" -xf "$1"; fi;; *) tar xzf "$1";; esac; }
get "pandoc-$P" "https://github.com/jgm/pandoc/releases/download/3.15/pandoc-3.15-$P" && ex "pandoc-$P"; ok "Pandocの用意" $?
get "$J" "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/$J" && ex "$J"; ok "Javaの用意" $?
get ec.zip "https://github.com/w3c/epubcheck/releases/download/v5.4.0/epubcheck-5.4.0.zip" && ex ec.zip; ok "EPUBCheckの用意" $?
NF=$(curl -fsSL https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt | awk '{print $2}' | grep -- "-$N\$")
get "$NF" "https://nodejs.org/dist/latest-v24.x/$NF" && ex "$NF"; ok "Node.jsの用意 $NF" $?
f(){ find "$T" -type f \( -name "$1" -o -name "$1.exe" \) | grep -v node_modules | head -1; }
PAN=$(f pandoc); JAVA=$(f java); NODE=$(f node)
ND=$(dirname "$NODE"); export PATH="$ND:$PATH"
NPM=$(find "$T" -path '*npm/bin/npm-cli.js' | head -1)
"$PAN" "../sample/book.md" -o "$OUT/book.epub" --toc --split-level=1; ok "PandocでEPUBを作成" $?
"$JAVA" -jar epubcheck-5.4.0/epubcheck.jar "$OUT/book.epub" > "$OUT/epubcheck.txt" 2>&1; ok "EPUBCheckで検査" $?
"$NODE" "$NPM" install --prefix "$T/npm" textlint textlint-rule-max-ten textlint-rule-sentence-length textlint-rule-ja-no-redundant-expression textlint-rule-prh > "$OUT/npm-textlint.txt" 2>&1; ok "textlintの用意" $?
"$NODE" npm/node_modules/textlint/bin/textlint.js --rule max-ten ../sample/book.md > "$OUT/textlint.txt" 2>&1; ok "textlintで検査" $?
"$NODE" "$NPM" install --prefix "$T/npm" @vivliostyle/cli@11.6.1 > "$OUT/npm-viv.txt" 2>&1; ok "Vivliostyleの用意" $?
"$NODE" npm/node_modules/@vivliostyle/cli/dist/cli.js build ../sample/tate.html -o "$OUT/tate.pdf" > "$OUT/viv.txt" 2>&1; ok "縦書きのPDFを作成（ブラウザの指定なし）" $?
exit 0
