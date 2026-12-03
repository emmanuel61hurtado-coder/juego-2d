"""Genera las hojas de sprites de los luchadores a partir de un esqueleto 2D.

Salida por luchador: <id>_0/1/2.png (limpio, marcado, castigado) y anims.json con
filas, fps, ventana activa y el segmento real del arma en cada fotograma, de modo
que el juego detecta impactos con lo mismo que se dibuja.
Uso: python tools/generar_luchadores.py [id]
"""
import json, math, os, random, sys
from PIL import Image

W, H, OX, SUELO = 144, 104, 64, 96
SS = 2     # píxeles por unidad: el detalle se dibuja al doble
FR = 2     # fotogramas por cada fotograma clave original
COLS = 20  # columnas por fila en la hoja (texturas de hasta 5760 px)
SAL = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")
NEGRO = (20, 12, 14)


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def rampa(*c):
    return [hx(x) for x in c]


PIEL = rampa("4a241c", "7d4030", "b56a48", "d99668", "f2c08c")
PIEL_M = rampa("38201a", "5c3426", "8a5238", "b0734c", "cf9a6a")
PIEL_C = rampa("55302a", "8f5844", "c88c68", "e8b88c", "fbdcb0")
BRONCE = rampa("3a2012", "6e4018", "a86a24", "d9a03c", "ffe08a")
ORO = rampa("4a2a10", "8c5a14", "c8962a", "f0c850", "fff4b0")
HIERRO = rampa("22242c", "444a56", "6e7884", "a0acb4", "e0ecee")
ACERO = rampa("3c4450", "6c7884", "a4b0b8", "d4e0e2", "ffffff")
ROJO = rampa("2e0a10", "5c1218", "8e1c20", "c03028", "e8604a")
AZUL = rampa("101828", "1c3048", "2c5068", "4c7c8c", "84b0b0")
VERDE = rampa("141c14", "28382a", "445a3c", "6c8450", "a0b070")
CUERO = rampa("22120e", "40221a", "643828", "8c5438", "b47c54")
LINO = rampa("4c4034", "7c6c54", "ac9a78", "d4c49c", "f4ead0")
PELO = rampa("120a0a", "20120e", "342018", "4c3020", "684630")
SANGRE = rampa("1e0204", "3e060a", "6a0c10", "961618", "c42a26")
MADERA = rampa("28140c", "482814", "6e4220", "96602e", "be8848")


def lerp(a, b, t):
    return a + (b - a) * t


def direc(a):
    r = math.radians(a)
    return math.sin(r), math.cos(r)


def tono(r, v):
    """v en 0..1 -> color mezclado entre los tonos de la rampa (sombreado suave)."""
    x = max(0.0, min(.999, v)) * (len(r) - 1)
    i = int(x)
    k = x - i
    a, b = r[i], r[min(i + 1, len(r) - 1)]
    return tuple(int(a[j] + (b[j] - a[j]) * k) for j in range(3))


# Píxeles de metal o cuero del grupo en curso: forman la máscara de armadura.
METAL = set()


class Lienzo:
    def __init__(self):
        self.p = {}
        self.t = {}     # pieza de cada píxel: arma, armadura, escudo o None

    def grupo(self, mascara, borde=NEGRO, tag=None):
        """Pinta un grupo con contorno oscuro de 1 px para separar las piezas."""
        for (x, y) in mascara:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, y + dy)
                if q not in mascara:
                    self.p[q] = borde
                    self.t[q] = None
        self.p.update(mascara)
        for q in mascara:
            self.t[q] = tag or ("armadura" if q in METAL else None)
        METAL.clear()


def capsula(m, a, b, ra, rb, ramp, patron=None, plano=0.0):
    """Extremidad cónica con volumen: luz desde arriba a la izquierda."""
    x0, x1 = int(min(a[0] - ra, b[0] - rb)) - 1, int(max(a[0] + ra, b[0] + rb)) + 2
    y0, y1 = int(min(a[1] - ra, b[1] - rb)) - 1, int(max(a[1] + ra, b[1] + rb)) + 2
    vx, vy = b[0] - a[0], b[1] - a[1]
    L2 = vx * vx + vy * vy or 1e-6
    for y in range(y0 * SS, y1 * SS):
        for x in range(x0 * SS, x1 * SS):
            px, py = (x + .5) / SS - a[0], (y + .5) / SS - a[1]
            t = max(0, min(1, (px * vx + py * vy) / L2))
            r = lerp(ra, rb, t)
            dx, dy = px - vx * t, py - vy * t
            d = math.hypot(dx, dy)
            if d <= r:
                nx, ny = dx / r, dy / r
                v = .56 - .30 * nx - .34 * ny + plano
                rr = ramp
                if patron:
                    q = patron(t, nx, ny)
                    if q is not None:
                        if isinstance(q, tuple):
                            rr, dv = q
                            v += dv
                        else:
                            v += q
                m[(x, y)] = tono(rr, max(0, min(.99, v)))
                if rr is BRONCE or rr is HIERRO or rr is ORO or rr is CUERO:
                    METAL.add((x, y))


def poligono(m, pts, color_fn):
    ys = [p[1] for p in pts]
    for y in range((int(min(ys)) - 1) * SS, (int(max(ys)) + 2) * SS):
        yc, xs = (y + .5) / SS, []
        for i in range(len(pts)):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % len(pts)]
            if (ay <= yc) != (by <= yc):
                xs.append(ax + (yc - ay) * (bx - ax) / (by - ay))
        xs.sort()
        for i in range(0, len(xs) - 1, 2):
            for x in range(int(math.ceil(xs[i] * SS - .5)), int(math.floor(xs[i + 1] * SS - .5)) + 1):
                m[(x, y)] = color_fn((x + .5) / SS, yc)


BASE = dict(px=0, py=0, T=8, H=4, FA1=-25, FA2=62, BA1=38, BA2=88, FL1=-12, FL2=-30,
            BL1=32, BL2=4, W=128, W2=25, S=0, R=0, aire=0)


def P(**k):
    d = dict(BASE)
    d.update(k)
    return d


def mezcla(a, b, t):
    return {k: lerp(a[k], b[k], t) for k in a}


def claves(n, *ks):
    """ks: (fotograma, pose). Interpola con arranque y frenado suaves; FR fotogramas por clave."""
    n, ks, out = n * FR, [(f * FR, p) for f, p in ks], []
    for f in range(n):
        prev, sig = ks[0], ks[-1]
        for i in range(len(ks) - 1):
            if ks[i][0] <= f <= ks[i + 1][0]:
                prev, sig = ks[i], ks[i + 1]
                break
        t = 0 if sig[0] == prev[0] else (f - prev[0]) / (sig[0] - prev[0])
        out.append(mezcla(prev[1], sig[1], max(0, min(1, t * t * (3 - 2 * t)))))
    return out


