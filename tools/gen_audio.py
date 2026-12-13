#!/usr/bin/env python3
"""Genera todos los efectos de sonido y la musica de PUERTO ROJO.
100% sintetizado, sin samples externos. Ejecutar desde la raiz del proyecto.
"""
import math
import os
import random
import struct
import wave

random.seed(7)
RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
os.makedirs(OUT, exist_ok=True)


def write(name, data, rate=RATE, peak=0.92):
    m = max(0.0001, max(abs(x) for x in data))
    g = peak / m
    data = [max(-1.0, min(1.0, x * g)) for x in data]
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(b"".join(struct.pack("<h", int(x * 32767)) for x in data))
    print(f"{name:16s} {len(data)/rate:5.2f}s  {os.path.getsize(os.path.join(OUT,name))//1024} KB")


def noise():
    return random.uniform(-1.0, 1.0)


def lowpass(sig, cutoff, rate=RATE):
    a = math.exp(-2.0 * math.pi * cutoff / rate)
    y = 0.0
    out = []
    for x in sig:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def highpass(sig, cutoff, rate=RATE):
    lp = lowpass(sig, cutoff, rate)
    return [x - y for x, y in zip(sig, lp)]


def loopify(sig, fade=0.15, rate=RATE):
    n = int(fade * rate)
    if n <= 1 or n >= len(sig):
        return sig
    tail = sig[-n:]
    out = sig[:-n]
    for i in range(n):
        w = i / (n - 1)
        out[i] = out[i] * w + tail[i] * (1.0 - w)
    return out


def gun(dur, crack, thump_f, thump_d, body_cut, bright=1.0, rate=RATE):
    n = int(dur * rate)
    burst = [noise() for _ in range(n)]
    burst = lowpass(burst, body_cut, rate)
    out = []
    for i in range(n):
        t = i / rate
        e_crack = math.exp(-t * (28.0 + crack * 70.0))
        e_thump = math.exp(-t * thump_d)
        s = burst[i] * e_crack * 1.8
        s += math.sin(2 * math.pi * thump_f * t * (1.0 - t * 0.35)) * e_thump * 0.9
        # pequeno "click" metalico inicial
        s += math.sin(2 * math.pi * 2400 * t) * math.exp(-t * 180.0) * 0.18 * bright
        out.append(s)
    return out


def make_pistol():
    return gun(0.28, 1.0, 95, 22, 2800)


def make_smg():
    d = gun(0.16, 1.2, 120, 32, 3600)
    return d


def make_shotgun():
    base = gun(0.55, 0.55, 62, 9, 1600)
    extra = lowpass([noise() for _ in range(int(0.5 * RATE))], 900)
    for i in range(len(extra)):
        t = i / RATE
        base[i] += extra[i] * math.exp(-t * 8.0) * 1.2
    return base


def make_rocket():
    n = int(1.0 * RATE)
    out = []
    y = 0.0
    for i in range(n):
        t = i / RATE
        cutoff = 300 + 2200 * min(1.0, t * 5.0)
        a = math.exp(-2 * math.pi * cutoff / RATE)
        y = (1 - a) * noise() + a * y
        env = min(1.0, t * 14.0) * math.exp(-max(0.0, t - 0.25) * 5.0)
        out.append(y * env * 1.5 + math.sin(2 * math.pi * (150 - 90 * t) * t) * env * 0.25)
    return out


def make_explosion():
    n = int(2.2 * RATE)
    out = []
    y = 0.0
    for i in range(n):
        t = i / RATE
        a = math.exp(-2 * math.pi * (220 - min(180, t * 120)) / RATE)
        y = (1 - a) * noise() + a * y
        env = math.exp(-t * 2.2) * (1.0 - math.exp(-t * 90.0))
        crack = math.exp(-t * 26.0) * noise() * 0.5
        sub = math.sin(2 * math.pi * (52 - 18 * min(1.0, t)) * t) * math.exp(-t * 2.6)
        out.append(y * env * 1.7 + crack + sub * 0.9)
    out = lowpass(out, 2600)
    return out


def make_reload():
    n = int(0.75 * RATE)
    out = [0.0] * n
    for at, amp, freq in ((0.02, 1.0, 1800), (0.22, 0.8, 1200), (0.42, 0.9, 2400)):
        start = int(at * RATE)
        for i in range(int(0.09 * RATE)):
            if start + i >= n:
                break
            t = i / RATE
            e = math.exp(-t * 70.0)
            out[start + i] += (noise() * 0.55 + math.sin(2 * math.pi * freq * t) * 0.5) * e * amp
    return out


def make_empty():
    n = int(0.1 * RATE)
    return [noise() * math.exp(-i / RATE * 130) for i in range(n)]


def make_hit():
    n = int(0.12 * RATE)
    return [(noise() * 0.5 + math.sin(2 * math.pi * 1600 * i / RATE) * 0.6) * math.exp(-i / RATE * 70) for i in range(n)]


