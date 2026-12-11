import math, random, struct, zlib
from pathlib import Path

OUT = Path(__file__).parents[1] / "assets"

SCALE = 2


class Canvas:
    def __init__(self, width, height):
        self.w, self.h = width * SCALE, height * SCALE
        self.rows = [bytearray(self.w * 4) for _ in range(self.h)]

    def _rect(self, x, y, width, height, color):
        rgba = bytes.fromhex(color) + (b"\xff" if len(color) == 6 else b"")
        left, right = max(0, x), min(self.w, x + width)
        top, bottom = max(0, y), min(self.h, y + height)
        if left >= right or top >= bottom:
            return
        stripe = rgba * (right - left)
        for row in self.rows[top:bottom]:
            row[left * 4:right * 4] = stripe

    def rect(self, x, y, width, height, color):
        self._rect(round(x * SCALE), round(y * SCALE),
                   round(width * SCALE), round(height * SCALE), color)

    def poly(self, points, color):
        points = [(round(x * SCALE), round(y * SCALE)) for x, y in points]
        edges = list(zip(points, points[1:] + points[:1]))
        start = max(0, min(y for _, y in points))
        end = min(self.h, max(y for _, y in points))
        for y in range(start, end):
            crossings = sorted(
                round(x1 + (x2 - x1) * (y - y1) / (y2 - y1))
                for (x1, y1), (x2, y2) in edges if min(y1, y2) <= y < max(y1, y2)
            )
            for left, right in zip(crossings[::2], crossings[1::2]):
                self._rect(left, y, right - left + 1, 1, color)

    def line(self, a, b, width, color):
        length = max(math.ceil(math.dist(a, b) * SCALE), 1)
        for index in range(length + 1):
            t = index / length
            x = a[0] + (b[0] - a[0]) * t
            y = a[1] + (b[1] - a[1]) * t
            self.rect(x - width / 2, y - width / 2, width, width, color)

    def oval(self, x, y, width, height, color):
        width, height = round(width * SCALE), round(height * SCALE)
        for j in range(height):
            half = math.sqrt(max(0, 1 - ((j + .5 - height / 2) / (height / 2)) ** 2))
            left = round(width / 2 * (1 - half))
            self._rect(round(x * SCALE) + left, round(y * SCALE) + j, width - 2 * left, 1, color)

    def save(self, name):
        def chunk(tag, data):
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
        raw = b"".join(b"\0" + row for row in self.rows)
        header = struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0)
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
        png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
        (OUT / f"{name}.png").write_bytes(png)

    def frame(self, source, x, y):
        x, y = x * SCALE, y * SCALE
        for j, pixels in enumerate(source.rows):
            self.rows[y + j][x * 4:(x + source.w) * 4] = pixels


rng = random.Random(632)
sky = Canvas(480, 270)
for scan in range(540):
    y = scan / 2
    t = min(y / 218, 1)
    color = bytes(round(a + (b - a) * t) for a, b in zip((25, 68, 84), (203, 169, 117)))
    sky.rect(0, y, 480, .5, color.hex())
sky.oval(344, 36, 62, 62, "e0b87d")
sky.oval(349, 40, 54, 54, "efd29b")
for i in range(83):
    x, y = rng.randrange(480), rng.randrange(38, 193)
    sky.rect(x, y, rng.randrange(3, 43), rng.choice((.5, 1, 1.5)), "f2d3ab55")
for i in range(3):
    offset = i * 7
    sky.poly([(60+offset, 75+offset), (65+offset, 72+offset), (69+offset, 74+offset),
              (73+offset, 70+offset), (77+offset, 71+offset), (72+offset, 72+offset),
              (69+offset, 75+offset), (64+offset, 74+offset)], "314c5b")

sky.save("sky")

palettes = [
    ("5b7772", "6c8c79", "80968a", "96a184"),
    ("2a5756", "376c62", "4a8170", "609475"),
    ("153733", "235347", "326b56", "4d8364"),
]