def correr(n, amp, lean):
    n, r = n * FR, []
    for f in range(n):
        ph = 2 * math.pi * f / n
        def pierna(p):
            th = 12 + amp * math.sin(p)
            return th, th - 14 - 62 * max(0, math.cos(p)) * (amp / 42)
        f1, f2 = pierna(ph)
        b1, b2 = pierna(ph + math.pi)
        s = math.sin(ph)
        r.append(P(T=lean + 2 * math.cos(2 * ph), FL1=f1, FL2=f2, BL1=b1, BL2=b2,
                   FA1=-22 - 24 * s, FA2=48 - 22 * s, W=112 - 14 * s,
                   BA1=34 + 10 * s, BA2=84 + 6 * s, aire=1.6 * abs(math.cos(ph))))
    return r


def anims(tridente=False, pesado=False, doble=False):
    a = {}
    g = P(T=12 if pesado else 8, W=100 if tridente else 128, FA2=78 if tridente else 62)
    if tridente:
        g.update(FA1=-38, BA1=48, BA2=74, W=98)
    ins = mezcla(g, dict(g, T=g["T"] + 3, FA1=g["FA1"] + 5, FA2=g["FA2"] - 5, BA2=g["BA2"] + 5,
                         FL2=g["FL2"] - 5, BL1=g["BL1"] + 4, H=0, W=g["W"] + 4), 1)
    a["reposo"] = (claves(8, (0, g), (4, ins), (8, g)), 8, 1, None)
    a["correr"] = (correr(8, 42, 16), 14, 1, None)
    a["andar_atras"] = (list(reversed(correr(8, 22, 2))), 11, 1, None)
    a["salto"] = (claves(3, (0, P(T=14, FL1=-10, FL2=-50, BL1=64, BL2=-22, FA1=-60, W=110, BA1=60)),
                         (2, P(T=8, FL1=8, FL2=-40, BL1=50, BL2=-14, FA1=-50, W=120, BA1=50))), 10, 0, None)
    a["caida"] = (claves(3, (0, P(T=4, FL1=-18, FL2=-34, BL1=36, BL2=-6, FA1=-80, FA2=10, BA1=80, BA2=110, W=100)),
                         (2, P(T=2, FL1=-6, FL2=-20, BL1=28, BL2=2, FA1=-95, FA2=0, BA1=90, BA2=120, W=95))), 10, 0, None)
    tuck = dict(T=62, H=50, FL1=105, FL2=-20, BL1=118, BL2=-8, FA1=50, FA2=110, BA1=60, BA2=120, W=60)
    a["esquiva"] = (claves(8, (0, P(T=30, FL1=-20, FL2=-60, BL1=60, BL2=-20)), (1, P(**tuck, R=-40)),
                           (6, P(**tuck, R=-340)), (7, P(T=24, R=-360, FL1=10, FL2=-50, BL1=62, BL2=-18))), 20, 0, None)
    blo = P(T=4, FL1=-18, FL2=-38, BL1=44, BL2=-2, BA1=66, BA2=112, FA1=-48, FA2=40, W=118, S=4, H=10)
    a["bloqueo"] = (claves(3, (0, g), (1, blo), (2, blo)), 22, 0, None)
    a["bloqueo_golpe"] = (claves(4, (0, dict(blo, T=-14, BA1=44, BA2=100, px=-4, S=-12)), (3, blo)), 18, 0, None)

    tajo0 = P(T=-10, FA1=-140, FA2=-195, W=-150 + 360, px=-2, BA1=48, BA2=80)
    tajo1 = P(T=24, FA1=72, FA2=92, W=96, px=5, BL1=48, BL2=2, FL1=-30, FL2=-46, BA1=8, BA2=70)
    tajo2 = P(T=28, FA1=18, FA2=40, W=28, px=6, BL1=50, BL2=0, FL1=-32, FL2=-48, BA1=0, BA2=62)
    tajo0["FA1"], tajo0["FA2"] = -60, 165
    tajo0["W"] = 225
    est0 = P(T=-4, FA1=-85, FA2=58, W=90, px=-4, BA1=58, BA2=86)
    est1 = P(T=26, FA1=78, FA2=90, W=90, px=11, BL1=62, BL2=-4, FL1=-42, FL2=-54, BA1=-20, BA2=50)
    asc0 = P(T=20, FA1=-40, FA2=-18, W=-8, px=0, BL1=46, BL2=-14, FL1=-10, FL2=-50, BA1=44)
    asc1 = P(T=4, FA1=96, FA2=122, W=128, px=6, BL1=42, BL2=0, FL1=-28, FL2=-40, BA1=0, BA2=50, aire=2)
    asc2 = P(T=-10, FA1=140, FA2=172, W=196, px=6, BL1=36, BL2=0, FL1=-26, FL2=-36, BA1=-8, BA2=50, aire=3)
    fue0 = P(T=-20, FA1=-70, FA2=190, W=248, px=-5, BL1=40, BL2=10, FL1=-6, FL2=-26, BA1=60, BA2=96, H=8)
    fue1 = P(T=34, FA1=78, FA2=88, W=84, px=10, BL1=64, BL2=-4, FL1=-44, FL2=-56, BA1=-14, BA2=50)
    fue2 = P(T=44, FA1=30, FA2=48, W=40, px=12, BL1=68, BL2=-6, FL1=-46, FL2=-58, BA1=-20, BA2=44)
    if tridente:
        est0.update(FA1=-95, FA2=40, W=94, BA1=20, BA2=70)
        est1.update(BA1=70, BA2=88, W=90)
        a["rapido1"] = (claves(7, (0, g), (2, est0), (3, est1), (4, est1), (6, g)), 19, 0, (3, 4))
        bar0 = P(T=-6, FA1=-70, FA2=20, W=40, BA1=20, BA2=40, px=-3)
        bar1 = P(T=22, FA1=62, FA2=86, W=100, BA1=60, BA2=100, px=7, BL1=52, BL2=-2, FL1=-34, FL2=-48)
        bar2 = P(T=8, FA1=100, FA2=130, W=150, BA1=70, BA2=130, px=8, BL1=48, BL2=0, FL1=-32, FL2=-44)
        a["rapido2"] = (claves(7, (0, est0), (1, bar0), (3, bar1), (4, bar2), (6, g)), 17, 0, (3, 4))
        a["rapido3"] = a["rapido1"]
        f0 = dict(est0, px=-9, T=-14)
        f1 = dict(est1, px=17, T=32)
        a["fuerte"] = (claves(10, (0, g), (3, f0), (5, f0), (6, f1), (7, f1), (9, g)), 15, 0, (6, 7))
    else:
        a["rapido1"] = (claves(7, (0, g), (2, tajo0), (3, tajo1), (4, tajo2), (6, g)), 21, 0, (3, 4))
        a["rapido2"] = (claves(7, (0, tajo2), (2, est0), (3, est1), (4, est1), (6, g)), 21, 0, (3, 4))
        a["rapido3"] = (claves(8, (0, est0), (2, asc0), (4, asc1), (5, asc2), (7, g)), 19, 0, (4, 5))
        a["fuerte"] = (claves(10, (0, g), (3, fue0), (5, fue0), (6, fue1), (7, fue2), (9, g)), 16, 0, (6, 7))
    air0 = dict(tajo0, FL1=20, FL2=-60, BL1=60, BL2=-30, px=0)
    air1 = dict(fue1, FL1=-10, FL2=-60, BL1=56, BL2=-40, px=0)
    air2 = dict(fue2, FL1=-10, FL2=-60, BL1=50, BL2=-40, px=0)
    a["aereo"] = (claves(6, (0, air0), (1, air0), (2, air1), (3, air2), (5, air2)), 18, 0, (2, 3))
    e = [(0, g), (2, est0), (3, est1), (4, est1), (5, est0), (6, est1), (7, est1), (9, fue0), (10, fue1), (11, fue2), (13, g)]
    a["especial"] = (claves(14, *e), 17, 0, (3, 11))
    dol = P(T=-20, H=-26, FA1=-50, FA2=20, BA1=0, BA2=40, W=70, px=-5, BL1=20, BL2=10, FL1=-26, FL2=-30)
    a["golpeado"] = (claves(5, (0, dol), (1, dict(dol, T=-24, px=-7)), (4, g)), 15, 0, None)
    at = P(T=36, H=40, FA1=10, FA2=24, BA1=26, BA2=40, W=20, FL1=16, FL2=-66, BL1=46, BL2=-22)
    a["aturdido"] = (claves(6, (0, at), (3, dict(at, T=42, H=46, FA1=4)), (6, at)), 7, 1, None)
    mu = P(T=30, H=40, FL1=40, FL2=-85, BL1=62, BL2=-70, FA1=10, FA2=20, BA1=30, BA2=40, W=30)
    tend = P(T=-4, H=-8, FL1=-10, FL2=-14, BL1=8, BL2=-26, FA1=14, FA2=6, BA1=40, BA2=60, W=4, R=-84, px=-8)
    a["muerte"] = (claves(10, (0, dol), (3, mu), (5, mu), (8, tend), (9, tend)), 11, 0, None)
    vi = P(T=-8, H=-14, FA1=150, FA2=172, W=184, BA1=-10, BA2=40, FL1=-10, FL2=-12, BL1=16, BL2=4)
    a["victoria"] = (claves(8, (0, g), (3, vi), (5, dict(vi, FA1=158, T=-11)), (7, vi)), 9, 0, None)
    if doble:
        e0 = P(T=-6, BA1=-50, BA2=150, W2=40, FA1=-30, FA2=50, px=-4)
        e1 = P(T=24, BA1=80, BA2=92, W2=0, FA1=-40, FA2=10, W=60, px=10, BL1=58, BL2=-2, FL1=-40, FL2=-52)
        a["rapido2"] = (claves(7, (0, tajo2), (2, e0), (3, e1), (4, e1), (6, g)), 20, 0, (3, 4))
        c0 = P(T=-12, FA1=-70, FA2=170, W=220, BA1=-40, BA2=165, W2=45, px=-4)
        c1 = P(T=30, FA1=72, FA2=88, W=92, BA1=64, BA2=84, W2=10, px=10, BL1=58, BL2=-2, FL1=-40, FL2=-52)
        a["rapido3"] = (claves(8, (0, e1), (2, c0), (4, c1), (5, c1), (7, g)), 17, 0, (4, 5))
        gA = P(T=10, FA1=84, FA2=90, W=90, BA1=-84, BA2=-90, W2=0, FL1=-26, FL2=-46, BL1=44, BL2=0)
        gB = P(T=10, FA1=-84, FA2=-90, W=-90, BA1=84, BA2=90, W2=0, FL1=34, FL2=-4, BL1=-18, BL2=-44)
        car = P(T=-14, FA1=-80, FA2=-60, W=-60, BA1=-50, BA2=-40, W2=0, FL1=-4, FL2=-40, BL1=40, BL2=-10)
        a["giro"] = (claves(18, (0, g), (4, car), (6, car), (7, gA), (9, gB), (11, gA), (13, gB), (15, gA), (17, g)), 15, 0, (7, 15))
        ag = P(T=42, H=30, FA1=-75, FA2=-75, W=-78, BA1=-58, BA2=-68, W2=0, FL1=34, FL2=-70, BL1=70, BL2=-36)
        al = P(T=-10, FA1=150, FA2=178, W=190, BA1=140, BA2=170, W2=20, FL1=10, FL2=-60, BL1=64, BL2=-30)
        ap = P(T=46, FA1=42, FA2=58, W=52, BA1=52, BA2=66, W2=-8, FL1=-20, FL2=-64, BL1=72, BL2=-14, px=6)
        a["aplastar"] = (claves(18, (0, g), (3, ag), (5, ag), (6, al), (9, al), (10, ap), (13, ap), (17, g)), 15, 0, (10, 11))
        ru = P(T=-18, H=-24, FA1=-64, FA2=-26, W=-14, BA1=96, BA2=128, W2=10, FL1=-22, FL2=-30, BL1=30, BL2=8)
        a["rugido"] = (claves(14, (0, g), (3, ru), (10, dict(ru, T=-21)), (13, g)), 11, 0, None)
    return a


