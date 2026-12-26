"""Builds assets/recap/sounds: trims and levels the downloaded CC0 sounds and
synthesises the rest. Needs numpy and soundfile.

    python3 tool/recap_sounds.py <downloads folder>

The folder holds the unzipped packs listed in SOUND_CREDITS.md, as
rpg/, interface/, steps/ and fant/. Volumes and ducking are edited by hand in
recap_sounds.json: only its "sounds" list is rewritten."""

import json
import os
import sys

import numpy as np
import soundfile as sf

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'recap', 'sounds')
DOWNLOADS = sys.argv[1]
rng = np.random.default_rng(2026)


def time(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def read(path):
    data, rate = sf.read(os.path.join(DOWNLOADS, path), always_2d=True)
    mono = data.mean(axis=1)
    at = np.arange(0, len(mono), rate / RATE)
    return np.interp(at, np.arange(len(mono)), mono)


def band(x, low=0, high=RATE / 2):
    """A soft-edged band filter. It wraps, so a loop stays a loop."""
    spectrum = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    gain = 1 / (1 + (f / high) ** 4)
    if low > 0:
        gain *= 1 - 1 / (1 + (f / low) ** 4)
    return np.fft.irfft(spectrum * gain, len(x))


def noise(n, low=0, high=RATE / 2):
    x = band(rng.standard_normal(n), low, high)
    return x / np.abs(x).max()


def trim(x):
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.03)[0]
    return x[max(0, loud[0] - 20):loud[-1] + 200]


def fade(x, start=0.004, end=0.03):
    x = x.copy()
    a, b = int(start * RATE), min(len(x), int(end * RATE))
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    return x


def level(x, loudness, peak=0.7):
    """To one loudness over the part that can be heard, never above [peak]."""
    heard = x[np.abs(x) > np.abs(x).max() * 0.08]
    x = x * (loudness / np.sqrt(np.mean(heard ** 2)))
    top = np.abs(x).max()
    return x * (peak / top) if top > peak else x


written = []


def save(name, x, loop=False, loudness=0.14):
    if loop:
        x = level(x, 0.11, 0.6)
        file = name + '.ogg'
        sf.write(os.path.join(OUT, file), x, RATE, format='OGG',
                 subtype='VORBIS')
    else:
        x = level(fade(trim(x)), loudness)
        file = name + '.wav'
        sf.write(os.path.join(OUT, file), x, RATE, subtype='PCM_16')
    written.append(file)
    return file, round(len(x) / RATE, 2)


# Notes and voices.

def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def tone(midi, seconds, decay, partials=((1, 1),), attack=0.008):
    t = time(seconds)
    x = sum(a * np.sin(2 * np.pi * hz(midi) * m * t) * np.exp(-t / (decay / m ** 0.5))
            for m, a in partials)
    a = int(attack * RATE)
    x[:a] *= np.linspace(0, 1, a)
    return x


BELL = ((1, 1), (2, 0.28), (3, 0.08))
PIXEL = ((1, 1), (3, 0.16), (5, 0.05))
WOOD = ((1, 1), (2.76, 0.18))


def mix(*parts, length=None):
    """Each part is (start seconds, samples, gain)."""
    n = length or max(int(at * RATE) + len(x) for at, x, _ in parts)
    out = np.zeros(n)
    for at, x, gain in parts:
        i = int(at * RATE)
        x = x[:n - i]
        out[i:i + len(x)] += x * gain
    return out


def sweep(seconds, start, end, shape=None):
    t = time(seconds)
    f = start * (end / start) ** (t / seconds)
    x = np.sin(2 * np.pi * np.cumsum(f) / RATE)
    return x * (np.sin(np.pi * t / seconds) if shape is None else shape(t))


def swell(x, rise=0.5, power=1.5):
    p = np.linspace(0, 1, len(x))
    return x * np.where(p < rise, p / rise, (1 - p) / (1 - rise)) ** power


def echo(x, gap=0.11, times=3, keep=0.38):
    return mix(*[(i * gap, band(x, high=3500 / (i + 1)) if i else x, keep ** i)
                 for i in range(times + 1)])


