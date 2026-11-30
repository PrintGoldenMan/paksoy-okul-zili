"""Hoparlör deneme sesleri (Ses Testi penceresi).

Sesler programın içinde üretilir: çan ve marimba benzeri, yavaşça sönen yumuşak tınılar (bip sesi değil).
Her ses ilk istendiğinde veri klasörüne WAV olarak yazılır ve sonra oradan çalınır. Sesler genel ses
düzeyine göre çalar; «yüksek» ses en fazla -3 dBFS, «kısık» ses bundan 22 dB daha hafiftir.
"""

import array
import logging
import math
import threading
import wave

from . import paths

log = logging.getLogger(__name__)

RATE = 44100
VERSION = 2          # ses tasarımı değişirse eski dosyalar yeniden üretilsin
_lock = threading.Lock()

# Notalar (Hz)
C3, G2, C4 = 130.81, 98.0, 261.63
C5, D5, E5, G5, A5 = 523.25, 587.33, 659.25, 783.99, 880.0
C6, E6, G6, C7, E7 = 1046.5, 1318.51, 1567.98, 2093.0, 2637.02

# Çan tınısı: (frekans katı, genlik, sönme süresi çarpanı). Hafifçe uyumsuz üst ses (2,76) çana benzetir.
_CHIME = ((1.0, 1.0, 1.0), (2.0, 0.32, 0.55), (2.76, 0.10, 0.35), (3.0, 0.10, 0.4), (4.2, 0.04, 0.25))
# Marimba tınısı: güçlü temel ses, 4. ve 10. kat kısa süreli (tahta tokmak sesi)
_MARIMBA = ((1.0, 1.0, 1.0), (2.0, 0.25, 0.5), (4.0, 0.22, 0.18), (10.0, 0.05, 0.06))
# Tiz deneme sesi: üst sesleri az (yüksek notalarda üst sesler 8–11 kHz'e çıkıp sert duyulurdu)
_SOFT = ((1.0, 1.0, 1.0), (2.0, 0.12, 0.5))


def _note(freq, length, decay, partials=_CHIME, attack=0.006):
    """Tek nota: üst sesleri olan, üstel olarak sönen yumuşak bir tını (mono, -1..1)."""
    n = int(RATE * length)
    out = [0.0] * n
    for mult, amp, dmul in partials:
        f = freq * mult
        if f >= RATE / 2.2:
            continue
        w = 2 * math.pi * f / RATE
        k = math.exp(-1.0 / (RATE * decay * dmul))
        env = amp
        for i in range(n):
            out[i] += env * math.sin(w * i)
            env *= k
    a = int(RATE * attack)
    for i in range(min(a, n)):
        out[i] *= i / a
    tail = min(int(RATE * 0.05), n)            # sonda tık sesi olmasın
    for i in range(tail):
        out[n - 1 - i] *= i / tail
    return out


def _mix(total, events):
    """events: [(başlangıç sn, mono örnekler, sol kazanç, sağ kazanç)] → (sol, sağ) listeleri."""
    n = int(RATE * total)
    left, right = [0.0] * n, [0.0] * n
    for start, samples, gl, gr in events:
        s = int(RATE * start)
        for i, v in enumerate(samples[:max(0, n - s)]):
            left[s + i] += v * gl
            right[s + i] += v * gr
    return left, right


def _pan(position):
    """-1 = yalnız sol, 0 = orta, 1 = yalnız sağ (eşit güç)."""
    angle = (position + 1) * math.pi / 4
    return math.cos(angle), math.sin(angle)


def _melody(notes, gap, decay, partials=_CHIME, pan=0.0, tail=1.6):
    gl, gr = _pan(pan)
    length = gap * (len(notes) - 1) + tail
    return length, [(i * gap, _note(f, tail, decay, partials), gl, gr) for i, f in enumerate(notes)]


def _short():
    return _mix(*_melody([E6], 0, 0.35, tail=1.1))


def _long():
    notes = [C5, E5, G5, C6, G5, E5, C5]
    length, events = _melody(notes, 0.7, 1.1, tail=2.6)
    return _mix(length, events)


def _loud():
    return _mix(*_melody([G5, C6, E6], 0.28, 0.45, tail=1.4))


