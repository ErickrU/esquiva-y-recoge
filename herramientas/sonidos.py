"""Genera los efectos de sonido y la música (estilo chiptune) del juego como WAV
16-bit mono a 22050 Hz. Sin dependencias externas."""
import math, random, struct, wave, os

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "sonidos")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def nota(n):
    """Nombre tipo 'C5' -> Hz."""
    idx = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[n[0]]
    i = 1
    if n[1] in "#b":
        idx += 1 if n[1] == "#" else -1
        i = 2
    octava = int(n[i:])
    return 440.0 * 2 ** ((idx - 9) / 12 + (octava - 4))

def osc(tipo, fase):
    f = fase % 1.0
    if tipo == "sq":
        return 1.0 if f < 0.5 else -1.0
    if tipo == "sq25":  # pulso 25 %
        return 1.0 if f < 0.25 else -1.0
    if tipo == "tri":
        return 4 * abs(f - 0.5) - 1
    if tipo == "saw":
        return 2 * f - 1
    return math.sin(2 * math.pi * f)

def tono(dur, f0, f1=None, tipo="sq", vol=0.5, ataque=0.004, caida=None, vibrato=0.0):
    """Tono con barrido exponencial f0->f1 y envolvente (ataque + caída exponencial)."""
    n = int(dur * SR)
    f1 = f0 if f1 is None else f1
    out = []
    fase = 0.0
    for i in range(n):
        t = i / SR
        u = i / max(1, n - 1)
        f = f0 * (f1 / f0) ** u
        if vibrato:
            f *= 1 + vibrato * math.sin(2 * math.pi * 6 * t)
        fase += f / SR
        env = min(1.0, t / ataque) if ataque > 0 else 1.0
        if caida:
            env *= math.exp(-t / caida)
        else:
            env *= 1 - u  # lineal hasta 0
        out.append(osc(tipo, fase) * env * vol)
    return out

def ruido(dur, vol=0.4, caida=0.05, suavizado=1):
    n = int(dur * SR)
    out = []
    prev = 0.0
    for i in range(n):
        t = i / SR
        v = random.uniform(-1, 1)
        if suavizado > 1:  # filtro paso bajo tosco
            v = prev + (v - prev) / suavizado
            prev = v
        out.append(v * math.exp(-t / caida) * vol)
    return out

def silencio(dur):
    return [0.0] * int(dur * SR)

def mezclar(*pistas):
    n = max(len(p) for p in pistas)
    out = [0.0] * n
    for p in pistas:
        for i, v in enumerate(p):
            out[i] += v
    return out

def concatenar(*pistas):
    out = []
    for p in pistas:
        out.extend(p)
    return out