def make_pickup():
    n = int(0.5 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        f = 660 if t < 0.14 else 990
        e = math.exp(-t * 6)
        out.append((math.sin(2 * math.pi * f * t) * 0.6 + math.sin(2 * math.pi * f * 2 * t) * 0.2) * e)
    return out


def make_hurt():
    n = int(0.35 * RATE)
    out = []
    y = 0
    for i in range(n):
        t = i / RATE
        a = math.exp(-2 * math.pi * 900 / RATE)
        y = (1 - a) * noise() + a * y
        out.append(y * math.exp(-t * 12) * 0.7 + math.sin(2 * math.pi * 70 * t) * math.exp(-t * 14) * 0.8)
    return out


def make_engine():
    n = int(2.0 * RATE)
    out = [0.0] * n
    harmonics = [(40, 0.5), (80, 0.38), (120, 0.22), (160, 0.14), (240, 0.09), (320, 0.05)]
    phases = [random.uniform(0, 6.28) for _ in harmonics]
    for i in range(n):
        t = i / RATE
        s = 0.0
        for (f, a), ph in zip(harmonics, phases):
            s += math.sin(2 * math.pi * f * t + ph) * a
        mod = 0.85 + 0.15 * math.sin(2 * math.pi * 3.0 * t)
        out[i] = s * mod
    grit = lowpass([noise() for _ in range(n)], 500)
    for i in range(n):
        out[i] += grit[i] * 0.25
    return loopify(out, 0.12)


def make_tire():
    n = int(1.6 * RATE)
    s = []
    y = 0
    for i in range(n):
        a = math.exp(-2 * math.pi * (1500 + 500 * math.sin(i / RATE * 9)) / RATE)
        y = (1 - a) * noise() + a * y
        s.append(y * (0.55 + 0.25 * math.sin(2 * math.pi * 7 * i / RATE)))
    return loopify(s, 0.12)


def make_rain():
    n = int(3.0 * RATE)
    s = highpass(lowpass([noise() for _ in range(n)], 6500), 400)
    for i in range(n):
        t = i / RATE
        s[i] *= 0.7 + 0.15 * math.sin(2 * math.pi * 0.4 * t) + 0.1 * math.sin(2 * math.pi * 1.7 * t)
    return loopify(s, 0.2)


def make_siren():
    n = int(4.0 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        f = 780 + 300 * math.sin(2 * math.pi * 0.5 * t)
        s = math.sin(2 * math.pi * f * t + 0.8 * math.sin(2 * math.pi * 4 * t))
        e = 0.55 + 0.45 * math.sin(2 * math.pi * 1.0 * t) ** 2
        out.append(s * e * 0.5)
    return loopify(out, 0.15)


def make_thunder():
    n = int(3.6 * RATE)
    out = []
    y = 0
    for i in range(n):
        t = i / RATE
        a = math.exp(-2 * math.pi * 160 / RATE)
        y = (1 - a) * noise() + a * y
        env = (1 - math.exp(-t * 7)) * math.exp(-t * 0.9)
        crack = noise() * math.exp(-t * 7) * 0.15
        out.append(y * env * 1.4 + crack)
    return lowpass(out, 1200)


def make_crash():
    n = int(0.9 * RATE)
    out = []
    parts = [(180, 0.25), (340, 0.2), (720, 0.15), (1150, 0.12), (1700, 0.08)]
    for i in range(n):
        t = i / RATE
        s = noise() * math.exp(-t * 22) * 0.6
        for f, a in parts:
            s += math.sin(2 * math.pi * f * t + random.uniform(0, 0.1)) * a * math.exp(-t * 9)
        out.append(s)
    return out


def make_ui():
    n = int(0.12 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        out.append(math.sin(2 * math.pi * 880 * t) * math.exp(-t * 35) * 0.7)
    return out


def make_heli():
    n = int(1.2 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        blade = 0.5 + 0.5 * math.sin(2 * math.pi * 12 * t)
        thump = math.sin(2 * math.pi * 36 * t) * 0.5
        out.append((thump + noise() * 0.12) * (0.55 + 0.45 * blade))
    return loopify(out, 0.08)


# ---------------------------------------------------------------- MUSICA
def make_music():
    rate = 22050
    bpm = 100.0
    beat = 60.0 / bpm
    bars = 4
    length = bars * 4 * beat
    n = int(length * rate)
    buf = [0.0] * n
    chords = [
        [57, 60, 64],  # Am
        [53, 57, 60],  # F
        [48, 52, 55],  # C
        [55, 59, 62],  # G
    ]
    roots = [33, 29, 36, 31]  # A1 F1 C2 G1
    arp_shape = [0, 1, 2, 1, 0, 2, 1, 2]

    def midi(m):
        return 440.0 * (2.0 ** ((m - 69) / 12.0))

    def add_note(start, dur, freq, amp, kind="saw", attack=0.005, release=0.08, cutoff=2200):
        s0 = int(start * rate)
        ln = int((dur + release) * rate)
        phase = 0.0
        phase2 = 0.0
        y = 0.0
        a = math.exp(-2 * math.pi * cutoff / rate)
        for k in range(ln):
            t = k / rate
            if t < attack:
                env = t / max(0.0001, attack)
            elif t < dur:
                env = 1.0
            else:
                env = max(0.0, 1.0 - (t - dur) / release)
            env *= 0.8 + 0.2 * math.exp(-t * 2)
            if kind == "saw":
                phase += freq / rate
                phase2 += freq * 1.004 / rate
                v = (2.0 * (phase % 1.0) - 1.0) + (2.0 * (phase2 % 1.0) - 1.0) * 0.5
            elif kind == "square":
                phase += freq / rate
                v = 1.0 if (phase % 1.0) < 0.5 else -1.0
            elif kind == "tri":
                phase += freq / rate
                v = 4.0 * abs((phase % 1.0) - 0.5) - 1.0
            else:
                phase += freq / rate
                v = math.sin(2 * math.pi * phase)
            y = (1 - a) * v + a * y
            idx = (s0 + k) % n
            buf[idx] += y * env * amp

    def kick(start, amp=0.9):
        s0 = int(start * rate)
        ln = int(0.32 * rate)
        ph = 0.0
        for k in range(ln):
            t = k / rate
            f = 120 * math.exp(-t * 22) + 38
            ph += f / rate
            buf[(s0 + k) % n] += math.sin(2 * math.pi * ph) * math.exp(-t * 9) * amp

    def snare(start, amp=0.22):
        s0 = int(start * rate)
        ln = int(0.18 * rate)
        y = 0.0
        for k in range(ln):
            t = k / rate
            a = 0.6
            y = a * y + (1 - a) * noise()
            buf[(s0 + k) % n] += (y * 0.9 + math.sin(2 * math.pi * 190 * t) * 0.5) * math.exp(-t * 22) * amp

    def hat(start, amp=0.06, open_=False):
        s0 = int(start * rate)
        ln = int((0.16 if open_ else 0.045) * rate)
        prev = 0.0
        for k in range(ln):
            t = k / rate
            x = noise()
            hp = x - prev
            prev = x
            buf[(s0 + k) % n] += hp * math.exp(-t * (24 if open_ else 80)) * amp

    for bar, chord in enumerate(chords):
        bar_t = bar * 4 * beat
        root = roots[bar]
        # pad
        for j, note in enumerate(chord):
            add_note(bar_t, 4 * beat * 0.92, midi(note + 12), 0.075, "saw", 0.35, 0.5, 1400)
        # bajo
        for e in range(8):
            st = bar_t + e * beat / 2
            octv = 12 if e in (2, 6) else 0
            add_note(st, beat * 0.42, midi(root + octv), 0.17, "square", 0.004, 0.03, 900)
        # arpegio
        for step in range(16):
            st = bar_t + step * beat / 4
            note = chord[arp_shape[step % len(arp_shape)]] + 24
            add_note(st, beat * 0.23, midi(note), 0.048, "tri", 0.002, 0.04, 4200)
        # bateria
        for b in range(4):
            kick(bar_t + b * beat)
            if b in (1, 3):
                snare(bar_t + b * beat)
            hat(bar_t + b * beat)
            hat(bar_t + b * beat + beat / 2, amp=0.045)
            hat(bar_t + b * beat + beat / 4, amp=0.03)
            hat(bar_t + b * beat + beat * 0.75, amp=0.03)

    # eco simple para dar espacio
    echo = [0.0] * n
    d = int(beat * 0.75 * rate)
    for i in range(n):
        echo[i] = buf[i] + (buf[(i - d) % n] * 0.14 if i >= 0 else 0.0)
    out = lowpass(echo, 5200, rate)
    # compresor suave / limitador
    out = [math.tanh(x * 1.8) * 0.75 for x in out]
    return out, rate


if __name__ == "__main__":
    write("pistol.wav", make_pistol())
    write("smg.wav", make_smg())
    write("shotgun.wav", make_shotgun())
    write("rocket.wav", make_rocket())
    write("explosion.wav", make_explosion())
    write("reload.wav", make_reload())
    write("empty.wav", make_empty())
    write("hit.wav", make_hit())
    write("pickup.wav", make_pickup())
    write("hurt.wav", make_hurt())
    write("engine.wav", make_engine())
    write("tire.wav", make_tire())
    write("rain.wav", make_rain())
    write("siren.wav", make_siren())
    write("thunder.wav", make_thunder())
    write("crash.wav", make_crash())
    write("ui.wav", make_ui())
    write("heli.wav", make_heli())
    music, rate = make_music()
    write("music.wav", music, rate, peak=0.8)
