# 🌳 Mossly Mobile

Aplikasi mobile Mossly, dibangun dengan Flutter untuk Proyek Akhir Semester PBP (CSGE602022) Gasal 2026/2027. Ini adalah versi mobile dari situs web [Mossly](https://tania-ju-mossly.pws.cs.ui.ac.id/) (Proyek Tengah Semester).

## 📱 Deskripsi Aplikasi

**Mossly** membantu pengguna membangun gaya hidup berkelanjutan lewat pelacakan jejak karbon perjalanan, pengelolaan kebiasaan dan goal, pencapaian personal, dan komunitas. Nama Mossly diambil dari kata *moss*, lumut yang tumbuh perlahan namun konsisten: perubahan besar dimulai dari langkah kecil.

Di aplikasi mobile, pengguna dapat mencatat perjalanan dan melihat estimasi emisinya, melakukan check-in kebiasaan harian, memantau progres goal, melihat ringkasan dan badge di dashboard, serta berbagi di komunitas. Seluruh data sama dengan yang tampil di situs web.

## 👥 Kelompok A-05

| Nama | NPM | Modul |
| --- | --- | --- |
| Fildza Hasnalia Nabila | 2506625003 | Personal Sustainability Dashboard |
| Sheva Aquila Mahardika | 2506622033 | Login & Onboarding |
| Tania Ju | 2506608123 | Sustainable Habit & Goal Tracker |
| Callysta Arviana | 2506619045 | Carbon Footprint Tracker |
| Isybal Sama Eleazar Malau | 2506623963 | Sustainability Community |

## 🧩 Modul dan Pembagian Kerja

Setiap anggota melanjutkan modul yang sama dengan Proyek Tengah Semester, yang mencakup endpoint Django REST Framework di proyek web dan halaman Flutter di repositori ini.

1. **Login & Onboarding**  
*Dikerjakan oleh Sheva Aquila Mahardika*  
Tab **Profil** · `lib/features/accounts/`  
Modul ini menangani registrasi, login, logout, serta pengelolaan sesi berbasis token untuk menjaga status autentikasi pengguna. Tersedia juga *onboarding form* setelah menyelesaikan registrasi untuk menyesuaikan data awal untuk input bagian tracker nantinya. Modul ini juga akan menyediakan data identitas yang diambil untuk tampilan di modul *Sustainability Community*.

2. **Carbon Footprint Tracker**  
*Dikerjakan oleh Callysta Arviana*  
Tab **Karbon** · `lib/features/carbon/`  
Modul ini memungkinkan pengguna mencatat perjalanan sehari-hari dan menghitung estimasi emisi karbon yang dihasilkan. Pengguna memasukkan titik asal dan tujuan, yang kemudian diproses melalui public API sehingga jarak tempuh dihitung otomatis, bukan diinput manual. Jarak tersebut dikalikan dengan faktor emisi sesuai moda transportasi yang dipilih untuk menghasilkan estimasi emisi CO2 per perjalanan. Seluruh riwayat perjalanan disimpan di server dan ditampilkan sebagai daftar data perjalanan, sedangkan visualisasinya ada di modul *Personal Sustainability Dashboard*.

3. **Sustainable Habit & Goal Tracker**  
*Dikerjakan oleh Tania Ju*  
Tab **Habit & Goal** · `lib/features/habits/`  
Modul ini membantu pengguna membangun kebiasaan berkelanjutan sekaligus mencapai target spesifik. Pada bagian *Habit*, pengguna dapat membuat, mengedit, dan menghapus kebiasaan harian yang bersifat *recurring* (misalnya membawa tumbler atau memilah sampah), melakukan dan membatalkan *check-in*, serta melihat status hari ini dan *streak* setiap kebiasaan. Pada bagian *Goal*, pengguna dapat membuat target dengan *deadline* tertentu (misalnya "naik transportasi umum 20 kali dalam sebulan"), mencatat progres, dan mencentang item *checklist*, dengan *progress bar* untuk memantau penyelesaiannya. Setiap kali sebuah *goal* selesai atau sebuah *habit* mencapai *milestone streak* tertentu, pencapaian tersebut direkap oleh modul *Personal Sustainability Dashboard*.

    **Perubahan scope:** riwayat habit dan goal serta fitur mengedit dan menghapus *goal* tidak dibuat di aplikasi mobile, semuanya tetap tersedia di situs web.

4. **Sustainability Community**  
*Dikerjakan oleh Isybal Sama Eleazar Malau*  
Tab **Komunitas** · `lib/features/community/`  
Modul ini menyediakan forum sosial tempat pengguna berbagi tips dan pengalaman seputar gaya hidup berkelanjutan. Pengguna dapat membuat, mengedit, dan menghapus *thread* miliknya sendiri, memberikan reply pada *thread* orang lain, serta memberi like/unlike. Setiap *thread* dapat diberi tag/kategori (misalnya tips, achievement, atau general) untuk memudahkan navigasi. Nama dan avatar penulis pada setiap thread/reply diambil dari modul *Login* berdasarkan *user_id*. Modul ini juga menampilkan post otomatis saat pengguna meraih achievement baru, dengan data pencapaian yang berasal dari modul *Personal Sustainability Dashboard*.

5. **Personal Sustainability Dashboard**  
*Dikerjakan oleh Fildza Hasnalia Nabila*  
Tab **Dashboard** · `lib/features/dashboard/`  
Modul ini berfungsi sebagai halaman rekap terpusat yang mengagregasi data dari seluruh modul lain: total emisi dari *Carbon Footprint Tracker*, kebiasaan dan progress goal dari *Sustainable Habit & Goal Tracker*, serta aktivitas dari *Sustainability Community*. Modul ini menjadi pemilik utama logika penentuan achievement/badge dan menyediakan data pencapaian baru untuk ditampilkan di modul Community. Ringkasan aktivitas ditampilkan dalam bentuk visualisasi yang lebih mudah dibaca user.

## 💻 Peran Pengguna

- **Pengunjung (belum login):** hanya dapat membuka halaman login dan registrasi.
- **User (sudah login):** mengelola profil, mencatat perjalanan dan melihat estimasi emisi, mengelola habit dan goal, memantau dashboard dan badge, serta membuat thread, membalas, dan memberi like di komunitas. Setiap pengguna hanya dapat melihat dan mengubah data miliknya sendiri (kecuali feed komunitas yang terbuka untuk semua user).

## 🔄 Alur Integrasi Data dengan Situs Web

Aplikasi tidak menyimpan data sendiri. Semua data dibaca dari dan dikirim ke situs web Django di PWS melalui web service Django REST Framework.

1. **Login.** Aplikasi mengirim username dan password ke `POST /api/v1/auth/login/`. Django memeriksa akun yang sudah ada dan membalas JSON berisi token. Akun serta data web/mobile tetap sama; pengguna tidak perlu mendaftar ulang.
2. **Menyimpan token.** Token disimpan di perangkat (`lib/core/session.dart`), sehingga pengguna tetap login saat aplikasi dibuka kembali.
3. **Request.** Setiap halaman memanggil web service secara asinkron lewat `ApiClient` (`lib/core/api_client.dart`), yang menambahkan header `Authorization: Token <token>`.
4. **Di sisi Django.** View DRF mengenali pengguna dari token, mengambil atau mengubah data di database yang sama dengan situs web (memakai model dan logika yang sama), lalu serializer mengubahnya menjadi JSON.
5. **Menampilkan.** Aplikasi mengubah JSON menjadi objek model Dart (`fromJson`) dan menampilkannya dengan widget.
6. **Hasilnya.** Data yang dibuat di aplikasi langsung terlihat di situs web, dan sebaliknya.

```text
- Flutter (widget) → ApiClient → HTTPS + token → Django REST Framework (view + serializer) → database PWS

- Flutter (widget) ← model Dart ← JSON
```

## 🔗 Tautan

- **Desain Figma:** https://www.figma.com/design/xMVSWGoAmsCNbc0IrEX4gX/PBP-LETSGOOO?node-id=1-2&t=x38m96qwHWQtBWqr-1 *(halaman desain mobile ditandai: Mobile · Modul)*
- **Situs web (PWS):** https://tania-ju-mossly.pws.cs.ui.ac.id/
- **Repositori web:** https://github.com/pbp-kelompok-a5/mossly
- **Video Promosi:** https://youtu.be/rLX52ac1xN8
- **APK:** https://github.com/pbp-kelompok-a5/mossly-mobile/releases/tag/v1.0.0

## 🗂️ Struktur Proyek

```text
lib/
├── main.dart              # Titik masuk
├── app.dart               # MaterialApp, tema, provider
├── core/                  
│   ├── config.dart        # Alamat server
│   ├── session.dart       # Token login
│   ├── api_client.dart    # Pemanggilan web service
│   ├── theme.dart         # Warna dan jarak, selaras dengan situs web
│   └── widgets/           # Widget bersama
├── shell/home_shell.dart  # Bottom navigation lima tab
└── features/<modul>/      # Satu folder per modul
    ├── models/            # Kelas data + fromJson
    ├── services/          # Pemanggilan endpoint modul
    ├── pages/             # Halaman
    └── widgets/           # Widget khusus modul
```

## Carbon Footprint Tracker

Halaman Carbon menampilkan riwayat dan ringkasan dari Django REST Framework melalui `ApiClient` bersama. Data perjalanan tidak disimpan sebagai data contoh di aplikasi. Ringkasan mengikuti filter transportasi dan mencakup seluruh hasil, termasuk perjalanan pada halaman lain. Setiap halaman berisi maksimal 20 perjalanan.

| Method | Endpoint | Data |
| --- | --- | --- |
| GET | `/api/v1/carbon/modes/` | Moda aktif dan preferensi akun |
| GET, POST | `/api/v1/carbon/trips/` | Riwayat dan ringkasan, atau simpan perjalanan |
| GET, PATCH, DELETE | `/api/v1/carbon/trips/<id>/` | Detail, edit, atau hapus perjalanan |
| GET | `/api/v1/carbon/geocode/` | Cari alamat Indonesia |
| GET | `/api/v1/carbon/reverse/` | Ubah pin peta atau GPS menjadi alamat |
| GET | `/api/v1/carbon/route/` | Estimasi jarak, waktu, emisi, dan geometri rute |

Django memvalidasi pemilik perjalanan serta token lokasi, memilih faktor emisi berdasarkan moda dan tanggal, dan menghitung ulang hasil saat input rute berubah. Perjalanan yang disimpan dari Flutter masuk ke riwayat akun yang sama di web. [Desain Carbon di Figma](https://www.figma.com/design/xMVSWGoAmsCNbc0IrEX4gX/PBP-LETSGOOO?node-id=965-3159).

Untuk mencoba API baru sebelum rilis PWS, jalankan Django dari repo web yang berisi endpoint di atas. Pastikan migrasi sudah diterapkan dan `GEOAPIFY_API_KEY` tersedia di backend. Jalankan perintah berikut di terminal terpisah.

```bash
# Repo Django
python manage.py runserver 127.0.0.1:8000

# Repo Flutter
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Login menggunakan akun dari database Django yang sedang dijalankan. Untuk emulator Android, gunakan `http://10.0.2.2:8000` sebagai `API_BASE_URL`.

```bash
flutter analyze
flutter test test/features/carbon/carbon_test.dart
```

### AI Disclosure — Accounts (Sheva Aquila Mahardika)

**Cakupan dan strategi prompt.**
 AI yang digunakan adalah ChatGPT Codex. Bantuan AI bersifat substansial: sebagian besar kode tambahan modul Accounts pada Flutter, perubahan pendukung backend, serta tes otomatis ditulis dan dijalankan dengan bantuan AI. Prompt diberikan bertahap dengan konteks kode proyek, referensi Mossly web, desain kelompok, pesan error, dan hasil percobaan aplikasi. Saya memberikan koreksi kebutuhan, meminta konfirmasi untuk tindakan tertentu.

AI membantu pada:

- Implementasi dan penyesuaian halaman login, registrasi, onboarding, serta profil menggunakan widget Flutter dan tema bersama kelompok.
- Integrasi Flutter dengan Django REST Framework melalui `ApiClient`, autentikasi token, penyimpanan token menggunakan `SharedPreferences`, dan logout yang mencabut token melalui backend.
- Registrasi dengan login otomatis, validasi input termasuk umur minimal 18 tahun, serta penanganan loading, error, dan percobaan ulang.
- Pemeriksaan profil setelah login, registrasi, dan pemulihan sesi. Akun yang belum menyelesaikan onboarding diarahkan untuk melengkapi preferensi sebelum masuk ke halaman utama.
- Form onboarding dan edit profil yang mengikuti field Mossly web, termasuk avatar, nama tampilan, transportasi utama, area fokus, dan pengaturan berbagi achievement.
- Fitur hapus akun dengan password saat ini, konfirmasi eksplisit, pesan peringatan, dan pilihan batal.
- Perbaikan pengeditan password, tombol tampil/sembunyikan password, pencocokan identitas pengguna dengan Community, pengujian integrasi, penyelesaian konflik Git.

**Pengkritisan dan verifikasi.** Hasil AI saya coba dan koreksi berdasarkan kebutuhan modul:

- Login sempat diubah menjadi email. Setelah mempertimbangkan akun yang sudah digunakan anggota kelompok, saya menanyakan terkait pengembalian ke username dan password agar akun serta data sebelumnya tetap dapat digunakan.
- Input password pada registrasi dan login sempat sulit dihapus. Saya melaporkan masalah tersebut, lalu meminta perbaikan fokus dan tombol hapus password.
- Perubahan terbaru Dashboard, Carbon, Habit & Goal, dan Community menimbulkan konflik integrasi. Penyelesaiannya mempertahankan perubahan anggota lain dan menyesuaikan navigasi serta tes yang berkaitan dengan Accounts.

Karena sebagian tes saya menanyakan ke AI, hasilnya tidak saya anggap sebagai satu-satunya bukti kebenaran. Pengujian service belum membuktikan seluruh interaksi antarmuka dan perilaku aplikasi pada perangkat nyata. Pengujian langsung di HP atau emulator, termasuk keyboard, tombol kembali, koneksi gagal, dan sesi setelah aplikasi ditutup sepenuhnya, masih perlu dilakukan. Bantuan AI tidak saya nyatakan sebagai kode yang seluruhnya ditulis mandiri; saya tetap bertanggung jawab untuk meninjau, memahami, dan menjelaskan implementasi yang dikumpulkan.

### AI Disclosure - Community (Isybal Sama Eleazar Malau)
Cakupan dan strategi prompt. AI yang digunakan adalah ChatGPT Codex sebagai asisten pengembangan modul Sustainability Community pada Flutter dan endpoint Django REST Framework pendukungnya. Prompt diberikan secara iteratif dengan konteks struktur proyek, kode Community web, kontrak JSON, referensi desain, pesan error, dan hasil pengujian. Setiap perubahan ditinjau kembali agar sesuai dengan kebutuhan modul dan integrasi aplikasi.

AI membantu pada:
- Implementasi feed, detail, CRUD thread, balasan, dan like/unlike.
- Optimistic like dengan rollback, cache offline per sesi, serta pencarian dengan debounce.
- Endpoint DRF, validasi kepemilikan, rate limit, dan optimasi query.
- Composer, layout responsif ponsel/tablet, serta penyelarasan font dan warna dengan web.
- Penelusuran error, penyusunan test Flutter/Django, dan dokumentasi.
Pengkritisan dan verifikasi. Hasil AI tidak selalu langsung sesuai dengan kondisi aplikasi:
- Test lokal sempat lulus ketika endpoint tulis belum tersedia di PWS. Masalah ditemukan melalui respons HTTP dan diselesaikan dengan deployment backend yang sesuai.
- Perubahan konfigurasi API memerlukan restart penuh; indikator pada tampilan saja belum cukup untuk memastikan server yang digunakan.
- Kartu composer yang lebih sempit menyebabkan overflow 18 px pada layar 320 px dengan teks diperbesar. Label diperbaiki menggunakan Flexible, lalu pengujian diulang.
- Aset font yang tersedia belum otomatis diterapkan pada Community, sehingga ditambahkan tema khusus tanpa mengubah modul lain.
Test otomatis memeriksa respons API, validasi, state, cache, dan layout, tetapi belum sepenuhnya membuktikan kelancaran animasi atau keberhasilan seluruh alur di PWS. Pemeriksaan visual dan pengujian menggunakan akun nyata tetap diperlukan. Perbaikan kode juga dibantu AI; pemilik modul tetap bertanggung jawab memahami implementasi, meninjau perubahan, dan memperoleh peer review sebelum merge.

### AI Disclosure — Habit & Goal (Tania Ju)

**Cakupan dan strategi prompt.** AI yang digunakan adalah Claude. Bantuan AI bersifat substansial, AI terutama dibantu untuk membuat test.

**Pengkritisan dan verifikasi.** 
AI membantu pada:
- Logika penerapan ux yang mempermudah pengguna, seperti halaman dua tab dengan pemuatan data per tab, *pull-to-refresh*
- Pengembangan dan penyesuaian desain
- Perapian dan pembersihan kode
- Testing: sebagian besar test dibantu oleh AI

**Pengkritisan dan verifikasi.** Hasil AI tetap saya tinjau, coba, dan koreksi:
- Lolos test belum tentu tepat dan nyaman untuk interaksi user, sehingga fitur saya coba langsung di browser dan saya minta perbaikan jika interaksinya kurang sesuai
- AI dapat salah memahami instruksi, sehingga batasan dan hasil perubahannya perlu diperiksa sebelum diterima
- Tidak semua saran diterima. Keputusan tampilan dan perilaku fitur disesuaikan dengan kebutuhan modul

Sebagian besar test yang dibuat oleh AI memeriksa kontrak JSON, keadaan halaman, dan alur utama, tetapi belum membuktikan perilaku pada perangkat nyata dan server PWS. Pengujian langsung di HP atau emulator dengan akun nyata tetap saya lakukan. Saya tetap bertanggung jawab untuk meninjau, memahami, dan menjelaskan implementasi yang dikumpulkan.

### AI Disclosure — Personal Sustainability Dashboard (Fildza Hasnalia Nabila)

**Penggunaan AI**

Dalam proses pengembangan modul Personal Sustainability Dashboard, saya menggunakan Claude (Anthropic) sebagai asisten untuk membantu proses implementasi dan memahami berbagai aspek teknis dalam pengembangan aplikasi menggunakan Flutter.

AI digunakan untuk membantu beberapa hal berikut:
- Pengembangan tampilan Dashboard, meliputi hero section, kartu ringkasan informasi, dan koleksi badge berdasarkan kebutuhan fitur dan rancangan desain.
- Pemberian penjelasan dan alternatif penggunaan widget Flutter dalam menyusun layout serta komponen tampilan aplikasi.
- Pemahaman mengenai integrasi aplikasi Flutter dengan endpoint Django REST Framework, termasuk proses pengambilan dan pengolahan data JSON dari respons API.
- Penanganan berbagai kondisi pemuatan data, seperti loading, error, dan data kosong.
- Penelusuran penyebab kesalahan serta pemahaman terhadap alternatif solusi ketika menghadapi kendala selama proses pengembangan.

**Implementasi dan Pengujian**

Hasil implementasi disesuaikan dengan kebutuhan modul Dashboard, rancangan desain, dan struktur proyek aplikasi Mossly. Pengujian dilakukan melalui Chrome menggunakan akun yang terhubung dengan situs web PWS, terutama untuk memeriksa tampilan dan proses pemuatan data Dashboard.

### AI Disclosure - Carbon (Callysta Arviana)
1. Cakupan penggunaan AI dan strategi prompt
AI yang digunakan adalah ChatGPT Codex sebagai asisten pengembangan modul Carbon Footprint Tracker.

Saya menentukan kebutuhan dan batasan fitur, memberikan referensi desain, serta mengerjakan dan memperhatikan hasil implementasi apakah sudah sesuai dengan aplikasi yang ingin dibuat. Pengembangan dilakukan secara bertahap dengan menyertakan kode terkait, screenshot, pesan error, dan hasil pengujian sebagai konteks prompt.

Beberapa keputusan yang saya tentukan adalah penyederhanaan filter transportasi, penggabungan detail perjalanan ke kartu riwayat, penghapusan penggunaan GPS perangkat, serta mempertahankan pencarian alamat dan pemilihan titik peta. Saya menentukan tampilan mobile untuk mempertahankan identitas visual Mossly dan kode tetap mudah dipahami.

Bantuan AI mencakup:
- Menelaah kebutuhan tugas dan alur integrasi Flutter dengan API Django.
- Membantu penyesuaian desain mobile dan memberikan ide untuk melakukan revisi kode Carbon.
- Menjelaskan serta memperbaiki test dan membantu menelusuri pesan error.
Saya menjalankan pengujian dan build pada lingkungan lokal, melaporkan masalah yang ditemukan, serta melakukan commit, push, dan merge melalui Git dan GitHub.

2. Pengkritisan terhadap AI dan verifikasi
Saya tidak langsung menerima kesimpulan AI bahwa aplikasi sudah selesai. Saat mencoba pencarian alamat dan pemilihan titik peta, saya masih menemukan error 404, meskipun pemeriksaan lokal sebelumnya berhasil. Saya melakukan penelusuran ulang, yang menunjukkan bahwa endpoint backend belum terdeploy ke PWS. Kasus ini memperlihatkan bahwa keberhasilan test lokal belum membuktikan integrasi dengan server berjalan.

Dua test navigasi juga gagal setelah perubahan header Community tergabung. Test masih bergantung pada posisi judul di dalam AppBar. Penyesuaiannya perlu mempertahankan tujuan pengujian, yaitu memastikan halaman berhasil dibuka dan menerima respons API yang sesuai, bukan sekadar mengganti ekspektasi agar test lulus. Respons mock juga harus dibedakan berdasarkan endpoint agar tidak menutupi kesalahan data.

Saya turut meminta rekomendasi AI dicocokkan dengan panduan resmi. Contohnya, Bitrise sempat disebut wajib, padahal panduan membolehkan Bitrise atau GitHub Actions. Karena itu, penjelasan AI tentang ketentuan tugas tetap perlu diperiksa kembali.

Hasil analyzer, test otomatis, dan build APK memiliki batas pembuktian masing-masing. Pengujian langsung tetap diperlukan untuk memeriksa estimasi, penyimpanan, perubahan, penghapusan, dan sinkronisasi data dengan web. Saya bertanggung jawab untuk meninjau hasil bantuan dan memahami kode yang dikumpulkan.
