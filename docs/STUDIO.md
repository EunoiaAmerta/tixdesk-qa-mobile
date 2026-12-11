# Panduan Maestro Studio (mencari selector yang stabil)

Dipakai saat sebuah elemen tidak punya teks yang bisa diandalkan — kasus nyata di
repo ini: FAB `+` pada Ticket Dashboard dan kotak isian kosong di form tiket.

## Prasyarat

- Maestro 2.13.0 terpasang di `~/.maestro/bin/maestro`.
- **Satu** perangkat ADB aktif. Dua koneksi (mis. `5555` dan `35209`) membuat
  perintah `adb` gagal dengan `more than one device/emulator`, dan studio bisa
  memilih perangkat yang salah.

```fish
set -x PATH $HOME/.maestro/bin $HOME/Android/platform-tools $PATH
adb devices
# kalau muncul dua baris, putuskan yang tidak dipakai:
adb disconnect 192.168.0.105:5555
```

## Menjalankan

```fish
cd ~/Documents/Kuliah_Semester_4/pdbl/development_TixDesk/tixdesk-qa-mobile
maestro studio
```

Perintah ini menyalakan server studio dan membuka browser ke
`http://localhost:9999`. Kalau browser tidak terbuka sendiri, buka manual.

Catatan: `maestro studio` versi 2.13.0 **tidak punya** flag `--device`; ia memakai
perangkat ADB yang sedang aktif. Karena itu langkah "satu perangkat" di atas
penting.

## Membaca layar

Panel kiri = layar perangkat (bisa diklik langsung, sama seperti menyentuh HP).
Panel kanan = pohon elemen (hierarchy) dengan atribut tiap node:
`accessibilityText`, `text`, `resource-id`, `bounds`, `clickable`, `enabled`.

Yang dicari: node dengan `clickable = true` dan `bounds` yang masuk akal. Node
tanpa teks tetap bisa dipakai — Maestro menargetkannya lewat koordinat atau
lewat `id`.

## Merekam aksi menjadi YAML

1. Klik elemen di panel kiri, atau pilih node di pohon kanan.
2. Studio menampilkan perintah yang setara, mis.:

```yaml
- tapOn:
    id: "create_ticket_fab"
```

3. Salin baris itu ke flow. Kalau studio hanya memberi `point`, artinya elemen
   memang tidak punya identitas stabil dan koordinat adalah pilihan terakhir.

## Yang dibutuhkan untuk menuntaskan `create_ticket.yaml`

1. **FAB `+` di Ticket Dashboard** — apakah punya `id` atau `accessibilityText`?
2. **Field Ticket title** di form — `id`/label yang bisa ditarget.
3. **Field Description** — idem.
4. **Item dropdown** kategori (`Hardware`) dan prioritas (`Medium`) — apakah
   item punya teks sendiri atau perlu koordinat.

Kirimkan potongan YAML hasil studio untuk keempat hal itu; flow akan diganti
memakai selector tersebut sehingga tidak lagi bergantung koordinat.

## Kalau studio tidak bisa dijalankan

Alternatif tanpa GUI — dump hierarchy lewat ADB:

```fish
adb -s 192.168.0.105:35209 shell uiautomator dump /sdcard/ui.xml
adb -s 192.168.0.105:35209 pull /sdcard/ui.xml
```

Lalu cari node dengan `clickable="true"` di sekitar tombol yang dimaksud.
Batasannya: Flutter sering hanya mengekspos `accessibilityText`, dan kotak isian
kosong tidak muncul sebagai node berlabel — inilah alasan studio lebih akurat.