def canopy(layer, palette):
    shadow, bark, leaf, lit = palette
    image = Canvas(480, 270)
    for x in range(-480, 960, 12):
        local = x % 480
        roll = random.Random(1130 + local + layer * 439)
        base = 136 + layer * 25 + round(16 * math.sin(local * math.tau / 240 + layer))
        peak = base - roll.randrange(10, 28)
        image.oval(x-14, peak, roll.randrange(24, 49), 36, shadow)
        image.rect(x-12, peak+16, 29, 270-peak, shadow)
        crown = peak - roll.randrange(13, 61)
        if roll.random() > (0.50 if layer else .67):
            continue
        lean = roll.randint(-12, 12)
        width = roll.choice((2, 3, 4, 6)) + layer
        base_y = 229
        image.poly([(x-width*3, base_y), (x-width, 211), (x+lean-width/2, crown),
                    (x+lean+width/2, crown-1), (x+width, 210), (x+width*2, base_y)], shadow)
        image.line((x-width/3, base_y-13), (x+lean-width/4, crown+18), max(1, width/3), bark)
        for side in (-1, 1):
            for branch in range(2 + layer):
                drift = side * roll.randrange(8, 27)
                tip = (x + lean + drift, crown + roll.randrange(0, 31))
                root = (x + lean / 2, tip[1] + roll.randrange(14, 33))
                elbow = ((root[0] + tip[0]) / 2, tip[1] + 8)
                image.line(root, elbow, max(1, width/2), bark)
                image.line(elbow, tip, max(.5, width/3), bark)
                for tuft in range(11):
                    cx = tip[0] + roll.randrange(-15, 15)
                    cy = tip[1] + roll.randrange(-9, 8)
                    radius = roll.randrange(5, 17)
                    image.poly([(cx-radius, cy), (cx-radius*.76, cy-2), (cx-radius*.49, cy-2.5),
                                (cx-radius*.42, cy-4), (cx-2, cy-4), (cx, cy-5),
                                (cx+radius*.55, cy-4), (cx+radius*.64, cy-2),
                                (cx+radius, cy+1), (cx+radius*.73, cy+1.5),
                                (cx+radius*.57, cy+3), (cx+radius*.37, cy+3),
                                (cx+radius*.27, cy+4), (cx-3, cy+5), (cx-radius*.7, cy+3)],
                               roll.choices((shadow, bark, leaf, lit), (3, 10, 8, 1))[0])
                    for vein in range(7):
                        vx = cx + roll.uniform(-radius*.6, radius*.6)
                        vy = cy + roll.uniform(-2, 3)
                        image.rect(vx, vy, roll.choice((1, 1.5, 2, 2.5)), .5,
                                   roll.choices((shadow, leaf, lit), (7, 6, 2))[0])
                for _ in range(12):
                    cx, cy = tip[0] + roll.uniform(-15, 15), tip[1] + roll.uniform(-5, 2)
                    image.rect(cx, cy, roll.choice((.5, 1, 1.5, 2)), .5, lit)
    if layer == 0:
        for i in range(19):
            y = 104 + i * 2.5
            image.rect((i * 43) % 120, y, 240 + (i * 19) % 150, .5, "c1b59233")
    if layer == 2:
        for x in (74, 248, 425):
            image.poly([(x-14, 224), (x-10, 173), (x+3, 167), (x+15, 171), (x+13, 224)], "2d4d47")
            image.poly([(x-8, 221), (x-7, 178), (x+4, 174), (x+9, 177), (x+6, 222)], "44645a")
            for y in (178, 191, 207):
                image.line((x-8, y+1), (x+7, y), 1, "29483f")
            image.poly([(x-17, 174), (x-3, 164), (x+18, 169), (x+15, 175), (x-10, 179)], "58765d")
            for _ in range(24):
                image.rect(x+rng.randrange(-12, 14), rng.randrange(172, 222), 1.5, .5, "73916d")
    return image

for index, colors in enumerate(palettes):
    canopy(index, colors).save(f"jungle_{index + 1}")

ground = Canvas(480, 270)
ground.rect(0, 221, 480, 49, "1c302c")
ground.rect(0, 222, 480, 6, "776549")
ground.rect(0, 228, 480, 8, "413f33")
for i in range(940):
    x, y = rng.uniform(0, 480), rng.uniform(221, 270)
    colors = ("ad9465", "678154", "536a46") if y < 228 else ("2a3d37", "574b38", "435849", "223932")
    ground.rect(x, y, rng.randrange(1, 11) / 2, rng.choice((.5, 1, 1.5)), rng.choice(colors))
for x in range(2, 479, 7):
    if rng.random() < .32:
        for dx in (-2, 0, 2):
            ground.line((x, 223), (x+dx, 223-rng.randrange(1, 6)), .5, rng.choice(("a3a561", "7c945b")))
ground.save("ground")

log=Canvas(44,30)
log.poly([(1,23),(5,10),(10,9),(10,13),(15,12),(29,9),(39,10),(43,16),(41,26),(35,29),(5,29)],"211f20")
log.poly([(4,22),(10,16),(34,11),(39,14),(39,24),(31,26),(7,28)],"694233")
for y in (17,21,25): log.line((8,y),(33,y-4),2,"9e6142")
log.oval(30,10,14,19,"3b2825")
log.oval(32,12,10,15,"b37c4e")
log.oval(34,14,6,11,"674634")
log.oval(36,16,3,7,"d2a168")
log.rect(11,14,13,2,"748b4a")
log.save("log")

