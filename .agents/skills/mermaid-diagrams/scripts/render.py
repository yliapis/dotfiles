#!/usr/bin/env python3
"""Render every Mermaid diagram in the given files and check the result.

Uses `mmdc` from PATH, else `npx -y @mermaid-js/mermaid-cli@12`. Set MERMAID_CLI to
an npm package spec to use another version. Uses an installed Chrome when there
is one. Prints one line per diagram: source line, PNG path, natural size. Exits 1
if any diagram fails, including the "Syntax error in text" picture that mmdc
saves with exit code 0.
"""
import argparse
import html
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

CLI = os.environ.get("MERMAID_CLI") or "@mermaid-js/mermaid-cli@12"
BROWSERS = ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser",
            "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
COLUMN = 800  # px: mmdc's page width, and about the width of a README column
TOO_WIDE = 1200  # px: past this, 16 px text shrinks below about 11 px


def diagrams(path):
    """Yield (first line number, source) for each diagram in the file."""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    if not path.endswith((".md", ".markdown", ".mdx")):
        yield 1, text
        return
    fence = None
    for number, line in enumerate(text.splitlines(), 1):
        mark = re.match(r"([\s>]*)(`{3,}|~{3,})\s*(\S*)", line)
        if fence is None:
            if mark:
                indent, fence, lang = len(mark[1]), mark[2], mark[3]
                start, body = number + 1, []
        elif mark and mark[2].startswith(fence) and not mark[3]:
            if lang == "mermaid":
                yield start, "\n".join(body) + "\n"
            fence = None
        else:
            body.append(line[indent:])


def render(job):
    """Return (ok, report) for one diagram."""
    name, source, png, mmdc, options = job
    with tempfile.TemporaryDirectory() as tmp:
        src, svg = os.path.join(tmp, "d.mmd"), os.path.join(tmp, "d.svg")
        with open(src, "w", encoding="utf-8") as f:
            f.write(source)
        for target in (svg, png):
            for _ in range(2):  # Chrome sometimes hangs at startup, whatever the diagram: try again.
                run = subprocess.run([mmdc, "-q", "-s", "2", "-i", src, "-o", target, *options],
                                     capture_output=True, text=True)
                if "waiting for the WS endpoint" not in run.stderr + run.stdout:
                    break
            if run.returncode:
                lines = [x.strip() for x in (run.stderr + run.stdout).splitlines()
                         if x.strip() and not re.match(r"\s*at |Parser\.", x)]
                return False, "\n     ".join([f"FAIL {name}", *(x[-160:] for x in lines[:4])])
            if target == svg:
                with open(svg, encoding="utf-8") as f:
                    drawn = f.read()
                if 'aria-roledescription="error"' in drawn:
                    text = re.sub(r"<style.*?</style>|<[^>]+>", " ", drawn, flags=re.S)
                    return False, f"FAIL {name}\n     {' '.join(html.unescape(text).split())[:400]}"
    report = f"ok   {name} -> {png}"
    box = re.search(r'viewBox="\S+ \S+ ([\d.]+) ([\d.]+)"', drawn)
    if box:
        width, height = (round(float(x)) for x in box.groups())
        report += f" ({width}x{height})"
        if width > TOO_WIDE:
            report += f" WIDE: shrinks to {COLUMN / width:.0%} in an {COLUMN} px column"
    return True, report


def use_installed_browser():
    """Point mmdc at an installed Chrome, so that npx does not download one."""
    found = os.environ.get("PUPPETEER_EXECUTABLE_PATH") or next(filter(None, map(shutil.which, BROWSERS)), None)
    if found:
        os.environ["PUPPETEER_EXECUTABLE_PATH"] = found
        os.environ["PUPPETEER_SKIP_DOWNLOAD"] = "1"


def find_mmdc():
    """Return the path of mmdc, installing it in the npx cache if needed."""
    if shutil.which("mmdc") and not os.environ.get("MERMAID_CLI"):
        return "mmdc"
    if not shutil.which("npx"):
        sys.exit("needs mmdc or npx (Node.js) on PATH")
    # Ask npx once for the path: a full npx start for each diagram is slow.
    run = subprocess.run(["npx", "-y", "-p", CLI, "-c", "command -v mmdc"],
                         stdout=subprocess.PIPE, text=True)
    if run.returncode or not run.stdout.strip():
        sys.exit(f"could not install {CLI}")
    return run.stdout.split()[-1]


def main(argv):
    cut = argv.index("--") if "--" in argv else len(argv)
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter,
        usage="%(prog)s FILE.{md,mmd}... [-o OUTDIR] [-- MMDC_OPTIONS...]")
    parser.add_argument("files", nargs="+")
    parser.add_argument("-o", dest="out", help="directory for the PNGs (default: a new temp directory)")
    args = parser.parse_args(argv[:cut])

    use_installed_browser()
    mmdc = find_mmdc()
    out = args.out or tempfile.mkdtemp(prefix="mermaid-")
    os.makedirs(out, exist_ok=True)
    options = argv[cut + 1:]

    root = os.path.commonpath([os.path.dirname(os.path.abspath(path)) for path in args.files])
    jobs = []
    for path in args.files:
        # Name PNGs by path, so that README.md and docs/README.md do not collide.
        stem = os.path.splitext(os.path.relpath(path, root))[0].replace(os.sep, "-")
        for line, source in diagrams(path):
            png = os.path.join(out, f"{stem}-L{line}.png")
            jobs.append((f"{path}:{line}", source, png, mmdc, options))
    if not jobs:
        sys.exit("no mermaid diagrams found")
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(4) as pool:
        if hasattr(os, "geteuid") and os.geteuid() == 0 and "-p" not in options:
            # Chrome's sandbox does not start as root, which is usual in containers.
            config = os.path.join(tmp, "puppeteer.json")
            with open(config, "w", encoding="utf-8") as f:
                f.write('{"args": ["--no-sandbox"]}')
            options += ["-p", config]
        results = list(pool.map(render, jobs))
    print("\n".join(report for _, report in results))
    return 0 if all(ok for ok, _ in results) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
