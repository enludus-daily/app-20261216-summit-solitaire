"""アイコン：朝焼けの空と雪山。手前に墨の「7」の木札、山道を登る橙の上着の登山者。1024×1024・透過なし"""
from PIL import Image, ImageDraw, ImageFont
import pathlib
S = 1024
img = Image.new('RGB', (S, S))
d = ImageDraw.Draw(img)
stops = [(0, (159, 207, 236)), (0.4, (217, 221, 242)), (0.72, (248, 203, 214)), (1, (252, 217, 190))]
for y in range(S):
    t = y / S
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        if a <= t <= b:
            u = (t - a) / (b - a)
            c = tuple(int(ca[i] + (cb[i] - ca[i]) * u) for i in range(3))
    d.line([(0, y), (S, y)], fill=c)
d.ellipse([60, 330, 300, 570], fill=(255, 227, 163))
# 遠い尾根
d.polygon([(0, 640), (180, 520), (300, 600), (820, 470), (1024, 560), (1024, 1024), (0, 1024)], fill=(230, 207, 227))
# 本の山
peak = (560, 150)
d.polygon([(-20, 1024), (140, 700), (330, 420), peak, (700, 330), (860, 560), (1044, 1024)], fill=(252, 252, 255))
d.polygon([peak, (700, 330), (860, 560), (1044, 1024), (700, 1024), (640, 560), (600, 330)], fill=(206, 212, 238))
# 山道
pts = [(330, 820), (700, 720), (420, 560), (640, 430), (520, 300), peak]
for a, b in zip(pts, pts[1:]):
    n = 14
    for i in range(n):
        if i % 2 == 0:
            x0 = a[0] + (b[0] - a[0]) * i / n; y0 = a[1] + (b[1] - a[1]) * i / n
            x1 = a[0] + (b[0] - a[0]) * (i + 1) / n; y1 = a[1] + (b[1] - a[1]) * (i + 1) / n
            d.line([(x0, y0), (x1, y1)], fill=(123, 74, 42), width=10)
# 旗
d.line([peak, (peak[0], peak[1] - 120)], fill=(44, 39, 64), width=12)
d.polygon([(peak[0], peak[1] - 120), (peak[0] + 110, peak[1] - 92), (peak[0], peak[1] - 64)], fill=(201, 65, 107))
# 登山者
cx, cy = 640, 400
d.rounded_rectangle([cx - 46, cy - 30, cx - 6, cy + 40], radius=10, fill=(123, 74, 42))
d.rounded_rectangle([cx - 24, cy - 40, cx + 34, cy + 50], radius=16, fill=(240, 120, 44))
d.ellipse([cx - 16, cy - 86, cx + 30, cy - 40], fill=(246, 210, 184))
d.rounded_rectangle([cx - 20, cy - 96, cx + 34, cy - 72], radius=8, fill=(158, 47, 83))
d.line([(cx - 4, cy + 50), (cx - 18, cy + 100)], fill=(94, 90, 124), width=14)
d.line([(cx + 18, cy + 50), (cx + 34, cy + 100)], fill=(94, 90, 124), width=14)
# 木札
card = Image.new('RGBA', (420, 570), (0, 0, 0, 0))
c = ImageDraw.Draw(card)
c.rounded_rectangle([0, 0, 419, 569], radius=64, fill=(221, 176, 126), outline=(167, 113, 63), width=14)
for i in range(5):
    y = 90 + i * 100
    c.arc([-80, y - 40, 500, y + 40], 200, 340, fill=(192, 140, 87), width=6)
c.ellipse([180, 34, 240, 94], fill=(167, 113, 63))
font = None
for f in ["/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf"]:
    if pathlib.Path(f).exists():
        font = ImageFont.truetype(f, 300); break
font = font or ImageFont.load_default()
c.text((210, 300), "7", font=font, fill=(42, 33, 28), anchor="mm")
c.polygon([(120, 520), (180, 450), (210, 480), (250, 430), (300, 520)], fill=(194, 65, 45))
card = card.rotate(8, expand=True, resample=Image.BICUBIC)
img.paste(card, (90, 470), card)
out = pathlib.Path(__file__).resolve().parent.parent / "App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
img.save(out)
print(out)
