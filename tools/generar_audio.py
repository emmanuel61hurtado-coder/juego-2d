"""Efectos y música propios, sin muestras externas. Uso: python tools/generar_audio.py"""
import math, os, random, struct, wave

SR = 22050
S = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rnd = random.Random(3)


def guardar(n, d, pico=.85):
    m = max(abs(x) for x in d) or 1
    with wave.open(os.path.join(S, n + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * pico * 32767)) for x in d))


def ruido(dur, fc0, fc1, env, q=0):
    """Ruido con filtro paso bajo móvil; con q se vuelve paso banda."""
    o, y, z, n = [], 0, 0, int(dur * SR)
    for i in range(n):
        t = i / n
        a = 1 - math.exp(-2 * math.pi * (fc0 + (fc1 - fc0) * t) / SR)
        y += a * (rnd.uniform(-1, 1) - y)
        z += a * .25 * (y - z)
        o.append((y - q * z) * env(t))
    return o


def tono(dur, f0, f1, env, arm=((1, 1),)):
    o, ph, n = [], 0, int(dur * SR)
    for i in range(n):
        t = i / n
        ph += 2 * math.pi * (f0 + (f1 - f0) * t) / SR
        o.append(sum(a * math.sin(ph * k) for k, a in arm) * env(t))
    return o


def suma(*ps):
    o = [0] * max(len(p[0]) + int(p[2] * SR) for p in ps)
    for d, g, r in ps:
        k = int(r * SR)
        for i, x in enumerate(d):
            o[k + i] += x * g
    return o


def ex(k):
    return lambda t: math.exp(-k * t) * min(1, t * 60)


def camp(t):
    return math.sin(math.pi * t) ** 1.5


METAL = ((1, 1), (2.76, .6), (5.4, .35), (8.93, .2))


def cuerno(dur, f):
    return tono(dur, f * .985, f, lambda t: min(1, t * 9) * min(1, (1 - t) * 5),
                ((1, 1), (2, .75), (3, .55), (4, .32), (5, .2), (6, .1)))


def publico(dur, fuerza, bucle):
    n = int(dur * SR)
    o, y, z = [0.0] * n, 0, 0
    fs = [(rnd.uniform(140, 620), rnd.random() * 6.28, rnd.choice((1, 2, 3)), rnd.random() * 6.28) for _ in range(14)]
    for i in range(n):
        t = i / n
        y += .20 * (rnd.uniform(-1, 1) - y)
        z += .03 * (y - z)
        voz = 0
        for f, p, k, q in fs:
            voz += math.sin(2 * math.pi * f * i / SR + p + 2 * math.sin(4 * math.pi * k * t + q)) * (.5 + .5 * math.sin(2 * math.pi * k * t + q))
        o[i] = (y - z) * 1.6 + voz * .028 * fuerza
    if not bucle:
        return [x * math.sin(math.pi * min(1, i / n + .12)) ** .8 if i / n < .88 else x * max(0, (1 - i / n) / .12) * .4 for i, x in enumerate(o)]
    c = int(.4 * SR)
    out = o[:n - c]
    for i in range(c):
        out[i] = o[i] * (i / c) + o[n - c + i] * (1 - i / c)
    return out


def cuerda(f, d):
    return tono(d, f, f, lambda t: math.exp(-4 * t) * min(1, t * 120), ((1, 1), (2, .6), (3, .5), (4, .25), (5, .2), (7, .1)))


def lira(f, d):
    return tono(d, f, f * .999, lambda t: math.exp(-6 * t) * min(1, t * 200), ((1, 1), (2, .5), (3, .18)))