def _left():
    return _mix(*_melody([C5, E5, G5], 0.32, 0.5, pan=-1.0, tail=1.4))


def _right():
    return _mix(*_melody([G5, E5, C5], 0.32, 0.5, pan=1.0, tail=1.4))


def _sweep():
    notes = [C5, D5, E5, G5, A5, C6, D5 * 2, E6]
    gap = 0.42
    events = []
    for i, f in enumerate(notes):
        gl, gr = _pan(-1 + 2 * i / (len(notes) - 1))
        events.append((i * gap, _note(f, 1.3, 0.4), gl, gr))
    return _mix(gap * (len(notes) - 1) + 1.3, events)


def _bass():
    return _mix(*_melody([C3, G2, C3], 0.55, 0.55, partials=_MARIMBA, tail=1.5))


def _treble():
    return _mix(*_melody([C7, E7, G6 * 2], 0.3, 0.3, partials=_SOFT, tail=1.0))


# (anahtar, başlık, açıklama, üretici, ses düzeyi dB)
TESTS = (
    ("kisa", "Kısa ses", "Tek, yumuşak bir çan sesi", _short, -3.0),
    ("uzun", "Uzun ses", "Yavaşça çalan bir akor (7 sn); ses kesilmeden duyulmalı", _long, -4.0),
    ("yuksek", "Yüksek ses", "Genel ses düzeyindeki en yüksek ses; zil bu kadar yüksek çalar", _loud, -1.5),
    ("kisik", "Kısık ses", "Çok hafif; uzaktaki sınıflardan duyuluyor mu?", _loud, -24.0),
    ("sol", "Sol hoparlör", "Yalnızca soldaki hoparlörden duyulmalı", _left, -3.0),
    ("sag", "Sağ hoparlör", "Yalnızca sağdaki hoparlörden duyulmalı", _right, -3.0),
    ("gezinen", "Soldan sağa", "Ses soldan sağa doğru kayar", _sweep, -3.0),
    ("bas", "Kalın ses (bas)", "Düşük tınılar; küçük hoparlörlerde zayıf duyulabilir", _bass, -2.0),
    ("tiz", "İnce ses (tiz)", "Yüksek tınılar; cızırtı olmamalı", _treble, -6.0),
)
NAMES = {key: title for key, title, *_ in TESTS}


def _write(path, left, right, level_db):
    peak = max(max(map(abs, left)), max(map(abs, right))) or 1.0
    gain = 10 ** (level_db / 20) / peak
    pcm = array.array("h")
    for a, b in zip(left, right):
        pcm.append(int(max(-1.0, min(1.0, a * gain)) * 32767))
        pcm.append(int(max(-1.0, min(1.0, b * gain)) * 32767))
    tmp = path.with_suffix(".part")
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    tmp.replace(path)


def _remove_stale(key, current):
    """Aynı deneme sesinin eski sürüm dosyalarını ve yarım kalmış (.part) kalıntılarını siler."""
    for old in current.parent.glob(f"{key}-*"):
        if old != current:
            try:
                old.unlink()
            except OSError:   # ör. Windows'ta başka bir süreç kullanıyorsa sonra yine denenir
                pass


def path(key):
    """Deneme sesinin WAV dosyası (yoksa üretilir; ilk seferde ~1 sn sürebilir)."""
    for k, _title, _desc, make, level in TESTS:
        if k == key:
            target = paths.sub_dir("ses_testi") / f"{key}-{VERSION}.wav"
            with _lock:
                if not target.exists():
                    left, right = make()
                    _write(target, left, right, level)
                    _remove_stale(key, target)
                    log.info("Deneme sesi üretildi: %s", target.name)
            return target
    raise KeyError(key)


def prepare_all():
    """Pencere açılınca arka planda bütün sesler hazırlanır (ilk basışta beklenmesin)."""
    def run():
        for key, *_ in TESTS:
            try:
                path(key)
            except Exception:  # noqa: BLE001 - deneme sesi üretilemezse yalnızca o düğme çalmaz
                log.exception("Deneme sesi üretilemedi: %s", key)
    threading.Thread(target=run, name="deneme-sesleri", daemon=True).start()
