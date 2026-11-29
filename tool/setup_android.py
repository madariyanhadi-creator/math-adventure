#!/usr/bin/env python3
"""Menyesuaikan AndroidManifest setelah `flutter create`.

- Nama aplikasi "Math Adventure"
- Layar portrait
- <queries> untuk mesin TTS (wajib di Android 11+ agar instruksi suara jalan)

Jalankan dari akar proyek:  python3 tool/setup_android.py
Aman dijalankan berulang kali.
"""
import pathlib
import re
import sys

manifest = pathlib.Path("android/app/src/main/AndroidManifest.xml")
if not manifest.exists():
    sys.exit("android/ belum ada. Jalankan dulu: flutter create --platforms=android --org id.visuelproject .")

s = manifest.read_text(encoding="utf-8")

s = re.sub(r'android:label="[^"]*"', 'android:label="Math Adventure"', s, count=1)

if 'android:screenOrientation' not in s:
    s = s.replace('<activity', '<activity\n            android:screenOrientation="portrait"', 1)

tts_query = (
    '    <queries>\n'
    '        <intent>\n'
    '            <action android:name="android.intent.action.TTS_SERVICE" />\n'
    '        </intent>\n'
    '    </queries>\n'
)
if 'android.intent.action.TTS_SERVICE' not in s:
    if '<queries>' in s:
        s = s.replace('<queries>', tts_query.strip().replace('</queries>', '').rstrip() + '\n', 1)
    else:
        s = s.replace('</manifest>', tts_query + '</manifest>', 1)

manifest.write_text(s, encoding="utf-8")
print("AndroidManifest.xml disesuaikan:", manifest)
