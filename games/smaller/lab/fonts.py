"""Roblox's own fonts on our own signs, to choose one:  python lab/fonts.py <art folder>  ->  _fonts.jpg"""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFont

art = sys.argv[1]
F = sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\Versions\*\content\fonts")))[-1]
BIG = ["DenkOne-Regular.ttf", "GrenzeGotisch-Bold.ttf", "RomanAntique.otf", "LuckiestGuy-Regular.ttf", "FredokaOne-Regular.ttf", "Fondamento-Regular.ttf", "Balthazar-Regular.ttf", "SpecialElite-Regular.ttf", "Merriweather-Regular.ttf"]
page = Image.new("RGB", (1650, 1500), (60, 34, 24))
label = Image.open(f"{art}/label.png").convert("RGB")
tag = Image.open(f"{art}/tagBig.png")
tape = Image.open(f"{art}/tape.png").resize((400, 78))
for i, f in enumerate(BIG):
    x, y = 10 + i % 3 * 545, 10 + i // 3 * 495
    im = label.copy()
    d = ImageDraw.Draw(im)
    s = 200
    while d.textlength("Thimble Town", font=ImageFont.truetype(f"{F}/{f}", s)) > 660:
        s -= 2
    ft = ImageFont.truetype(f"{F}/{f}", s)
    d.text((424, 166), "Thimble Town", font=ft, fill=(231, 174, 69), anchor="mm")
    d.text((420, 162), "Thimble Town", font=ft, fill=(251, 245, 232), anchor="mm")
    page.paste(im.resize((535, 342)), (x, y))
    t = tag.resize((230, 84))
    page.paste(t, (x, y + 350), t)
    ImageDraw.Draw(page).text((x + 125, y + 388), "Play", font=ImageFont.truetype(f"{F}/{f}", 46), fill=(185, 57, 42), anchor="mm")
    t = tape.resize((300, 62))
    page.paste(t, (x + 235, y + 360), t)
    ImageDraw.Draw(page).text((x + 385, y + 388), "Take one thing. 156", font=ImageFont.truetype(f"{F}/{f}", 25), fill=(54, 32, 29), anchor="mm")
    ImageDraw.Draw(page).text((x, y + 440), f, fill=(255, 255, 255))
page.save(f"{art}/_fonts.jpg", quality=92)
