# Troubleshooting Maestro

| Gejala | Sebab | Tindakan |
|---|---|---|
| `No devices found` | emulator/perangkat tidak terdeteksi | `adb devices`; jalankan AVD; aktifkan USB debugging |
| `App not installed` | APK belum dipasang | `adb install -r app-debug.apk` atau `- launchApp` dengan path |
| Elemen tidak ditemukan | teks berubah / Flutter semantics mati | `maestro studio` untuk inspeksi; pakai `id:` bila tersedia |
| `inputText` tidak masuk | field belum fokus | tambahkan `tapOn` sebelum `inputText`, lalu `hideKeyboard` |
| Flow gagal di login | backend staging mati | cek `/api/health` target sebelum menjalankan flow |
| Timeout setelah login | animasi lambat di emulator | tambah `- extendedWaitUntil` dengan teks layar tujuan |

## Temuan nyata saat percobaan pertama di Arch (laptop kratos)

| Gejala | Sebab | Solusi |
|---|---|---|
| `UnsatisfiedLinkError: libflutter.so is for EM_AARCH64 instead of EM_X86_64` | APK rilis dari CI hanya membawa ABI arm64, emulator x86_64 | build ulang: `flutter build apk --debug --target-platform android-x64` |
| Dialog "Allow TixDesk to send you notifications?" menghalangi flow | Android 13+ meminta izin notifikasi saat pertama dibuka | sudah ditangani: `launchApp.permissions.notifications: allow` |
| `Tap on "Email"` gagal padahal teks ada | layar pertama adalah sambutan berisi tombol `SIGN IN` / `SIGN UP`, form login baru muncul setelah `SIGN IN` ditekan | subflow kini: tunggu `SIGN IN` → tap → tunggu `Email` |
| Maestro tidak menemukan teks apa pun | Flutter mengekspos teks sebagai `accessibilityText`, bukan `text` milik Android | set `uiautomator` tidak berguna; pakai Maestro (`hierarchy`/debug artifacts) |
| Emulator mati di tengah run | RAM 11 GB dengan sisa ~4 GB dan disk sisa ~3 GB | tutup aplikasi berat / kosongkan disk, atau pakai perangkat fisik |

## Koneksi perangkat fisik (terverifikasi)

Run pertama pada perangkat fisik (`RRCX90826FH`) **lulus penuh**:

```
Launch app with clear state... COMPLETED
Assert "SIGN IN"... COMPLETED
Tap "SIGN IN"... COMPLETED
Assert "Email"... COMPLETED
Input ${EMAIL}, ${PASSWORD}... COMPLETED
Hide Keyboard... COMPLETED
Tap "SIGN IN"... COMPLETED
Assert "SIGN IN" (masih di form)... COMPLETED
```

Run kedua gagal di tengah dengan `device '<serial>' not found` — adb terputus saat
flow berjalan. Bukan bug aplikasi. Mitigasi yang dipakai:

```bash
adb shell svc power stayon usb        # layar tidak tidur saat tercolok
adb shell wm dismiss-keyguard         # buka kunci
maestro test --no-reinstall-driver    # hindari pemasangan ulang driver tiap run
```

Jika masih putus: ganti kabel/port USB (hindari hub), matikan mode hemat daya
perangkat, dan tambahkan retry di CI.

## Jebakan saat menyusun flow tiket (11 Des 2026)

| Gejala | Sebab | Tindakan |
|---|---|---|
| `INSTALL_FAILED_INSUFFICIENT_STORAGE` saat Maestro mulai | penyimpanan HP 100% (sisa <1 GB); Maestro memasang driver APK tiap run | kosongkan ≥2 GB di HP |
| Selector form tiket tidak ketemu (`e.g. Cannot log in to ERP`) | placeholder berbeda antar versi APK | baca label asli dengan `maestro studio`, jangan menyalin dari repo lain |
| Setelah `pressKey: Back`, layar jadi home screen | Back di dashboard End User keluar dari aplikasi | jangan pakai Back untuk menutup dialog; pakai `tapOn` tombol Cancel |
| Hierarki menampilkan panel USB / home screen | dialog sistem (USB, notifikasi) merebut fokus | cabut-pasang kabel dengan mode "File transfer", matikan notifikasi USB, jalankan `adb shell wm dismiss-keyguard` |
| `device '...' not found` di akhir run | kabel/port USB tidak stabil | ganti kabel/port, hindari hub, `adb reconnect` |

