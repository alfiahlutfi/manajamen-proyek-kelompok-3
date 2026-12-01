#!/usr/bin/env python3
"""Cek ringan untuk frontend (HTML/JS/Bootstrap tanpa build).

Memeriksa semua src="..." dan href="..." LOKAL di file .html: file tujuannya harus ada.
Link luar (http, https, //, mailto, data:, #...) dilewati.

Temuan ditampilkan sebagai peringatan (::warning::) di tab Actions dan TIDAK menggagalkan
pipeline. Kalau nanti frontend sudah rapi, ganti WARN_ONLY menjadi False agar jadi pemblokir.
"""
import glob
import os
import re
import sys

WARN_ONLY = True
SKIP = re.compile(r'^(https?:|//|mailto:|tel:|data:|javascript:|about:|#)')

temuan = []
for html in sorted(glob.glob('frontend/**/*.html', recursive=True)):
    with open(html, encoding='utf-8', errors='ignore') as f:
        isi = f.read()
    for m in re.finditer(r'(?:src|href)=["\']([^"\']+)["\']', isi):
        url = m.group(1).split('#')[0].split('?')[0].strip()
        if not url or SKIP.match(url) or '{' in url or '+' in url:
            continue
        tujuan = os.path.normpath(os.path.join(os.path.dirname(html), url))
        if not os.path.exists(tujuan):
            temuan.append((html, url))

for html, url in temuan:
    print(f'::warning file={html}::File tidak ditemukan: {url}')

print(f'{len(temuan)} referensi lokal rusak')
sys.exit(1 if (temuan and not WARN_ONLY) else 0)
