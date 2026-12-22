"""Generador determinístico de audio base para M1 B2 (Legacy of Ashes).

Genera 1 pista ambiente en loop sin saltos (ambient_ash.wav) y 8 SFX oscuros
en formato WAV PCM 16-bit mono listos para Godot 4 (sin dependencias externas).
Reemplazables 1:1 en assets/audio/ por grabaciones definitivas más adelante.
"""

import math
import os
import random
import struct
import wave

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")
SFX_DIR = os.path.join(AUDIO_DIR, "sfx")


def write_wav(path: str, samples: list[float], sample_rate: int = 44100) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    gain = 0.88 / peak if peak > 0.88 else 1.0
    pcm = bytearray()
    for s in samples:
        val = max(-1.0, min(1.0, s * gain))
        pcm.extend(struct.pack("<h", int(val * 32767.0)))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(bytes(pcm))


def lowpass(samples: list[float], cutoff_hz: float, sr: int) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / sr
    alpha = dt / (rc + dt)
    out = [0.0] * len(samples)
    prev = 0.0
    for i, x in enumerate(samples):
        prev = prev + alpha * (x - prev)
        out[i] = prev
    return out


def highpass(samples: list[float], cutoff_hz: float, sr: int) -> list[float]:
    lp = lowpass(samples, cutoff_hz, sr)
    return [samples[i] - lp[i] for i in range(len(samples))]


def gen_ambient_ash(sr: int = 22050, duration: float = 10.0) -> list[float]:
    """Viento ceniciento + drone grave en Re menor (loop perfecto sin clic)."""
    rng = random.Random(1501)
    xfade = int(1.5 * sr)
    total = int(duration * sr) + xfade
    raw_noise = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    wind_low = lowpass(raw_noise, 260.0, sr)
    wind_mid = lowpass(highpass(raw_noise, 280.0, sr), 750.0, sr)

    # Frecuencias ajustadas a múltiplos exactos del período para loop sin fase rota
    def snap(freq: float) -> float:
        return round(freq * duration) / duration

    f_d2 = snap(73.42)
    f_a2 = snap(110.00)
    f_f2 = snap(87.31)
    lfo1 = snap(0.2)
    lfo2 = snap(0.1)

    buf = [0.0] * total
    for i in range(total):
        t = i / sr
        swell = 0.65 + 0.35 * math.sin(2.0 * math.pi * lfo1 * t)
        gust = 0.55 + 0.45 * math.sin(2.0 * math.pi * lfo2 * t + 1.3)
        drone = (
            0.22 * math.sin(2.0 * math.pi * f_d2 * t)
            + 0.12 * math.sin(2.0 * math.pi * f_a2 * t + 0.4)
            + 0.06 * math.sin(2.0 * math.pi * f_f2 * t + 1.1)
        ) * swell
        wind = wind_low[i] * 1.65 * gust + wind_mid[i] * 0.35 * swell
        buf[i] = (drone + wind) * 0.42

    # Crossfade del tramo final sobre el inicial para bucle continuo sin salto
    n = int(duration * sr)
    out = buf[:n]
    for i in range(xfade):
        w = i / xfade
        out[i] = out[i] * w + buf[n + i] * (1.0 - w)
    return out


def gen_swing(sr: int = 44100) -> list[float]:
    """Corte de hoja / movimiento rápido de aire."""
    rng = random.Random(1502)
    n = int(0.15 * sr)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    band = lowpass(highpass(noise, 450.0, sr), 2600.0, sr)
    out = []
    for i in range(n):
        u = i / n
        env = math.sin(math.pi * u) ** 1.3 * (1.0 - 0.35 * u)
        tone = 0.14 * math.sin(2.0 * math.pi * (240.0 - 110.0 * u) * (i / sr))
        out.append((band[i] * 1.4 + tone) * env * 0.72)
    return out


def gen_hit(sr: int = 44100) -> list[float]:
    """Impacto seco de golpe cuerpo a cuerpo."""
    rng = random.Random(1503)
    n = int(0.17 * sr)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 1800.0, sr)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / sr
        freq = 165.0 * math.exp(-t * 18.0) + 48.0
        phase += 2.0 * math.pi * freq / sr
        body = math.sin(phase) * math.exp(-t * 22.0)
        crack = noise[i] * math.exp(-t * 42.0) * 1.4
        out.append((body * 0.75 + crack * 0.55) * 0.85)
    return out


def gen_crit(sr: int = 44100) -> list[float]:
    """Impacto crítico: golpe más profundo + resonancia metálica corta."""
    rng = random.Random(1504)
    n = int(0.28 * sr)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 2600.0, sr)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / sr
        freq = 210.0 * math.exp(-t * 15.0) + 52.0
        phase += 2.0 * math.pi * freq / sr
        thump = math.sin(phase) * math.exp(-t * 14.0)
        ring = (
            0.38 * math.sin(2.0 * math.pi * 660.0 * t)
            + 0.24 * math.sin(2.0 * math.pi * 995.0 * t)
        ) * math.exp(-t * 12.0)
        crack = noise[i] * math.exp(-t * 35.0) * 1.3
        out.append((thump * 0.75 + ring * 0.45 + crack * 0.50) * 0.85)
    return out


