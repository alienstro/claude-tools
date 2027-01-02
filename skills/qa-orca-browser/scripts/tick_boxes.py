#!/usr/bin/env python3
"""Tick the checklist boxes that passed, and change no other text of the body.

tick_boxes.py repos/<owner>/<repo>/issues/<n> <file> [--dry-run]
tick_boxes.py repos/<owner>/<repo>/issues/comments/<id> <file> [--dry-run]

<file> holds the text of each passed box, one per line, without the "- [ ]".
"""
import json, re, subprocess, sys

BOX = re.compile(r"^(\s*(?:[-*+]|\d+[.)])\s+\[)([ xX])(\]\s+)(.*?)(\s*)$")


def tick(body, passed):
    lines = body.split("\n")
    for text in passed:
        hits = [i for i, l in enumerate(lines) if (m := BOX.match(l)) and m[4] == text]
        if len(hits) != 1:
            raise SystemExit(f"{len(hits)} boxes match, need 1. Nothing changed: {text}")
        lines[hits[0]] = BOX.sub(lambda m: m[1] + (m[2] if m[2] != " " else "x") + m[3] + m[4] + m[5], lines[hits[0]])
    return "\n".join(lines)


def gh(*args, data=None):
    return subprocess.run(["gh", "api", *args], input=data, capture_output=True, text=True, check=True).stdout


def self_check():
    body = "a\r\n- [ ] one\r\n- [x] two\r\n  * [ ] three\r\n- [ ] four"
    assert tick(body, ["one", "two", "three"]) == "a\r\n- [x] one\r\n- [x] two\r\n  * [x] three\r\n- [ ] four"
    for bad in ("none", "fou"):
        try:
            tick(body, [bad])
        except SystemExit:
            continue
        raise AssertionError(bad)


if __name__ == "__main__":
    self_check()
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    path, passed = sys.argv[1], [t.strip() for t in open(sys.argv[2], encoding="utf-8") if t.strip()]
    old = json.loads(gh(path))["body"]
    new = tick(old, passed)
    if new != old and "--dry-run" not in sys.argv:
        gh("-X", "PATCH", path, "--input", "-", data=json.dumps({"body": new}))
        new = json.loads(gh(path))["body"]
    boxes = [m for l in new.split("\n") if (m := BOX.match(l))]
    for m in boxes:
        print(f"[{m[2]}] {m[4]}")
    print(f"{sum(m[2] != ' ' for m in boxes)} of {len(boxes)} boxes ticked" + (" (dry run)" if "--dry-run" in sys.argv else ""))
