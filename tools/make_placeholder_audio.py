"""Synthesizes placeholder sound effects and music loops (chiptune style).

Run from the project folder:  python tools/make_placeholder_audio.py
Writes audio/sfx/*.wav and audio/music/*.wav. Replace any file with a better
one of the same name (from jsfxr, Bosca Ceoil, ...) and the game uses that.
Only the Python standard library is needed.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
random.seed(7)


def save(path, samples, peak=0.8):
    top = max(1e-9, max(abs(s) for s in samples))
    scale = peak / top if top > peak else 1.0
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples))
    print(path, "%.2fs" % (len(samples) / RATE))


def osc(kind, phase):
    """One cycle of a waveform; phase is in cycles."""
    p = phase % 1.0
    if kind == "square":
        return 1.0 if p < 0.5 else -1.0
    if kind == "pulse":
        return 1.0 if p < 0.25 else -1.0
    if kind == "saw":
        return 2.0 * p - 1.0
    if kind == "tri":
        return 4.0 * abs(p - 0.5) - 1.0
    return math.sin(2.0 * math.pi * p)


def tone(kind, f0, f1, seconds, attack=0.005, decay=None, volume=1.0, vibrato=0.0, curve=1.0):
    """A note sliding from f0 to f1 Hz, with a fade in and a fade out."""
    n = int(seconds * RATE)
    decay = seconds if decay is None else decay
    out = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        x = (i / max(1, n - 1)) ** curve
        f = f0 + (f1 - f0) * x
        if vibrato:
            f *= 1.0 + vibrato * math.sin(2.0 * math.pi * 7.0 * t)
        phase += f / RATE
        env = min(1.0, t / attack) * max(0.0, 1.0 - t / decay) ** 1.5
        out.append(osc(kind, phase) * env * volume)
    return out


def noise(seconds, attack=0.002, decay=None, volume=1.0, hold=1):
    """Noise burst. A larger hold repeats each random value: lower, crunchier."""
    n = int(seconds * RATE)
    decay = seconds if decay is None else decay
    out = []
    value = 0.0
    for i in range(n):
        if i % hold == 0:
            value = random.uniform(-1.0, 1.0)
        t = i / RATE
        out.append(value * min(1.0, t / attack) * max(0.0, 1.0 - t / decay) ** 2 * volume)
    return out


def mix(*parts):
    """Layers sounds that each may start later: mix(a, (0.1, b))."""
    placed = [(0.0, p) if isinstance(p, list) else p for p in parts]
    length = max(int(start * RATE) + len(s) for start, s in placed)
    out = [0.0] * length
    for start, s in placed:
        offset = int(start * RATE)
        for i, v in enumerate(s):
            out[offset + i] += v
    return out


def chain(*parts):
    out = []
    for p in parts:
        out += p
    return out


NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(name):
    """'A4' -> 440.0"""
    return 440.0 * 2.0 ** ((NOTE[name[:-1]] + 12 * (int(name[-1]) - 4) - 9) / 12.0)


def make_sfx(folder):
    s = {}
    s["slash"] = mix(noise(0.12, decay=0.12, volume=0.7, hold=2), tone("saw", 900, 250, 0.1, volume=0.3))
    s["power_slash"] = mix(noise(0.3, decay=0.3, volume=0.7, hold=3), tone("saw", 300, 1100, 0.14, volume=0.4),
                           (0.12, tone("square", 700, 120, 0.2, volume=0.3)))
    s["enemy_hit"] = mix(noise(0.07, volume=0.6, hold=4), tone("square", 320, 140, 0.08, volume=0.5))
    s["enemy_die"] = mix(noise(0.25, volume=0.5, hold=6), tone("square", 420, 60, 0.28, volume=0.5))
    s["player_hurt"] = mix(noise(0.1, volume=0.5, hold=5), tone("saw", 260, 90, 0.2, volume=0.6))
    s["player_die"] = chain(tone("square", 392, 370, 0.16), tone("square", 311, 294, 0.16), tone("square", 233, 110, 0.6, vibrato=0.03))
    s["pickup_coin"] = chain(tone("pulse", hz("B5"), hz("B5"), 0.05, volume=0.6), tone("pulse", hz("E6"), hz("E6"), 0.16, volume=0.6))
    s["pickup_potion"] = tone("tri", 500, 1000, 0.16, volume=0.8)
    s["drink"] = chain(tone("sine", 300, 500, 0.07), tone("sine", 350, 600, 0.07), tone("sine", 420, 760, 0.12))
    s["level_up"] = chain(*[tone("pulse", hz(n), hz(n), 0.09, decay=0.2, volume=0.6) for n in ("C5", "E5", "G5", "C6")],
                          tone("pulse", hz("E6"), hz("E6"), 0.35, volume=0.6, vibrato=0.01))
    s["door_lock"] = mix(noise(0.08, volume=0.6, hold=8), tone("square", 140, 70, 0.14, volume=0.6),
                         (0.09, tone("square", 110, 55, 0.16, volume=0.6)))
    s["door_unlock"] = chain(tone("tri", hz("G4"), hz("G4"), 0.07), tone("tri", hz("C5"), hz("C5"), 0.07), tone("tri", hz("E5"), hz("E5"), 0.2))
    s["chest_open"] = mix(noise(0.1, volume=0.4, hold=6), chain(*[tone("pulse", hz(n), hz(n), 0.07, decay=0.15, volume=0.5)
                          for n in ("G4", "B4", "D5", "G5")], tone("pulse", hz("B5"), hz("B5"), 0.3, volume=0.5)))
    s["buy"] = chain(tone("pulse", hz("E5"), hz("E5"), 0.06, volume=0.6), tone("pulse", hz("A5"), hz("A5"), 0.06, volume=0.6),
                     tone("pulse", hz("C#6"), hz("C#6"), 0.2, volume=0.6))
    s["deny"] = chain(tone("square", 160, 150, 0.09, volume=0.6), noise(0.03, volume=0.0), tone("square", 120, 110, 0.16, volume=0.6))
    s["boss_roar"] = mix(tone("saw", 90, 45, 0.9, attack=0.08, vibrato=0.06), noise(0.9, attack=0.1, volume=0.5, hold=10))
    s["boss_slam"] = mix(noise(0.35, volume=0.9, hold=9), tone("sine", 120, 35, 0.4))
    s["boss_charge"] = mix(tone("saw", 70, 240, 0.5, attack=0.2, decay=0.6, volume=0.7), noise(0.5, attack=0.3, decay=0.6, volume=0.4, hold=5))
    s["stairs"] = chain(*[tone("tri", hz(n), hz(n), 0.1, decay=0.2) for n in ("E5", "C5", "A4", "E4")], tone("tri", hz("A3"), hz("A3"), 0.3))
    s["ui_move"] = tone("pulse", 660, 660, 0.03, volume=0.35)
    s["ui_click"] = chain(tone("pulse", 520, 520, 0.03, volume=0.5), tone("pulse", 780, 780, 0.06, volume=0.5))
    s["victory"] = chain(*[tone("pulse", hz(n), hz(n), d, decay=d * 1.6, volume=0.6) for n, d in
                           (("C5", 0.12), ("C5", 0.12), ("C5", 0.12), ("E5", 0.3), ("D5", 0.3), ("G5", 0.2), ("E5", 0.2))],
                         mix(tone("pulse", hz("C6"), hz("C6"), 0.9, volume=0.5, vibrato=0.01), tone("tri", hz("C4"), hz("C4"), 0.9, volume=0.5)))
    s["game_over"] = chain(*[tone("tri", hz(n), hz(n), 0.28, decay=0.5) for n in ("A4", "F4", "D4")],
                           tone("tri", hz("A3"), hz("A3") * 0.97, 1.0, vibrato=0.02))
    s["dash"] = mix(noise(0.14, attack=0.01, volume=0.5, hold=2), tone("sine", 500, 900, 0.12, volume=0.3))
    s["spikes"] = mix(noise(0.05, volume=0.5, hold=2), tone("square", 900, 380, 0.07, volume=0.35))
    s["prop_break"] = mix(noise(0.22, volume=0.8, hold=7), tone("square", 180, 70, 0.12, volume=0.4), (0.06, noise(0.12, volume=0.4, hold=3)))
    s["relic"] = chain(*[tone("tri", hz(n), hz(n), 0.08, decay=0.25, volume=0.6) for n in ("E5", "G#5", "B5", "E6")],
                       mix(tone("tri", hz("G#6"), hz("G#6"), 0.6, volume=0.5, vibrato=0.008), tone("sine", hz("E5"), hz("E5"), 0.6, volume=0.4)))
    s["throw"] = mix(noise(0.09, attack=0.01, volume=0.35, hold=2), tone("tri", 700, 380, 0.1, volume=0.4))
    for name, samples in s.items():
        save(os.path.join(folder, name + ".wav"), samples, 0.7)


def make_loop(path, bpm, bars, chords, melody, bass_kind="tri", lead_kind="pulse", drums=True, swing_bass=False):
    """A looping tune. chords: one list of note names per bar (lowest first).
    melody: per bar, eight entries, one per eighth note (a note name or None to rest/hold)."""
    eighth = 60.0 / bpm / 2.0
    total = int(bars * 8 * eighth * RATE)
    out = [0.0] * total

    def put(start, samples):
        offset = int(start * RATE)
        for i, v in enumerate(samples):
            out[(offset + i) % total] += v          # tails wrap round, so the loop has no seam

    for bar in range(bars):
        chord = chords[bar % len(chords)]
        root = hz(chord[0]) / 2.0
        for step in range(8):
            t = (bar * 8 + step) * eighth
            # bass: root on the beat, fifth or octave between
            if step % 2 == 0 or swing_bass:
                f = root if step % 4 != 2 else root * 1.5
                put(t, tone(bass_kind, f, f, eighth * 1.6, decay=eighth * 1.6, volume=0.5))
            # arpeggio through the chord
            f = hz(chord[step % len(chord)])
            put(t, tone("tri", f, f, eighth * 0.9, decay=eighth, volume=0.16))
            note = melody[bar % len(melody)][step]
            if note:
                f = hz(note)
                put(t, tone(lead_kind, f, f, eighth * 1.8, decay=eighth * 2.2, volume=0.22, vibrato=0.004))
            if drums:
                if step % 4 == 0:
                    put(t, mix(tone("sine", 130, 40, 0.12, volume=0.6), noise(0.03, volume=0.2, hold=6)))
                if step % 4 == 2:
                    put(t, noise(0.1, volume=0.3, hold=3))
                put(t, noise(0.025, volume=0.1))
    save(path, out, 0.6)


def make_music(folder):
    _ = None
    make_loop(os.path.join(folder, "title.wav"), bpm=84, bars=8, drums=False,
              chords=[["A3", "C4", "E4", "A4"], ["F3", "A3", "C4", "F4"], ["C3", "E3", "G3", "C4"], ["G3", "B3", "D4", "G4"]],
              melody=[["E5", _, _, "C5", _, _, "A4", _], ["A4", _, "C5", _, "F5", _, _, _],
                      ["E5", _, _, "G5", _, _, "E5", _], ["D5", _, "B4", _, "D5", _, _, _]])
    make_loop(os.path.join(folder, "dungeon.wav"), bpm=112, bars=8,
              chords=[["A3", "C4", "E4"], ["A3", "C4", "E4"], ["F3", "A3", "C4"], ["G3", "B3", "D4"],
                      ["A3", "C4", "E4"], ["D3", "F3", "A3"], ["E3", "G#3", "B3"], ["E3", "G#3", "B3"]],
              melody=[["A4", _, "C5", "E5", _, "D5", "C5", _], [_, "A4", _, "B4", "C5", _, "A4", _],
                      ["F4", _, "A4", "C5", _, "A4", "F4", _], ["G4", _, "B4", "D5", _, "B4", "G4", _],
                      ["A4", _, "C5", "E5", _, "G5", "E5", _], ["F5", _, "E5", "D5", _, "A4", _, _],
                      ["E5", _, "D5", "B4", _, "G#4", _, _], ["B4", _, "E5", _, "G#4", _, "B4", _]])
    make_loop(os.path.join(folder, "boss.wav"), bpm=150, bars=8, bass_kind="saw", lead_kind="square", swing_bass=True,
              chords=[["E3", "G3", "B3"], ["E3", "G3", "B3"], ["C3", "E3", "G3"], ["D3", "F#3", "A3"],
                      ["E3", "G3", "B3"], ["E3", "G3", "B3"], ["A3", "C4", "E4"], ["B3", "D#4", "F#4"]],
              melody=[["E5", "E5", _, "G5", _, "E5", "B4", _], ["E5", "E5", _, "A5", _, "G5", "E5", _],
                      ["C5", "C5", _, "E5", _, "G5", "E5", _], ["D5", "D5", _, "F#5", _, "A5", "F#5", _],
                      ["E5", "E5", _, "G5", _, "B5", "G5", _], ["E5", _, "D5", "E5", _, "G5", _, "B4"],
                      ["A5", _, "G5", "E5", _, "C5", "E5", _], ["B5", _, "A5", "F#5", _, "D#5", "B4", _]])


# The dungeon is cut into sections, each with its own tune. Section 1 is
# dungeon.wav above; these are sections 2 to 10. A tune is a tempo, a chord
# progression (one chord per bar), the two instrument sounds, and how busy the
# melody is. The melody itself is not written out: it walks over the notes of
# each bar's chord, an octave up, with a random source seeded by the section
# number, so the same tune comes out every time.
CHORDS = {
    "Am": ["A3", "C4", "E4"], "Dm": ["D3", "F3", "A3"], "Em": ["E3", "G3", "B3"], "E": ["E3", "G#3", "B3"],
    "F": ["F3", "A3", "C4"], "C": ["C3", "E3", "G3"], "G": ["G3", "B3", "D4"], "Gm": ["G3", "A#3", "D4"],
    "Cm": ["C3", "D#3", "G3"], "Fm": ["F3", "G#3", "C4"], "Bb": ["A#3", "D4", "F4"], "Ab": ["G#3", "C4", "D#4"],
    "Eb": ["D#3", "G3", "A#3"], "D": ["D3", "F#3", "A3"], "Bm": ["B3", "D4", "F#4"], "A": ["A3", "C#4", "E4"],
}
SECTIONS = [
    # number, bpm, progression, bass, lead, share of eighth notes that sound
    (2, 100, ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "A", "A"], "tri", "pulse", 0.5),
    (3, 88, ["Em", "C", "G", "D", "Em", "C", "Bm", "Bm"], "sine", "tri", 0.4),
    (4, 96, ["Cm", "Ab", "Eb", "Bb", "Cm", "Fm", "G", "G"], "tri", "pulse", 0.45),
    (5, 126, ["Am", "Am", "G", "F", "Am", "Dm", "E", "E"], "saw", "square", 0.6),
    (6, 92, ["Gm", "Eb", "Cm", "D", "Gm", "Eb", "D", "D"], "tri", "tri", 0.4),
    (7, 108, ["Fm", "Fm", "Cm", "Cm", "Ab", "Bb", "Cm", "G"], "saw", "pulse", 0.55),
    (8, 132, ["Em", "Em", "D", "C", "Em", "Am", "Bm", "Bm"], "saw", "square", 0.6),
    (9, 104, ["Cm", "Cm", "Ab", "G", "Fm", "Ab", "G", "G"], "tri", "square", 0.5),
    (10, 140, ["Dm", "Bb", "Gm", "A", "Dm", "Bb", "A", "A"], "saw", "square", 0.65),
]


def up_an_octave(note):
    return note[:-1] + str(int(note[-1]) + 1)


def walked_melody(progression, seed, density):
    walk = random.Random(seed)
    bars = []
    for name in progression:
        tones = [up_an_octave(n) for n in CHORDS[name]]
        tones.append(up_an_octave(up_an_octave(CHORDS[name][0])))
        at = walk.randrange(len(tones))
        bar = []
        for step in range(8):
            # the first note of a bar always sounds; the others by chance
            if step == 0 or walk.random() < density:
                at = max(0, min(len(tones) - 1, at + walk.choice([-1, -1, 0, 1, 1, 2])))
                bar.append(tones[at])
            else:
                bar.append(None)
        bars.append(bar)
    return bars


def make_section_music(folder):
    for number, bpm, progression, bass, lead, density in SECTIONS:
        make_loop(os.path.join(folder, "dungeon_%d.wav" % number), bpm=bpm, bars=8, bass_kind=bass, lead_kind=lead,
                  swing_bass=bpm >= 126, chords=[CHORDS[name] for name in progression],
                  melody=walked_melody(progression, number, density))


if __name__ == "__main__":
    make_sfx("audio/sfx")
    make_music("audio/music")
    make_section_music("audio/music")