def musica(nom, bpm, comp, denso, pico):
    b = 60 / bpm
    n = int(comp * 4 * b * SR)
    o = [0.0] * n

    def pon(d, g, r):
        k = int(r * SR)
        for i, x in enumerate(d):
            o[(k + i) % n] += x * g   # la cola da la vuelta: bucle sin corte
    T = suma((tono(.45, 133, 49, ex(6)), 1.2, 0), (ruido(.07, 1800, 300, ex(8)), .6, 0))
    K = suma((ruido(.10, 4200, 900, ex(9), .5), .7, 0), (tono(.08, 230, 150, ex(9)), .5, 0))

    def nota(s):
        return 73.42 * 2 ** (s / 12)
    bajo = [0, 0, -2, 0, 3, 1, -2, 0]
    mel = [(0, 12), (1.5, 13), (2, 12), (3, 10), (4, 12), (5.5, 15), (6, 13), (7, 12)]
    for c in range(comp):
        r, s = c * 4 * b, bajo[c % 8]
        for q in ((0, 1.5, 2, 3.5) if denso else (0, 2.5)):
            pon(T, .9 if q in (0, 2) else .55, r + q * b)
        if denso:
            for q in range(8):
                if q % 2 or q == 4:
                    pon(K, .34 if q % 2 else .6, r + q * b / 2)
                pon(cuerda(nota(s + (12 if q % 4 == 3 else 0)), .4), .36, r + q * b / 2)
        else:
            pon(cuerda(nota(s), 1.6), .5, r)
        if c % 2 == 0 and (c >= 4 or not denso):
            for q, k in mel:
                pon(lira(nota(k + 12 + (s if c % 8 == 4 else 0)), .9), .30, r + q * b)
        if c % 4 == 0:
            pon(cuerno(6.4 * b, nota(s + 12)), .13, r)
    guardar(nom, o, pico)


guardar("tajo", ruido(.20, 900, 5200, camp, 1), .55)
guardar("tajo_fuerte", ruido(.34, 400, 3600, camp, 1), .75)
guardar("golpe", suma((ruido(.18, 2600, 300, ex(9)), 1.3, 0), (tono(.22, 150, 48, ex(7)), 1, 0)))
guardar("golpe_fuerte", suma((ruido(.34, 2400, 160, ex(8)), 1.4, 0), (tono(.42, 120, 34, ex(5)), 1.3, 0), (tono(.2, 700, 500, ex(12), METAL), .15, 0)))
guardar("bloqueo", suma((tono(.34, 520, 505, ex(9), METAL), .6, 0), (ruido(.1, 5000, 1200, ex(10)), .8, 0), (tono(.16, 130, 70, ex(8)), .7, 0)))
guardar("parada", suma((tono(.8, 1180, 1172, ex(6), METAL), .6, 0), (tono(.8, 1770, 1760, ex(8), METAL), .3, .01), (ruido(.06, 8000, 4000, ex(10)), .6, 0)))
guardar("paso", ruido(.09, 1500, 300, ex(9), .6), .28)
guardar("salto", ruido(.16, 600, 1800, camp, 1), .4)
guardar("caida", suma((ruido(.2, 900, 160, ex(9)), 1, 0), (tono(.16, 90, 45, ex(8)), .9, 0)), .5)
guardar("esquiva", ruido(.28, 500, 2200, camp, 1), .45)
guardar("clic", tono(.09, 620, 600, ex(14), METAL), .4)
guardar("mover", tono(.05, 330, 320, ex(10), ((1, 1), (2, .3))), .25)
guardar("furia", suma((tono(.9, 70, 180, camp, ((1, 1), (2, .6), (3, .4))), 1, 0), (ruido(.9, 300, 3000, camp, .8), .8, 0)), .7)
guardar("inicio", suma((cuerno(.45, 146.8), 1, 0), (cuerno(.45, 146.8), 1, .5), (cuerno(1.3, 220), 1, 1.0), (cuerno(1.3, 146.8), .6, 1.0)), .7)
guardar("victoria", suma(*[(cuerno(d, f), 1, r) for f, d, r in ((146.8, .3, 0), (185, .3, .28), (220, .3, .56), (293.7, 1.5, .84), (220, 1.5, .84), (185, 1.5, .84))]), .75)
guardar("derrota", suma((cuerno(.8, 146.8), 1, 0), (cuerno(.8, 138.6), 1, .75), (cuerno(1.8, 110), 1, 1.5), (tono(2, 55, 50, ex(2)), .8, 1.5)), .7)
guardar("publico", publico(6, 1, True), .5)
guardar("ovacion", publico(2.4, 2.4, False), .75)
musica("musica_combate", 132, 16, True, .62)
musica("musica_menu", 76, 8, False, .6)
