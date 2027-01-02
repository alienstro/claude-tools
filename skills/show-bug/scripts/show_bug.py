#!/usr/bin/env python3
"""Make one picture of a bug: the wrong screen with a red box, and the correct screen with a green box.

show_bug.py --bad bad.png --bad-box 10,20,300,60 [--good good.png ...] --out out.png
show_bug.py --self-check

Each position is left,top,right,bottom in pixels of the original file.
"""
import argparse, sys
from PIL import Image, ImageDraw, ImageFont

WIDTH, GAP, RED, GREEN, GREY = 700, 40, (210, 0, 0), (0, 130, 55), (90, 90, 90)


def box(text):
    values = tuple(int(v) for v in text.split(","))
    if len(values) != 4 or values[0] >= values[2] or values[1] >= values[3]:
        raise argparse.ArgumentTypeError(f"need left,top,right,bottom, got {text}")
    return values


def wrap(draw, text, font, width):
    lines = [""]
    for word in text.split():
        longer = f"{lines[-1]} {word}".strip()
        if lines[-1] and draw.textlength(longer, font=font) > width:
            lines.append(word)
        else:
            lines[-1] = longer
    return "\n".join(lines)


def panel(path, crop, marks, hides, title, note, color):
    image = Image.open(path).convert("RGB")
    full = (0, 0, *image.size)
    crop = crop or full
    for each in [crop, *marks, *hides]:
        if each[2] > full[2] or each[3] > full[3] or min(each) < 0:
            sys.exit(f"{each} is outside {path}, which is {full[2]} x {full[3]}")
    for each in marks:
        if each[2] <= crop[0] or each[0] >= crop[2] or each[3] <= crop[1] or each[1] >= crop[3]:
            sys.exit(f"the box {each} is outside the crop {crop} of {path}")
    draw = ImageDraw.Draw(image)
    for each in hides:
        draw.rectangle(each, fill=(200, 200, 200))
    scale = WIDTH / (crop[2] - crop[0])
    shot = image.crop(crop).resize((WIDTH, round((crop[3] - crop[1]) * scale)), Image.LANCZOS)
    draw = ImageDraw.Draw(shot)
    for left, top, right, bottom in marks:
        # Keep the whole frame inside the picture, also at an edge.
        draw.rectangle((max(2, (left - crop[0]) * scale - 4), max(2, (top - crop[1]) * scale - 4),
                        min(shot.width - 3, (right - crop[0]) * scale + 4), min(shot.height - 3, (bottom - crop[1]) * scale + 4)),
                       outline=color, width=6)
    big, small = ImageFont.load_default(30), ImageFont.load_default(24)
    title, note = wrap(draw, title, big, WIDTH), wrap(draw, note, small, WIDTH)
    head = 46 + 38 * title.count("\n")
    foot = 44 + 30 * note.count("\n") if note else 0
    out = Image.new("RGB", (WIDTH, head + shot.height + foot), "white")
    draw = ImageDraw.Draw(out)
    draw.text((0, 0), title, font=big, fill=color)
    out.paste(shot, (0, head))
    draw.rectangle((0, head, WIDTH - 1, head + shot.height - 1), outline=(130, 130, 130), width=2)
    draw.text((0, head + shot.height + 10), note, font=small, fill=GREY)
    return out


def make(a):
    panels = [panel(a.bad, a.bad_crop, a.bad_box, a.bad_hide, a.bad_title, a.bad_note, RED)]
    if a.good:
        panels.append(panel(a.good, a.good_crop, a.good_box, a.good_hide, a.good_title, a.good_note, GREEN))
    sheet = Image.new("RGB", (GAP + len(panels) * (WIDTH + GAP), 2 * GAP + max(p.height for p in panels)), "white")
    for i, each in enumerate(panels):
        sheet.paste(each, (GAP + i * (WIDTH + GAP), GAP))
    sheet.save(a.out)
    print(a.out, f"{sheet.width} x {sheet.height}")


def parse(args):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--out", required=True)
    for side, title in (("bad", "Now"), ("good", "Correct")):
        p.add_argument(f"--{side}", required=side == "bad")
        p.add_argument(f"--{side}-crop", type=box)
        p.add_argument(f"--{side}-box", type=box, action="append", default=[], required=side == "bad")
        p.add_argument(f"--{side}-hide", type=box, action="append", default=[])
        p.add_argument(f"--{side}-title", default=title)
        p.add_argument(f"--{side}-note", default="")
    return p.parse_args(args)


def self_check():
    import os, tempfile
    with tempfile.TemporaryDirectory() as d:
        src, out = os.path.join(d, "a.png"), os.path.join(d, "o.png")
        Image.new("RGB", (400, 200), (0, 0, 255)).save(src)
        make(parse(["--bad", src, "--bad-box", "100,50,300,200", "--bad-hide", "0,0,40,40", "--out", out]))
        one = Image.open(out)
        assert one.size == (780, 2 * GAP + 46 + 350)
        assert one.getpixel((GAP + 20, GAP + 46 + 20)) == (200, 200, 200), "the cover"
        assert RED in {one.getpixel((GAP + 350, GAP + 46 + y)) for y in range(330, 350)}, "the box at the edge"
        make(parse(["--bad", src, "--bad-box", "1,1,9,9", "--good", src, "--good-box", "1,1,9,9", "--out", out]))
        assert Image.open(out).width == 1520
        for wrong in (["--bad-box", "10,10,900,20"], ["--bad-box", "1,1,9,9", "--bad-crop", "50,50,90,90"]):
            try:
                make(parse(["--bad", src, *wrong, "--out", out]))
            except SystemExit:
                continue
            raise AssertionError(f"accepted {wrong}")
    print("self-check ok")


if __name__ == "__main__":
    self_check() if sys.argv[1:] == ["--self-check"] else make(parse(sys.argv[1:]))
