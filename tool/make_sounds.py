"""Generates the game's sound effects as 16-bit mono WAVs (no external assets)."""
import math, random, struct, wave

RATE = 22050

def write(path, samples):
    with wave.open(path, 'w') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, s)) * 32767)) for s in samples))

def square(phase): return 1.0 if (phase % 1.0) < 0.5 else -1.0

def sweep(dur, f0, f1, vol=0.35, wave_fn=square):
    n = int(dur * RATE); out = []; phase = 0.0
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        phase += f / RATE
        env = min(1, i / 120) * (1 - t) ** 1.5
        out.append(wave_fn(phase) * env * vol)
    return out

# Jump: quick rising "boing" blip.
write('assets/audio/jump.wav', sweep(0.22, 320, 820))

# Game over: falling tones, then a noisy thud.
random.seed(3)
over = sweep(0.28, 440, 220) + sweep(0.28, 330, 140) + sweep(0.45, 220, 60, vol=0.4)
thud = []
for i in range(int(0.25 * RATE)):
    t = i / (0.25 * RATE)
    thud.append((random.uniform(-1, 1) * 0.5 + math.sin(2 * math.pi * 70 * i / RATE) * 0.6) * (1 - t) ** 2 * 0.5)
write('assets/audio/game_over.wav', over + thud)
