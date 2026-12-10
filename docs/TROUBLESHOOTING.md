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
