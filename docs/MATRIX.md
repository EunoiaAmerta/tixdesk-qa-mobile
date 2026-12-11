# Matriks Kasus Mobile — 24 TC-MOB

Sumber: worksheet *Master Manual Testing & QA Plan*, tab `04. TC - Mobile App (Android)`.

Fondasi: **2 flow login**, **perpindahan peran** (`switch-user-to-agent`),
**daftar tiket** (`list.yaml`), serta rangkaian state machine agent
(`claim` → `resolve` → `reopen`) — semuanya lulus di perangkat fisik lewat ADB nirkabel. Data uji dibuat lewat
`scripts/seed.py` (REST API), bukan UI. TC-MOB-002 **sudah lulus di perangkat fisik**
(Redmi/`RRCX90826FH`, APK debug arm64, backend dev).
TC-MOB-001 juga lulus. Perpindahan peran dalam satu perangkat
(`flows/auth/switch-user-to-agent.yaml`: user -> agent -> user) terverifikasi:
48 langkah COMPLETED, 0 FAILED. Sisanya mengikuti fase di
`tixdesk-qa-automation/docs/MOBILE_MAESTRO_PLAN.md`.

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
| TC-MOB-009 | Ticket List | Isolasi antrean tiket divisi kerja pada antarmuka staf agen | Pass | belum dibuat |
| TC-MOB-010 | State Machine | Staf agen mengklaim tiket Open divisinya menjadi In Progress | Pass | `flows/state/claim.yaml` — **lulus di perangkat** |
| TC-MOB-011 | State Machine | Staf agen menunda tiket (Pending) setelah mengirim pesan klarifikasi publik | Pass | belum dibuat |
| TC-MOB-012 | State Machine | Penolakan aksi pending jika pesan obrolan publik terakhir dikirim oleh klien | Pass | belum dibuat |
| TC-MOB-013 | State Machine | Staf agen melanjutkan kembali penanganan tiket yang tertunda (Resume) | Pass | belum dibuat |
| TC-MOB-014 | State Machine | Staf agen menyelesaikan penanganan tiket In Progress (Resolve) | Pass | `flows/state/resolve.yaml` — **lulus di perangkat** |
| TC-MOB-015 | State Machine | Klien mengajukan banding (Reopen) pada tiket yang telah diselesaikan agen | Pass | `flows/state/reopen.yaml` — **lulus di perangkat** |
| TC-MOB-016 | State Machine | Klien menyetujui hasil perbaikan dan menutup tiket secara permanen (Close) | Pass | `flows/state/close.yaml` — **lulus di perangkat (3.2.0)** |
| TC-MOB-017 | Chat | Penguncian formulir chat saat membuka tiket Resolved (Banner Terkunci) | Pass | `flows/chat/locked-resolved.yaml` — **lulus di perangkat** |
| TC-MOB-018 | Chat | Penguncian permanen ruang obrolan pada tiket berstatus Closed | Fail | `/tmp/u6.xml`: tiket Closed masih punya EditText + `Add attachment`, tanpa banner terkunci |
| TC-MOB-019 | Chat | Pengiriman Catatan Internal oleh Agen dengan visualisasi badge khusus | Blocked | `# SKIP` — BUG-009 |
| TC-MOB-020 | Chat | Isolasi Catatan Internal agar tidak bocor ke antarmuka klien pelapor | Blocked | `# SKIP` — BUG-010 |
| TC-MOB-021 | Chat | Tampilan indikator pengetikan real-time (Typing Indicator) SignalR | Pass | belum dibuat |
| TC-MOB-022 | Chat | Pratinjau berkas lampiran PDF langsung di dalam aplikasi Android | Pass | `# SKIP` — BUG-012 |
| TC-MOB-023 | Division Routing | Pemindahan tiket ke divisi lain melalui Reassign Bottom Sheet | Pass | belum dibuat |
| TC-MOB-024 | Division Routing | Validasi kewajiban pengisian alasan mutasi pada form pemindahan divisi | Pass | belum dibuat |


## Flow chat yang sudah berjalan di perangkat

Flow berikut **tidak** memetakan satu-satu ke TC-MOB-017..020 (baris itu menguji
penguncian chat dan isolasi catatan internal, masih tertahan BUG-009/BUG-010).
Yang terbukti berjalan:

| Flow | Perilaku yang diverifikasi |
|---|---|
| `flows/chat/user-send-message.yaml` | End User mengetik lewat placeholder `Write a reply...`, kirim via `Send message`, pesan muncul di percakapan |
| `flows/chat/agent-internal-note.yaml` | Agent menyalakan sakelar `Catatan Internal`, mengirim catatan, catatan tampil |
| `flows/chat/agent-reply-user-sees.yaml` | Agent membalas pesan biasa pada tiket |
| `flows/chat/user-sees-agent-reply.yaml` | End User melihat balasan agent yang sama (mulai dari `clearState`) |
