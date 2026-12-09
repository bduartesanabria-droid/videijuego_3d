"""Generate original, dependency-free audio assets for Racing 3D."""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1] / "assets" / "audio"
SAMPLE_RATE = 22050
TAU = math.tau


def write_wave(name: str, samples: list[float]) -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    path = ROOT / name
    with wave.open(str(path), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(SAMPLE_RATE)
        pcm = bytearray()
        for sample in samples:
            clipped = max(-0.96, min(0.96, sample))
            pcm.extend(struct.pack("<h", round(clipped * 32767)))
        output.writeframes(pcm)


def engine_loop() -> list[float]:
    duration = 1.2
    base_frequency = 70.0
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        phase = TAU * base_frequency * time
        waveform = (
            0.36 * math.sin(phase)
            + 0.23 * math.sin(phase * 2.0)
            + 0.15 * math.sin(phase * 3.0)
            + 0.08 * math.sin(phase * 4.0)
            + 0.05 * math.sin(phase * 6.0)
        )
        pulse = 0.82 + 0.18 * math.sin(phase * 0.25)
        samples.append(waveform * pulse * 0.7)
    return samples


def brake_squeal() -> list[float]:
    duration = 0.48
    rng = random.Random(71)
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        envelope = min(1.0, time * 35.0) * math.exp(-time * 3.6)
        sweep = 1550.0 + 230.0 * math.sin(TAU * 3.0 * time)
        tone = (
            0.55 * math.sin(TAU * sweep * time)
            + 0.23 * math.sin(TAU * sweep * 1.48 * time)
            + 0.16 * math.sin(TAU * 720.0 * time)
        )
        noise = rng.uniform(-1.0, 1.0) * 0.08
        samples.append((tone + noise) * envelope * 0.36)
    return samples


def drift_loop() -> list[float]:
    duration = 1.0
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        phase = TAU * time
        samples.append(
            (
                0.57 * math.sin(phase * 940.0)
                + 0.25 * math.sin(phase * 1410.0)
                + 0.12 * math.sin(phase * 470.0)
            )
            * 0.32
        )
    return samples


def coin_pickup() -> list[float]:
    duration = 0.38
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        envelope = min(1.0, time * 55.0) * math.exp(-time * 7.4)
        frequency = 1450.0 + 560.0 * math.exp(-time * 5.0)
        tone = (
            0.72 * math.sin(TAU * frequency * time)
            + 0.25 * math.sin(TAU * frequency * 1.5 * time)
        )
        samples.append(tone * envelope * 0.42)
    return samples


def countdown_tick() -> list[float]:
    duration = 0.2
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        envelope = min(1.0, time * 75.0) * math.exp(-time * 13.0)
        samples.append(math.sin(TAU * 880.0 * time) * envelope * 0.34)
    return samples


def race_go() -> list[float]:
    duration = 0.48
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        envelope = min(1.0, time * 25.0) * math.exp(-time * 3.7)
        frequency = 660.0 if time < 0.13 else 990.0
        samples.append(
            (
                0.68 * math.sin(TAU * frequency * time)
                + 0.22 * math.sin(TAU * frequency * 2.0 * time)
            )
            * envelope
            * 0.4
        )
    return samples


def race_finish() -> list[float]:
    duration = 0.85
    notes = (587.33, 739.99, 880.0)
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        envelope = min(1.0, time * 18.0) * math.exp(-time * 2.8)
        tone = sum(
            0.25 * math.sin(TAU * frequency * time)
            for frequency in notes[: 1 + min(2, int(time / 0.22))]
        )
        samples.append(tone * envelope * 0.4)
    return samples


def victory_fanfare() -> list[float]:
    duration = 1.8
    notes = (523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5)
    note_length = 0.3
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        note_index = min(len(notes) - 1, int(time / note_length))
        within_note = time - note_index * note_length
        envelope = min(1.0, within_note * 28.0) * math.exp(-within_note * 2.5)
        frequency = notes[note_index]
        samples.append(
            (
                0.65 * math.sin(TAU * frequency * time)
                + 0.22 * math.sin(TAU * frequency * 2.0 * time)
            )
            * envelope
            * 0.38
        )
    return samples


def race_music() -> list[float]:
    tempo = 120.0
    beat_length = 60.0 / tempo
    duration = beat_length * 16.0
    roots = (98.0, 73.42, 82.41, 65.41)
    chords = (
        (196.0, 246.94, 293.66),
        (146.83, 185.0, 220.0),
        (164.81, 196.0, 246.94),
        (130.81, 164.81, 196.0),
    )
    melody = (
        392.0, 493.88, 587.33, 493.88,
        440.0, 587.33, 659.25, 587.33,
        392.0, 493.88, 659.25, 587.33,
        440.0, 392.0, 329.63, 392.0,
    )
    total_frames = round(SAMPLE_RATE * duration)
    samples: list[float] = []

    for frame in range(total_frames):
        time = frame / SAMPLE_RATE
        beat = int(time / beat_length)
        bar = beat // 4
        beat_phase = (time % beat_length) / beat_length

        pad = sum(
            0.055 * math.sin(TAU * frequency * time)
            for frequency in chords[bar % len(chords)]
        )
        bass_envelope = math.exp(-beat_phase * 5.8)
        bass = 0.2 * math.sin(TAU * roots[bar % len(roots)] * time) * bass_envelope

        melody_envelope = min(1.0, beat_phase * 20.0) * math.exp(-beat_phase * 2.2)
        lead = 0.13 * math.sin(TAU * melody[beat % len(melody)] * time) * melody_envelope

        kick_phase = time % (beat_length * 2.0)
        kick_envelope = math.exp(-kick_phase * 13.0)
        kick = 0.11 * math.sin(TAU * (68.0 - 20.0 * kick_phase) * time) * kick_envelope
        samples.append((pad + bass + lead + kick) * 0.82)
    return samples


ASSETS = {
    "engine_loop.wav": engine_loop,
    "brake_squeal.wav": brake_squeal,
    "drift_loop.wav": drift_loop,
    "coin_pickup.wav": coin_pickup,
    "countdown_tick.wav": countdown_tick,
    "race_go.wav": race_go,
    "race_finish.wav": race_finish,
    "race_victory.wav": victory_fanfare,
    "race_music.wav": race_music,
    "menu_music.wav": lambda: menu_music(),
    "ui_select.wav": lambda: ui_select(),
}


def menu_music() -> list[float]:
    tempo = 104.0
    beat_length = 60.0 / tempo
    duration = beat_length * 16.0
    roots = (110.0, 87.31, 98.0, 82.41)
    chords = (
        (220.0, 261.63, 329.63),
        (174.61, 220.0, 261.63),
        (196.0, 246.94, 293.66),
        (164.81, 196.0, 246.94),
    )
    arp = (440.0, 523.25, 659.25, 523.25, 349.23, 440.0, 523.25, 440.0, 392.0, 493.88, 587.33, 493.88, 329.63, 392.0, 493.88, 392.0)
    total_frames = round(SAMPLE_RATE * duration)
    samples: list[float] = []

    for frame in range(total_frames):
        time = frame / SAMPLE_RATE
        beat = int(time / beat_length)
        bar = beat // 4
        beat_phase = (time % beat_length) / beat_length
        sub_phase = (time % (beat_length * 0.5)) / (beat_length * 0.5)

        pad = sum(
            0.05 * math.sin(TAU * frequency * time)
            for frequency in chords[bar % len(chords)]
        )
        bass = 0.16 * math.sin(TAU * roots[bar % len(roots)] * time) * math.exp(-beat_phase * 3.8)
        lead_env = min(1.0, sub_phase * 22.0) * math.exp(-sub_phase * 3.2)
        lead = 0.095 * math.sin(TAU * arp[beat % len(arp)] * time) * lead_env
        samples.append((pad + bass + lead) * 0.78)
    return samples


def ui_select() -> list[float]:
    duration = 0.14
    samples: list[float] = []
    for frame in range(round(SAMPLE_RATE * duration)):
        time = frame / SAMPLE_RATE
        envelope = min(1.0, time * 90.0) * math.exp(-time * 22.0)
        freq = 620.0 if time < 0.045 else 930.0
        tone = 0.7 * math.sin(TAU * freq * time) + 0.2 * math.sin(TAU * freq * 2.0 * time)
        samples.append(tone * envelope * 0.3)
    return samples


if __name__ == "__main__":
    for filename, generator in ASSETS.items():
        write_wave(filename, generator())
        print(f"Generated {ROOT / filename}")
