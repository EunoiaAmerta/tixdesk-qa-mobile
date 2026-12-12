# TixDesk — Mobile QA (Maestro)

Otomasi pengujian **TixDesk Mobile** (Flutter, `com.tixdesk.app`) memakai
[Maestro](https://maestro.mobile.dev). Repositori terpisah dari suite Playwright
(`tixdesk-qa-automation`) karena alat, target, dan ritme kerjanya berbeda.

| Suite | Target | Alat |
|---|---|---|
| `tixdesk-qa-automation` | REST API + Web Admin | Playwright |
| **repo ini** | APK Android | Maestro |
| Manual | E2E lintas platform | sheet QA |

## Status

**Berjalan di perangkat fisik**, bukan hanya tersusun. Aplikasi `com.tixdesk.app`
versi **3.2.0+8**, Samsung SM-S911B lewat ADB nirkabel.

- **22 flow lulus** di perangkat (termasuk empat flow negatif)
- **1 kasus berbukti gagal**: chat tiket `Closed` tidak terkunci (TC-MOB-018)
- **1 flow diblokir**: reassign positif — ambiguitas selector, butuh `testID`
- **3 kasus tertahan fitur**: BUG-008 (lampiran), BUG-009 (badge internal), BUG-012 (pratinjau PDF)

Rincian: [`docs/REPORT.md`](docs/REPORT.md) · Matriks kasus: [`docs/MATRIX.md`](docs/MATRIX.md) ·
Studi kasus bug: [`docs/CASE_STUDY.md`](docs/CASE_STUDY.md).

## Prasyarat

- JDK 17+ (sudah: OpenJDK 21)
- Maestro CLI 2.x — `curl -Ls "https://get.maestro.mobile.dev" | bash`
- Perangkat fisik Android (disarankan) atau emulator AVD API 34
- APK debug TixDesk — build arm64 untuk HP, `--target-platform android-x64` untuk emulator
- Akun uji Agent & End User di backend **non-produksi**

## Menjalankan

```bash
cp .env.example .env      # isi 4 kunci: MAESTRO_USER_* dan MAESTRO_AGENT_*

# data uji lewat REST API (bukan UI), lalu jalankan flow
./scripts/run.sh seed --count 3
./scripts/run.sh flows/tickets/list.yaml
TIXDESK_UDID=192.168.0.105:5555 ./scripts/run.sh flows/state/claim.yaml

# laporan JUnit + ringkasan Markdown
./scripts/report.sh
```

Butuh menelusuri elemen? **`maestro studio` sudah tidak ada di CLI 2.13.0**;
gunakan aplikasi desktop [Maestro Studio](https://studio.maestro.dev) — lihat
[`docs/STUDIO.md`](docs/STUDIO.md).

Isi `.env` tanpa tanda kutip dan tanpa spasi di sekitar `=`:

```
MAESTRO_USER_EMAIL=enduser@example.com      # pelapor
MAESTRO_USER_PASSWORD=***
MAESTRO_AGENT_EMAIL=agent@example.com       # pemegang antrean divisi
MAESTRO_AGENT_PASSWORD=***
```

Nama lama `MAESTRO_EMAIL`/`MAESTRO_PASSWORD` masih dipetakan otomatis ke peran
User. Kredensial hanya dibaca dari environment/`.env` yang **gitignored**; tidak
ada akun yang ditulis di repositori.

## Struktur

```
config.yaml                  appId global (com.tixdesk.app)
subflows/                    login, logout, session-user/agent
subflows/fresh-user.yaml     clearState + login ulang (peran pasti)
subflows/fresh-agent.yaml    idem untuk Agent
flows/auth/                  login sukses & gagal
flows/tickets/               daftar + buat tiket
flows/state/                 claim, pending, resume, resolve, reopen, close
flows/chat/                  kirim pesan, balasan, catatan internal, penguncian
flows/division/              isolasi antrean + reassign
flows/negative/              pesan kosong, close tanpa rating, reopen pada Open
scripts/run.sh               runner utama (env, UDID, seed)
scripts/report.sh            JUnit + ringkasan Markdown
scripts/seed.py              data uji lewat REST API
scripts/wifi-adb.sh          helper ADB nirkabel
scripts/validate_flows.py    validasi statis untuk CI
docs/REPORT.md               rekap hasil + temuan
docs/MATRIX.md               24 kasus → flow / SKIP + bug ID
docs/CASE_STUDY.md           studi kasus bug chat Closed
docs/STUDIO.md               panduan Maestro Studio
docs/TROUBLESHOOTING.md      jebakan selector, sesi, perangkat
```

## Konvensi

1. **Tanpa kredensial di repo.** Semua dari env.
2. **Data uji ber-prefix** `MOB-QA-<timestamp>` agar bisa dibersihkan.
3. **Bug terbuka ditandai `# SKIP` + bug ID**, bukan dihapus.
4. **Satu flow = satu kasus TC**, nama file mencerminkan TC-nya di `docs/MATRIX.md`.
5. Selector memakai teks yang benar-benar ada di aplikasi (`Email`, `Password`,
   `SIGN IN`), bukan tebakan. Elemen tanpa teks (FAB, kotak isian kosong) diukur
   dari `uiautomator dump`, bukan ditebak persennya.
6. **Peran pasti, bukan sisa sesi.** Flow yang butuh peran tertentu memakai
   `fresh-user.yaml` / `fresh-agent.yaml` (`clearState` + login ulang), karena
   sesi run sebelumnya membuat `session-agent` diam-diam terlewat.
7. **Setelah `clearState`, tunggu `SIGN IN`** sebelum memanggil subflow login.
8. **`assertNotVisible` tidak berlaku untuk teks yang baru diketik** — kata kunci
   itu sendiri terlihat di kotak isian/pencarian; asersikan keadaan lain
   (mis. "No tickets in queue").

## Alur kerja dua mesin

Repo ini dipegang di dua tempat dan disinkronkan lewat Git:

- **server (graha)** — tempat mengedit dan `git push`
- **laptop (kratos)** — clone `git@github.com:EunoiaAmerta/tixdesk-qa-mobile.git`, cukup `git pull --ff-only` sebelum run

Kredensial ada di `.env` masing-masing mesin (gitignored), tidak ikut tersinkron.

## Diverifikasi ke perangkat nyata

Percobaan pertama di laptop Arch (emulator AVD `tixdesk_api34`, API 34, x86_64):
aplikasi berhasil dipasang, layar sambutan tampil dengan tombol `SIGN IN`/`SIGN UP`,
dan subflow login sudah disesuaikan dengan struktur itu. Eksekusi penuh belum
lulus karena emulator kehabisan sumber daya (RAM/disk) di mesin tersebut — lihat
`docs/TROUBLESHOOTING.md`.

Build APK yang benar untuk emulator x86_64:

```bash
flutter build apk --debug --target-platform android-x64
```


## Debug nirkabel (tanpa kabel)

Kabel USB terbukti memutus koneksi di tengah flow (`device ... not found`),
sehingga suite ini dijalankan lewat ADB nirkabel.

### Cara A — sekali colok kabel

```bash
adb tcpip 5555
adb connect <ip-hp>:5555
```

Bertahan sampai HP reboot atau server adb dimatikan. Setelah reboot, ulangi
(butuh kabel sekali lagi).

### Cara B — Wireless debugging + pairing (disarankan)

Tanpa kabel sama sekali, dan tahan reboot.

1. HP dan laptop di Wi-Fi yang sama (hindari guest network / AP isolation).
2. Developer options → **Wireless debugging** → aktifkan.
3. Ketuk **Wireless debugging** → **Pair device with pairing code**. Catat
   `IP:port-pairing` dan kode 6 digit.
4. Di laptop:

```bash
./scripts/wifi-adb.sh pair 192.168.0.105:37123 123456      # port pairing + kode
./scripts/wifi-adb.sh connect 192.168.0.105:35209          # port debug (beda)
./scripts/wifi-adb.sh status
```

Port debug berubah setiap Wireless debugging dimatikan/dinyalakan; pairing tetap
tersimpan, jadi cukup `connect` ulang. `./scripts/wifi-adb.sh auto` mencoba
menemukan port lewat mDNS.

### Memilih perangkat saat menjalankan flow

`run.sh` otomatis memakai perangkat nirkabel (serial berisi `:`) bila ada.
**Sisakan satu perangkat saja** — dua koneksi (`5555` dan `35209`) membuat `adb`
gagal dengan `more than one device/emulator` dan Maestro Studio bisa memilih yang
salah. Kalau perlu memilih eksplisit:

```bash
TIXDESK_UDID=192.168.0.105:35209 ./scripts/run.sh flows/tickets/list.yaml
```

| Gejala | Sebab | Tindakan |
|---|---|---|
| `connection refused` | port debug berubah | lihat layar Wireless debugging, `connect` port baru |
| pairing code invalid | kode kedaluwarsa | buka dialog pairing lagi, minta kode baru |
| `adb devices` kosong | server adb macet | `adb kill-server && adb start-server` lalu `connect` |
| `auto` gagal | mDNS diblokir router | pakai IP:port manual |
| flow putus di tengah | layar terkunci / app dibekukan | `run.sh` sudah set stay-on, keyguard, whitelist baterai |

## Batasan yang diketahui

- **Reassign positif belum tervalidasi.** Memilih divisi menutup bottom sheet
  lebih dulu (teks divisi muncul dua kali; dropdown tanpa `testID`), sehingga
  tombol `Reassign` hilang. Validasi negatifnya (tanpa alasan) justru lulus.
  Detail: [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md).
- **Chat tiket Closed tidak terkunci** — temuan produk, bukan masalah flow.
- Push notification FCM dan typing indicator SignalR tetap manual (butuh Play
  Services nyata + dua perangkat).
- Lampiran (BUG-008/BUG-012) dan badge catatan internal (BUG-009) belum diotomasi.


## Laporan hasil uji

`scripts/report.sh` menjalankan sekumpulan flow lalu menghasilkan JUnit XML dan
ringkasan Markdown yang bisa dibaca manusia.

```fish
./scripts/report.sh                       # suite di scripts/suite.txt
./scripts/report.sh flows/chat            # folder tertentu
./scripts/report.sh flows/state/claim.yaml
```

Keluaran: `reports/junit-<stamp>.xml` dan `reports/summary-<stamp>.md`
(total, lulus, gagal, tabel per flow).

## CI

Dua job di `.github/workflows/mobile.yml`:

- **validate** — selalu jalan, tanpa rahasia: memeriksa YAML sah, `appId` cocok
  dengan `config.yaml`, dan semua `runFlow` menunjuk berkas yang ada.
- **emulator** — hanya pada `workflow_dispatch` bila secret `APK_URL` tersedia;
  memasang APK, menjalankan flow, dan mengunggah `reports/` sebagai artefak.

Validasi lokal tanpa GitHub:

```fish
python scripts/validate_flows.py
```
