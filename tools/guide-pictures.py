#!/usr/bin/env python3
"""Makes the pictures of Settings > How it works (0.131).

The screen test `testGuidePictures` walks the app with the invented sample library and writes, for
each picture, the whole screen (<name>.png) and where the guide cuts it and puts its numbered circles
(<name>.json, in points). Run it twice on one simulator — light, then dark — and give the two folders
to this script:

    xcrun simctl ui <device> appearance light   # then the test with TEST_RUNNER_GUIDE_SHOTS=<day folder>
    xcrun simctl ui <device> appearance dark    # then again with TEST_RUNNER_GUIDE_SHOTS=<night folder>
    python3 tools/guide-pictures.py <day folder> <night folder>

It writes App/Resources/Guide.xcassets/guide-<name>.imageset (day, and night for the dark look) and
App/Resources/guide-marks.json (each picture's size and its circles, in the picture's own points). No real data: the test
only knows the invented library.
"""
import json, os, shutil, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, "..", "App", "Resources")
CATALOG = os.path.join(RES, "Guide.xcassets")
MARKS = os.path.join(RES, "guide-marks.json")


def save(image, path):
    # Screens are flat colour: 256 colours keep them sharp at a third of the size.
    image.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(path, optimize=True)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    day_dir, night_dir = sys.argv[1], sys.argv[2]
    names = sorted(f[:-5] for f in os.listdir(day_dir) if f.endswith(".json"))
    if not names:
        sys.exit(f"no pictures in {day_dir}")
    if os.path.isdir(CATALOG):
        shutil.rmtree(CATALOG)
    os.makedirs(CATALOG)
    with open(os.path.join(CATALOG, "Contents.json"), "w") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)
    marks, total = {}, 0
    for name in names:
        with open(os.path.join(day_dir, name + ".json")) as f:
            info = json.load(f)
        day = Image.open(os.path.join(day_dir, name + ".png")).convert("RGB")
        scale = round(day.width / (info["crop"][0] * 2 + info["crop"][2])) or 3
        x, y, w, h = info["crop"]
        box = tuple(int(round(v * scale)) for v in (x, y, x + w, y + h))
        folder = os.path.join(CATALOG, f"guide-{name}.imageset")
        os.makedirs(folder)
        images = [{"filename": "day.png", "idiom": "universal", "scale": f"{scale}x"}]
        save(day.crop(box), os.path.join(folder, "day.png"))
        night_png = os.path.join(night_dir, name + ".png")
        if os.path.exists(night_png):
            night = Image.open(night_png).convert("RGB")
            save(night.crop(box), os.path.join(folder, "night.png"))
            images.append({"appearances": [{"appearance": "luminosity", "value": "dark"}],
                           "filename": "night.png", "idiom": "universal", "scale": f"{scale}x"})
        else:
            print(f"  {name}: no night picture")
        with open(os.path.join(folder, "Contents.json"), "w") as f:
            json.dump({"images": images, "info": {"author": "xcode", "version": 1}}, f, indent=2)
        marks[name] = {"size": [round(w, 1), round(h, 1)],
                       "marks": [[int(n), round(mx - x, 1), round(my - y, 1)] for n, mx, my in info["marks"]]}
        size = sum(os.path.getsize(os.path.join(folder, p)) for p in os.listdir(folder) if p.endswith(".png"))
        total += size
        print(f"guide-{name}  {int(w)} x {int(h)} points · {len(marks[name]['marks'])} circles · {size // 1024} KB")
    with open(MARKS, "w") as f:
        json.dump(marks, f, indent=1, sort_keys=True)
    print(f"{len(names)} pictures, {total // 1024} KB in all")


if __name__ == "__main__":
    main()
