"""Sandbox only. Synthesises the key click: a soft plastic tick over a short
low knock, 45 ms. Run: python3 tool/recap_key_click.py"""
import math, os, random, struct, wave

RATE, LENGTH = 44100, 0.045
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "assets/recap/recap_key_click.wav")

random.seed(7)
low = band = 0.0
samples = []
for i in range(int(RATE * LENGTH)):
    t = i / RATE
    attack = min(1.0, t / 0.0006)
    noise = random.uniform(-1, 1)
    low += 0.35 * (noise - low)        # takes the hiss off
    band += 0.08 * (low - band)
    tick = (low - band) * math.exp(-t / 0.0022)
    knock = math.sin(2 * math.pi * (190 - 900 * t) * t) * math.exp(-t / 0.009)
    plastic = math.sin(2 * math.pi * 1700 * t) * math.exp(-t / 0.0028)
    samples.append(attack * (0.75 * tick + 0.55 * knock + 0.18 * plastic))

fade = int(RATE * 0.006)
for i in range(fade):
    samples[-1 - i] *= i / fade
peak = max(map(abs, samples))
with wave.open(OUT, "wb") as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(RATE)
    f.writeframes(b"".join(struct.pack("<h", int(s / peak * 0.5 * 32767))
                           for s in samples))
