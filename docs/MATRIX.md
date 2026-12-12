# Matriks Kasus Mobile — 24 TC-MOB

Sumber: worksheet *Master Manual Testing & QA Plan*, tab `04. TC - Mobile App (Android)`.

Status per 12 Des 2026, aplikasi **3.2.0+8**, perangkat SM-S911B lewat ADB
nirkabel (`192.168.0.105:5555`). Data uji dibuat lewat `scripts/seed.py` (REST API),
bukan UI, agar judul tiket deterministik.

Flow yang lulus di perangkat: login (dua arah), perpindahan peran, daftar tiket,
pembuatan tiket tanpa lampiran, klaim, resolve, reopen, close + CSAT, penguncian
chat Resolved, kirim pesan (user & agent), catatan internal, isolasi catatan
internal, dan isolasi antrean divisi.

Satu kasus berbukti **gagal** (TC-MOB-018): chat tiket Closed tidak terkunci.

Empat kasus diblokir fitur yang belum ada di aplikasi (ditandai `# SKIP` + bug ID),
bukan dihapus.

| Test ID | Modul | Skenario | Status manual | Flow |
|---|---|---|---|---|
| TC-MOB-001 | Authentication | Login EndUser vs Agent mengarahkan ke dashboard yang sesuai peran | Pass | `flows/auth/login-success.yaml` (fondasi) |
| TC-MOB-002 | Authentication | Penolakan login pada akun staf agen yang telah dinonaktifkan | Pass | `flows/auth/login-failure.yaml` (fondasi) |
| TC-MOB-003 | Authentication | Penanganan rate limiter saat gagal login berulang pada aplikasi mobile | Pass | belum dibuat |
| TC-MOB-004 | Ticket Creation | Pembuatan tiket baru disertai lampiran dokumen PDF dan foto galeri | Fail | `# SKIP` — BUG-008 |
| TC-MOB-005 | Ticket Creation | Validasi berkas lampiran melebihi batas ukuran maksimal 10MB | Pass | belum dibuat |
| TC-MOB-006 | Ticket Creation | Pembuatan tiket saat jaringan internet terputus (Airplane Mode) | Pass | belum dibuat |
| TC-MOB-007 | Ticket List | Paginasi gulir tak terbatas (Infinite Scroll / Load More) pada daftar tiket | Pass | `flows/tickets/list.yaml` — **lulus di perangkat** |
| TC-MOB-008 | Ticket List | Pembaruan data antrean tiket dengan gesture tarik ke bawah (Pull-to-Refresh) | Pass | belum dibuat |
| TC-MOB-009 | Ticket List | Isolasi antrean tiket divisi kerja pada antarmuka staf agen | Pass | `flows/division/isolation-agent.yaml` — **lulus di perangkat** |
| TC-MOB-010 | State Machine | Staf agen mengklaim tiket Open divisinya menjadi In Progress | Pass | `flows/state/claim.yaml` — **lulus di perangkat** |
| TC-MOB-011 | State Machine | Staf agen menunda tiket (Pending) setelah mengirim pesan klarifikasi publik | Pass | `flows/state/pending.yaml` — **lulus di perangkat** |
| TC-MOB-012 | State Machine | Penolakan aksi pending jika pesan obrolan publik terakhir dikirim oleh klien | Pass | belum dibuat |
| TC-MOB-013 | State Machine | Staf agen melanjutkan kembali penanganan tiket yang tertunda (Resume) | Pass | `flows/state/resume.yaml` — **lulus di perangkat** |
| TC-MOB-014 | State Machine | Staf agen menyelesaikan penanganan tiket In Progress (Resolve) | Pass | `flows/state/resolve.yaml` — **lulus di perangkat** |
| TC-MOB-015 | State Machine | Klien mengajukan banding (Reopen) pada tiket yang telah diselesaikan agen | Pass | `flows/state/reopen.yaml` — **lulus di perangkat** |
| TC-MOB-016 | State Machine | Klien menyetujui hasil perbaikan dan menutup tiket secara permanen (Close) | Pass | `flows/state/close.yaml` — **lulus di perangkat (3.2.0)** |
| TC-MOB-017 | Chat | Penguncian formulir chat saat membuka tiket Resolved (Banner Terkunci) | Pass | `flows/chat/locked-resolved.yaml` — **lulus di perangkat** |
| TC-MOB-018 | Chat | Penguncian permanen ruang obrolan pada tiket berstatus Closed | Fail | `/tmp/u6.xml`: tiket Closed masih punya EditText + `Add attachment`, tanpa banner terkunci |
| TC-MOB-019 | Chat | Pengiriman Catatan Internal oleh Agen dengan visualisasi badge khusus | Blocked | **Pengiriman lulus** (`flows/chat/agent-internal-note.yaml`); badge khusus masih BUG-009 |
| TC-MOB-020 | Chat | Isolasi Catatan Internal agar tidak bocor ke antarmuka klien pelapor | Pass | `flows/chat/user-cannot-see-internal-note.yaml` — **lulus di perangkat** |
| TC-MOB-021 | Chat | Tampilan indikator pengetikan real-time (Typing Indicator) SignalR | Pass | belum dibuat |
| TC-MOB-022 | Chat | Pratinjau berkas lampiran PDF langsung di dalam aplikasi Android | Pass | `# SKIP` — BUG-012 |
| TC-MOB-023 | Division Routing | Pemindahan tiket ke divisi lain melalui Reassign Bottom Sheet | Blocked | Bottom sheet tertutup saat memilih opsi divisi; API tetap divisi lama — perlu perbaikan selector/widget |
| TC-MOB-024 | Division Routing | Validasi kewajiban pengisian alasan mutasi pada form pemindahan divisi | Pass | `flows/negative/reassign-without-reason.yaml` — **lulus (ditolak)** |


## Flow chat yang sudah berjalan di perangkat

Flow chat tambahan yang terbukti berjalan di perangkat:

| Flow | Perilaku yang diverifikasi |
|---|---|
| `flows/chat/user-send-message.yaml` | End User mengetik lewat placeholder `Write a reply...`, kirim via `Send message`, pesan muncul di percakapan |
| `flows/chat/agent-internal-note.yaml` | Agent menyalakan sakelar `Catatan Internal`, mengirim catatan, catatan tampil |
| `flows/chat/agent-reply-user-sees.yaml` | Agent membalas pesan biasa pada tiket |
| `flows/chat/user-sees-agent-reply.yaml` | End User melihat balasan agent yang sama (mulai dari `clearState`) |


## Flow negatif yang lulus di perangkat

| Flow | Yang dibuktikan |
|---|---|
| `flows/negative/empty-message.yaml` | Tombol `Send message` tidak muncul saat kotak isian kosong |
| `flows/negative/reopen-absent-on-open.yaml` | Tiket Open tidak punya aksi `Reopen Ticket` / `Close Ticket` |
| `flows/negative/close-without-rating.yaml` | Submit CSAT tanpa bintang ditolak (lembar tetap terbuka) |
| `flows/negative/reassign-without-reason.yaml` | Reassign tanpa alasan ditolak (bottom sheet tetap terbuka) |
