"""Makes the app icons from Luna's happy face, and the picture of the Android widgets.

Run from the repository root: .venv\\Scripts\\python mobile-app\\tools\\make_icons.py

icon.png is the Godot project icon. icons/launcher/ holds what the Android export reads (see
addons/luna_android/export_plugin.gd). icons/res/ holds the same icons at every Android density.
"""

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

APP = Path(__file__).resolve().parent.parent
SOURCE = APP / "assets" / "luna-sit-open.png"
LAUNCHER = APP / "icons" / "launcher"
RES = APP / "icons" / "res"
# The standing Luna of the main menu, on the square the widgets show.
WIDGET_SOURCE = APP / "assets" / "dog-open.png"
WIDGET_PICTURE = APP / "addons" / "luna_android" / "android" / "res" / "drawable-nodpi" / "luna_widget_dog.png"
WIDGET_SIDE = 320
WIDGET_DOG_HEIGHT = 304

# The middle of the head in the source picture, and the distance from there to the ear tips.
FACE = (565, 375)
HEAD_RADIUS = 290
# Eyes and nose in the source picture, as boxes: holes in the one-colour icon.
EYES_AND_NOSE = ((450, 366, 514, 430), (637, 359, 699, 421), (538, 414, 616, 462))

# The radius of the head as a share of the icon's side. An adaptive layer is 108dp of which the
# launcher shows the middle 72dp, so its head has to be much smaller than in a plain icon.
PLAIN = 0.47
ADAPTIVE = 0.315

RAY_COLOURS = ("#ffb45e", "#ffcf7a")
HALO_COLOURS = ("#ff7a59", "#fff3d6")
DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}
SUPERSAMPLE = 4


def background(size: int, head: float) -> Image.Image:
    """A retro sunburst with a cream halo, so the dark face stands out."""
    big = size * SUPERSAMPLE
    image = Image.new("RGBA", (big, big), RAY_COLOURS[0])
    draw = ImageDraw.Draw(image)
    middle = big / 2
    reach = big  # past the corners
    rays = 24
    for ray in range(0, rays, 2):
        angles = [math.tau * (ray + side) / rays for side in (0, 1)]
        points = [(middle + reach * math.cos(a), middle + reach * math.sin(a)) for a in angles]
        draw.polygon([(middle, middle), *points], fill=RAY_COLOURS[1])
    for colour, share in zip(HALO_COLOURS, (1.04, 0.96)):
        radius = big * head * share
        draw.ellipse([middle - radius, middle - radius, middle + radius, middle + radius], fill=colour)
    return image.resize((size, size), Image.LANCZOS)


def luna(source: Image.Image, size: int, head: float) -> Image.Image:
    """Luna on a clear square, zoomed so that her head is in the middle."""
    scale = size * head / HEAD_RADIUS
    width = round(source.width * scale)
    height = round(source.height * scale)
    layer = Image.new("RGBA", (size, size))
    layer.paste(source.resize((width, height), Image.LANCZOS),
                (round(size / 2 - FACE[0] * scale), round(size / 2 - FACE[1] * scale)))
    return layer


def silhouette(source: Image.Image, size: int, head: float) -> Image.Image:
    """For Android's themed icons, which use only the transparency: the dark parts of Luna,
    so that the ears, teeth and tongue show as holes, and her eyes and nose cut out."""
    dark = source.convert("L").point(lambda value: 255 if value < 95 else 0)
    alpha = ImageChops.multiply(source.getchannel("A"), dark)
    draw = ImageDraw.Draw(alpha)
    for box in EYES_AND_NOSE:
        draw.ellipse(box, fill=0)
    shape = Image.new("RGBA", source.size, "white")
    shape.putalpha(alpha)
    return luna(shape, size, head)


def widget_picture() -> Image.Image:
    source = Image.open(WIDGET_SOURCE).convert("RGBA")
    dog = source.crop(source.getchannel("A").point(lambda alpha: 255 if alpha > 10 else 0).getbbox())
    width = round(dog.width * WIDGET_DOG_HEIGHT / dog.height)
    square = Image.new("RGBA", (WIDGET_SIDE, WIDGET_SIDE))
    square.paste(dog.resize((width, WIDGET_DOG_HEIGHT), Image.LANCZOS),
                 ((WIDGET_SIDE - width) // 2, (WIDGET_SIDE - WIDGET_DOG_HEIGHT) // 2))
    return square


def save(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)
    print(path.relative_to(APP))


def main() -> None:
    source = Image.open(SOURCE).convert("RGBA")
    plain = background(1024, PLAIN)
    plain.alpha_composite(luna(source, 1024, PLAIN))
    layers = {
        "ic_launcher_foreground": luna(source, 432, ADAPTIVE),
        "ic_launcher_background": background(432, ADAPTIVE),
    }
    layers["ic_launcher_monochrome"] = silhouette(source, 432, ADAPTIVE)

    save(widget_picture(), WIDGET_PICTURE)
    save(plain.resize((512, 512), Image.LANCZOS), APP / "icon.png")
    save(plain.resize((192, 192), Image.LANCZOS), LAUNCHER / "main_192.png")
    for name, image in layers.items():
        save(image, LAUNCHER / (name.replace("ic_launcher", "adaptive") + "_432.png"))

    for density, factor in DENSITIES.items():
        folder = RES / f"mipmap-{density}"
        side = round(48 * factor)
        save(plain.resize((side, side), Image.LANCZOS), folder / "ic_launcher.png")
        side = round(108 * factor)
        for name, image in layers.items():
            save(image.resize((side, side), Image.LANCZOS), folder / f"{name}.png")
    adaptive = RES / "mipmap-anydpi-v26" / "ic_launcher.xml"
    adaptive.parent.mkdir(parents=True, exist_ok=True)
    adaptive.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        + "".join(f'    <{part} android:drawable="@mipmap/ic_launcher_{part}" />\n'
                  for part in ("background", "foreground", "monochrome"))
        + "</adaptive-icon>\n", encoding="utf-8")
    # These are for Android, not for Godot to import.
    (RES / ".gdignore").touch()


if __name__ == "__main__":
    main()
