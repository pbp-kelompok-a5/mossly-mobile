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

- Seluruh test Accounts dan API baca Community Django: 97 lolos, termasuk
  onboarding, identitas penulis, autentikasi, dan kompatibilitas web.
- Seluruh 75 test Flutter lolos; `flutter analyze` tanpa temuan. Test identitas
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

## Login email

Halaman login mobile sekarang memakai **Email + Kata sandi**, dengan validasi
email, keyboard email, dan autofill email. Username tetap diminta ketika daftar
dan dipakai sebagai identitas publik profil/Community.

Perubahan backend tersedia di `email-login.patch`, dibuat terhadap commit
`9140e33`. Terapkan hanya pada checkout web yang belum berisi perubahan login
email; endpoint onboarding harus sudah ada. Perubahan ini masih lokal dan tidak
otomatis masuk ke PWS, commit, push, atau PR.

```bash
# Dari root repo Django:
git apply --check /Users/sheva/Desktop/mossly-mobile/docs/backend/email-login.patch
git apply /Users/sheva/Desktop/mossly-mobile/docs/backend/email-login.patch
python manage.py test accounts community.tests_api
```

Request mobile: `POST /api/v1/auth/login/` dengan
`{"email":"nama@example.com","password":"..."}`. Backend mencocokkan email
tanpa membedakan huruf besar/kecil, lalu memakai autentikasi Django yang sama.
Password tidak di-trim. Respons tetap `{token, user}`; user ID dan username
publik tidak berubah. Email lama yang duplikat ditolak, tanpa memilih akun
secara acak. Email tidak pernah dicoba sebagai username akun lain.

API tetap menerima request `username` dari klien lama agar kompatibel, tetapi
form mobile hanya menawarkan email. Request berisi kedua identitas ditolak.
Form login web berbasis session tetap seperti semula.

Validasi lokal: 103 test Django Accounts + API Community lolos, termasuk login
email case-insensitive, password salah, akun nonaktif, email lama duplikat,
identitas ambigu, password dengan spasi, dan klien username lama. Request HTTP
nyata login email dan baca profil ke Django lokal juga berhasil. Ini belum
membuktikan login email sudah tersedia di PWS; deploy backend perlu dilakukan
terpisah setelah persetujuan pemilik repo.
