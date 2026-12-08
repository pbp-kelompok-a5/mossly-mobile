# Sustainability Community — Flutter dan API Django

Community sekarang mendukung feed dan detail thread, buat/edit/hapus thread
sendiri, balasan dengan pagination, like/unlike optimistis, serta membaca post
achievement otomatis. Data tetap berasal dari backend Django yang sama dengan web.

## Fitur dan aturan

- Filter kategori dan username penulis, pagination feed, refresh, loading,
  keadaan kosong, serta pesan kegagalan dengan retry.
- Pencarian username memakai debounce 400 ms; submit dan hapus pencarian
  langsung berlaku. Filter baru dimulai dari halaman pertama. Respons request
  lama tidak mengganti hasil pencarian terbaru.
- Composer satu halaman dengan tombol Posting di kanan atas, judul/isi, kategori, dan penghitung karakter. Judul maksimal
  255 karakter, isi 5000, balasan 2000. Input dipertahankan saat request gagal.
- Hanya pemilik yang melihat menu edit/hapus; backend memeriksa izin kembali.
  Post achievement otomatis dapat dihapus pemilik, tetapi tidak dapat diedit.
  Kategori achievement hanya dibuat lewat integrasi Dashboard, bukan form manual.
- Like berubah langsung, dinonaktifkan selama request, diselaraskan dengan server,
  dan dikembalikan ketika request gagal. Feed dan detail memakai controller sama.
  Payload `is_liked` menyatakan state tujuan, sehingga pengulangan request tidak
  membalik state dua kali. Balasan ditampilkan setelah server mengonfirmasi.
- Ponsel membuka detail melalui route. Pada lebar minimal 1000 logical pixels,
  feed dan detail tampil berdampingan. Teks di atas skala 1,5 kembali ke satu
  kolom agar ruang baca tetap cukup. Kartu masuk dengan fade/slide dan ikon like
  memakai scale transition; animasi mengikuti preferensi reduce motion perangkat.
- Nama, username, dan avatar ditampilkan untuk penulis thread maupun balasan.
  Avatar tetap mengikuti pilihan ikon `sprout`, `leaf`, `tree` di backend.

## Tampilan dan font web

Community memakai tema khusus di `widgets/community_theme.dart`, dengan referensi
`static/css/community.css` pada proyek web. Font judul adalah **Red Hat Display**;
isi, metadata, dan kontrol memakai **Plus Jakarta Sans**. Keduanya memakai aset
font yang sudah terdaftar di pubspec, sehingga tidak mengunduh font dari jaringan.
Tema hanya membungkus halaman Community, detail, composer, dan dialog terkait.

Warna krem, paper, hijau moss/forest, oker, sage, dan garis kartu mengikuti web.
Kartu memiliki radius 22 px, bayangan tipis, badge kategori, metadata penulis/waktu,
judul, kutipan isi, serta footer aksi terpisah. Nama/kategori tetap menyesuaikan
lebar ponsel dan pembesaran teks. Tombol balasan pada kartu membuka diskusi.
Detail memakai kartu baca paper dan panel balasan sage; composer tetap satu layar.

## Endpoint

`ApiClient` menambahkan `/api/v1`, header token, dan JSON. Service memakai path
berikut dengan trailing slash:

| Method | Path | Hasil |
| --- | --- | --- |
| GET | `/auth/me/` | ID akun untuk menu pemilik |
| GET | `/community/threads/?category=&author=&page=` | Feed, 8 thread per halaman |
| POST | `/community/threads/` | Buat thread `{title, body, category}` |
| GET | `/community/threads/<id>/` | Detail beserta hitungan like/reply |
| PATCH | `/community/threads/<id>/` | Edit thread manual sendiri |
| DELETE | `/community/threads/<id>/` | Hapus thread sendiri dan interaksinya |
| GET | `/community/threads/<id>/replies/?page=` | Balasan, 20 per halaman |
| POST | `/community/threads/<id>/replies/` | Balasan baru `{body}` |
| POST | `/community/threads/<id>/like/` | State tujuan `{is_liked: bool}`; balasan berupa thread terbaru |

