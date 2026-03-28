from PIL import Image, ImageDraw
import math


def create_hexagon_icon(size):
    img = Image.new("RGB", (size, size), color="#0D1117")
    draw = ImageDraw.Draw(img)

    center_x = size // 2
    center_y = size // 2

    hexagon_radius = int(size * 0.4)

    angles = [math.radians(60 * i - 30) for i in range(6)]

    vertices = []
    for angle in angles:
        x = center_x + hexagon_radius * math.cos(angle)
        y = center_y + hexagon_radius * math.sin(angle)
        vertices.append((x, y))

    bbox = [
        min(v[0] for v in vertices),
        min(v[1] for v in vertices),
        max(v[0] for v in vertices),
        max(v[1] for v in vertices),
    ]

    gradient_img = Image.new("RGB", (size, size), color="#0D1117")
    gradient_draw = ImageDraw.Draw(gradient_img)

    for y in range(size):
        t = y / size
        r = int(0 + t * 255)
        g = int(255 - t * 255)
        b = 255
        color = (r, g, b)
        gradient_draw.line([(0, y), (size, y)], fill=color)

    mask = Image.new("L", (size, size), 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.polygon(vertices, fill=255)

    result = Image.composite(gradient_img, img, mask)

    return result


sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}

base_path = "/home/alvnavi/blake-v/vkey_flutter/android/app/src/main/res/mipmap-{density}/ic_launcher.png"

for density, size in sizes.items():
    icon = create_hexagon_icon(size)
    path = base_path.format(density=density)
    icon.save(path, "PNG")
    print(f"Created {path} ({size}x{size})")