def loop(seconds, bed, events=()):
    """Events that run off the end come back at the start."""
    out = bed.copy()
    for at, x, gain in events:
        i = (np.arange(len(x)) + int(at * RATE)) % len(out)
        np.add.at(out, i, x * gain)
    return out


def wave(n, cycles, depth, phase=0.0):
    """A slow swell that meets itself at the loop's end."""
    return 1 - depth + depth * (0.5 + 0.5 * np.sin(
        2 * np.pi * cycles * np.arange(n) / n + phase))


# Weather and surroundings.

def snow():
    n = 8 * RATE
    low = noise(n, 150, 500) * wave(n, 2, 0.6)
    high = noise(n, 600, 1100) * wave(n, 3, 0.8, 2)
    return low + high * 0.3


def rain():
    n = 6 * RATE
    bed = noise(n, 500, 4200) * 0.55
    drops = []
    for _ in range(420):
        d = noise(int(0.012 * RATE), 1200, 4500)
        drops.append((rng.uniform(0, 6), d * np.exp(-np.linspace(0, 6, len(d))),
                      rng.uniform(0.15, 0.55)))
    return loop(6, bed, drops)


def autumn():
    n = 8 * RATE
    bed = noise(n, 200, 900) * wave(n, 2, 0.55)
    leaves = []
    for start in (0.9, 3.6, 6.1):
        for _ in range(14):
            c = noise(int(0.025 * RATE), 1800, 4800)
            leaves.append((start + rng.uniform(0, 0.7), swell(c, 0.2),
                           rng.uniform(0.08, 0.3)))
    return loop(8, bed, leaves)


def breeze():
    n = 12 * RATE
    bed = noise(n, 180, 750) * wave(n, 3, 0.45)
    chirps = []
    for start, pitch in ((2.2, 2300), (8.4, 2000)):
        for i, (a, b) in enumerate(((1.0, 1.25), (1.2, 0.95))):
            chirps.append((start + i * 0.17,
                           sweep(0.11, pitch * a, pitch * b), 0.13))
    return loop(12, bed, chirps)


def night():
    n = 8 * RATE
    bed = noise(n, 120, 400) * 0.25
    crickets = []
    for start in np.arange(0.3, 8, 1.33):
        for i in range(4):
            t = time(0.028)
            crickets.append((start + i * 0.047,
                             np.sin(2 * np.pi * 3900 * t) * np.sin(np.pi * t / 0.028),
                             0.11))
    return loop(8, bed, crickets)


# Small moments, items and the chime.

def chime(partials, notes, gap, ring):
    return mix(*[(i * gap, tone(n, ring if i == len(notes) - 1 else 0.45,
                                ring / 3 if i == len(notes) - 1 else 0.13,
                                partials, 0.012), 0.8 + 0.07 * i)
                 for i, n in enumerate(notes)])


def whoosh(seconds, low, high):
    return swell(noise(int(seconds * RATE), low, high), 0.55, 1.8)


def whirr():
    t = time(1.5)
    body = np.sin(2 * np.pi * np.cumsum(150 + 60 * np.abs(np.sin(2 * np.pi * t / 1.6))) / RATE)
    body = body + noise(len(t), 250, 900) * 0.5
    return swell(body * (0.65 + 0.35 * np.sin(2 * np.pi * 26 * t)), 0.4, 1)


def whistle():
    t = time(0.55)
    f = 1350 + 25 * np.sin(2 * np.pi * 17 * t)
    x = np.sin(2 * np.pi * np.cumsum(f) / RATE) + noise(len(t), 1100, 1800) * 0.25
    env = np.minimum(1, t / 0.09) * np.minimum(1, (0.55 - t) / 0.18)
    return x * env


def zap():
    t = time(0.6)
    x = tone(62, 0.6, 0.5, PIXEL) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 23 * t)))
    return band(x + noise(len(t), 900, 2500) * 0.12 * np.exp(-t / 0.15), high=1800)


def thud():
    t = time(0.22)
    low = sweep(0.22, 190, 80, lambda t: np.exp(-t / 0.06))
    return low + noise(len(t), 100, 700) * np.exp(-t / 0.018) * 0.5


def rings():
    bell = tone(76, 0.45, 0.2, BELL) * (0.7 + 0.3 * np.sin(2 * np.pi * 21 * time(0.45)))
    return mix((0, bell, 1), (0.5, bell, 0.9))


