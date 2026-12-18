#!/usr/bin/env python3
"""IA-01 K1b-4 -- pemeriksa PDF yatim (BACA-SAJA).

PDF invoice yang ada di folder output tetapi TIDAK tercatat di invoices.pdf_path,
mis. sisa proses terbit yang dihentikan di tengah (timeout/restart). Skrip ini
hanya MELAPORKAN; tidak menghapus atau mengubah apa pun.

Pakai: python3 cek_pdf_yatim.py      (di dalam container API, cwd /app)
"""
import os
import sys

sys.path[:0] = [os.path.dirname(os.path.abspath(__file__))]
import config      # noqa: E402
import db_helper   # noqa: E402


def main():
    conn = db_helper.get_conn()
    try:
        cur = conn.cursor()
        cur.execute("SELECT pdf_path FROM invoices WHERE pdf_path IS NOT NULL")
        tercatat = {os.path.basename(r[0]) for r in cur.fetchall() if r[0]}
    finally:
        conn.close()
    yatim = []
    for folder in sorted({config.OUTPUT_DIR_DKP, config.OUTPUT_DIR_KKS}):
        if not folder or not os.path.isdir(folder):
            continue
        for nama in sorted(os.listdir(folder)):
            if nama.lower().endswith(".pdf") and nama.startswith("Inv") and nama not in tercatat:
                yatim.append(os.path.join(folder, nama))
    for p in yatim:
        print("YATIM", p)
    print("PDF_YATIM", len(yatim), "| tercatat", len(tercatat))


if __name__ == "__main__":
    main()
