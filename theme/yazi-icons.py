import colorsys
import json
import sys
import tomllib


def nearest(colour):
    if not colour.startswith("#"):
        return colour
    r, g, b = (int(colour[i : i + 2], 16) / 255 for i in (1, 3, 5))
    hue, sat, val = colorsys.rgb_to_hsv(r, g, b)
    if sat < 0.18:
        return "white" if val > 0.6 else "darkgray"
    hue *= 360
    for limit, name in (
        (20, "red"),
        (70, "yellow"),
        (165, "green"),
        (200, "cyan"),
        (260, "blue"),
        (335, "magenta"),
    ):
        if hue < limit:
            return name
    return "red"


def inline(item):
    return "{ " + ", ".join(f"{k} = {json.dumps(v, ensure_ascii=False)}" for k, v in item.items()) + " }"


with open(sys.argv[1], "rb") as preset:
    icon = tomllib.load(preset)["icon"]
print("[icon]")
for section, items in icon.items():
    print(f"{section} = [")
    for item in items:
        if "fg" in item:
            item["fg"] = nearest(item["fg"])
        print(f"  {inline(item)},")
    print("]")
