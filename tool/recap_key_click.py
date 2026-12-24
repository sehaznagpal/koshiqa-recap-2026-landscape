"""Sandbox only. Synthesises the button clicks: a soft, low plastic "tock" on
press and a lighter tick on release, the O button a little deeper.
Run: python3 tool/recap_key_click.py"""
import math, os, random, struct, wave

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets/recap")


def click(name, length, pitch, decay, knock, noise, level):
    random.seed(7)
    low = band = 0.0
    samples = []
    for i in range(int(RATE * length)):
        t = i / RATE
        low += 0.3 * (random.uniform(-1, 1) - low)  # takes the hiss off
        band += 0.07 * (low - band)
        body = math.sin(2 * math.pi * pitch * (1 - 8 * t) * t)
        samples.append(min(1.0, t / 0.0006) *
                       (noise * (low - band) * math.exp(-t / 0.002) +
                        knock * body * math.exp(-t / decay)))
    fade = int(RATE * 0.005)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    peak = max(map(abs, samples))
    with wave.open(os.path.join(OUT, f"recap_{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s / peak * level * 32767))
                               for s in samples))


click("press", 0.040, 190, 0.009, 0.8, 0.9, 0.55)
click("release", 0.022, 330, 0.004, 0.3, 1.0, 0.25)
click("press_o", 0.044, 145, 0.011, 0.9, 0.8, 0.55)
click("release_o", 0.024, 260, 0.0045, 0.35, 1.0, 0.25)
# Torty's typing, far quieter than the buttons.
click("tick", 0.012, 520, 0.0025, 0.6, 0.6, 0.1)
