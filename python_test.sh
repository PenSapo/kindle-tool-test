#!/usr/bin/env bash
# 管理者の許可を使用せず、決めた場所にツールを用意して動作を確認する
R="$PWD"; OUT="$R/out"; mkdir -p "$OUT" tools/{python,pandoc,java,epubcheck,node}
ok(){ if [ "$2" = 0 ]; then echo "成功 $1"; else echo "失敗 $1 ($2)"; fi | tee -a "$OUT/result.txt"; }
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) Y=aarch64-apple-darwin; P=arm64-macOS.zip; J=aarch64_mac_hotspot_21.0.13.1_2.tar.gz; N=darwin-arm64.tar.gz;;
  Darwin-*) Y=x86_64-apple-darwin; P=x86_64-macOS.zip; J=x64_mac_hotspot_21.0.13.1_2.tar.gz; N=darwin-x64.tar.gz;;
  *) Y=x86_64-pc-windows-msvc; P=windows-x86_64.zip; J=x64_windows_hotspot_21.0.13.1_2.zip; N=win-x64.zip;;
esac
TAR=tar; [ -n "$SYSTEMROOT" ] && TAR="$SYSTEMROOT/System32/tar.exe"
g(){ curl -fsSL --retry 3 -o "tools/$1/dl" "$2" && "$TAR" -xf "tools/$1/dl" -C "tools/$1"; ok "$1 の用意" $?; }
g python "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.13.18%2B20261215-$Y-install_only_stripped.tar.gz"
g pandoc "https://github.com/jgm/pandoc/releases/download/3.15/pandoc-3.15-$P"
g java "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jre_$J"
g epubcheck https://github.com/w3c/epubcheck/releases/download/v5.4.0/epubcheck-5.4.0.zip
NF=$(curl -fsSL https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt | awk '{print $2}' | grep -- "-$N\$")
g node "https://nodejs.org/dist/latest-v24.x/$NF"
first(){ for x in "$@"; do [ -f "$x" ] && { echo "$R/$x"; return; }; done; }
PY=$(first tools/python/python/python.exe tools/python/python/bin/python3)
PAN=$(first tools/pandoc/*/pandoc.exe tools/pandoc/*/bin/pandoc)
JAVA=$(first tools/java/*/bin/java.exe tools/java/*/bin/java tools/java/*/Contents/Home/bin/java)
JAR=$(first tools/epubcheck/*/epubcheck.jar)
NODE=$(first tools/node/*/node.exe tools/node/*/bin/node)
export PATH="$(dirname "$NODE"):$PATH"
"$PY" --version; ok "Pythonの起動" $?
"$PAN" --version >/dev/null; ok "Pandocの起動" $?
"$JAVA" -version; ok "Javaの起動" $?
"$JAVA" -jar "$JAR" --version; ok "EPUBCheckの起動" $?
"$NODE" --version; ok "Node.jsの起動" $?
npm install --prefix tools/npm textlint textlint-rule-max-ten textlint-rule-sentence-length textlint-rule-ja-no-redundant-expression textlint-rule-prh > "$OUT/npm.txt" 2>&1; ok "textlintの用意" $?
"$NODE" tools/npm/node_modules/textlint/bin/textlint.js --version; ok "textlintの起動" $?
"$PAN" sample/book.md -o "$OUT/book.epub" --toc --split-level=1; ok "本のファイルの作成" $?
"$JAVA" -jar "$JAR" "$OUT/book.epub" > "$OUT/epubcheck.txt" 2>&1; ok "本のファイルの検査" $?
exit 0
