# Robot Demo XAUUSD - MT5 Windows / Exness

**Status: source prototype only — not compiled, not broker-tested, and not a trained AI.**

This repository contains:
- [Expert Advisor source](Robot_Demo_MT5.mq5)
- [Windows / Exness setup guide](PANDUAN_EXNESS_WINDOWS.txt)

The EA uses an EMA crossover with ATR-based stop-loss/take-profit and position sizing. It is intentionally restricted to demo accounts or Strategy Tester. No profit, accuracy, uninterrupted execution, or error-free operation is guaranteed.

## Download source
- [Download EA source (.mq5)](https://raw.githubusercontent.com/akunkuhoyo/Robot-Demo-XAUUSD-MT5/main/Robot_Demo_MT5.mq5)
- [Download setup guide](https://raw.githubusercontent.com/akunkuhoyo/Robot-Demo-XAUUSD-MT5/main/PANDUAN_EXNESS_WINDOWS.txt)

See the guide before compiling or testing. Use only an Exness MT5 demo account first. Never share account passwords or OTPs.


## Versi M1 demo

- [Download paket ZIP M1](Robot_Demo_M1_XAUUSD_Windows.zip)
- [Kode sumber M1](Robot_Demo_M1.mq5)
- [Panduan pemasangan dan pengujian M1](PANDUAN_BACA_DULU.txt)

Versi M1 memakai aturan EMA/ATR, bukan AI terlatih. Ini prototipe yang belum dikompilasi atau diuji di MT5 dan hanya untuk akun demo/Strategy Tester. Kompilasi di MetaEditor dan uji sebelum dipakai. Tidak ada jaminan akurasi atau keuntungan.


## Versi dua posisi demo

- [Unduh ZIP dua posisi](Robot_Demo_M1_2_Posisi_MT5.zip)
- [Kode sumber EA](Robot_Demo_M1_2Posisi.mq5)
- [Panduan demo](PANDUAN_2_POSISI.txt)

Dua order searah diajukan berurutan pada satu sinyal di akun hedging, hanya bila semua syarat terpenuhi. Risiko berlaku per posisi; tidak dijamin kedua order tereksekusi. Demo saja; belum dikompilasi atau diuji di MT5 dan bukan AI terlatih.


## Versi AI eksperimen akun demo IDR

- [Unduh ZIP AI demo](Robot_AI_Demo_5000_IDR_MT5.zip)
- [Kode sumber EA](Robot_AI_Demo_IDR.mq5)
- [Panduan](PANDUAN_AI_DEMO.txt)

Model regresi logistik dilatih ulang dari candle. Belum dikompilasi, diuji atau divalidasi, dan tidak menjamin akurasi atau profit. Target floating Rp5.000 per posisi mengecualikan komisi dan tidak menjamin hasil realisasi. Khusus demo IDR/hedging.
