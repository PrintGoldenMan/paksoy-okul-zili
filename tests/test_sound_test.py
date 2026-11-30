"""Ses Testi deneme sesleri: üretilir, kanallar doğru, ses düzeyleri ölçülü, başı/sonu tıklamasız."""

import array
import math
import os
import shutil
import tempfile
import unittest
import wave

from okul_zili import test_sounds


def _read(path):
    with wave.open(str(path)) as w:
        pcm = array.array("h")
        pcm.frombytes(w.readframes(w.getnframes()))
        return w.getnchannels(), w.getframerate(), pcm[0::2], pcm[1::2]


def _peak_db(samples):
    return 20 * math.log10(max(1, max(abs(x) for x in samples)) / 32768)


class TestSoundsTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls._home = tempfile.mkdtemp()
        cls._old = {k: os.environ.get(k) for k in ("HOME", "APPDATA", "XDG_DATA_HOME")}
        for k in cls._old:
            os.environ[k] = cls._home

    @classmethod
    def tearDownClass(cls):
        for k, v in cls._old.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v
        shutil.rmtree(cls._home, ignore_errors=True)

    def test_all_sounds_generate(self):
        for key, _title, _desc, _make, level in test_sounds.TESTS:
            with self.subTest(key=key):
                channels, rate, left, right = _read(test_sounds.path(key))
                self.assertEqual((channels, rate), (2, test_sounds.RATE))
                self.assertGreater(len(left) / rate, 0.8)
                self.assertLess(len(left) / rate, 8.0)
                peak = max(_peak_db(left), _peak_db(right))
                self.assertAlmostEqual(peak, level, delta=0.3)       # hiçbir ses -1 dBFS'yi aşmaz
                self.assertLessEqual(peak, -1.0)
                self.assertEqual((left[0], left[-1], right[0], right[-1]), (0, 0, 0, 0))   # tıklama yok

    def test_left_right_channels(self):
        _, _, left, right = _read(test_sounds.path("sol"))
        self.assertLess(_peak_db(right), -60)
        self.assertGreater(_peak_db(left), -6)
        _, _, left, right = _read(test_sounds.path("sag"))
        self.assertLess(_peak_db(left), -60)
        self.assertGreater(_peak_db(right), -6)

    def test_quiet_is_much_quieter_than_loud(self):
        loud = max(_peak_db(c) for c in _read(test_sounds.path("yuksek"))[2:])
        quiet = max(_peak_db(c) for c in _read(test_sounds.path("kisik"))[2:])
        self.assertGreater(loud - quiet, 20)

    def test_cached_file_reused(self):
        p = test_sounds.path("kisa")
        mtime = p.stat().st_mtime_ns
        self.assertEqual(test_sounds.path("kisa").stat().st_mtime_ns, mtime)


class TestStopPreview(unittest.TestCase):
    def test_stop_preview_keeps_queued_real_bell(self):
        import queue
        from okul_zili import audio
        player = audio.Player(lambda: {"master_volume": 100})
        player._queue = queue.Queue()     # oynatıcı iş parçacığını bozmadan kuyruğu elle kur
        player._current_kind = "file"     # bir deneme sesi çalıyor
        player._queue.put((player._gen, "file", "deneme.wav", (0.0, None, None, "")))
        player._queue.put((player._gen, "event", "zil", True))   # arkasında gerçek zil bekliyor
        gen = player._gen
        player.stop_preview()
        self.assertGreater(player._gen, gen)                    # çalan deneme iptal edildi
        self.assertEqual([item[1:3] for item in list(player._queue.queue)], [("event", "zil")])
        self.assertEqual(list(player._queue.queue)[0][0], player._gen)


if __name__ == "__main__":
    unittest.main()
