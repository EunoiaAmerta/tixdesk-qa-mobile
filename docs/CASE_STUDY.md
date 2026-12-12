# Studi Kasus: Otomasi Menemukan Chat Tiket Closed Tidak Terkunci

## Ringkas

Otomasi Maestro pada aplikasi TixDesk Android 3.2.0 menemukan bahwa ruang obrolan
tiket berstatus **Closed** masih bisa dikirimi pesan, padahal tiket **Resolved**
sudah terkunci dengan benar. Temuan ini tidak muncul dari eksplorasi manual —
muncul karena penguncian diuji pada dua status yang berbeda dengan asersi yang sama.

## Cara temuan ini muncul

Penguncian chat diuji sebagai pasangan, bukan satu kasus tunggal:

1. Tiket dijadikan `In Progress` → `Resolved` lewat flow state machine.
2. Dibuka sebagai End User → diperiksa: banner muncul, kotak isian hilang.
3. Tiket lain yang sudah `Closed` dibuka dengan langkah identik.

Langkah 3 adalah pembanding yang membuat perbedaan terlihat. Kalau hanya menguji
Resolved, penguncian akan dianggap selesai.

## Bukti

Dump hierarki dari perangkat fisik (`uiautomator dump`):

| Status | Banner | Kotak isian | Tombol lampiran |
|---|---|---|---|
| Resolved | `` `Ticket Resolved — The agent has marked…` `` | tidak ada | tidak ada |
| Closed | tidak ada | **ada** (`EditText`) | **ada** (`Add attachment`) |

Asersi otomatis yang membuktikan:

```
- assertVisible: ".*Ticket Resolved.*"      # Resolved: lulus
- assertNotVisible: "Write a reply..."      # Resolved: lulus
- assertNotVisible: "Reopen Ticket"         # Open: lulus
```

Pada tiket Closed, `Write a reply...` **masih ada**, sehingga asersi sejenis gagal.

## Dampak

- End User dapat mengirim pesan ke tiket yang seharusnya final → data masuk ke
  ruang yang tidak lagi dimonitor agent.
- Bertentangan dengan kontrak state machine: Closed bersifat permanen.
- Risiko pada laporan CSAT: pesan setelah penutupan dapat dianggap eskalasi baru.

## Rekomendasi perbaikan

1. Samakan kondisi render: kirim `isLocked = status in {Resolved, Closed}` ke widget
   chat, atau tambahkan cabang khusus Closed dengan banner permanen.
2. Sembunyikan `Add attachment` dan `EditText` saat `isLocked`.
3. Tambahkan test regresi: satu flow untuk Resolved, satu untuk Closed, asersi
   `assertNotVisible: "Write a reply..."` pada keduanya.

## Kenapa ini layak masuk portofolio

Bukan karena flow-nya banyak, tetapi karena urutan kerjanya:

- membuat data uji deterministik lewat API, bukan UI;
- menguji dua status sebagai pembanding;
- memakai bukti hierarki, bukan tangkapan layar yang bisa ditafsirkan berbeda;
- memisahkan "flow gagal" dari "produk cacat" — yang kedua justru hasil yang dicari.

## Artefak

- Flow: `flows/chat/locked-resolved.yaml`, `flows/state/close.yaml`
- Matriks: `docs/MATRIX.md` (TC-MOB-017 Pass, TC-MOB-018 Fail)
- Jebakan teknis: `docs/TROUBLESHOOTING.md`
