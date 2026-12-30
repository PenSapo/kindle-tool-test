#!/usr/bin/env bash
# 管理者の許可を使用せず、作業フォルダの中だけにPythonを用意して動作を確認する
OUT="$PWD/out"; mkdir -p "$OUT" tools/python; cd tools/python || exit 1
r(){ echo "$*" | tee -a "$OUT/result.txt"; }
r "$(uname -s) $(uname -m)"
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) A=aarch64-apple-darwin;; Darwin-*) A=x86_64-apple-darwin;; *) A=x86_64-pc-windows-msvc;;
esac
U=https://github.com/astral-sh/python-build-standalone/releases/download/20261215
curl -fsSL --retry 3 -o py.tar.gz "$U/cpython-3.13.18%2B20261215-$A-install_only_stripped.tar.gz"; r "ダウンロード 終了コード $?"
if [ -f "$SYSTEMROOT/System32/tar.exe" ]; then "$SYSTEMROOT/System32/tar.exe" -xf py.tar.gz; else tar xzf py.tar.gz; fi; r "展開 終了コード $?"
PY=python/bin/python3; [ -f python/python.exe ] && PY=python/python.exe
r "$("$PY" --version 2>&1)"
cat > t.py <<'P'
import argparse, pathlib, re, shutil, subprocess, sys, tempfile
sys.stdout.reconfigure(encoding="utf-8")
p = pathlib.Path("日本語 の名前.txt"); p.write_text("縦書きの本", encoding="utf-8")
print("動作", p.read_text(encoding="utf-8"), subprocess.run([sys.executable, "--version"], capture_output=True, text=True).stdout.strip())
P
r "$("$PY" t.py 2>&1)"; r "実行 終了コード $?"
exit 0