GET balasan berisi `results` dan `pagination`; setiap reply berisi `id`, `body`,
`author`, dan `created_at`. Struktur feed/detail tetap kompatibel dengan CP1.
Timeout request adalah 20 detik. Error validasi, sesi berakhir, izin ditolak,
thread hilang, rate limit, server, dan jaringan diterjemahkan ke pesan pengguna.
Tidak ada retry otomatis pada request tulis untuk menghindari duplikasi post/reply.
Jika request tulis timeout, muat ulang dahulu untuk memeriksa apakah server sempat
menyimpannya sebelum mengirim kembali.

## Offline dan privasi sesi

`CommunityCache` menyimpan snapshot JSON feed/detail/halaman balasan yang pernah
berhasil dibuka. Cache dibatasi 40 entri dan tujuh hari, dipisah berdasarkan
server serta namespace acak per login, tanpa memasukkan token ke nama cache.
Namespace bertahan saat aplikasi dibuka kembali dan dirotasi ketika login;
logout menghapus semua snapshot Community. Request terlambat dari sesi lama
tidak dapat menulis kembali cache sesi tersebut.

Strategi baca adalah network-first. Hanya kegagalan jaringan/timeout yang memakai
snapshot; HTTP 401/403/404 tidak disamarkan oleh cache dan menghapus snapshot.
Data rusak atau error HTTP lain tetap ditampilkan sebagai kegagalan. Like yang
berhasil direkonsiliasi ke snapshot feed dan detail tanpa membuang halaman lain;
create/edit/delete/reply menginvalidasi cache lalu UI memuat ulang data terkait.
Respons baca yang dimulai sebelum mutasi tidak boleh menulis snapshot usang.

Saat offline, UI menampilkan waktu snapshot dan menonaktifkan aksi tulis.
Halaman yang belum pernah dibuka tidak dapat dibaca offline. Tidak ada antrean
pengiriman offline. Snapshot di SharedPreferences adalah data lokal biasa,
bukan penyimpanan terenkripsi. Ini cache aplikasi yang disengaja untuk sesi
aktif; respons HTTP personal tetap memakai `Cache-Control: no-store`.

## Arsitektur dan trade-off untuk Q&A

- `models/`: model immutable dan validasi JSON.
- `services/community_service.dart`: kontrak HTTP dan strategi network-first.
- `services/community_cache.dart`: serialisasi penyimpanan, batas cache, timestamp.
- `services/community_controller.dart`: satu sumber state thread, pending like,
  versi mutasi per thread, dan generation request feed. Dibagikan ke detail agar
  perubahan like konsisten tanpa menambah package state management.
- `pages/`: feed adaptif, detail dan diskusi, serta composer satu halaman.
- `widgets/`: identitas penulis, kartu, statistik interaktif, dan feedback.

Controller dimiliki CommunityPage dan dibersihkan di dispose. Tidak ada controller
global yang berisiko membawa state akun lama ke login berikutnya. Service tetap
memakai ApiClient/Session bersama, sehingga modul lain tidak perlu mengubah
cara autentikasinya. Pemuatan tab pertama tetap ditunda sampai Community terlihat.

Pagination dipilih dibanding memuat semua balasan sekaligus agar payload tetap
terbatas. Backend memakai queryset `threads_for` yang sudah memiliki
`select_related`, `Subquery` hitungan, dan `Exists` status like. Test memastikan
feed tetap dua query database pada autentikasi test, bukan query tambahan per kartu.
Write API memakai transaksi/row lock dan constraint like unik. Batas request web
juga diterapkan untuk create/edit, delete, reply, serta like di DRF.

