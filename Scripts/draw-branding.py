"""Generate the original TinySeasons icon and monochrome menu bar mark."""
from math import cos, sin, pi
from pathlib import Path
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parents[1] / "Sources/TinySeasons/Branding"
size = 1024
art = Image.new("RGBA", (size, size))
gradient = Image.new("RGB", (1, size))
gradient.putdata([(int(75-39*y/size), int(64+19*y/size), int(133-27*y/size)) for y in range(size)])
mask = Image.new("L", art.size)
ImageDraw.Draw(mask).rounded_rectangle((63,63,960,960), 207, fill=255)
art.paste(gradient.resize(art.size), (0,0), mask)

def snowflake(draw, center, radius, color, width):
    for step in range(6):
        angle = pi/3 * step - pi/2
        def at(distance, direction=angle, origin=center):
            return (origin[0] + cos(direction)*distance, origin[1] + sin(direction)*distance)
        draw.line([center, at(radius)], fill=color, width=width)
        elbow = at(radius*.68)
        for side in (-1,1):
            draw.line([elbow, at(radius*.28, angle + side*pi/1.55, at(radius*.95))], fill=color, width=width)

d = ImageDraw.Draw(art)
snowflake(d, (455,475), 241, "#f4edff", 27)
d.ellipse((418,438,492,512), fill="#ffdfaa")
d.polygon([(512,747),(577,640),(671,588),(789,570),(772,670),(699,753),(600,804),(541,804)], fill="#aedace")
d.line([(500,802),(601,718),(720,635)], fill="#4d8c88", width=18, joint="curve")
d.polygon([(767,274),(783,324),(830,339),(783,354),(767,405),(750,354),(703,339),(750,324)], fill="#ffdfaa")
art.resize((256,256), Image.Resampling.LANCZOS).save(out/"app-icon.png")
art.save(out/"TinySeasons.icns")
mark = Image.new("RGBA",(84,84))
snowflake(ImageDraw.Draw(mark), (42,42), 33, "#000000", 4)
mark.resize((42,42), Image.Resampling.LANCZOS).save(out/"menu-mark.png")
