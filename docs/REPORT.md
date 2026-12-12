# Rekap Otomasi QA Mobile TixDesk

Periode: 11–12 Desember 2026
Aplikasi: `com.tixdesk.app` versi **3.2.0+8** (debug, arm64)
Perangkat: Samsung SM-S911B, ADB nirkabel `192.168.0.105:5555`
Backend: Railway development
Alat: Maestro 2.13.0 (CLI) + Maestro Studio desktop (AppImage)

## Cara menjalankan

```fish
set -x PATH $HOME/.maestro/bin $HOME/Android/platform-tools $PATH
adb devices                       # harus satu perangkat: 192.168.0.105:5555
cd ~/Documents/Kuliah_Semester_4/pdbl/development_TixDesk/tixdesk-qa-mobile

./scripts/run.sh seed --count 3   # data uji lewat API
./scripts/run.sh flows/tickets/list.yaml
TIXDESK_UDID=192.168.0.105:5555 ./scripts/run.sh flows/chat/locked-resolved.yaml
```

`TICKET_QUERY` dapat di-override untuk menunjuk tiket tertentu:
`TICKET_QUERY=MOB-SEED-... ./scripts/run.sh <flow>`.

## Flow yang lulus di perangkat

| Flow | Yang diverifikasi |
|---|---|
| `flows/auth/login-success.yaml` | Login End User → Ticket Dashboard |
| `flows/auth/login-failure.yaml` | Kredensial salah ditolak |
| `flows/auth/switch-user-to-agent.yaml` | user → agent → user dalam satu perangkat |
| `flows/tickets/list.yaml` | Daftar tiket + pencarian judul seed |
| `flows/tickets/create_ticket.yaml` | Buat tiket (judul, deskripsi, kategori, prioritas) tanpa lampiran |
| `flows/state/claim.yaml` | Agent klaim tiket Open → In Progress (termasuk tiket baru) |
| `flows/state/resolve.yaml` | In Progress → Resolved |
| `flows/state/reopen.yaml` | Resolved → In Progress oleh klien |
| `flows/state/close.yaml` | Resolved → Closed + pengisian CSAT (bintang keseluruhan + 3 aspek) |
| `flows/chat/user-send-message.yaml` | End User mengirim pesan |
| `flows/chat/agent-reply-user-sees.yaml` | Agent membalas |
| `flows/chat/user-sees-agent-reply.yaml` | End User melihat balasan agent |
| `flows/chat/agent-internal-note.yaml` | Agent mengirim catatan internal |
| `flows/chat/user-cannot-see-internal-note.yaml` | Catatan internal tidak tampil ke End User |
| `flows/chat/locked-resolved.yaml` | Chat terkunci pada tiket Resolved (banner, tanpa kotak isian) |
| `flows/division/isolation-agent.yaml` | Pencarian divisi sendiri berhasil, tiket divisi lain tidak muncul |

## Temuan produk

1. **Chat tiket Closed tidak terkunci** (TC-MOB-018). Pada tiket Closed masih ada
   `EditText` dan `Add attachment`, tanpa banner penutupan. Tiket Resolved
   berperilaku benar: banner tampil dan kotak isian hilang.
2. **Badge catatan internal belum terverifikasi** (BUG-009). Pengiriman catatan
   berhasil, tetapi visualisasi badge khusus belum diuji.
3. **Lampiran berkas** belum diuji otomatis (BUG-008 lampiran PDF/foto,
   BUG-012 pratinjau PDF).

## Jebakan teknis yang sudah didokumentasikan

- Flutter tidak mengekspos kotak isian kosong sebagai node berlabel → pakai
  `uiautomator dump` lalu hitung pusat `bounds`.
- FAB `+` ada di `50%,88%` (bukan 50%,91%): 91% jatuh di tepi bawah tombol.
- `assertNotVisible` pada kata kunci yang baru diketik selalu gagal — kata kunci
  itu sendiri terlihat di kotak cari. Gunakan keadaan daftar kosong.
- Sesi sisa run sebelumnya membuat `session-agent` tidak berjalan → subflow
  `fresh-agent.yaml` / `fresh-user.yaml` melakukan `clearState` + login ulang.
- Tiket baru dari API tidak muncul di daftar yang sudah dimuat → tarik-refresh
  sebelum mencari judul.
- `maestro studio` tidak lagi ada di CLI 2.13.0; gunakan AppImage desktop.

## Angka

- 22 flow lulus di perangkat fisik (termasuk empat flow negatif)
- 1 kasus berbukti gagal (TC-MOB-018)
- 3 kasus tertahan fitur (BUG-008, BUG-009, BUG-012)
- 1 flow belum tervalidasi: reassign positif (submit tidak mengubah divisi di API)

## Tambahan terbaru

- `scripts/report.sh` + `scripts/summary.py`: JUnit XML dan ringkasan Markdown.
- CI dua job: `validate` (selalu jalan, tanpa rahasia) dan `emulator` (opsional).
- Flow negatif: pesan kosong, close tanpa rating, reopen pada tiket Open, reassign
  tanpa alasan.
- `docs/CASE_STUDY.md`: studi kasus temuan chat Closed tidak terkunci.
