"""Fondos de la Arena de los Prisioneros, efectos e ícono. Uso: python tools/generar_escenario.py"""
import math, os, random
from PIL import Image, ImageDraw

R = os.path.join(os.path.dirname(__file__), "..", "assets")
rnd = random.Random(7)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def mz(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def cielo():
    cols = [hx(c) for c in ("140c14", "1e1018", "2c141c", "401a20", "5a2420", "7c3424", "a04e28", "c47434")]
    w, h = 760, 230
    im = Image.new("RGBA", (w, h))
    p = im.load()
    for y in range(h):
        for x in range(w):
            t = y / (h - 1) * 7 + (BAYER[y % 4][x % 4] / 16 - .5) * .9
            p[x, y] = cols[max(0, min(7, int(t + .5)))] + (255,)
    for _ in range(90):
        p[rnd.randrange(w), rnd.randrange(70)] = (200, 170, 140, 255) if rnd.random() < .3 else (110, 80, 80, 255)
    for _ in range(26):
        x, y, L = rnd.randrange(w), rnd.randrange(60, 170), rnd.randrange(40, 150)
        for i in range(L):
            k = int(3 * math.sin(math.pi * i / L))
            for j in range(-k, k + 1):
                if x + i < w:
                    p[x + i, y + j] = mz(p[x + i, y + j][:3], (36, 16, 24) if j >= 0 else (190, 96, 52), .45) + (255,)
    im.save(R + "/fondos/cielo.png")


def arcos():
    """Fachada superior del anfiteatro, con arcos en sombra."""
    w, h = 820, 120
    im = Image.new("RGBA", (w, h))
    d, p = ImageDraw.Draw(im), im.load()
    for x in range(w):
        roto = int(7 * math.sin(x * .013) + 5 * math.sin(x * .041) + 3 * math.sin(x * .11))
        for y in range(max(0, 14 + roto) if 250 < x < 560 else 10, h):
            v = .5 - y / h * .25 + (rnd.random() - .5) * .12
            p[x, y] = mz(hx("2a1820"), hx("6a3c30"), max(0, min(1, v))) + (255,)
    for y0 in (24, 72):
        for x in range(10, w, 34):
            d.rectangle((x, y0 + 10, x + 18, y0 + 38), fill=hx("160c12"))
            d.pieslice((x, y0, x + 18, y0 + 20), 180, 360, fill=hx("160c12"))
            d.arc((x - 2, y0 - 2, x + 20, y0 + 22), 180, 360, fill=hx("8a5238"))
            d.line((x + 25, y0 - 4, x + 25, y0 + 40), fill=hx("7a4632"))
            d.line((x + 26, y0 - 4, x + 26, y0 + 40), fill=hx("3a2024"))
            if rnd.random() < .22:
                d.rectangle((x + 7, y0 + 24, x + 10, y0 + 38), fill=hx("8a3a1c"))
                d.point((x + 8, y0 + 26), fill=hx("ffb050"))
        d.rectangle((0, y0 - 8, w, y0 - 5), fill=hx("8a5238"))
        d.rectangle((0, y0 - 4, w, y0 - 3), fill=hx("2a161a"))
    for y in range(h):
        for x in range(w):
            if p[x, y][3]:
                p[x, y] = mz(p[x, y][:3], hx("3c1c20"), .35) + (255,)
    im.save(R + "/fondos/arcos.png")


def gradas():
    """Público en filas: 4 fotogramas; cada espectador se mueve a su ritmo."""
    w, h, n = 900, 108, 4
    hoja = Image.new("RGBA", (w, h * n))
    tun = [hx(c) for c in ("6a2420", "8a3a28", "7a6444", "9a8460", "3a4a50", "50623e", "5a3a52", "a8946c", "44302c")]
    pl = [hx(c) for c in ("c08058", "a06844", "d8a074", "74482f")]
    gente = []
    for f in range(7):
        for x in range(-3 + (f % 2) * 4, w, 8):
            if rnd.random() < .9:
                gente.append((x + rnd.randrange(3), 12 + f * 14, f, rnd.choice(tun), rnd.choice(pl), rnd.random() * 6.28, rnd.random()))
    sombra = (22, 10, 14)
    for k in range(n):
        im = Image.new("RGBA", (w, h))
        d = ImageDraw.Draw(im)
        for f in range(7):
            y, o = 12 + f * 14, .30 + .45 * f / 6
            d.rectangle((0, y, w, y + 14), fill=mz(sombra, hx("5a4036"), o))
            d.line((0, y + 13, w, y + 13), fill=mz(sombra, hx("8a6448"), o))
            for xs in range(90, w, 180):
                d.polygon([(xs - 5, y), (xs + 5, y), (xs + 6, y + 14), (xs - 6, y + 14)], fill=mz(sombra, hx("3a2824"), o))
        for x, y, f, t, c, ph, q in gente:
            o = .34 + .5 * f / 6
            b = int(round(1.2 * math.sin(ph + k * math.pi / 2))) if q > .35 else 0
            t2, c2, yy = mz(sombra, t, o), mz(sombra, c, o), y + b
            d.rectangle((x, yy + 4, x + 5, y + 12), fill=t2)
            d.line((x, yy + 4, x, yy + 12), fill=mz(t2, (12, 6, 8), .4))
            d.rectangle((x + 1, yy, x + 4, yy + 3), fill=c2)
            d.line((x + 1, yy, x + 4, yy), fill=mz(c2, (16, 8, 10), .7))
            if q > .72 and b < 1:
                d.line((x - 1, yy - 3, x - 1, yy + 5), fill=c2)
                d.line((x + 6, yy - 3, x + 6, yy + 5), fill=c2)
            elif q < .03:
                d.line((x + 6, yy - 7, x + 6, yy + 5), fill=hx("4a2c1c"))
                d.rectangle((x + 7, yy - 7, x + 12, yy - 3), fill=mz(sombra, hx("a02820"), o + .1))
        hoja.paste(im, (0, k * h))
    hoja.save(R + "/fondos/gradas.png")


def muro():
    w, h = 960, 92
    im = Image.new("RGBA", (w, h))
    d, p = ImageDraw.Draw(im), im.load()
    for y in range(8, h):
        for x in range(w):
            f = (y - 8) // 12
            bx, by = (x + (f % 2) * 16) % 32, (y - 8) % 12
            v = .50 + .12 * math.sin((x // 32) * 12.9 + f * 7.7) + (rnd.random() - .5) * .10 - (y / h) * .18
            if bx == 0 or by == 0:
                v -= .28
            elif by == 1 or bx == 1:
                v += .12
            p[x, y] = mz(hx("24161a"), hx("94664a"), max(0, min(1, v))) + (255,)
    for _ in range(60):
        x, y = rnd.randrange(w), rnd.randrange(14, h - 6)
        for _ in range(rnd.randrange(4, 12)):
            if 0 <= x < w and 8 < y < h:
                p[x, y] = hx("24161a") + (255,)
            x += rnd.choice((-1, 0, 1))
            y += rnd.choice((0, 1))
    d.rectangle((0, 0, w, 7), fill=hx("7c4e2c"))
    for y, c in ((0, "d9a054"), (1, "b07838"), (7, "2c181a")):
        d.line((0, y, w, y), fill=hx(c))
    for x in range(0, w, 12):
        d.rectangle((x + 2, 3, x + 7, 5), fill=hx("c08c3c"))
        d.point((x + 4, 4), fill=hx("5a3418"))
    d.rectangle((0, h - 5, w, h - 1), fill=hx("2a181a"))
    d.line((0, h - 6, w, h - 6), fill=hx("6e4a38"))

    def reja(cx, aw):
        marco, hueco = hx("4c3028"), hx("0c0609")
        d.rectangle((cx - aw - 6, 14 + aw, cx + aw + 6, h), fill=marco)
        d.pieslice((cx - aw - 6, 8, cx + aw + 6, 20 + aw * 2), 180, 360, fill=marco)
        d.arc((cx - aw - 6, 8, cx + aw + 6, 20 + aw * 2), 180, 360, fill=hx("b07a4c"))
        d.rectangle((cx - aw, 14 + aw, cx + aw, h), fill=hueco)
        d.pieslice((cx - aw, 14, cx + aw, 14 + aw * 2), 180, 360, fill=hueco)
        for sx in (-12, 9):   # prisioneros en la sombra
            d.rectangle((cx + sx, 58, cx + sx + 6, h), fill=hx("2a161a"))
            d.rectangle((cx + sx + 1, 51, cx + sx + 5, 57), fill=hx("3a2020"))
            d.point((cx + sx + 2, 54), fill=hx("c08050"))
            d.point((cx + sx + 4, 54), fill=hx("c08050"))
        for x in range(cx - aw + 2, cx + aw, 7):
            y0 = 14 + aw - int(math.sqrt(max(0, aw * aw - (x - cx) ** 2)))
            d.line((x, y0, x, h), fill=hx("4c505a"))
            d.line((x + 1, y0, x + 1, h), fill=hx("1c1c24"))
        for y in (44, 62, 80):
            d.line((cx - aw, y, cx + aw, y), fill=hx("60646c"))
            d.line((cx - aw, y + 1, cx + aw, y + 1), fill=hx("1c1c24"))
    reja(160, 26)
    reja(800, 26)
    reja(480, 34)
    for cx in (60, 300, 660, 900):   # estandartes con corona de laurel
        for y in range(6, 78):
            for x in range(-15, 16):
                if y < 62 or abs(x) >= y - 62:
                    p[cx + x, y] = mz(hx("3a0a10"), hx("b02c26"), .5 + .22 * math.sin(x * .55 + y * .05)) + (255,)
        d.line((cx - 18, 6, cx + 18, 6), fill=hx("f0c850"))
        d.line((cx - 15, 8, cx - 15, 72), fill=hx("c8962a"))
        d.line((cx + 15, 8, cx + 15, 72), fill=hx("c8962a"))
        for a in range(40, 330, 16):
            x, y = cx + 9 * math.sin(math.radians(a + 180)), 32 + 10 * math.cos(math.radians(a + 180))
            d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=hx("f0c850"))
        d.rectangle((cx - 1, 27, cx + 1, 38), fill=hx("f0c850"))
        d.line((cx - 3, 27, cx + 3, 27), fill=hx("f0c850"))
        d.line((cx - 3, 38, cx + 3, 38), fill=hx("f0c850"))
    for cx in (108, 232, 400, 560, 728, 852):   # soportes de antorcha
        d.rectangle((cx - 1, 36, cx + 1, 54), fill=hx("5a3418"))
        d.polygon([(cx - 5, 32), (cx + 5, 32), (cx + 3, 38), (cx - 3, 38)], fill=hx("a86a24"))
        d.line((cx - 5, 32, cx + 5, 32), fill=hx("f0c850"))
    for cx in (350, 610):   # armeros
        d.rectangle((cx - 18, 60, cx + 18, 63), fill=hx("5a3018"))
        d.line((cx - 18, 60, cx + 18, 60), fill=hx("96602e"))
        for i in range(-2, 3):
            q = cx + i * 7
            d.line((q, 40, q, h - 6), fill=hx("6e4220"))
            d.polygon([(q - 2, 42), (q, 32), (q + 2, 42)], fill=hx("a0acb4"))
    im.save(R + "/fondos/muro.png")


def suelo():
    w, h = 960, 104
    im = Image.new("RGBA", (w, h))
    d, p = ImageDraw.Draw(im), im.load()
    cols = [hx(c) for c in ("2c1a18", "4a2e22", "6e482e", "94683e", "b88a54", "d4ac70")]
    for y in range(h):
        for x in range(w):
            g = math.sin(x * .021 + y * .13) + math.sin(x * .053 - y * .21) + math.sin((x + y * 3) * .009) * 1.4
            v = .30 + .52 * min(1, y / 40) - .30 * max(0, (y - 44) / 60) + g * .035
            v += (BAYER[y % 4][x % 4] / 16 - .5) * .16 + (rnd.random() - .5) * .05
            p[x, y] = cols[max(0, min(5, int(v * 6)))] + (255,)
    for _ in range(420):
        y, x = rnd.randrange(8, h), rnd.randrange(w)
        d.line((x, y, x + 1 + y // 45, y), fill=hx("5a3a28"))
        d.point((x, y - 1), fill=hx("dcb87c"))
    for _ in range(26):
        x, y, L = rnd.randrange(w), rnd.randrange(30, h - 4), rnd.randrange(14, 50)
        d.line((x, y, x + L, y + rnd.choice((-1, 0, 1))), fill=hx("6e482e"))
        d.line((x, y + 1, x + L, y + 1), fill=hx("c89a62"))
    for _ in range(12):
        x, y, a = rnd.randrange(w), rnd.randrange(34, 92), rnd.randrange(5, 15)
        for j in range(-2, 3):
            for i in range(-a, a):
                if (i / a) ** 2 + (j / 2.5) ** 2 < .8 + rnd.random() * .3 and 0 <= x + i < w:
                    p[x + i, y + j] = mz(p[x + i, y + j][:3], hx("3a1a16"), .4) + (255,)
    im.save(R + "/fondos/suelo.png")


def frente():
    w, h = 1120, 70
    im = Image.new("RGBA", (w, h))
    d, c = ImageDraw.Draw(im), hx("0c0709")
    for x in range(w):
        d.line((x, h - 8 - int(3 * math.sin(x * .05) + 2 * math.sin(x * .17)), x, h), fill=c)
    for cx in (40, 190, 560, 930, 1080):
        for i in (-14, -5, 5, 14):
            d.polygon([(cx + i - 3, h), (cx + i + i // 3, h - 34 - rnd.randrange(16)), (cx + i + 3, h)], fill=c)
        d.line((cx - 22, h - 18, cx + 22, h - 22), fill=c, width=3)
    im.save(R + "/fondos/frente.png")


def efectos():
    im = Image.new("RGBA", (96 * 6, 96))
    p = im.load()
    for f in range(6):
        t = f / 5
        rr = 8 + 30 * t
        for y in range(96):
            for x in range(96):
                dx, dy = x - 47.5, y - 47.5
                dist, a = math.hypot(dx, dy), math.atan2(dy, dx)
                rayo = abs(math.sin(a * 3 + .5)) ** 10 + .5 * abs(math.sin(a * 5 + 1.3)) ** 14
                if dist < rr * (.35 + .85 * rayo) and dist > 26 * t ** 1.4:
                    c = hx("fff8dc") if dist < rr * .5 else hx("ffd060") if dist < rr * .8 else hx("e07828")
                    p[f * 96 + x, y] = c + (255 if t < .7 else 170,)
    im.save(R + "/sprites/impacto.png")
    im = Image.new("RGBA", (16 * 6, 24))
    p = im.load()
    for f in range(6):
        for y in range(24):
            for x in range(16):
                t = (23 - y) / 23
                cx = 7.5 + 2.2 * t * math.sin(f * 1.047 + t * 5)
                an = 5.2 * (1 - t) ** .7 * (.35 + min(1, t * 4) * .65)
                dd = abs(x - cx) / max(.1, an)
                if dd < 1 and t < .86 + .12 * math.sin(f * 2.1):
                    c = "fff4b0" if dd < .4 and t < .45 else "ffc040" if dd < .7 and t < .65 else "e8681c" if t < .8 else "a02c14"
                    p[f * 16 + x, y] = hx(c) + (255,)
    im.save(R + "/sprites/llama.png")
    im = Image.new("RGBA", (64, 64))
    d = ImageDraw.Draw(im)
    d.ellipse((2, 2, 61, 61), fill=hx("2a0c10"), outline=hx("f0c850"), width=3)
    d.polygon([(32, 8), (37, 20), (37, 42), (27, 42), (27, 20)], fill=hx("d4e0e2"))
    d.line((32, 10, 32, 42), fill=hx("ffffff"))
    d.rectangle((20, 42, 44, 45), fill=hx("f0c850"))
    d.rectangle((30, 45, 34, 54), fill=hx("643828"))
    d.ellipse((28, 52, 36, 58), fill=hx("f0c850"))
    im.save(R + "/sprites/icono.png")


for fn in (cielo, arcos, gradas, muro, suelo, frente, efectos):
    fn()