def gen_player_hurt(sr: int = 44100) -> list[float]:
    """Golpe sordo y grave cuando el jugador recibe daño."""
    rng = random.Random(1505)
    n = int(0.21 * sr)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 650.0, sr)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / sr
        freq = 125.0 * math.exp(-t * 14.0) + 38.0
        phase += 2.0 * math.pi * freq / sr
        thump = math.sin(phase) * math.exp(-t * 15.0)
        grit = noise[i] * math.exp(-t * 24.0) * 1.1
        out.append((thump * 0.85 + grit * 0.45) * 0.85)
    return out


def gen_death(sr: int = 44100) -> list[float]:
    """Campana oscura descendente para muerte/respawn."""
    rng = random.Random(1506)
    n = int(0.70 * sr)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 320.0, sr)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / sr
        u = i / n
        attack = min(1.0, t / 0.025)
        decay = math.exp(-t * 3.8) * (1.0 - u * 0.3)
        freq = 146.83 * (1.0 - 0.35 * u)
        phase += 2.0 * math.pi * freq / sr
        bell = (
            0.70 * math.sin(phase)
            + 0.32 * math.sin(phase * 1.5)
            + 0.16 * math.sin(phase * 2.38)
        )
        out.append((bell * 0.65 + noise[i] * 0.45) * attack * decay * 0.80)
    return out


def gen_ui_click(sr: int = 44100) -> list[float]:
    """Toque suave de piedra/pergamino para botones y avance de diálogo."""
    rng = random.Random(1507)
    n = int(0.065 * sr)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 1600.0, sr)
    out = []
    for i in range(n):
        t = i / sr
        env = math.exp(-t * 68.0)
        tick = (
            0.55 * math.sin(2.0 * math.pi * 520.0 * t)
            + 0.30 * math.sin(2.0 * math.pi * 260.0 * t)
            + 0.55 * noise[i]
        )
        out.append(tick * env * 0.55)
    return out


def gen_item_pickup(sr: int = 44100) -> list[float]:
    """Doble nota cálida y discreta al recibir un ítem."""
    n = int(0.28 * sr)
    out = [0.0] * n
    notes = [(0.0, 440.0, 0.18), (0.075, 587.33, 0.20)]  # A4 -> D5
    for start_s, freq, dur in notes:
        s0 = int(start_s * sr)
        length = int(dur * sr)
        for j in range(length):
            idx = s0 + j
            if idx >= n:
                break
            t = j / sr
            attack = min(1.0, t / 0.008)
            env = attack * math.exp(-t * 14.0)
            tone = (
                0.70 * math.sin(2.0 * math.pi * freq * t)
                + 0.25 * math.sin(2.0 * math.pi * freq * 2.0 * t)
            )
            out[idx] += tone * env * 0.55
    return out


def gen_ending(sr: int = 44100) -> list[float]:
    """Acorde grave y solemne (Re menor abierto) para el cierre de la demo."""
    n = int(1.35 * sr)
    out = []
    freqs = [73.42, 110.00, 146.83, 174.61, 220.00]  # D2, A2, D3, F3, A3
    weights = [0.35, 0.26, 0.22, 0.14, 0.10]
    for i in range(n):
        t = i / sr
        attack = min(1.0, t / 0.18)
        decay = math.exp(-max(0.0, t - 0.18) * 1.9)
        sample = sum(
            w * math.sin(2.0 * math.pi * f * t)
            for f, w in zip(freqs, weights)
        )
        out.append(sample * attack * decay * 0.72)
    return out


def main() -> None:
    write_wav(os.path.join(AUDIO_DIR, "ambient_ash.wav"), gen_ambient_ash(22050, 10.0), 22050)
    sfx_map = {
        "sfx_swing.wav":       gen_swing(),
        "sfx_hit.wav":         gen_hit(),
        "sfx_crit.wav":        gen_crit(),
        "sfx_player_hurt.wav": gen_player_hurt(),
        "sfx_death.wav":       gen_death(),
        "sfx_ui_click.wav":    gen_ui_click(),
        "sfx_item_pickup.wav": gen_item_pickup(),
        "sfx_ending.wav":      gen_ending(),
    }
    for name, data in sfx_map.items():
        write_wav(os.path.join(SFX_DIR, name), data, 44100)
    print(f"Generated ambient_ash.wav + {len(sfx_map)} SFX in {AUDIO_DIR}")


if __name__ == "__main__":
    main()