def rot(p, c, ang):
    if not ang:
        return p
    r = math.radians(ang)
    x, y = p[0] - c[0], p[1] - c[1]
    return c[0] + x * math.cos(r) - y * math.sin(r), c[1] + x * math.sin(r) + y * math.cos(r)


def esqueleto(po, c):
    e = c.get("esc", 1.0)
    pel = (OX + po["px"], 0.0)

    def de(o, a, l):
        s, k = direc(a)
        return o[0] + s * l * e, o[1] + k * l * e
    J = {"pel": pel}
    J["pecho"] = de(pel, 180 - po["T"], 15)
    J["cuello"] = de(pel, 180 - po["T"], 19)
    J["cab"] = de(J["cuello"], 180 - po["T"] * .4 - po["H"], 6)
    hF = de(pel, 90, -1.5)
    hB = de(pel, 90, 2)
    J["hF"], J["hB"] = hF, hB
    J["rF"] = de(hF, po["FL1"], 12.5); J["pF"] = de(J["rF"], po["FL2"], 12.5)
    J["rB"] = de(hB, po["BL1"], 12.5); J["pB"] = de(J["rB"], po["BL2"], 12.5)
    J["sF"] = de(J["pecho"], 90, -3); J["sB"] = de(J["pecho"], 90, 4)
    J["eF"] = de(J["sF"], po["FA1"], 9.5); J["mF"] = de(J["eF"], po["FA2"], 9.5)
    J["eB"] = de(J["sB"], po["BA1"], 9); J["mB"] = de(J["eB"], po["BA2"], 9)
    c0 = ((pel[0] + J["pecho"][0]) / 2, (pel[1] + J["pecho"][1]) / 2)
    for k in J:
        J[k] = rot(J[k], c0, po["R"])
    bajo = max(J["pF"][1] + 3, J["pB"][1] + 3, J["rF"][1] + 3, J["rB"][1] + 3, J["cab"][1] + 5, J["pel"][1] + 6, J["pecho"][1] + 7, J["eF"][1] + 2)
    dy = SUELO - bajo - po["aire"] + po["py"]
    J = {k: (v[0], v[1] + dy) for k, v in J.items()}
    J["W"] = po["W"] - po["R"]
    J["W2"] = po["BA2"] + po["W2"] - po["R"]
    J["S"] = po["S"] - po["R"]
    J["T"] = po["T"] + po["R"]
    L = c["arma_largo"]
    s, k = direc(J["W"])
    J["a0"] = (J["mF"][0] + s * c.get("arma_ini", 3), J["mF"][1] + k * c.get("arma_ini", 3))
    J["a1"] = (J["mF"][0] + s * L, J["mF"][1] + k * L)
    s, k = direc(J["W2"])
    J["b0"] = (J["mB"][0] + s * 3, J["mB"][1] + k * 3)
    J["b1"] = (J["mB"][0] + s * L, J["mB"][1] + k * L)
    return J