Urutan cek cepat sebelum run:

```bash
adb devices                 # harus 'device', bukan 'offline'
adb shell df -h /data       # sisakan >2 GB
adb shell svc power stayon usb
adb shell wm dismiss-keyguard
```

## Pelajaran dari flow daftar tiket (11 Des 2026)

Empat masalah berlapis, semuanya sudah ditangani:

1. **Aplikasi ditutup OS setelah login** → tambahkan `- launchApp` sesudah
   `session-user.yaml`; sesi tetap tersimpan sehingga langsung kembali ke dashboard.
2. **`scrollUntilVisible` memicu gesture Home** pada navigasi gestur (swipe dari tepi
   bawah), aplikasi hilang ke app drawer. Hindari scroll bila data masih di layar;
   untuk daftar panjang pakai `swipe` dengan titik awal/akhir di tengah layar.
3. **Kartu tiket satu accessibilityText multi-baris**
   (`TIX-…\nPelapor\nResponse SLA: …\nJudul\nPrioritas`) → matcher Maestro bersifat
   full-string, jadi judul harus dicocokkan dengan `".*${TICKET_QUERY}.*"`.
4. **Layar terkunci / aplikasi dibekukan** → `run.sh` menyetel stay-on USB,
   dismiss keyguard, screen timeout 30 menit, dan whitelist deviceidle.

Data uji tidak lagi dibuat lewat UI: `./scripts/run.sh seed --count 3` membuat tiket
lewat REST API dan menyimpan judulnya di `.seed/latest.json` (gitignored), yang
otomatis dipakai sebagai `TICKET_QUERY`.

## Status per 11 Des 2026 (nirkabel, perangkat SM-S911B)

Lulus di perangkat: `login-success`, `login-failure`, `switch-user-to-agent`,
`flows/tickets/list.yaml` (TC-MOB-007), `flows/state/claim.yaml` (TC-MOB-010).

Belum stabil: `flows/tickets/create_ticket.yaml` (TC-MOB-004).

- Label form sudah benar (`Ticket Information`, `Ticket title`, `Description`,
  `Select issue category`, `Select ticket priority`, `Create Ticket`).
- Kotak isian kosong **tidak** diekspos Flutter sebagai node berlabel, sehingga
  `tapOn: "Ticket title"` tidak memfokuskan field. Pendekatan koordinat
  (`27%`/`66%`) sempat membuka form tetapi FAB `+` (`50%,91%`) tidak selalu
  membuka form pada percobaan berikutnya.
- Untuk menuntaskan: pakai `maestro studio` guna mendapatkan id/label stabil FAB
  dan field, lalu ganti dua `tapOn: point:` itu.

Menjalankan dengan dua koneksi nirkabel aktif: pilih eksplisit
`TIXDESK_UDID=192.168.0.105:35209 ./scripts/run.sh <flow>`.

## Tiket baru belum terlihat di antrean agent

Tiket yang dibuat lewat `scripts/seed.py` langsung ada di database, tetapi daftar
yang sudah dimuat aplikasi tidak menyegarkan diri sendiri. Akibatnya `claim.yaml`
gagal menemukan judul tiket.

Perbaikan di flow (bukan di aplikasi): tarik-untuk-menyegarkan sebelum mencari.

```yaml
- swipe:
    start: "50%,35%"
    end: "50%,75%"
- waitForAnimationToEnd
- extendedWaitUntil:
    visible: ".*${TICKET_QUERY}.*"
    timeout: 25000
```

Swipe dimulai di tengah layar agar tidak dianggap gesture Home. Setelah perbaikan
ini, `claim.yaml` lulus pada tiket seed yang baru dibuat.