def guardar(nombre, muestras, pico=0.85):
    m = max(1e-9, max(abs(v) for v in muestras))
    g = pico / m
    datos = struct.pack("<%dh" % len(muestras), *[int(max(-1, min(1, v * g)) * 32767) for v in muestras])
    with wave.open(f"{OUT}/{nombre}.wav", "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(datos)
    print(f"{nombre}.wav  {len(muestras)/SR:5.2f} s")

# ---------- Efectos ----------
guardar("saltar", tono(0.16, 260, 560, "sq", caida=0.07))
guardar("dash", mezclar(ruido(0.2, 0.5, 0.06, suavizado=3), tono(0.2, 900, 180, "saw", vol=0.35, caida=0.08)))
guardar("aterrizar", mezclar(tono(0.12, 110, 40, "sin", vol=0.9, caida=0.05), ruido(0.04, 0.35, 0.012, suavizado=2)))
guardar("moneda", concatenar(tono(0.06, nota("B5"), tipo="sq", vol=0.45, caida=0.2),
                             tono(0.22, nota("E6"), tipo="sq", vol=0.45, caida=0.09)))
guardar("checkpoint", concatenar(*[tono(0.075, nota(n), tipo="tri", vol=0.6, caida=0.2) for n in ("C5", "E5", "G5")],
                                 tono(0.35, nota("C6"), tipo="tri", vol=0.6, caida=0.14)))
guardar("muerte", mezclar(tono(0.7, 420, 55, "sq", vol=0.5, caida=0.35, vibrato=0.04),
                          concatenar(silencio(0.25), ruido(0.45, 0.35, 0.15, suavizado=2))))
guardar("pisoton", mezclar(tono(0.14, 320, 110, "sq25", vol=0.5, caida=0.06), ruido(0.05, 0.3, 0.015, suavizado=2)))
guardar("level_up", concatenar(*[tono(0.065, nota(n), tipo="sq25", vol=0.5, caida=0.25) for n in ("C5", "E5", "G5", "B5", "C6")],
                               mezclar(tono(0.4, nota("E6"), tipo="sq25", vol=0.4, caida=0.16),
                                       tono(0.4, nota("C6"), tipo="tri", vol=0.4, caida=0.16))))
guardar("victoria", concatenar(*[tono(0.13, nota(n), tipo="sq", vol=0.4, caida=0.3) for n in ("C5", "E5", "G5")],
                               tono(0.26, nota("C6"), tipo="sq", vol=0.4, caida=0.3),
                               tono(0.13, nota("G5"), tipo="sq", vol=0.4, caida=0.3),
                               mezclar(tono(0.7, nota("C6"), tipo="sq", vol=0.35, caida=0.3),
                                       tono(0.7, nota("E6"), tipo="tri", vol=0.35, caida=0.3),
                                       tono(0.7, nota("G6"), tipo="tri", vol=0.25, caida=0.3))))
guardar("click", tono(0.04, 1500, 1200, "sq", vol=0.4, caida=0.015))
guardar("pausa", concatenar(tono(0.07, nota("E5"), tipo="tri", vol=0.5, caida=0.2), tono(0.14, nota("C5"), tipo="tri", vol=0.5, caida=0.08)))
guardar("puerta", mezclar(ruido(0.5, 0.4, 0.2, suavizado=6), tono(0.5, 90, 60, "saw", vol=0.3, caida=0.25)))

# ---------- Música (bucle de 8 compases a 128 BPM) ----------
BPM = 128
CORCHEA = 60.0 / BPM / 2  # duración de una corchea

def voz(secuencia, tipo, vol, caida):
    """secuencia: lista de (nota o None, corcheas)."""
    out = []
    for n, dur in secuencia:
        d = dur * CORCHEA
        if n is None:
            out.extend(silencio(d))
        else:
            out.extend(tono(d, nota(n), tipo=tipo, vol=vol, caida=caida))
    return out

def compas_bajo(raiz, quinta):
    return [(raiz, 1), (None, 1), (quinta, 1), (None, 1), (raiz, 1), (None, 1), (quinta, 1), (raiz, 1)]

bajo = []
for r, q in [("C3", "G3"), ("A2", "E3"), ("F2", "C3"), ("G2", "D3")] * 2:
    bajo += compas_bajo(r, q)

melodia = [
    # compás 1 (C)
    ("E5", 1), ("G5", 1), ("C6", 1), ("G5", 1), ("E5", 1), ("G5", 1), ("A5", 1), ("G5", 1),
    # compás 2 (Am)
    ("A5", 1), ("C6", 1), ("E6", 1), ("C6", 1), ("A5", 1), ("E5", 1), ("A5", 1), ("C6", 1),
    # compás 3 (F)
    ("F5", 1), ("A5", 1), ("C6", 1), ("A5", 1), ("F5", 1), ("A5", 1), ("G5", 1), ("F5", 1),
    # compás 4 (G)
    ("G5", 1), ("B5", 1), ("D6", 1), ("B5", 1), ("G5", 1), ("D6", 1), ("B5", 1), ("G5", 1),
    # compás 5 (C)
    ("C6", 1), ("B5", 1), ("A5", 1), ("G5", 1), ("E5", 1), ("G5", 1), ("C6", 2),
    # compás 6 (Am)
    ("A5", 2), ("E5", 2), ("C6", 2), ("A5", 2),
    # compás 7 (F)
    ("F5", 1), ("G5", 1), ("A5", 1), ("C6", 1), ("A5", 1), ("G5", 1), ("F5", 1), ("E5", 1),
    # compás 8 (G)
    ("D5", 2), ("G5", 2), ("B5", 2), ("D6", 1), ("B5", 1),
]

def bateria(compases=8):
    out = []
    for c in range(compases):
        for corchea in range(8):
            golpe = silencio(CORCHEA)
            if corchea in (0, 4):   # bombo
                golpe = mezclar(golpe, tono(0.09, 120, 45, "sin", vol=0.9, caida=0.04))
            if corchea in (2, 6):   # caja
                golpe = mezclar(golpe, ruido(0.09, 0.35, 0.03, suavizado=2))
            golpe = mezclar(golpe, ruido(0.03, 0.12, 0.01))  # charles en cada corchea
            out.extend(golpe)
    return out

pista_bajo = voz(bajo, "sq", 0.35, 0.12)
pista_melodia = voz(melodia, "tri", 0.55, 0.16)
pista_bateria = bateria()
largo = int(8 * 8 * CORCHEA * SR)  # exactamente 8 compases para que el bucle cierre
musica = mezclar(pista_bajo, pista_melodia, pista_bateria)[:largo]
guardar("musica", musica, pico=0.8)