def dib_arma(lz, J, c, ang="W", mano="mF"):
    s, k = direc(J[ang])
    m = {}
    x, y = J[mano]

    def pt(l, o=0):
        return x + s * l + k * o, y + k * l - s * o
    tipo = c["arma"]
    if tipo == "tridente":
        capsula(m, pt(-20), pt(c["arma_largo"] - 9), 1.15, 1.15, MADERA)
        L = c["arma_largo"]
        for o in (-4, 0, 4):
            capsula(m, pt(L - 9, o), pt(L + (1 if o == 0 else -1), o), 1.1, .6, ACERO, plano=.12)
        capsula(m, pt(L - 9, -4), pt(L - 9, 4), 1.2, 1.2, BRONCE)
    elif tipo == "sica":
        capsula(m, pt(-3), pt(3), 1.4, 1.2, CUERO)
        capsula(m, pt(3, -2.4), pt(3, 2.4), 1.1, 1.1, ORO)
        L = c["arma_largo"]
        capsula(m, pt(4), pt(L * .62), 1.7, 1.7, ACERO, lambda t, nx, ny: .12)
        capsula(m, pt(L * .62), pt(L, 4.2), 1.6, .5, ACERO, lambda t, nx, ny: .18)
        J["a1"] = pt(L, 3)
    else:
        capsula(m, pt(-3), pt(3), 1.4, 1.2, CUERO)
        capsula(m, pt(-4), pt(-4.2), 1.6, 1.6, BRONCE)
        capsula(m, pt(3, -2.6), pt(3, 2.6), 1.2, 1.2, BRONCE)
        L = c["arma_largo"]
        capsula(m, pt(4), pt(L - 4), 2.0, 2.0, ACERO, lambda t, nx, ny: .16 if abs(nx * k - ny * s) < .4 else -.02)
        capsula(m, pt(L - 4), pt(L), 1.9, .4, ACERO, plano=.12)
    n = c.get("t_arma", 0)
    if n:
        L = c["arma_largo"]
        lujo = ORO if n >= 3 else BRONCE
        if tipo == "tridente":
            capsula(m, pt(-20), pt(L - 9), 1.15 + .25 * n, 1.15 + .25 * n, MADERA if n < 3 else CUERO,
                    lambda t, nx, ny: .14 if int(t * 14) % 3 == 0 else 0)
            for o in (-4, 0, 4):
                capsula(m, pt(L - 9, o), pt(L + (2 if o == 0 else 0), o), 1.1 + .2 * n, .6, ACERO, plano=.16)
            capsula(m, pt(L - 10, -4.5 - .4 * n), pt(L - 10, 4.5 + .4 * n), 1.4 + .3 * n, 1.4 + .3 * n, lujo)
        else:
            ancho = (1.7 if tipo == "sica" else 2.0) + .3 * n
            if tipo == "sica":
                capsula(m, pt(4), pt(L * .62), ancho, ancho, ACERO, lambda t, nx, ny: .14)
                capsula(m, pt(L * .62), pt(L, 4.2), ancho - .1, .5, ACERO, lambda t, nx, ny: .2)
            else:
                capsula(m, pt(4), pt(L - 4), ancho, ancho, ACERO, lambda t, nx, ny: .16 if abs(nx * k - ny * s) < .4 else -.02)
                capsula(m, pt(L - 4), pt(L), ancho - .1, .4, ACERO, plano=.14)
            # canal central (fuller): hierro oscuro, acero claro u oro incrustado
            capsula(m, pt(6), pt(L * (.58 if tipo == "sica" else .8)), .55, .45, (HIERRO, ACERO, ORO)[n - 1], plano=.05)
            capsula(m, pt(3, -2.8 - .7 * n), pt(3, 2.8 + .7 * n), 1.3 + .2 * n, 1.3 + .2 * n, lujo)
            capsula(m, pt(-4), pt(-4.6), 1.7 + .4 * n, 1.7 + .4 * n, lujo)
    lz.grupo(m, tag="arma")


