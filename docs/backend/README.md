# Backend onboarding untuk mobile

Form Flutter mengikuti `PreferencesForm` Mossly web. Patch `onboarding.patch`
dibuat terhadap repo `https://github.com/pbp-kelompok-a5/mossly`, commit
`12c961b`. Patch mengubah Accounts saja, tanpa migration atau perubahan model.

Implementasi backend juga tersedia di [PR web #47](https://github.com/pbp-kelompok-a5/mossly/pull/47).
PR tersebut sudah merged berdasarkan pemeriksaan 8 Desember 2026, dan endpoint
onboarding PWS sudah berhasil diuji. Patch di sini adalah referensi untuk checkout
lama; jangan menerapkannya lagi pada backend yang sudah berisi perubahan ini.
Workflow PWS dipicu oleh push ke `main`. Pengujian lanjutan tidak melakukan merge,
commit, atau push.

## Terapkan di repo Django

Jalankan dari root repo **web**, bukan repo Flutter:

```bash
git apply --check /Users/sheva/Desktop/mossly-mobile/docs/backend/onboarding.patch
git apply /Users/sheva/Desktop/mossly-mobile/docs/backend/onboarding.patch
python manage.py test accounts
```

Review perubahan dan deploy backend melalui alur deployment kelompok. Repo
mobile ini tidak otomatis mem-push atau men-deploy backend. Jika kode web sudah
berubah, selesaikan perbedaan sebelum menerapkan patch; jangan memaksa apply.

## Kontrak API

`POST /api/v1/auth/onboarding/`, header `Authorization: Token <token>`:

```json
{
  "avatar": "sprout",
  "primary_mode": null,
  "focus_areas": ["energi", "sampah"],
  "share_achievements": false
}
```

- `avatar`: wajib, `sprout`, `leaf`, atau `tree`.
- `primary_mode`: ID moda aktif dari `GET /api/v1/carbon/modes/`, atau `null`.
- `focus_areas`: list unik berisi `transportasi`, `sampah`, `plastik`, `energi`,
  `makanan`; boleh kosong.
- `share_achievements`: wajib dikirim sebagai boolean, termasuk `false`.
- Respons `200`: objek profil dengan bentuk yang sama seperti `GET /auth/me/`.
- `is_onboarded` dan `onboarded_at` ditentukan server. Client tidak dapat
  menandai selesai melalui field buatan sendiri atau mengubah profil user lain.
- Pengiriman ulang setelah selesai mengembalikan profil yang sudah tersimpan;
  tidak menimpa preferensi atau timestamp pertama, sama seperti form web.
- Pilihan onboarding hanya menyimpan preferensi, tanpa membuat Trip/Habit/Goal.
- `400`: error field; `401`: token tidak valid. Respons tidak boleh di-cache.

Flutter mengambil `/auth/me/` setelah login, register, dan pemulihan token saat
aplikasi dibuka. Akun belum onboarded diarahkan ke form; kegagalan profil
menampilkan retry/logout. Home hanya dibuka setelah server menyatakan selesai.
Jika backend PWS belum menerima patch, menyimpan onboarding akan menampilkan
pesan layanan belum tersedia; aplikasi tidak menyimpan status selesai palsu.

## Menjalankan keduanya secara lokal

Di repo Django dengan environment Python dan dependencies yang sudah siap:

```bash
python manage.py migrate
python manage.py runserver 127.0.0.1:8000
```

Di repo Flutter (terminal berbeda):

```bash
flutter run -d chrome --web-port 8766 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Akun database lokal terpisah dari akun PWS. Untuk server PWS, jalankan Flutter
tanpa override `API_BASE_URL` setelah backend dideploy. Untuk Android emulator,
alamat laptop adalah `http://10.0.2.2:8000`; konfigurasi transport HTTP lokal
perlu disesuaikan jika platform membatasinya. Verifikasi perangkat tetap perlu
untuk penyimpanan sesi dan siklus tutup/buka aplikasi yang sebenarnya.

## Validasi implementasi

- Seluruh test Accounts dan API baca Community Django: 106 lolos, termasuk
  onboarding, identitas penulis, autentikasi, dan kompatibilitas web.
- Seluruh 86 test Flutter lolos; `flutter analyze` tanpa temuan. Test identitas
  Community mencakup penulis feed/detail, tiga avatar, fallback username, dan
  perubahan nama/avatar setelah refresh detail. Callback refresh detail
  diperbaiki agar tidak mengembalikan Future dari `setState`.
- Request nyata service Flutter ke Django lokal: register, modes, onboarding,
  pengiriman ulang, profil, logout, penolakan token lama, dan login ulang berhasil.
- Flutter widget test mencakup register ke onboarding, pemulihan sesi, pilihan
  opsional, error/retry, respons tidak valid, 401/404, loading, dan layar kecil.
- Request HTTP nyata ke PWS berhasil: register (201), onboarding/profil (200),
  logout (204), penolakan token lama (401), dan login ulang (200). Preferensi dan
  timestamp onboarding tetap tersimpan setelah login ulang. Sesi uji PWS dilogout.
- Chrome dengan build web dan Django lokal: login akun QA berhasil, tab ditutup
  dan dibuka kembali, lalu profil tetap akun yang sama tanpa login ulang. Nama
  penulis pada feed dan detail Community sesuai. Ini membuktikan penyimpanan sesi
  browser nyata, terpisah dari pengujian HTTP PWS; tidak mengklaim full quit/restart
  Chrome atau proses Android/iOS sudah diuji.
- Tampilan Flutter dapat dibaca melalui tombol `Enable accessibility`. Hasil
  capture layar yang kosong saja tidak membuktikan aplikasi gagal berjalan.
- Tes langsung Android/iOS belum dilakukan: tidak ada HP terhubung, Android SDK,
  Android Studio, Xcode, atau simulator tersedia pada lingkungan pengujian.
- Berikutnya di HP/emulator: register → onboarding → profil → logout → login;
  tutup/buka aplikasi; uji keyboard, scroll, tombol kembali, dan koneksi gagal.
  Gunakan akun pada server yang sama dengan `API_BASE_URL`.

## Login username

Login dikembalikan ke **Username + Kata sandi**, seperti klien sebelumnya.
Request ke `POST /api/v1/auth/login/` memakai
`{"username":"nama_akun","password":"..."}`. Password tidak di-trim.
Email tetap bagian dari data registrasi dan profil; tidak digunakan sebagai
identitas login pada mobile. Rencana login email dibatalkan dan patch email
lama tidak perlu diterapkan.

Perubahan ini tidak mengubah database, ID akun, password tersimpan, token, atau
kepemilikan perjalanan, habit, goal, dan Community. Akun lama dapat dipakai
langsung tanpa registrasi ulang. Perbaikan tombol hapus password, fokus setelah
tombol mata, onboarding, dan profil tetap dipertahankan.

## Profil sesuai web

Mobile menyediakan avatar pilihan pengguna, nama tampilan, username/email/umur
sebagai identitas, ringkasan preferensi, tombol **Edit profil**, refresh, logout,
dan **Hapus akun**. Editor memakai field dan validasi yang sama dengan
`ProfileForm` web: `display_name`, `avatar`, `primary_mode`, `focus_areas`, dan
`share_achievements`. Form onboarding dan editor profil berbagi komponen.

Backend tambahan ada di `profile.patch`, terhadap commit `9140e33` dengan login
username dan endpoint onboarding. Patch tidak membutuhkan migration atau
perubahan data akun. Tidak ada dependency login email. Dari repo Django:

```bash
git apply --check /Users/sheva/Desktop/mossly-mobile/docs/backend/profile.patch
git apply /Users/sheva/Desktop/mossly-mobile/docs/backend/profile.patch
python manage.py test accounts community.tests_api
```

- `PATCH /api/v1/auth/me/`: menyimpan hanya field profil di atas untuk akun
  pemilik token. Partial update mempertahankan preferensi yang tidak dikirim.
  Respons berupa profil lengkap, identik dengan `GET /auth/me/`. Username,
  email, umur, hak admin, status, dan timestamp onboarding tidak diubah.
- `POST /api/v1/auth/delete/`: menerima `password` saat ini dan `confirm: true`,
  memakai `DeleteAccountForm` web. Password salah atau konfirmasi tidak lengkap
  menghasilkan `400`. Server mengunci dan memeriksa ulang akun terkini sebelum
  menghapus. Sukses `204`; data terkait mengikuti cascade model Django yang
  sama dengan web. UI memberi peringatan lengkap, checkbox konfirmasi, dan opsi
  batal. Tidak ada akun PWS yang dihapus dalam pengujian.
- Semua endpoint membutuhkan autentikasi dan tidak di-cache. Perubahan profil
  tercermin di identitas penulis Community karena sumber datanya tetap sama.
- Test: 86 Flutter dan 106 Django lolos. Request HTTP nyata ke Django lokal
  membuktikan penyimpanan profil dan pembaruan identitas Community. Percobaan
  hapus dengan password salah ditolak, akun dan token tetap valid. Penghapusan
  sukses hanya diuji pada database test sementara.

Preview profil lengkap pada port 8780 memakai Django lokal. Preview port 8781
memakai API PWS agar akun web yang sudah ada dapat digunakan. API simpan/hapus
profil di PWS tetap perlu diperbarui sebelum fitur tersebut dapat digunakan di
sana. Push ke branch fitur saja tidak memicu workflow deploy PWS yang berjalan
dari `main`; deployment langsung membutuhkan akses PWS yang terautentikasi.
