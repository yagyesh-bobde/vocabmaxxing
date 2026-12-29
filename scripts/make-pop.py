"""Makes Pop.wav: a soft bubble pop. A round tone slides up fast and fades out."""
import math, os, random, struct, wave

OUTPUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Resources", "Pop.wav")
RATE, LENGTH = 44100, 0.22
random.seed(4)
samples, phase, noise = [], 0.0, 0.0
for i in range(int(RATE * LENGTH)):
    t = i / RATE
    freq = 360 + 520 * (1 - math.exp(-t / 0.022))            # slides 360 -> 880 Hz
    phase += 2 * math.pi * freq / RATE
    body = math.sin(phase) * math.exp(-t / 0.030)             # the pop
    ring = 0.16 * math.sin(phase) * math.exp(-t / 0.075)      # short soft tail
    warm = 0.12 * math.sin(2 * phase) * math.exp(-t / 0.016)
    noise += 0.25 * (random.uniform(-1, 1) - noise)           # muffled tick at the start
    tick = 0.22 * noise * math.exp(-t / 0.003)
    attack = 0.5 - 0.5 * math.cos(math.pi * min(t / 0.003, 1))
    release = min((LENGTH - t) / 0.02, 1)
    samples.append((body + ring + warm + tick) * attack * release)
peak = max(map(abs, samples))
with wave.open(OUTPUT, "wb") as out:
    out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
    out.writeframes(b"".join(struct.pack("<h", round(s / peak * 0.8 * 32767)) for s in samples))