def dib_escudo(lz, J, c):
    x, y = J["mB"]
    an = J["S"]
    cs, sn = math.cos(math.radians(an)), math.sin(math.radians(an))
    m = {}
    ne = c.get("t_escudo", 0)
    BORDE = (BRONCE, CUERO, BRONCE, HIERRO)[ne]
    G = 1 + .07 * ne         # crece el escudo
    gb = .06 * ne            # engrosa el borde

    def remache(a):
        return ne >= 3 and int(a * 9) % 2 == 0

    def zona(hw, hh, fn):
        for yy in range((int(y - hh - hw) - 2) * SS, (int(y + hh + hw) + 3) * SS):
            for xx in range((int(x - hh - hw) - 2) * SS, (int(x + hh + hw) + 4) * SS):
                dx, dy = (xx + .5) / SS - x - 2, (yy + .5) / SS - y
                u, v = dx * cs + dy * sn, -dx * sn + dy * cs
                q = fn(u / hw, v / hh)
                if q:
                    m[(xx, yy)] = q
    tela = c.get("escudo_color")
    if c["escudo"] == "scutum":
        def fn(u, v):
            if abs(v) > 1 or abs(u + .25 * v * v) > 1:
                return None
            uu = u + .25 * v * v
            if abs(v) > .9 - gb or abs(uu) > .78 - gb:
                return tono(BORDE, (.9 if remache(v) else .7) - uu * .3)
            if uu * uu * 2.2 + v * v * 9 < .75 + .3 * ne:
                return tono(BRONCE, .75 - uu * .4 - v * .8)
            if abs(abs(v) - .62) < .06 or (abs(uu - .05) < .16 and abs(v) > .3):
                return tono(ORO, .62 - uu * .25)
            return tono(tela, .55 - uu * .35 - v * .12)
        zona(5.6 * G, 16 * G, fn)
    elif c["escudo"] == "parmula":
        def fn(u, v):
            if max(abs(u), abs(v)) > 1 or abs(u) + abs(v) > 1.75:
                return None
            if max(abs(u), abs(v)) > .78 - gb:
                return tono(BORDE, (.9 if remache(u + v) else .7) - u * .2 - v * .25)
            if u * u + v * v < .16:
                return tono(ORO, .8 - u * .5 - v * .5)
            if abs(u) + abs(v) < .72 and abs(u) + abs(v) > .55:
                return tono(ORO, .5)
            return tono(tela, .56 - u * .25 - v * .2)
        zona(5.2 * G, 8.6 * G, fn)
    elif c["escudo"] == "redondo":
        def fn(u, v):
            d = math.hypot(u, v)
            if d > 1:
                return None
            if d > .82 - gb:
                return tono(BORDE, (.9 if remache(math.atan2(v, u)) else .66) - u * .25 - v * .3)
            if d < .34:
                return tono(BRONCE, .8 - u * .6 - v * .6)
            return tono(tela, .56 - u * .3 - v * .3 + (.12 if int(math.degrees(math.atan2(v, u)) // 45) % 2 else 0))
        zona(6.6 * G, 9.4 * G, fn)
    elif c["escudo"] == "red":
        for i in range(-4, 5):
            for j in range(0, 15):
                if (i + j) % 3 == 0 or (i - j) % 3 == 0:
                    if abs(i) <= 1 + j * .28:
                        for o in range(SS):
                            m[(int((x + i) * SS) + o, int((y + j) * SS))] = tono(LINO, .35 + .3 * (j % 2))
    lz.grupo(m, tag="escudo")


def dib_cabeza(lz, J, c):
    cx, cy = J["cab"]
    ang = J["T"] * .45
    r = math.radians(ang)
    esc = c.get("esc", 1.0)
    m = {}

    def zona(fn, R=13, metal=False):
        for yy in range(int(cy - R) * SS, (int(cy + R) + 1) * SS):
            for xx in range(int(cx - R) * SS, (int(cx + R) + 1) * SS):
                dx, dy = ((xx + .5) / SS - cx) / esc, ((yy + .5) / SS - cy) / esc
                u, v = dx * math.cos(r) + dy * math.sin(r), -dx * math.sin(r) + dy * math.cos(r)
                q = fn(u, v)
                if q:
                    m[(xx, yy)] = q
                    if metal:
                        METAL.add((xx, yy))
    piel, casco = c["piel"], c["casco"]
    luz = lambda u, v: .56 - .05 * u - .06 * v

    def cara(u, v):
        if v > -5.4 and (u * u) / 20 + (v * v) / 30 <= 1 or (3.6 < u < 5.6 and 0 < v < 1.8):
            if 1.6 <= u <= 3.4 and -1.2 <= v <= .2:
                return (24, 14, 14) if u > 2.2 else tono(PIEL_C, .9)
            if 1 <= u <= 4.2 and -2.4 <= v < -1.4:
                return tono(c.get("pelo", PELO), .3)
            if c.get("barba") and v > 1.8 and u > -2.6:
                return tono(c.get("pelo", PELO), .45 - v * .04 + (.12 if u > 2 else 0))
            if 2.4 < u < 4.4 and 2 < v < 3:
                return tono(piel, .22)
            if -2.4 < u < -.8 and -.4 < v < 1.6:
                return tono(piel, .34)
            return tono(piel, luz(u, v) + .05)
        return None
    zona(cara)
    if casco == "pelo":
        def pelo(u, v):
            d = (u * u) / 27 + ((v + .6) ** 2) / 34
            if d <= 1 and (v < -2.4 + .18 * u or (u < -1.8 and v < 2.6)):
                return tono(c.get("pelo", PELO), .62 - .06 * u - .1 * (v + 3) + (.14 if (int(u * 1.3 + 20) % 3 == 0) else 0))
            return None
        zona(pelo)

        def cinta(u, v):
            if -2.6 <= v < -1.2 and (u * u) / 28 + (v * v) / 36 <= 1 and u < 5:
                return tono(ROJO, .7 - u * .05)
            if u < -4.2 and -2.4 < v < 4 - (u + 6) * .4 and u > -7.4 and abs(v + (u + 4.2) * .9) < 2:
                return tono(ROJO, .5)
            return None
        zona(cinta)
    else:
        col = c.get("casco_color", BRONCE)

        def yelmo(u, v):
            # ala ancha, visera con rejilla y guardanuca
            if casco in ("murmillo", "tracio", "provocator"):
                if -1.9 <= v <= -.5 and -6.6 <= u <= 7.2:
                    return tono(col, .74 - .05 * u - (v + 1.2) * .22)
                if v < -1.9 and (u * u) / 27 + ((v + 1.4) ** 2) / 26 <= 1:
                    return tono(col, .62 - .08 * u - .07 * (v + 4))
                if v > -.5 and (u * u) / 25 + (v * v) / 36 <= 1:
                    if u > .6:
                        if casco == "provocator":
                            if (u - 3) ** 2 + (v - 1) ** 2 < 1.7:
                                return (18, 10, 12)
                            return tono(col, .5 - .05 * v)
                        return (22, 14, 14) if (int(u * 1.0 + 20) + int(v + 20)) % 2 and 1.2 < v + 1 < 5 else tono(col, .58 - .06 * v)
                    return tono(col, .5 - .07 * u - .05 * v)
                if u < -3.4 and -.5 < v < 5 and u > -6.4 + v * .2:
                    return tono(col, .42)
            return None
        zona(yelmo, metal=True)
        if c.get("cresta"):
            cr = c["cresta"]

            def cresta(u, v):
                if casco == "murmillo":
                    d = math.hypot(u + .6, v + 1.6)
                    if 4.6 < d < 10.2 and v < -2.6 and -7.5 < u < 6.4:
                        if d < 5.8:
                            return tono(col, .7)
                        return tono(cr, .68 - .05 * u + (.16 if int(math.degrees(math.atan2(v, u)) / 9) % 2 else -.1) - (d - 7) * .04)
                elif casco == "tracio":
                    d = math.hypot(u + 1, v + 1.6)
                    if 4.6 < d < 8.2 and v < -2.8 and u < 5:
                        return tono(col, .72) if d < 5.8 else tono(cr, .6 + (.18 if int(math.degrees(math.atan2(v, u)) / 12) % 2 else 0))
                    if 3.2 < u < 6.8 and -11 < v < -6.4 and abs(u - 4.6 - (v + 8) * .3) < 1.6:
                        return tono(ORO, .8 + (v + 8) * .06)
                return None
            zona(cresta)
        if casco == "provocator":
            zona(lambda u, v: tono(c.get("pluma", LINO), .8 - (v + 9) * .05) if -2.6 < u < -.4 and -11 + abs(u + 1.5) < v < -6 else None)
    lz.grupo(m)


def render(po, c, nivel, estela=None):
    na = c.get("t_armadura", 0)
    if na >= 1:
        c = dict(c, correa=1, cinto=CUERO if na == 1 else c.get("cinto", BRONCE))
    if na >= 2:
        c = dict(c, manica=BRONCE, greba=BRONCE, grebas2=1, hombrera=BRONCE)
    J = esqueleto(po, c)
    lz = Lienzo()
    piel = c["piel"]
    g = c.get("grosor", 1.0)
    e = c.get("esc", 1.0)
    rnd = random.Random(len(c["id"]) * 7 + 3)
    marcas = {}
    for z in ("torso", "brazo", "pierna"):
        marcas[z] = [(rnd.uniform(.12, .85), rnd.uniform(-.6, .6), rnd.choice((-1, 1))) for _ in range(nivel * (5 if z == "torso" else 3))]

    caida = {"torso": 1, "brazo": -1, "pierna": -1}

    def con_marcas(zona, base_fn=None):
        ms = marcas[zona]

        def fn(t, nx, ny):
            lado = nx if abs(nx) > abs(ny) else ny
            q = base_fn(t, nx, ny) if base_fn else None
            for mt, ml, sg in ms:
                corte = abs((t - mt) + sg * (lado - ml) * .16)
                if corte < .075 and abs(lado - ml) < .5:
                    if q is None or not isinstance(q, tuple):
                        return (SANGRE, .85 - corte * 7) if corte < .035 else (SANGRE, .4)
                    return q[0], q[1] - .28   # desgaste sobre la armadura
                # la sangre escurre desde la herida hacia abajo
                gota = (mt - t) * caida[zona]
                if 0 < gota < .14 + .16 * nivel and abs(lado - ml - .06 * math.sin(gota * 30)) < .07 + .03 * nivel:
                    return (SANGRE, .7 - gota * 1.4)
            ruido = math.sin(t * 23 + lado * 9) + math.sin(t * 11 - lado * 17)
            if nivel and ruido > 1.45 - nivel * .25:
                return (q[0], q[1] - .18) if isinstance(q, tuple) else (CUERO, .06)
            if nivel > 1 and q is None and ruido < -1.5:
                return (SANGRE, .2)       # sangre seca y polvo pegado
            return q
        return fn

    manica = c.get("manica")

    def brazo(s, el, ma, pieza):
        m = {}
        banda = (lambda t, nx, ny: (pieza, .14 if int(t * 5) % 2 else -.12)) if pieza else None
        capsula(m, s, el, 3.7 * g, 2.8 * g, piel, con_marcas("brazo", banda))
        mun = (lambda t, nx, ny: (pieza, .14 if int(t * 5) % 2 else -.12)) if pieza else (lambda t, nx, ny: (CUERO, .05) if .5 < t < .85 else None)
        capsula(m, el, ma, 2.8 * g, 2.1 * g, piel, con_marcas("brazo", mun))
        capsula(m, ma, (ma[0] + .6, ma[1]), 2.3, 2.2, piel if not pieza else CUERO)
        lz.grupo(m)

    def pierna(h, r, p, greba, osc):
        m = {}
        capsula(m, h, r, 4.8 * g, 3.4 * g, piel, con_marcas("pierna"), plano=osc)
        fn = None
        if greba:
            fn = lambda t, nx, ny: (greba, .12 if t < .12 or t > .9 else (.10 if abs(t - .5) < .06 else 0.02)) if t < .94 else None
        else:
            fn = lambda t, nx, ny: (CUERO, .05) if t > .55 and int(t * 12) % 2 else None
        capsula(m, r, p, 3.5 * g, 2.2 * g, piel, con_marcas("pierna", fn), plano=osc)
        if greba:
            capsula(m, r, (r[0] + .5, r[1] + .5), 3.4 * g, 3.2 * g, greba, plano=.08 + osc)
        d = po["R"]
        tx, ty = rot((1, 0), (0, 0), d)
        capsula(m, (p[0] - tx, p[1] + 1 - ty), (p[0] + 5 * tx, p[1] + 1.6 + 5 * ty), 2.0, 1.5, CUERO, plano=osc)
        lz.grupo(m)

    # --- de atrás hacia adelante ---
    brazo(J["sB"], J["eB"], J["mB"], c.get("manica") if c.get("doble") else None)
    if c.get("doble"):
        dib_arma(lz, J, c, "W2", "mB")
    if c["escudo"] == "red":
        dib_escudo(lz, J, c)
    pierna(J["hB"], J["rB"], J["pB"], c.get("greba"), -.10)
    if c["escudo"] != "red" and not c.get("escudo_delante"):
        dib_escudo(lz, J, c)
    pierna(J["hF"], J["rF"], J["pF"], c.get("greba") if c.get("grebas2") else None, 0)

    # faldellín (subligaculum) que sigue a los muslos
    pel, pe = J["pel"], J["pecho"]
    tx, ty = direc(180 - J["T"])
    ox, oy = -ty, tx
    tela = c["tela"]
    m = {}
    mF = (lerp(J["hF"][0], J["rF"][0], .72), lerp(J["hF"][1], J["rF"][1], .72))
    mB = (lerp(J["hB"][0], J["rB"][0], .72), lerp(J["hB"][1], J["rB"][1], .72))
    iz, de_ = (mF, mB) if mF[0] < mB[0] else (mB, mF)
    an = 5.6 * g
    poligono(m, [(pel[0] - an + tx * 4, pel[1] + ty * 4), (pel[0] + an + tx * 4, pel[1] + ty * 4),
                 (de_[0] + 4.2 * g, de_[1]), ((iz[0] + de_[0]) / 2 + 1, max(iz[1], de_[1]) + 2.5), (iz[0] - 4.2 * g, iz[1])],
             lambda x, y: tono(tela, .60 - .045 * (x - pel[0]) + (.10 if int(x + y * .25) % 4 == 0 else (-.12 if int(x + y * .25) % 4 == 2 else 0)) - (.16 if nivel and int(x * 3 + y * 5) % 7 < nivel else 0)))
    lz.grupo(m)

    # torso con musculatura en coordenadas locales
    m = {}

    def musc(t, nx, ny):
        u = nx * abs(ox)
        if t > .93:
            return None
        if abs(t - .60) < .05 and u > -.15:
            return -.20                       # base del pectoral
        if t > .62 and abs(u - .38) < .10:
            return -.14                       # esternón
        if t < .52 and u > .0:
            if abs(u - .42) < .09:
                return -.16                   # línea alba
            if int(t * 13) % 3 == 0:
                return -.12                   # abdominales
        if t > .68 and u > .05:
            return .07
        return None
    peto = c.get("peto")
    capsula(m, (pel[0] + tx * 2, pel[1] + ty * 2), (pe[0], pe[1]), 5.4 * g, 7.4 * g, piel, con_marcas("torso", musc))
    if peto:
        lx, ly = pe[0] + 2.4 - tx * 2, pe[1] - ty * 2
        capsula(m, (lx, ly - 2), (lx, ly + 2), 4.6, 4.4, peto, lambda t, nx, ny: .16 if nx * nx + ny * ny > .7 else (-.1 if abs(nx) + abs(ny) < .4 else 0))
    if c.get("correa"):
        a, b = (pe[0] - 5, pe[1] - 3), (pel[0] + 4, pel[1] - 5)
        for i in range(26 * SS):
            q = (int(lerp(a[0], b[0], i / (26 * SS - 1)) * SS), int(lerp(a[1], b[1], i / (26 * SS - 1)) * SS))
            for o in range(SS + 1):
                if (q[0] + o, q[1]) in m:
                    m[(q[0] + o, q[1])] = tono(CUERO, .62 if o == 0 else .35)
    lz.grupo(m)
    if na >= 3:     # peto de escamas sobre el torso
        m = {}
        capsula(m, (pel[0] + tx * 5, pel[1] + ty * 5), (pe[0], pe[1]), 5.6 * g, 7.6 * g, HIERRO,
                lambda t, nx, ny: (.18 if int((t * 16 + (nx * 3 if int(t * 16) % 2 else 0)) * 1) % 2 == 0 else -.08) - .12 * ny)
        lz.grupo(m)
    # cinturón (balteus)
    m = {}
    bx, by = pel[0] + tx * 4.5, pel[1] + ty * 4.5
    capsula(m, (bx - 4.6 * g * abs(ox), by), (bx + 4.6 * g * abs(ox), by), 1.9, 1.9, c.get("cinto", BRONCE),
            lambda t, nx, ny: .16 if abs(t - .62) < .12 else (-.1 if int(t * 10) % 3 == 0 else 0))
    lz.grupo(m)
    # Sin escudo de mano, el «escudo» de la tienda es la protección del hombro de atrás:
    # el galerus del retiarius crece; el dimachaerus gana una hombrera.
    ne = c.get("t_escudo", 0) if c["escudo"] in ("", "red") else 0
    if c.get("galerus") or ne:
        m = {}
        s = J["sB"]
        k = 1 + .22 * ne
        capsula(m, (s[0] - 1, s[1] - 5 * k), (s[0] + 3, s[1] + 2), 3.2 * k, 3.6 * k, (BRONCE, CUERO, BRONCE, HIERRO)[ne],
                lambda t, nx, ny: .12 if t < .2 else (.2 if ne >= 3 and int(t * 9) % 2 else 0))
        if ne >= 2:
            capsula(m, (s[0] - 1, s[1] - 5 * k - 1), (s[0] + 3.5, s[1] - 5 * k + 1), 1.1, 1.1, ORO if ne >= 3 else BRONCE)
        lz.grupo(m)
    dib_cabeza(lz, J, c)
    if c.get("escudo_delante"):
        dib_escudo(lz, J, c)
    dib_arma(lz, J, c)
    brazo(J["sF"], J["eF"], J["mF"], manica)
    if c.get("hombrera"):
        m = {}
        s = J["sF"]
        capsula(m, (s[0] - 1, s[1] - 1.4), (s[0] + 1, s[1] - .6), 3.9 * g, 3.8 * g, c["hombrera"], lambda t, nx, ny: .14 if ny > .55 else 0)
        lz.grupo(m)

    im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    px = im.load()
    if estela:
        for (x, y), al in estela.items():
            if 0 <= x < W * SS and 0 <= y < H * SS:
                px[x, y] = (255, 238, 196, al)
    for (x, y), col in lz.p.items():
        if 0 <= x < W * SS and 0 <= y < H * SS:
            px[x, y] = col + (255,)
    # Máscara de piezas: rojo arma, verde armadura, azul escudo.
    mas = Image.new("RGBA", im.size, (0, 0, 0, 0))
    pm = mas.load()
    CANAL = {"arma": (255, 0, 0, 255), "armadura": (0, 255, 0, 255), "escudo": (0, 0, 255, 255)}
    for q, tg in lz.t.items():
        if tg and 0 <= q[0] < W * SS and 0 <= q[1] < H * SS:
            pm[q] = CANAL[tg]
    return im, J, mas


def hacer_estela(a, b, c):
    """Barrido del arma entre dos poses: lo que se ve es lo que golpea."""
    e, n = {}, 90
    for i in range(n + 1):
        J = esqueleto(mezcla(a, b, i / n), c)
        for m0, m1 in (("a0", "a1"), ("b0", "b1"))[:2 if c.get("doble") else 1]:
            (x0, y0), (x1, y1) = J[m0], J[m1]
            for s in range(0, 26 * SS):
                t = .45 + .55 * s / (26 * SS - 1)
                al = int(30 + 175 * (i / n) ** 1.6 * (t ** 2))
                q = (int(lerp(x0, x1, t) * SS), int(lerp(y0, y1, t) * SS))
                e[q] = max(e.get(q, 0), al)
    return e


LUCHADORES = [
    dict(id="heroe", piel=PIEL, casco="pelo", pelo=PELO, barba=1, arma="sica", arma_largo=23, escudo="parmula",
         escudo_color=ROJO, tela=ROJO, greba=BRONCE, grebas2=1, manica=LINO, hombrera=CUERO, correa=1, cinto=BRONCE),
    dict(id="provocator", piel=PIEL_C, casco="provocator", casco_color=HIERRO, arma="gladius", arma_largo=21, escudo="redondo",
         escudo_color=VERDE, tela=VERDE, greba=HIERRO, manica=CUERO, peto=HIERRO, cinto=CUERO),
    dict(id="retiarius", piel=PIEL_M, casco="pelo", pelo=rampa("2a1408", "4a240e", "7a4018", "a86428", "d09048"), arma="tridente", arma_largo=33,
         escudo="red", escudo_color=LINO, tela=AZUL, galerus=1, manica=LINO, grosor=.92, cinto=BRONCE),
    dict(id="murmillo", piel=PIEL, casco="murmillo", casco_color=BRONCE, cresta=ROJO, arma="gladius", arma_largo=22, escudo="scutum",
         escudo_color=ROJO, tela=LINO, greba=BRONCE, manica=HIERRO, hombrera=BRONCE, grosor=1.14, esc=1.06, cinto=ORO, escudo_delante=1),
    dict(id="dimachaerus", piel=PIEL_M, casco="tracio", casco_color=HIERRO, cresta=ROJO, arma="gladius", arma_largo=25, escudo="", doble=1,
         tela=rampa("0c080c", "1c141c", "30222c", "4a3440", "6c4c58"), greba=HIERRO, grebas2=1, manica=HIERRO, hombrera=HIERRO,
         correa=1, grosor=1.18, esc=1.12, cinto=ORO),
]

# Aspectos del protagonista según su equipo (se comparten las animaciones).
_H = LUCHADORES[0]
LUCHADORES += [dict(_H, id="heroe_galea", casco="tracio", casco_color=BRONCE, cresta=ROJO),
               dict(_H, id="heroe_manica", manica=BRONCE),
               dict(_H, id="heroe_galea_manica", casco="tracio", casco_color=BRONCE, cresta=ROJO, manica=BRONCE)]


def capas_equipo(c, an, filas, f0):
    from PIL import ImageChops
    piezas = [(t, n) for t in ("arma", "armadura", "escudo") for n in (1, 2, 3)
]
    capas = {p: Image.new("RGBA", (W * SS * COLS, H * SS * f0), (0, 0, 0, 0)) for p in piezas}
    vacio = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    for nom, (poses, fps, bucle, act) in an.items():
        act = (act[0] * FR, act[1] * FR) if act else None
        for i, po in enumerate(poses):
            est = hacer_estela(poses[i - 1], po, c) if act and act[0] <= i <= act[1] and i > 0 else None
            base = render(po, c, 0, est)[0]
            pos = ((i % COLS) * W * SS, (filas[nom] + i // COLS) * H * SS)
            for tipo, n in piezas:
                nueva = render(po, dict(c, **{"t_" + tipo: n}), 0, est)[0]
                # solo lo que la pieza cambia y es visible
                cambio = ImageChops.difference(base, nueva).convert("L").point(lambda v: 255 if v else 0)
                cambio = ImageChops.multiply(cambio, nueva.getchannel("A").point(lambda v: 255 if v else 0))
                capas[(tipo, n)].paste(Image.composite(nueva, vacio, cambio), pos)
    for (tipo, n), capa in capas.items():
        capa.save(os.path.join(SAL, "%s_%s%d.png" % (c["id"], tipo, n)))
    print(c["id"], "capas de equipo", len(capas))


def main():
    os.makedirs(SAL, exist_ok=True)
    meta = {"luchadores": {}}
    ruta = os.path.join(SAL, "anims.json")
    if os.path.exists(ruta):
        meta = json.load(open(ruta, encoding="utf-8"))
    meta.update({"celda": [W * SS, H * SS], "origen": [OX * SS, SUELO * SS], "escala": SS, "columnas": COLS})
    for c in LUCHADORES:
        if len([x for x in sys.argv[1:] if not x.startswith("--")]) and c["id"] not in sys.argv[1:]:
            continue
        an = anims(c["arma"] == "tridente", c["escudo"] == "scutum", bool(c.get("doble")))
        filas, f0 = {}, 0
        for nom, v in an.items():
            filas[nom] = f0
            f0 += (len(v[0]) + COLS - 1) // COLS
        info = {}
        for nivel in range(0 if "--equipo" in sys.argv else 3):
            hoja = Image.new("RGBA", (W * SS * COLS, H * SS * f0), (0, 0, 0, 0))
            mascara = hoja.copy() if nivel == 0 else None
            for nom, (poses, fps, bucle, act) in an.items():
                fila = filas[nom]
                act = (act[0] * FR, act[1] * FR) if act else None
                fps *= FR
                segs, segs2 = [], []
                for i, po in enumerate(poses):
                    est = hacer_estela(poses[i - 1], po, c) if act and act[0] <= i <= act[1] and i > 0 else None
                    im, J, mas = render(po, c, nivel, est)
                    pos = ((i % COLS) * W * SS, (fila + i // COLS) * H * SS)
                    hoja.paste(im, pos)
                    if mascara is not None:
                        mascara.paste(mas, pos)
                    segs.append([round(v, 1) for v in (J["a0"][0] - OX, J["a0"][1] - SUELO, J["a1"][0] - OX, J["a1"][1] - SUELO)])
                    segs2.append([round(v, 1) for v in (J["b0"][0] - OX, J["b0"][1] - SUELO, J["b1"][0] - OX, J["b1"][1] - SUELO)])
                info[nom] = {"fila": fila, "n": len(poses), "fps": fps, "bucle": bool(bucle), "arma": segs if act else []}
                if act and c.get("doble"):
                    info[nom]["arma2"] = segs2
                if act:
                    info[nom]["activo"] = list(act)
            hoja.save(os.path.join(SAL, "%s_%d.png" % (c["id"], nivel)))
            if mascara is not None:
                mascara.save(os.path.join(SAL, "%s_mascara.png" % c["id"]))
        if "--equipo" in sys.argv:
            capas_equipo(c, an, filas, f0)
            continue
        meta["luchadores"][c["id"]] = info
        print(c["id"], "hojas")
    json.dump(meta, open(ruta, "w", encoding="utf-8"), separators=(",", ":"))


main()
