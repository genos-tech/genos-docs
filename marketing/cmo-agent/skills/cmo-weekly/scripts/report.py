#!/usr/bin/env python3
"""Offline helper for the visual weekly report (no network, no writes except the out file).

  report.py render <data.json> <out.html>   fill references/report-template.html with the data
  report.py check  <out.html> [--real]      check the page against the save_html_note rules

`render` escapes "<" in the JSON so the data can never close the script tag.
`check --real` also fails when any value is marked "sample" (a real run never does).
"""
import json, re, sys
from pathlib import Path

TEMPLATE = Path(__file__).resolve().parent.parent / "references" / "report-template.html"
PLACEHOLDER = "{{CMO_REPORT_JSON}}"
MAX_BYTES = 200 * 1024


def render(data_path, out_path):
    data = json.loads(Path(data_path).read_text(encoding="utf-8"))
    for key in ("meta", "kpis", "gauges", "funnel", "plan", "drafts", "exps", "wrong", "listings", "props"):
        if key not in data:
            sys.exit("data is missing key: " + key)
    blob = json.dumps(data, ensure_ascii=False, indent=1).replace("<", "\\u003c")
    html = TEMPLATE.read_text(encoding="utf-8")
    if html.count(PLACEHOLDER) != 1:
        sys.exit("template must hold the placeholder exactly once")
    Path(out_path).write_text(html.replace(PLACEHOLDER, blob), encoding="utf-8")
    print("wrote", out_path, len(html.encode()) // 1024, "KB")


def check(path, real):
    html = Path(path).read_text(encoding="utf-8")
    bad = []
    if PLACEHOLDER in html:
        bad.append("placeholder not filled")
    if not html.lstrip().lower().startswith("<!doctype html>"):
        bad.append("no doctype")
    for needle in ('<html lang=', 'name="viewport"', "<title>"):
        if needle not in html:
            bad.append("missing " + needle)
    if re.search(r"<script[^>]+\bsrc=", html, re.I):
        bad.append("script src")
    if re.search(r"(fetch\(|XMLHttpRequest|WebSocket|localStorage|sessionStorage|document\.cookie|window\.open|location\s*=)", html):
        bad.append("forbidden API")
    if re.search(r"<(link|img|iframe)[^>]+(src|href)=[\"']https?:", html, re.I):
        bad.append("remote resource")
    if re.search(r"@import|url\(\s*[\"']?https?:", html, re.I):
        bad.append("remote css")
    for svg in re.findall(r"<svg\b[^>]*>", html):
        if "viewBox" not in svg:
            bad.append("svg without viewBox")
    if len(html.encode()) > MAX_BYTES:
        bad.append("page over 200 KB")
    m = re.search(r'<script type="application/json" id="data">(.*?)</script>', html, re.S)
    if not m:
        bad.append("no data block")
    else:
        try:
            d = json.loads(m.group(1))
        except ValueError as e:
            bad.append("data is not JSON: %s" % e)
        else:
            if real and '"sample": true' in json.dumps(d):
                bad.append("a real run marks a value as sample")
    if bad:
        sys.exit("FAIL: " + "; ".join(sorted(set(bad))))
    print("OK")


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) == 3 and a[0] == "render":
        render(a[1], a[2])
    elif len(a) in (2, 3) and a[0] == "check":
        check(a[1], "--real" in a[2:])
    else:
        sys.exit(__doc__)