fire=Canvas(36*6,36)
for f in range(6):
    c=Canvas(36,36)
    x=2+(f*3)%7
    c.oval(1,29,34,6,"462923")
    c.poly([(3,29),(4,21),(9,14),(12,20),(x+9,4+f%3),(21,12),(24,17),(27,11),(31,23),(33,29),(26,34),(11,34)],"b94632")
    c.poly([(7,29),(10,23),(14,26),(x+11,12),(23,19),(23,25),(28,19),(29,29),(23,33),(12,33)],"f48a41")
    c.poly([(13,31),(15,25),(18,27),(20,21),(23,25),(24,31),(20,33)],"ffdf81")
    c.rect(8+f*3%18,3+f*4%12,2,2,"f1ab56")
    fire.frame(c,f*36,0)
fire.save("fire")

rope=Canvas(52,70)
for x in (4,45):
    rope.rect(x,0,3,63,"624b36")
    rope.rect(x+1,0,1,62,"bc9e66")
rope.poly([(2,43),(11,45),(26,48),(42,45),(50,42),(50,48),(43,51),(26,54),(10,51),(2,49)],"46382e")
rope.line((4,45),(25,50),3,"c2a474")
rope.line((25,50),(48,45),3,"c2a474")
for x,y in [(9,47),(17,49),(25,51),(33,49),(41,47)]:
    rope.line((x,y),(x-2,y+7),2,"8b6a48")
    rope.rect(x-3,y+6,3,2,"e2644d")
rope.save("rope")

coins=Canvas(16*6,16)
for f,w in enumerate((13,10,5,3,6,10)):
    c=Canvas(16,16); x=(16-w)//2
    c.oval(x,1,w,14,"8a492a")
    c.oval(x,1,w-1 if w>3 else w,12,"f4bb51")
    c.oval(x+1,2,max(1,w-3),10,"a96330")
    c.oval(x+2,3,max(1,w-5),8,"f9d67a")
    if w>=9: c.poly([(7,4),(9,7),(7,10),(5,7)],"fef0a6")
    coins.frame(c,f*16,0)
coins.save("coin")

