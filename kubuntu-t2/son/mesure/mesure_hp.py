#!/usr/bin/env python3
"""Mesure des haut-parleurs du MacBookPro15,1 par le micro interne (sans numpy).

mode canaux  : 100 Hz, 400 Hz, 2 kHz, 6 kHz joués sur chaque canal du sink 4 canaux, un par un
mode courbe  : sinus par tiers d'octave (40 Hz - 16 kHz) sur une cible donnée (sink brut ou EasyEffects)
Niveau lu au micro par Goertzel à la fréquence jouée (insensible au bruit hors fréquence).
"""
import math, struct, subprocess, sys, time, wave, os

RATE = 48000
AMP = 10 ** (-12 / 20)          # -12 dBFS
SINK = "alsa_output.pci-0000_02_00.3.HiFi__Speaker__sink"
MIC = os.environ.get("MIC", "alsa_input.t2-15_1.RawMic")  # micro brut (avant t2-dsp : alsa_input.pci-0000_02_00.3.HiFi__Mic__source)
DIR = os.path.dirname(os.path.abspath(__file__))
TONE_S, GAP_S = 0.8, 0.25
THIRD_OCT = [40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250,
             1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000, 10000, 12500, 16000]


def write_wav(path, nch, segments):
    """segments = liste de (freq ou None, masque de canaux)."""
    n_t, n_g = int(TONE_S * RATE), int(GAP_S * RATE)
    fade = int(0.01 * RATE)
    with wave.open(path, "wb") as w:
        w.setnchannels(nch); w.setsampwidth(2); w.setframerate(RATE)
        pre = b"\0" * (2 * nch * int(0.5 * RATE))
        w.writeframes(pre)
        for f, mask in segments:
            buf = bytearray()
            for i in range(n_t):
                g = min(1.0, i / fade, (n_t - 1 - i) / fade)
                s = int(32767 * AMP * g * math.sin(2 * math.pi * f * i / RATE))
                for c in range(nch):
                    buf += struct.pack("<h", s if mask[c] else 0)
            buf += b"\0" * (2 * nch * n_g)
            w.writeframes(bytes(buf))


def play_and_record(wav, target, rec_path, nch_play):
    rec = subprocess.Popen(["pw-record", "--target", MIC, "--rate", str(RATE), "--channels", "1",
                            "--format", "s16", rec_path], stderr=subprocess.DEVNULL)
    time.sleep(0.8)
    subprocess.run(["pw-play", "--target", target, wav], check=True)
    time.sleep(0.5)
    rec.terminate(); rec.wait()


def read_mono(path):
    with wave.open(path, "rb") as w:
        n = w.getnframes(); data = w.readframes(n); ch = w.getnchannels()
    vals = struct.unpack("<%dh" % (len(data) // 2), data)
    return [sum(vals[i:i + ch]) / ch for i in range(0, len(vals), ch)]


def goertzel_db(x, f):
    k = 2 * math.cos(2 * math.pi * f / RATE); s1 = s2 = 0.0
    for v in x:
        s0 = v + k * s1 - s2; s2, s1 = s1, s0
    p = s1 * s1 + s2 * s2 - k * s1 * s2
    return 10 * math.log10(max(p, 1e-9) / (len(x) ** 2)) + 10 * math.log10(4 / 32768 ** 2)


def find_onset(x, thr_db=-50):
    """premier échantillon où le niveau (fenêtres de 10 ms) dépasse le bruit de fond de 15 dB."""
    win = int(0.01 * RATE)
    lv = [10 * math.log10(max(sum(v * v for v in x[i:i + win]) / win, 1e-9) / 32768 ** 2)
          for i in range(0, len(x) - win, win)]
    floor = sorted(lv[:30])[15] if len(lv) > 30 else -90
    for j, l in enumerate(lv):
        if l > floor + 15:
            return j * win, floor
    return None, floor


def analyse(rec, segs):
    x = read_mono(rec)
    _, floor = find_onset(x)
    step = int((TONE_S + GAP_S) * RATE)
    # décalage enregistrement/lecture inconnu : on cherche celui qui maximise l'énergie aux fréquences attendues
    best = None
    for off_ms in range(900, 2200, 20):
        on = int(off_ms / 1000 * RATE)
        tot = 0.0
        for n, (f, _) in enumerate(segs[:8]):
            a = on + n * step + int(0.3 * RATE)
            tot += 10 ** (goertzel_db(x[a:a + 2400], f) / 10)
        if best is None or tot > best[0]:
            best = (tot, on)
    on = best[1]
    print(f"décalage trouvé : {on / RATE * 1000:.0f} ms")
    out = []
    for n, (f, mask) in enumerate(segs):
        a = on + n * step + int(0.15 * RATE)
        b = a + int(0.5 * RATE)
        out.append((f, mask, goertzel_db(x[a:b], f)))
    return out, floor


def main():
    mode = sys.argv[1]
    if mode == "canaux":
        names = ["FL", "FR", "RL", "RR"]
        freqs = [100, 400, 2000, 6000]
        segs = [(f, [c == k for k in range(4)]) for c in range(4) for f in freqs]
        wav = f"{DIR}/canaux.wav"; rec = f"{DIR}/canaux-micro.wav"
        if sys.argv[2:] != ["sans-jouer"]:
            write_wav(wav, 4, segs)
            play_and_record(wav, SINK, rec, 4)
        res, floor = analyse(rec, segs)
        print(f"bruit de fond micro ≈ {floor:.0f} dBFS")
        print("canal  " + "  ".join(f"{f:>6} Hz" for f in freqs))
        for c in range(4):
            row = [r[2] for r in res if r[1][c]]
            print(f"{names[c]:<6} " + "  ".join(f"{v:9.1f}" for v in row))
    elif mode == "courbe":
        target = sys.argv[2]; tag = sys.argv[3]
        segs = [(f, [True, True]) for f in THIRD_OCT]
        wav = f"{DIR}/courbe.wav"; rec = f"{DIR}/courbe-{tag}.wav"
        if not os.path.exists(wav):
            write_wav(wav, 2, segs)
        play_and_record(wav, target, rec, 2)
        res, floor = analyse(rec, segs)
        ref = [r[2] for r in res if r[0] == 1000][0]
        with open(f"{DIR}/courbe-{tag}.txt", "w") as fh:
            for f, _, db in res:
                fh.write(f"{f} {db - ref:.1f}\n")
        print(f"[{tag}] bruit {floor:.0f} dBFS, 1 kHz = {ref:.1f} dBFS ; niveaux relatifs à 1 kHz :")
        for f, _, db in res:
            bar = "#" * max(0, int((db - ref + 40) / 2))
            print(f"{f:>6} Hz {db - ref:6.1f} dB {bar}")


main()