Offline memakai snapshot eksplisit, bukan menyamakan in-memory state dengan
cache offline. Optimistic UI dipakai pada aksi like yang mudah dibalik; create
thread dan balasan menunggu server agar tidak menampilkan konten yang belum tersimpan.
Penghargaan tetap ditentukan Dashboard di backend dan dipublikasikan melalui
service achievement yang sudah ada; Flutter tidak dapat mengklaim badge sendiri.

## Menjalankan dengan PWS

Aplikasi memakai backend deployment PWS secara default:
`https://tania-ju-mossly.pws.cs.ui.ac.id`.
Akun, token, thread, dan interaksi berasal dari database PWS yang sama dengan web.
Konfigurasi VS Code **Mossly Chrome — PWS** mengikuti default tersebut tanpa
override API. Untuk menjalankan dari terminal:

```sh
flutter run -d chrome
```

Hentikan proses Flutter sebelumnya sebelum menjalankan ulang jika sebelumnya
pernah memakai dart-define server lain. Login memakai akun PWS yang sudah ada.
Tidak perlu menjalankan Django di laptop, membuat akun pengganti, atau menyalin
database. Konfigurasi debug API dan skrip pengujian server sementara telah dihapus.

Endpoint Community baru sudah tersedia di deployment PWS. Pemeriksaan read-only
OPTIONS menunjukkan POST diizinkan pada koleksi thread dan route like/reply;
respons 401 tanpa token berarti autentikasi tetap diperlukan. Pengujian aksi
tulis produksi dilakukan melalui akun pengguna di aplikasi, bukan akun uji yang
dibuat otomatis pada server PWS. Settings deployment dan database PWS tidak diubah
oleh pembersihan konfigurasi Flutter ini.

## Pengujian dan demo rubrik

```sh
flutter analyze --no-pub
flutter test --no-pub
# Dari checkout backend Django:
.venv/bin/python manage.py test community --noinput
```

Test Community Flutter mencakup kontrak HTTP, debounce, respons filter terbalik,
state like yang berubah sebelum respons server, rollback, double tap, stale read,
cache offline setelah restart, logout/rotasi akun, TTL/batas cache, composer,
balasan gagal lalu berhasil, menu pemilik, konfirmasi hapus, aturan auto-post,
layout tablet, serta layar 320 px dengan skala teks 1,8.
Test widget merender preview tablet ke `build/community-qa/tablet.png` untuk QA.
Backend diuji untuk autentikasi, kepemilikan, validasi, cascade delete, idempotensi
like, pagination reply, rate limit, respons personal no-store, dan jumlah query.

Alur demo yang disarankan:

1. Buka feed dan ubah filter; ketik cepat untuk menunjukkan debounce.
2. Buat cerita melalui composer, lalu edit dan uji batal/konfirmasi hapus.
3. Like dari feed dan detail; simulasikan server gagal untuk menunjukkan rollback.
4. Kirim reply; ketika gagal, tunjukkan bahwa draft tidak hilang.
5. Buka detail, putus koneksi, dan refresh untuk menunjukkan snapshot serta waktu
   pembaruannya. Sambungkan kembali untuk melanjutkan interaksi.
6. Tampilkan layout tablet dan ponsel serta opsi reduce motion.
7. Jelaskan trade-off di atas dengan menunjuk kode dan bukti test.

Kriteria rubrik teknis memiliki implementasi dan test yang dapat didemonstrasikan.
Kontribusi lintas anggota, review PR, kemampuan refactoring live, kualitas
presentasi, dan dukungan Q&A harus dibuktikan melalui aktivitas tim dan penilaian
langsung; kode ini tidak membuktikan semuanya secara otomatis.

## AI Disclosure

Implementasi dan pengujian dibantu Codex berdasarkan kode web serta kontrak model
Django. Pemilik modul perlu meninjau perubahan di kedua repo, memahami alur async,
cache dan optimistic state, serta memverifikasi koneksi ke backend tujuan pada
perangkat sebelum demo.
