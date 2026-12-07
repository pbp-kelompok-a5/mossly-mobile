# Backend onboarding untuk mobile

Form Flutter mengikuti `PreferencesForm` Mossly web. Patch `onboarding.patch`
dibuat terhadap repo `https://github.com/pbp-kelompok-a5/mossly`, commit
`12c961b`. Patch mengubah Accounts saja, tanpa migration atau perubahan model.

Implementasi backend juga tersedia di [PR web #47](https://github.com/pbp-kelompok-a5/mossly/pull/47).
Gunakan PR tersebut untuk review/merge; tidak perlu menerapkan patch lagi jika
commit yang sama sudah masuk. Repo web mewajibkan satu approving review dari
anggota dengan akses tulis sebelum merge. Workflow PWS dipicu oleh push ke `main`.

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

- Seluruh test Accounts Django: 79 lolos, termasuk onboarding dan kompatibilitas web.
- Request nyata service Flutter ke Django lokal: register, modes, onboarding,
  pengiriman ulang, profil, logout, penolakan token lama, dan login ulang berhasil.
- Flutter widget test mencakup register ke onboarding, pemulihan sesi, pilihan
  opsional, error/retry, respons tidak valid, 401/404, loading, dan layar kecil.
- Deployment PWS dan inspeksi UI browser/perangkat belum dilakukan.
