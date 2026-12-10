# Troubleshooting Maestro

| Gejala | Sebab | Tindakan |
|---|---|---|
| `No devices found` | emulator/perangkat tidak terdeteksi | `adb devices`; jalankan AVD; aktifkan USB debugging |
| `App not installed` | APK belum dipasang | `adb install -r app-debug.apk` atau `- launchApp` dengan path |
| Elemen tidak ditemukan | teks berubah / Flutter semantics mati | `maestro studio` untuk inspeksi; pakai `id:` bila tersedia |
| `inputText` tidak masuk | field belum fokus | tambahkan `tapOn` sebelum `inputText`, lalu `hideKeyboard` |
| Flow gagal di login | backend staging mati | cek `/api/health` target sebelum menjalankan flow |
| Timeout setelah login | animasi lambat di emulator | tambah `- extendedWaitUntil` dengan teks layar tujuan |
