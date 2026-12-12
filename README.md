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

Fondasi selesai: CLI terpasang, struktur flow, subflow login bersama, dua flow
login (sukses & gagal), matriks 24 kasus, dan CI. **Belum pernah dijalankan ke
perangkat** — mesin pengembangan belum punya Android SDK/emulator.

## Prasyarat

- JDK 17+ (sudah: OpenJDK 21)
- Maestro CLI 2.x — `curl -Ls "https://get.maestro.mobile.dev" | bash`
- Emulator (AVD API 34) atau perangkat fisik dengan USB debugging
- APK debug/staging TixDesk
- Akun uji Agent & End User di backend **non-produksi**

## Menjalankan

```bash
cp .env.example .env      # isi 4 kunci: MAESTRO_USER_* dan MAESTRO_AGENT_*
./scripts/run.sh                                  # login sukses
./scripts/run.sh flows/auth/login-failure.yaml    # login gagal
maestro studio                                    # inspeksi elemen di perangkat
```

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
config.yaml            appId global (com.tixdesk.app)
subflows/login.yaml    login bersama, dipanggil flow lain
flows/auth/            login sukses & gagal (TC-MOB-001, 002)
flows/tickets/         Fase 2
flows/state/           Fase 3
flows/chat/            Fase 2
docs/MATRIX.md         24 kasus → flow / SKIP + bug ID
docs/TROUBLESHOOTING.md
```

## Konvensi

1. **Tanpa kredensial di repo.** Semua dari env.
2. **Data uji ber-prefix** `MOB-QA-<timestamp>` agar bisa dibersihkan.
3. **Bug terbuka ditandai `# SKIP` + bug ID**, bukan dihapus.
4. **Satu flow = satu kasus TC**, nama file mencerminkan TC-nya di `docs/MATRIX.md`.
5. Selector memakai teks yang benar-benar ada di aplikasi (`Email`, `Password`,
   `SIGN IN`), bukan tebakan.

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
Kalau tersambung lebih dari satu (mis. `5555` dan `35209`), tentukan eksplisit:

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

- Push notification FCM dan typing indicator SignalR tetap manual (butuh Play
  Services nyata + dua perangkat).
- Label layar beranda belum diverifikasi; flow login hanya memastikan `SIGN IN`
  tidak lagi terlihat setelah login.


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
