"""Render the original Christmas illustrations at 2x for Canvas and SpriteKit."""
from pathlib import Path
from PIL import Image, ImageChops, ImageEnhance, ImageDraw, ImageFilter, ImageColor

OUT = Path(__file__).resolve().parents[1] / "Sources/TinySeasons/ChristmasArt"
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
        family = name.split("-")[0]
        for highlight in SURFACE_LIGHTS.get(family, ()):
            self.highlight(*highlight)
        if family in SURFACE_LIGHTS:
            alpha = self.img.getchannel("A")
            colour = ImageEnhance.Color(self.img.convert("RGB")).enhance(1.16)
            # Deepen chromatic midtones while keeping the white point and bright speculars.
            self.img = colour.point([round(255 * (i / 255)**1.30) for i in range(256)] * 3).convert("RGBA")
            self.img.putalpha(alpha)
        self.img.resize(tuple(v*2//S for v in self.img.size), Image.Resampling.LANCZOS).save(OUT / (name+".png"))


# Broad reflected highlights follow the sculpted surfaces, with smaller warm accents.
SURFACE_LIGHTS = {
    "tree": [(49,76,21,7,"#aaffd7",90),(44,119,31,8,"#adffe0",85),(71,32,10,4,"#fff1bc",140)],
    "snowman": [(40,66,26,9,"#ffffff",150),(43,13,18,5,"#eae4ff",117),(48,59,24,4,"#ffd6cc",102)],
    "penguin": [(27,15,17,6,"#d3e6ff",135),(27,51,13,3,"#baffd6",126),(29,62,12,7,"#ffffff",85)],
    "reindeer": [(40,41,26,8,"#ffe1b6",142),(84,28,12,5,"#ffeac9",116),(104,42,5,3,"#fff4ce",130)],
    "sleigh": [(35,26,20,7,"#ffbabe",116),(52,69,28,5,"#ffc8af",143),(104,85,18,3,"#fff7cf",150)],
    "present": [(12,28,8,12,"#ffc4e1",115),(23,20,17,4,"#fff2b4",140)],
}

CREAM = "#fff7e8"
INK = "#30304c"
GOLD = "#ffe29a"
ICE = "#accbdc"


def eyes(a, points, blink):
    for x,y in points:
        if blink:
            a.line(curve((x-2,y), [((x-1,y+2),(x+1,y+2),(x+2,y))]), INK, 1.4)
        else:
            a.oval((x-2.4,y-3.2,x+2.4,y+3.5), "#4b3b56", "#222139")
            a.oval((x-1.5,y-2.2,x-0.15,y-0.75), "#fff9ef")


def tree():
    a = Art(132,165)
    a.shadow(66,155,95)
    a.oval((52,136,79,160), "#b58363", "#64405a")
    for index,(y,w) in enumerate([(84,59),(65,52),(46,42),(28,34),(17,23)]):
        base = y + 61 - index*3
        outline = [((62,y+11),(53,y+20),(66-w*.53,y+31)),
                   ((66-w*.67,y+44),(66-w*.87,base-9),(66-w,base-7)),
                   ((66-w*.88,base+5),(50,base+8),(61,base+3)),
                   ((73,base+10),(87,base+4),(66+w,base-5)),
                   ((66+w*.77,base-11),(66+w*.59,y+32),(66+w*.36,y+22)),
                   ((72,y+11),(68,y+7),(66,y))]
        a.path((66,y),outline,"#4d9e88","#154e58")
        for side in (-1,1):
            start=(66+side*w*.28,y+32)
            tip=(66+side*w*.92,base-8)
            a.path(start,[((66+side*w*.52,y+42),(66+side*w*.74,base-10),tip),
                          ((66+side*w*.78,base+1),(66+side*w*.44,base-6),(66+side*w*.41,base-12)),
                          ((66+side*w*.37,base-15),(66+side*w*.32,y+36),start)],"#f6fff7","#9ed3d2")
    for x,y,color,shadow in [(62,45,"#b8273d","#65091d"),(75,64,"#ffe099","#bd8b48"),
        (49,81,"#ad2645","#690d28"),(83,89,"#ffe3a0","#c78b4b"),(36,106,"#b72a40","#6f0b24"),
        (65,115,"#b63352","#750e2c"),(96,123,"#ffe296","#b7844d"),(46,133,"#e6f7ba","#66a7a0")]:
        a.line([(x,y-6),(x,y-2)],"#e6c98d")
        a.oval((x-3.8,y-3.6,x+4,y+4.6),color,shadow)
        a.oval((x-2.3,y-2.5,x-.4,y-.9),CREAM)
    a.glow(66,15,17,"#ffc564",230)
    a.paint([(66,2),(70,11),(80,12),(72,18),(74,28),(66,23),(58,28),(60,18),(52,12),(62,11)],
            "#ffffde","#edaa55")
    a.save("tree")


def snowman(blink):
    a=Art(94,112)
    a.shadow(48,106,76)
    a.line([(22,75),(10,66),(6,62)],"#81556b",3)
    a.line([(72,77),(83,65),(90,61)],"#81556b",3)
    a.line([(83,66),(82,61),(82,57)],"#a37572",1.6)
    a.oval((16,56,79,108),"#fbffff","#9cbcd5")
    a.oval((23,57,72,100),"#fdffff","#d3e4ee")
    a.oval((21,19,75,70),"#ffffff","#b8d1e1")
    a.oval((27,29,69,62),"#ffffff","#e8f2f7")
    a.path((25,53),[((44,59),(61,55),(73,50)),((78,57),(77,65),(69,67)),
                   ((54,72),(30,69),(25,63)),((22,60),(23,56),(25,53))],"#a81a35","#63091e")
    a.path((61,65),[((70,61),(75,63),(75,66)),((74,74),(77,81),(81,85)),
                   ((72,89),(65,88),(62,83)),((64,76),(64,70),(61,65))],"#af203b","#720d28")
    a.line([(68,80),(77,78)],GOLD,1.5)
    a.oval((27,22,78,34),"#535274","#2d2f4c")
    a.path((34,24),[((31,19),(30,8),(34,5)),((41,2),(60,2),(66,6)),
                  ((68,11),(67,18),(70,25)),((57,29),(43,28),(34,24))],"#666581","#343653")
    a.path((33,20),[((42,24),(58,23),(67,20)),((69,22),(68,24),(70,25)),
                  ((57,29),(43,28),(34,24)),((33,23),(33,22),(33,20))],"#a32040","#65102a")
    a.oval((29,46,38,50),"#f6c6c8")
    a.oval((61,46,70,50),"#f6c6c8")
    eyes(a,[(39,42),(57,41)],blink)
    a.path((46,45),[((54,44),(60,46),(68,49)),((61,51),(55,54),(47,52)),
                  ((44,51),(44,47),(46,45))],"#ffd08d","#ee8359")
    a.line([(51,46),(52,49)],"#dd784d")
    for y in (77,88,97):
        a.oval((43,y,49,y+5),"#6b778d","#414661")
    a.save("snowman-blink" if blink else "snowman")


def penguin(pose, blink=False, surprised=False):
    a=Art(74,90)
    a.shadow(38,82,55)
    left,right = [(0,0),(-4,1),(1,-4)][pose]
    a.oval((14,74+left,36,85+left),"#ffc98b","#c67862")
    a.oval((39,74+right,62,85+right),"#ffc98b","#c67862")
    a.path((21,36),[((11,33),(4,46),(4,62)),((5,70),(10,71),(16,63)),
                    ((19,56),(23,45),(21,36))],"#62748f","#353552")
    a.path((53,36),[((63,37),(68,47),(70,62)),((70,68),(63,70),(59,63)),
                    ((56,57),(53,48),(53,36))],"#637991","#353552")
    a.oval((11,6,63,80),"#526582","#25243d")
    a.oval((17,23,57,77),"#fff9ed","#cedde5")
    a.oval((21,19,42,45),CREAM)
    a.oval((34,19,54,45),CREAM)
    eyes(a,[(29,31),(46,31)],blink)
    a.path((31,36),[((34,34),(44,34),(47,36)),((46,41),(42,44),(39,44)),
                    ((36,44),(32,40),(31,36))],"#ffdf99","#e38a64")
    a.oval((49,40,55,44),"#f7c5bb")
    a.path((20,48),[((31,51),(45,51),(56,45)),((60,47),(60,51),(58,54)),
                    ((44,61),(30,59),(21,55)),((20,53),(20,51),(20,48))],"#75cbb3","#397d88")
    a.line([(49,55),(53,68)],"#4e9e97",5)
    if surprised:
        a.oval((34,37,44,47),"#ffc488","#902f36")
        a.oval((37,39,41,45),"#681021")
        a.line([(26,24),(31,23)],CREAM,1.5)
        a.line([(43,23),(48,24)],CREAM,1.5)
    a.save("penguin-surprised" if surprised else "penguin-blink" if blink else "penguin" if pose==0 else f"penguin-step-{pose}")


def reindeer(pose, blink=False):
    a=Art(110,84)
    a.shadow(52,77,72)
    for i,x in enumerate((29,43,65,77)):
        step = 0 if pose==0 else (6 if (i+pose)%2 else -6)
        a.line([(x,53),(x+step/2,65),(x+step,73)],"#8d5b62",5)
        a.oval((x+step-3,70,x+step+4,75),"#583d56")
    a.path((25,42),[((15,32),(10,35),(10,37)),((11,46),(17,52),(27,53)),
                   ((30,49),(29,46),(25,42))],"#f5c5a4","#9c645f")
    a.oval((20,35,83,64),"#e2a884","#9c6260")
    a.oval((31,37,75,53),"#e7b18d","#c68a76")
    for x,y in [(36,43),(48,45),(54,41)]: a.oval((x,y,x+2.5,y+1.5),CREAM)
    a.line([(77,27),(73,17),(66,13),(65,8)],"#775066",2.7)
    a.line([(90,24),(96,15),(95,6)],"#775066",2.7)
    a.line([(95,15),(103,11)],"#775066",2)
    a.line([(70,17),(65,15),(60,14)],"#866069",1.55)
    a.line([(73,18),(73,12),(70,8)],"#866069",1.55)
    a.line([(96,13),(100,8),(101,4)],"#866069",1.55)
    a.path((77,42),[((84,40),(92,39),(94,45)),((93,56),(90,65),(84,67)),
                    ((83,62),(79,61),(78,57)),((77,53),(75,48),(77,42))],"#ffeacf","#bf826e")
    a.oval((67,21,83,34),"#d3987e","#93586a")
    a.oval((70,23,78,31),"#f2bcab")
    a.oval((73,23,103,55),"#edb591","#ac6c68")
    a.oval((85,39,107,55),"#ffe4ba","#d69680")
    eyes(a,[(88,35)],blink)
    a.oval((100,40,109,49),"#b82940","#780c25")
    a.oval((102,41,105,43),"#ffdad0")
    a.line([(72,44),(79,51),(89,54)],"#800c24",3.1)
    a.line([(73,44),(79,50),(89,53)],"#faaa68",0.85)
    a.line([(75,54),(86,57),(95,53)],"#730a21",3.8)
    a.oval((85,56,92,62),"#fff0aa","#bd8147")
    a.save("reindeer-blink" if blink else "reindeer" if pose==0 else f"reindeer-step-{pose}")


def sleigh(waving=False):
    a=Art(136,100)
    a.oval((8,23,60,81),"#a54055","#532030")
    a.line([(15,32),(29,28),(42,31)],"#ec9f9d",1.5)
    a.oval((48,38,89,78),"#ad2540","#670a22")
    a.oval((55,23,82,48),"#ffd0ae","#d98588")
    a.oval((50,34,85,62),"#fffbeb","#cbd4da")
    a.oval((66,33,77,39),"#ffd2ae")
    a.line(curve((56,48),[((58,54),(64,55),(67,52)),((70,57),(76,56),(79,51))]),"#d6dbde",1)
    a.line(curve((59,51),[((60,59),(66,60),(71,57))]),"#e8e9e7",1)
    eyes(a,[(73,34)],False)
    a.oval((77,37,85,44),"#ffbd9c","#e48585")
    a.path((49,29),[((51,10),(65,4),(75,10)),((85,14),(86,19),(92,20)),
                    ((83,26),(78,23),(74,20)),((64,28),(59,32),(49,29))],"#b91b34","#670a20")
    a.oval((49,25,78,34),"#fff9eb","#cbdbe3")
    a.oval((85,14,96,26),"#fff7e4","#dbdce0")
    runner=curve((13,73),[((14,92),(39,90),(59,90)),((84,90),(119,95),(125,73))])
    a.line(runner,"#b67752",5)
    a.line(runner,"#ffe09a",2)
    a.line([(33,72),(32,90)],"#e2ad69",3)
    a.line([(92,70),(96,90)],"#e2ad69",3)
    a.path((10,50),[((28,56),(62,70),(89,61)),((107,56),(109,49),(126,43)),
                   ((122,62),(116,75),(106,78)),((82,85),(36,83),(23,75)),
                   ((17,70),(12,59),(10,50))],"#ad1630","#5a071b")
    trim=curve((18,59),[((45,76),(98,79),(118,55))])
    a.line(trim,"#ffd49b",1.7)
    a.oval((89,69,94,74),"#ffe7a3","#d58e62")
    for x,y in [(36,68),(50,72),(65,74),(78,74),(106,65)]:
        a.oval((x-1,y-1,x+1,y+1),"#fff3aa")
    if waving:
        a.line([(79,53),(91,46),(97,31)],"#7a0b23",8)
        a.line([(78,51),(90,44),(96,30)],"#a81430",5)
        a.oval((92,24,101,34),"#fff8e5","#d7c7bf")
        a.oval((95,18,103,29),"#ffd0ae","#bb7769")
    a.save("sleigh-wave" if waving else "sleigh")


tree()
for blink in (False, True):
    snowman(blink)
    penguin(0, blink)
    reindeer(0, blink)
for pose in (1,2):
    penguin(pose)
    reindeer(pose)
sleigh()
sleigh(waving=True)
penguin(0, surprised=True)

a = Art(94,112)
a.shadow(48,104,82)
a.oval((8,90,87,107),"#fcffff","#a1bdd9")
a.oval((13,84,57,104),"#fbffff","#b7d4e4")
a.oval((48,89,84,105),"#f9fdff","#a5c8dc")
a.oval((36,82,73,91),"#4c4665","#292437")
a.oval((45,72,67,87),"#625673","#302838")
a.line([(47,83),(66,83)],"#8c102d",2)
a.paint([(25,98),(41,102),(24,104)],"#ffbc75","#d16845")
a.save("snowman-pile")

a=Art(45,47)
a.line([(22,15),(10,10),(8,4),(15,3),(22,15),(29,4),(37,4),(35,10),(22,15)],GOLD,2.5)
a.path((5,16),[((14,13),(36,13),(40,16)),((41,25),(40,38),(39,44)),
               ((26,47),(11,44),(6,43)),((5,35),(5,22),(5,16))],"#a62240","#61091e")
a.oval((3,12,43,23),"#c13951","#790d2c")
a.line([(21,16),(23,44)],"#f8cc82",6)
a.line([(20,17),(22,43)],"#ffe8ad",1.3)
a.save("present")

a=Art(100,30)
a.glow(88,11,14,"#ffe8b4",180)
a.path((0,26),[((40,18),(69,14),(95,7)),((87,18),(37,26),(0,26))],"#fff4d7","#c3d8f1")
a.paint([(88,2),(91,8),(99,10),(92,13),(90,20),(87,14),(80,12),(86,9)],"#fffff0","#ffd58c")
a.save("star")

a=Art(32,32)
a.glow(16,16,14,"#ffd991",220)
a.oval((14,14,18,18),"#fff6d6","#ffce81")
a.save("glow")

a=Art(32,32)
a.glow(16,16,14,"#ae163c",210)
a.oval((14,14,18,18),"#ef9bad","#9c1234")
a.save("crimson-glow")
