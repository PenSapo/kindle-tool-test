"""見本の本を作成し、検査と変換を行う。Pythonから各ツールを探して実行できることも確認する"""
import json, pathlib, shutil, subprocess, sys
root = pathlib.Path.cwd(); kp, out = sys.argv[1], pathlib.Path(sys.argv[2])
def find(*patterns):
    for p in patterns:
        hits = sorted(root.glob(p))
        if hits: return str(hits[-1])
    sys.exit(f"失敗 見つからない {patterns}")
def run(name, command, cwd=None):
    r = subprocess.run(command, cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=900)
    (out / f"{name}.txt").write_text(r.stdout + r.stderr, encoding="utf-8")
    print(("成功 " if r.returncode == 0 else f"失敗 ({r.returncode}) ") + name, flush=True)
work = root / "tools/動作確認"; sample = work / "見本"; sample.mkdir(parents=True, exist_ok=True)
md = sample / "第1章.md"; md.write_text("# 第1章 確認\n\nこれは動作を確認するための文章です。\n", encoding="utf-8")
(sample / "book.css").write_text("html { writing-mode: vertical-rl; -webkit-writing-mode: vertical-rl; -epub-writing-mode: vertical-rl; }\n", encoding="utf-8")
(sample / "meta.yaml").write_text("---\ntitle: 動作確認\nauthor: 確認\nlang: ja\npage-progression-direction: rtl\n---\n", encoding="utf-8")
epub = sample / "見本.epub"
run("見本の作成", [find("tools/pandoc/*/pandoc.exe", "tools/pandoc/*/bin/pandoc"), str(md), "-t", "epub3", "--metadata-file", str(sample / "meta.yaml"), "--css", str(sample / "book.css"), "--toc", "--split-level=1", "-o", str(epub)])
def short(path):
    """Windowsの文字コードで表せない文字がパスにある場合だけ、短い形式のパスに変える"""
    if sys.platform != "win32": return path
    try:
        path.encode("mbcs", "strict"); return path
    except UnicodeEncodeError: pass
    import ctypes
    size = ctypes.windll.kernel32.GetShortPathNameW(path, None, 0)
    if not size: return path
    buffer = ctypes.create_unicode_buffer(size)
    ctypes.windll.kernel32.GetShortPathNameW(path, buffer, size)
    return buffer.value
java = short(find("tools/java/*/bin/java.exe", "tools/java/*/bin/java", "tools/java/*/Contents/Home/bin/java"))
jar = short(find("tools/epubcheck/*/epubcheck.jar"))
print("Javaの場所", ascii(java))
run("EPUBCheckの起動", [java, "-jar", jar, "--version"])
run("見本の検査", [java, "-Dfile.encoding=UTF-8", "-jar", jar, short(str(epub))])
cfg = work / "textlintrc.json"; (work / "prh.yml").write_text("version: 1\nrules:\n  - expected: 確認\n    pattern: 確かめ\n", encoding="utf-8")
cfg.write_text(json.dumps({"rules": {"max-ten": {"max": 2}, "sentence-length": {"max": 80}, "ja-no-redundant-expression": True, "prh": {"rulePaths": ["./prh.yml"]}}}), encoding="utf-8")
run("文章の検査", [find("tools/node/*/node.exe", "tools/node/*/bin/node"), str(root / "tools/npm/node_modules/textlint/bin/textlint.js"), "--config", str(cfg), "--rules-base-directory", str(root / "tools/npm/node_modules"), str(md)])
result = work / "変換結果"; result.mkdir(exist_ok=True)
run("Kindle用の変換", [kp, str(epub), "--convert", "--log", "--qualitychecks", "--locale", "ja", "--output", str(result)])
files = [p for p in result.rglob("*") if p.is_file()]
print("成功 変換後のファイル" if any(p.suffix.lower() == ".kpf" for p in files) else "失敗 変換後のファイル")
for p in files: print(" ", p.relative_to(result), p.stat().st_size)
shutil.copytree(result, out / "convert", dirs_exist_ok=True)