runner=Canvas(56*8,56*4)
for row,count in enumerate((8,4,4,1)):
    for f in range(count):
        c=Canvas(56,56)
        phase=f*math.tau/8
        bob=[0,1,2,1,0,1,2,1][f] if row==0 else 0
        h=(30,23+bob) if row==0 else [(30,20),(29,19),(29,20),(30,22)][f] if row==1 else (35,47) if row==2 else (30,32)
        x,y=h
        hip=(x-5,y+15) if row!=2 else (x-12,y-1)
        if row==0:
            s=round(11*math.sin(phase))
            knees=[(hip[0]+s+3,hip[1]+6),(hip[0]-s+3,hip[1]+6)]
            feet=[(hip[0]+s-3,53-max(0,-s)//2),(hip[0]-s-3,53-max(0,s)//2)]
        elif row==1: knees=[(21,39),(36,37)]; feet=[(16,34+f),(31,47+f)]
        elif row==2: knees=[(21,43),(35,46)]; feet=[(8+f,52),(44,53)]
        else: knees=[(25,46),(33,45)]; feet=[(23,53),(39,53)]
        for i,(k,e) in enumerate(zip(knees,feet)):
            c.line(hip,k,7,("253836","3d5450")[i]); c.line(k,e,6,("273934","53665a")[i])
            c.rect(e[0]-2,e[1]-2,9,4,("35262b","59403a")[i]); c.rect(e[0]-2,e[1]+1,9,1,"241e25")
        chest=(x-4,y+6)
        c.line(chest,hip,12,"22282b")
        c.line(chest,(hip[0]+1,hip[1]-2),8,"417b75")
        c.line((x-9,y+7),(hip[0]-4,hip[1]-3),3,"275250")
        c.rect(hip[0]-4,hip[1]-2,9,3,"6c493b")
        c.rect(hip[0]+2,hip[1]-2,2,2,"f2bd6d")
        swing=round(6*math.cos(phase)) if row==0 else 4
        elbow=(x-7+swing,y+11); hand=(x+1+swing,y+9) if row!=2 else (x+10,y+3)
        c.line(chest,elbow,4,"a86352"); c.line(elbow,hand,4,"d59471")
        c.line((x-4,y+3),(x-4,y+7),4,"ba765e")
        tail=y+(f%3-1)
        c.poly([(x-4,y-8),(x-12,y-7),(x-20,tail-3),(x-25,tail+2),(x-14,tail+1),(x-7,y+3)],"2b222c")
        c.line((x-8,y-7),(x-20,tail-1),2,"583640")
        c.oval(x-7,y-10,13,15,"30242d")
        c.poly([(x-4,y-8),(x+2,y-8),(x+4,y-5),(x+6,y-2),(x+4,y-1),(x+4,y+1),(x+2,y+4),(x-2,y+3),(x-5,y+1)],"cb8b68")
        c.rect(x-2,y-4,5,2,"ecb28a")
        c.rect(x+2,y-4,1.5,.5,"442a2c")
        c.rect(x+3,y,1,.5,"925347")
        c.rect(x-.5,y+2,2,.5,"e0a17b")
        c.rect(x-5,y+1,2,2,"f9c778")
        c.poly([(x-9,y-7),(x-4,y-11),(x+3,y-10),(x+5,y-8),(x-2,y-6),(x-5,y-3),(x-8,y-2)],"44303a")
        c.line((x-7,y-6),(x-14,y-3),.5,"8b5354")
        c.line((x-11,y-3),(x-20,tail),.5,"745055")
        c.line((x-6,y+8),(hip[0]+1,hip[1]-2),1,"77a296")
        c.rect(hip[0]-5,hip[1]-1,3,4,"8a6250")
        c.rect(x-3,y+6,8,2,"e67156")
        c.rect(x,y+6,4,.5,"ffd08a")
        c.line((x-2,y+7),(x-13,y+11+(f%3)),2,"bd584e")
        runner.frame(c,f*56,row*56)
runner.save("runner")

spirit=Canvas(92*8,76)
for f in range(8):
    c=Canvas(92,76)
    t=f*math.tau/8; s=round(8*math.sin(t)); y=round(2*math.cos(t))
    c.poly([(9,66),(18,47),(12,49),(24,27),(39,23),(58,25),(76,46),(64,50),(53,65),(33,72),(15,74)],"47405988")
    c.oval(21,27+y,40,33,"231f35")
    c.oval(26,31+y,31,25,"393049")
    for a,b,d in [((39,48),(31-s,63),(20-s,67)),((53,47),(66+s,61),(77+s,64))]:
        c.line(a,b,13,"211e31"); c.line(b,d,10,"29233b"); c.line((a[0],a[1]-4),b,4,"534058")
        c.oval(d[0]-7,d[1]-3,15,9,"2d263e")
    c.oval(42,25+y,29,31,"2e263c")
    c.poly([(42,24+y),(40,16),(46,17),(46,6+f%3),(52,12),(58,1+f%4),(59,12),(68,7+f%4),(67,18),(75,15),(71,31),(51,33)],"c74a43")
    c.poly([(47,23),(50,16),(54,20),(58,9+f%3),(60,19),(65,14),(66,23),(70,20),(66,31),(52,32)],"f78d54")
    c.poly([(48,25+y),(53,21+y),(65,22+y),(70,27+y),(71,35+y),(76,42+y),(70,49+y),(56,48+y),(51,42+y)],"867079")
    c.poly([(52,28+y),(59,23+y),(66,25+y),(70,30+y),(68,35+y),(74,41+y),(69,45+y),(57,44+y),(55,38+y)],"b79489")
    c.poly([(54,27+y),(62,30+y),(63,33+y),(56,31+y)],"3a2838")
    c.poly([(65,30+y),(71,27+y),(71,30+y),(65,33+y)],"392736")
    c.rect(58,30.5+y,3,1,"ffe5a0"); c.rect(66,30.5+y,3,1,"ffca75")
    c.poly([(55,35+y),(61,34+y),(68,34+y),(74,39+y),(74,45+y),(68,49+y),(59,46+y),(55,42+y)],"8d716e")
    c.poly([(62,34+y),(68,34+y),(71,37+y),(67,38+y),(62,37+y)],"413239")
    c.poly([(59,43+y),(61,40+y),(69,40.5+y),(71,43+y),(66,42.5+y),(62,42.5+y)],"4c3440")
    c.rect(62,41+y,1,1.5,"c0a08a")
    c.rect(68,41+y,1,1.5,"c0a08a")
    for index in range(33):
        x = 26 + (index * 7) % 28
        stripe_y = 32 + (index * 11) % 18 + y
        c.line((x, stripe_y), (x-2, stripe_y+3), .5,
               ("4e3e52", "655266", "795968")[index % 3])
    for i in range(9): c.rect(16+(i*11+f*4)%58,7+(i*13+f*6)%46,1+i%2,1+i%2,"df775299")
    spirit.frame(c,f*92,0)
spirit.save("spirit")
