"""Draw the small seasonal preview decorations."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageColor
OUT = Path(__file__).resolve().parents[1] / "Preview/SeasonArt"
S = 3


def curve(start, segments):
    points = [start]
    for a, b, end in segments:
        x, y = points[-1]
        for i in range(1, 17):
            t = i / 16
            u = 1 - t
            points.append(tuple(u**3 * p + 3*u*u*t*q + 3*u*t*t*r + t**3*s
                                for p, q, r, s in zip((x, y), a, b, end)))
    return points


class Art:
    def __init__(self, w, h):
        self.img = Image.new("RGBA", (w*S, h*S))

    def paint(self, shape, top, bottom=None, ellipse=False):
        if ellipse:
            coords = tuple(round(v*S) for v in shape)
        else:
            coords = [(round(x*S), round(y*S)) for x, y in shape]
        mask = Image.new("L", self.img.size)
        draw = ImageDraw.Draw(mask)
        (draw.ellipse if ellipse else draw.polygon)(coords, fill=255)
        box = mask.getbbox()
        if not box:
            return
        fill = Image.new("RGB", (1, box[3]-box[1]), top)
        if bottom:
            a, b = map(ImageColor.getrgb, (top, bottom))
            steps = max(1, fill.height-1)
            fill.putdata([tuple(round(x+(y-x)*i/steps) for x, y in zip(a,b)) for i in range(fill.height)])
        self.img.paste(fill.resize((box[2]-box[0], fill.height)), box, mask.crop(box))

    def oval(self, box, light, shade=None):
        self.paint(box, light, shade, ellipse=True)

    def path(self, start, segments, light, shade=None):
        self.paint(curve(start, segments), light, shade)

    def line(self, points, color, width=1):
        ImageDraw.Draw(self.img).line([(int(x*S), int(y*S)) for x,y in points],
                                     fill=color, width=max(1, round(width*S)), joint="curve")

    def glow(self, x, y, radius, color, alpha=115):
        alpha_map = Image.new("L", self.img.size)
        ImageDraw.Draw(alpha_map).ellipse(tuple(round(v*S) for v in
            (x-radius/2, y-radius/2, x+radius/2, y+radius/2)), fill=alpha)
        overlay = Image.new("RGBA", self.img.size, color)
        overlay.putalpha(alpha_map.filter(ImageFilter.GaussianBlur(radius*S/3)))
        self.img.alpha_composite(overlay)

    def shadow(self, x, y, w):
        mask = Image.new("L", self.img.size)
        ImageDraw.Draw(mask).ellipse(tuple(round(v*S) for v in (x-w/2,y-2,x+w/2,y+3)), fill=88)
        overlay = Image.new("RGBA", self.img.size, "#22324d")
        overlay.putalpha(mask.filter(ImageFilter.GaussianBlur(2.4*S)))
        self.img.alpha_composite(overlay)

    def highlight(self, x, y, width, height, color, strength):
        mask = Image.new("L", self.img.size)
        bounds = ((x-width/2)*S, (y-height/2)*S, (x+width/2)*S, (y+height/2)*S)
        ImageDraw.Draw(mask).ellipse(tuple(round(v) for v in bounds), fill=strength)
        blur = max(1, height*S/3)
        original_alpha = self.img.getchannel("A")
        light = Image.new("RGBA", self.img.size, color)
        light.putalpha(ImageChops.multiply(mask.filter(ImageFilter.GaussianBlur(blur)), original_alpha))
        self.img.alpha_composite(light)
        self.img.putalpha(original_alpha)

    def save(self, name):
        self.img.resize(tuple(v*2//S for v in self.img.size), Image.Resampling.LANCZOS).save(OUT / (name+".png"))



a=Art(72,87)
a.shadow(36,78,58)
a.glow(36,48,37,"#ffd179",205)
a.oval((24,8,49,31),"#bea46f","#69494c")
a.oval((29,12,44,25),"#35566b")
a.path((17,30),[((25,20),(48,21),(54,30)),((50,42),(51,66),(54,71)),
    ((44,79),(26,79),(16,70)),((20,61),(20,40),(17,30))],"#f0b86f","#795050")
a.oval((22,34,49,67),"#fff7bb","#f2a75c")
a.line([(19,35),(19,70),(52,70),(51,34)],"#72494c",3)
a.line([(32,36),(30,68)],"#b27252",2.3)
a.oval((15,67,56,75),"#bd8f58","#665052")
a.save("winter-detail")

a=Art(107,70)
a.shadow(52,63,91)
for x,y,color,shadow in [(24,28,"#ffdcaa","#d6796b"),(48,18,"#ffe4df","#ce8196"),
                           (66,35,"#f4b8da","#b05c91"),(88,23,"#f4d89f","#c18773")]:
    a.line([(x,y),(x-7,60)],"#4b7959",2.5)
    a.oval((x-12,y+16,x,y+22),"#acd393","#659877")
    for dx,dy in [(-6,0),(6,0),(0,-6),(0,6)]:
        a.oval((x+dx-6,y+dy-5,x+dx+6,y+dy+5),color,shadow)
    a.oval((x-4,y-4,x+4,y+4),"#ffeb9d","#bb7863")
a.save("spring-detail")

a=Art(112,63)
a.oval((2,22,72,53),"#9dc98c","#397669")
a.oval((49,34,111,58),"#9ec783","#3b756c")
a.line([(9,41),(36,39),(55,30)],"#bdd6a3",2)
a.line([(62,50),(86,48),(97,43)],"#b8d19b",2)
for x,y in [(34,30),(79,43)]:
    for dx in (-12,-6,0,6,12):
        a.oval((x+dx-7,y-14+abs(dx)/3,x+dx+7,y+2),"#fff5dc","#d497a9")
    a.oval((x-5,y-8,x+5,y),"#ffe59d","#bb8662")
a.save("summer-detail")

a=Art(110,72)
a.shadow(58,64,96)
for x,y,k in [(34,39,1),(74,48,0.77)]:
    a.line([(x,y-14*k),(x+2,y-27*k),(x+8,y-29*k)],"#585451",4)
    for offset in (-11,-5,5,11):
        a.oval((x+(offset-14)*k,y-18*k,x+(offset+14)*k,y+18*k),"#edaa6c","#a04842")
    a.oval((x-11*k,y-18*k,x+11*k,y+19*k),"#f5ba77","#ac5145")
    a.oval((x-6*k,y-13*k,x-1*k,y-7*k),"#ffda9b")
a.save("autumn-detail")