def flame():
    t = time(0.9)
    catch = whoosh(0.9, 150, 1100)
    crackle = np.zeros(len(t))
    for at in rng.uniform(0.15, 0.75, 16):
        c = noise(int(0.008 * RATE), 700, 2600) * np.exp(-np.linspace(0, 5, int(0.008 * RATE)))
        i = int(at * RATE)
        crackle[i:i + len(c)] += c * rng.uniform(0.2, 0.55)
    return catch + crackle


def pour():
    n = int(1.3 * RATE)
    stream = noise(n, 700, 3200) * (0.7 + 0.3 * np.abs(noise(n, high=14)))
    bubbles = [(at, sweep(0.05, f, f * 1.5), 0.25) for at, f in
               zip(rng.uniform(0.05, 1.15, 14), rng.uniform(450, 900, 14))]
    return swell(mix((0, stream, 0.6), *bubbles, length=n), 0.2, 0.7)


def pop(start, end, seconds=0.09):
    return sweep(seconds, start, end,
                 lambda t: np.minimum(1, t / 0.008) * np.exp(-t / (seconds / 3)))


def shimmer():
    return mix(*[(i * 0.07, tone(n, 0.45, 0.14, ((1, 1), (2, 0.1))), 0.7)
                 for i, n in enumerate((84, 88, 91, 96))])


def warm(a, b):
    return mix((0, tone(a, 0.5, 0.2, BELL, 0.03), 1),
               (0.16, tone(b, 0.7, 0.3, BELL, 0.03), 0.9))


def soft_step(body, hiss, seconds=0.11):
    t = time(seconds)
    return (noise(len(t), 80, body) * np.exp(-t / 0.025)
            + noise(len(t), 600, 2600) * np.exp(-t / 0.014) * hiss)


