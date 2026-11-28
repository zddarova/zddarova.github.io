"""Render the three 32-beat arena loops from one PCM clock."""
import math
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050
HALF_BEAT = 5250  # 126 BPM at 22.05 kHz
FRAMES = 64 * HALF_BEAT


def tone(note, age):
    phase = math.tau * (440 * 2 ** ((note - 69) / 12)) * age
    return math.sin(phase) + .23 * math.sin(2 * phase)


def render():
    with wave.open(str(ROOT / 'assets/audio_sources/true_mode.wav')) as src:
        assert (src.getframerate(), src.getnchannels(), src.getsampwidth(),
                src.getnframes()) == (RATE, 1, 2, FRAMES)
        third = struct.unpack(f'<{FRAMES}h', src.readframes(FRAMES))
    mixes = {track: bytearray() for track in ('pulse', 'duet', 'trio')}
    for i in range(FRAMES):
        step, frame = divmod(i, HALF_BEAT)
        age = frame / RATE
        root = (43, 46, 41, 48)[step // 16]
        envelope = min(1, age / .006) * min(1, (HALF_BEAT - 1 - frame) / (RATE * .013))
        bass = .30 * tone(root - 12, age) * math.exp(-age * 10)
        melody = (0, 7, 12, 5, 0, 10, 7, 3)[step % 8]
        bass += .12 * tone(root + melody + 12, age) * math.exp(-age * 17)
        if step % 4 == 0:
            kick_phase = math.tau * (46 * age + 1.7 * (1 - math.exp(-age * 30)))
            bass += .38 * math.sin(kick_phase) * math.exp(-age * 20)
        counter = 0
        if step % 8 in (1, 3, 4, 6, 7):
            interval = (7, 0, 3, 10, 5, 12, 2, 3)[step % 8]
            counter = .19 * tone(root + 24 + interval, age) * math.exp(-age * 15)
        solo = round(32767 * bass * envelope)
        duet = solo + round(32767 * counter * envelope)
        for track, sample in (('pulse', solo), ('duet', duet), ('trio', duet + third[i])):
            mixes[track].extend(struct.pack('<h', sample))
    for track, pcm in mixes.items():
        assert pcm[:2] == pcm[-2:] == bytes(2)
        with wave.open(str(ROOT / 'web/audio' / f'{track}.wav'), 'wb') as out:
            out.setparams((1, 2, RATE, FRAMES, 'NONE', 'not compressed'))
            out.writeframes(pcm)


if __name__ == '__main__':
    render()