def main():
    os.makedirs(OUT, exist_ok=True)
    sounds = []

    def add(id, name, group, a, b=None, loops=False):
        options = {'A': a}
        if b:
            options['B'] = b
        sounds.append({'id': id, 'name': name, 'group': group, 'loop': loops,
                       'options': options})

    def files(stem, takes, loudness=0.12):
        done = [save(f'{stem}_{i + 1}', x, loudness=loudness)
                for i, x in enumerate(takes)]
        return {'files': [f for f, _ in done], 'seconds': max(s for _, s in done)}

    def one(stem, x, loudness=0.14, loops=False):
        file, seconds = save(stem, x, loop=loops, loudness=loudness)
        return {'files': [file], 'seconds': seconds}

    # Footsteps.
    fant = 'fant/Fantozzi-footsteps/ogg/Fantozzi-'
    soil = [band(read(f'{fant}{s}.ogg'), 70, 3200)
            for s in ('SandL1', 'SandR1', 'SandL2', 'SandR2')]
    stone = [band(read(f'{fant}{s}.ogg'), 70, 3600)
             for s in ('StoneL1', 'StoneR1', 'StoneL2', 'StoneR2')]
    wood = [band(read(f'steps/wood0{i}.ogg'), 70, 3200) for i in (1, 2, 3)]
    mud = band(read('steps/mud02.ogg'), 200, 3000)
    wet = [mix((0, x, 1), (0.01, mud / np.abs(mud).max() * np.abs(x).max(), 0.45))
           for x in soil[:3]]
    add('step_soil', 'Footsteps: soil and grass', 'steps',
        files('step_soil', soil),
        files('step_soil_b', [soft_step(700, 0.35) for _ in range(4)]))
    add('step_stone', 'Footsteps: stone road', 'steps',
        files('step_stone', stone),
        files('step_stone_b', [band(read(f'rpg/OGG/footstep0{i}.ogg'), 80, 3200)
                               for i in (4, 5, 6, 9)]))
    add('step_wood', 'Footsteps: wooden bridge', 'steps',
        files('step_wood', wood))
    add('step_wet', 'Footsteps: wet ground in rain', 'steps',
        files('step_wet', wet))
    add('step_echo', 'Footsteps: tunnel', 'steps',
        files('step_echo', [echo(x) for x in stone[:3]]))

    # Weather.
    for id, name, make in (
            ('amb_snow', 'Snow: winter wind', snow),
            ('amb_rain', 'Rain', rain),
            ('amb_autumn', 'Autumn: breeze and dry leaves', autumn),
            ('amb_breeze', 'Sunny and spring: breeze and a bird', breeze),
            ('amb_night', 'Night: crickets', night)):
        add(id, name, 'weather', one(id, make(), loops=True), loops=True)

    # Items.
    add('item_pop', 'Item pickup pop', 'item',
        one('item_pop', pop(420, 900)),
        one('item_pop_b', band(read('interface/Audio/drop_001.ogg'), high=3500)))
    add('chime', 'Achievement chime', 'chime',
        one('chime', chime(BELL, (67, 72, 76, 79), 0.11, 0.7), 0.16),
        one('chime_b', chime(PIXEL, (72, 76, 79, 84), 0.09, 0.7), 0.14))
    add('chime_ending', 'Ending chime', 'chime',
        one('chime_ending', chime(BELL, (67, 72, 76, 79, 76, 84), 0.14, 1.3), 0.16))
    for id, name, x in (
            ('rocket', 'Rocket: whoosh', whoosh(0.8, 200, 1800)),
            ('yoyo', 'Yo-yo: whirr', whirr()),
            ('whistle', 'Whistle: one short blow', whistle()),
            ('bolt', 'Bolt: soft zap', zap()),
            ('dart', 'Bullseye: soft thud', thud()),
            ('clock', 'Alarm clock: two rings', rings()),
            ('flame', 'Torch: flame catching', flame()),
            ('water', 'Watering can: pour', pour()),
            ('sprout', 'Tree grows: small pop', pop(300, 620, 0.12)),
            ('crown', 'Crown: shimmer', shimmer()),
            ('trophy', 'Trophy: raised', warm(72, 79)),
            ('heart', 'Plaster heart: warm hug', warm(64, 71))):
        add(id, name, 'item', one(id, x, 0.11))
    add('backpack', 'Backpack: rustle', 'item',
        one('backpack', band(read('rpg/OGG/cloth1.ogg'), 100, 3500), 0.11),
        one('backpack_b', band(read('rpg/OGG/cloth2.ogg'), 100, 3500), 0.11))

    # Small moments.
    add('walk_click', "Let's walk: click", 'moment',
        one('walk_click', tone(79, 0.09, 0.02, WOOD, 0.003)),
        one('walk_click_b', band(read('interface/Audio/click_002.ogg'), high=4000)))
    add('walk_whoosh', "Let's walk: screen opening", 'moment',
        one('walk_whoosh', whoosh(1.0, 90, 600)))
    add('number', 'A number lands', 'moment',
        one('number', tone(55, 0.6, 0.18, BELL, 0.02)),
        one('number_b', tone(60, 0.5, 0.12, WOOD, 0.01)))
    add('hop', 'Cloud jump: hop', 'moment',
        one('hop', sweep(0.16, 260, 520), 0.11))
    add('puff', 'Cloud jump: puffy landing', 'moment',
        one('puff', swell(noise(int(0.28 * RATE), 150, 900), 0.12, 2), 0.11))

    path = os.path.join(OUT, 'recap_sounds.json')
    settings = {}
    if os.path.exists(path):
        with open(path) as f:
            settings = json.load(f)
    settings.setdefault('volumes', {'weather': 0.15, 'steps': 0.25, 'moment': 0.35,
                                    'item': 0.45, 'chime': 0.6, 'music': 0.3})
    # The weather's volume while an item card is open, as a share of its own.
    settings.setdefault('cardWeather', 0.3)
    settings.setdefault('duck', {'to': 0.5, 'stepsTo': 0.6, 'down': 0.15, 'up': 0.6})
    settings.setdefault('crossfade', 1.5)
    settings.setdefault('maxVoices', 4)
    # Semitones up for each new item's chime; it stays at the last.
    settings.setdefault('chimeSteps', [0, 2, 4, 5, 7, 9, 11, 12])
    settings['sounds'] = sounds
    with open(path, 'w') as f:
        json.dump(settings, f, indent=1)

    total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT))
    print(len(written), 'files,', total // 1024, 'KB')


main()
