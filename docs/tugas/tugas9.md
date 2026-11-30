# Tugas 9

Bagian portofolio yang saya hubungkan ke API Django di tugas ini adalah Experience. Backend-nya ada di [Kiara996/myportofolio](https://github.com/Kiara996/myportofolio).

## Pertanyaan Reflektif

1. Mengapa kita menggunakan `@JsonSerializable(fieldRename: FieldRename.snake)` dan `@JsonKey(includeToJson: false)` alih-alih mengirim objek `Map<String, dynamic>` mentah langsung dari *widget*? Jelaskan satu *bug* yang dicegah atau dapat dicegah oleh pendekatan ini pada model bagianmu.

Ans: Kalau memakai `Map` mentah, nama kunci ditulis sebagai string di *widget* sehingga salah ketik tidak ketahuan saat kompilasi. Dengan kelas model, `FieldRename.snake` otomatis mengubah `endedAt` di Dart menjadi `ended_at` di JSON, dan `includeToJson: false` menjaga field yang hanya diisi server (seperti `id`, `started_at`, dan `star_count`) tidak ikut terkirim.

Contoh *bug* yang bisa dicegah ada di model Experience. Kalau saya menulis `{'endedAt': ...}` di *widget*, DRF tidak menolaknya, tetapi diam-diam membuang kunci yang tidak dikenal. Server tetap membalas 201, hanya saja tanggal selesainya hilang dan entri terus tampil "Sedang berlangsung". Dengan model, kuncinya pasti terkirim sebagai `ended_at`. Pemetaan ini juga dicek di `test/experience_model_test.dart`.

2. Mengapa `Future` yang diteruskan ke `FutureBuilder` harus diinisialisasi di dalam `initState()` alih-alih langsung di dalam `build()`, dan mengapa `ApiClient` sebaiknya melempar `ApiException` daripada mengembalikan `null` pada respons HTTP non-2xx?

Ans: `build()` bisa dipanggil berkali-kali, misalnya karena `setState`, rotasi layar, atau keyboard yang muncul. Kalau `Future` dibuat di dalamnya, setiap pemanggilan memulai *request* baru dan `FutureBuilder` kembali ke loading, jadi layar berkedip dan server menerima permintaan yang tidak perlu. `initState()` hanya jalan sekali per `State`, sehingga data baru diambil lagi hanya ketika `reload` dipanggil. Di `ApiListView` ada test yang memastikan `GET` hanya terjadi sekali walau widget dibangun ulang.

`null` tidak membedakan daftar kosong, token kedaluwarsa, akun tanpa izin, dan server error, padahal masing-masing perlu penanganan berbeda. `ApiException` membawa `statusCode`, jadi `callWithAuth` bisa memilih tindakan. Status 401 mengakhiri sesi dan meminta login lagi, sedangkan 403 dan 5xx cukup menampilkan pesan lewat `SnackBar`. Pengecualian juga tidak bisa terlewat begitu saja seperti `null` yang lupa dicek.

3. Bandingkan `SessionAuthentication` milik Django (dari Tutorial 04/07) dengan `TokenAuthentication` milik DRF (dari Tutorial 10). Mengapa `myportfolio_mobile` menggunakan `TokenAuthentication` sementara `SessionAuthentication` tetap diaktifkan pada *backend* Django?

Ans: `SessionAuthentication` mengenali pengguna lewat *cookie* `sessionid` dan untuk request yang mengubah data juga meminta token CSRF. Cara ini cocok untuk *browser* karena keduanya diurus otomatis. `TokenAuthentication` tidak memakai *cookie*. Klien menukar username dan password dengan sebuah token, lalu mengirimnya di tiap *request* lewat header `Authorization: Token <key>`.

Aplikasi Flutter memakai paket `http` yang tidak punya *cookie jar* dan tidak mengenal CSRF, jadi memakai sesi berarti mengurus semuanya secara manual. Dengan token, `AuthState` cukup menyimpan satu string, dan logout menghapus token di server lewat `/api/v1/auth/logout/`. `SessionAuthentication` tetap aktif karena backend yang sama masih melayani website Django, Django Admin, dan *browsable API* yang login lewat sesi. Keduanya didaftarkan di `REST_FRAMEWORK`, jadi satu backend bisa melayani *browser* dan aplikasi *mobile*.

4. Jelaskan peran *job* `build` (`very_good_workflows`) dan `build_apk` dalam *pipeline* `.github/workflows/main.yaml` milikmu (termasuk pemeriksaan apa saja yang dijalankan `very_good_workflows` di balik layar). Mengapa berkas `*.g.dart` dimasukkan ke `.gitignore` meskipun CI membutuhkannya untuk menganalisis dan membangun aplikasi?

Ans: Job `build` memanggil *reusable workflow* `flutter_package.yml` dari `very_good_workflows`. Isinya *checkout*, pasang Flutter, `flutter pub get`, menjalankan `setup` dari workflow saya (`dart run build_runner build --delete-conflicting-outputs`), cek format dengan `dart format --set-exit-if-changed lib test`, `flutter analyze`, lalu `flutter test` dengan *coverage* yang mengecualikan `*.g.dart`. Kalau satu langkah gagal, workflow langsung merah.

Job `build_apk` baru jalan setelah `build` lolos (`needs: build`). Ia membuat ulang kode hasil generasi, menjalankan `flutter build apk --release`, lalu mengunggah APK sebagai artefak `app-release-apk`. Dengan begitu APK hanya dibuat dari kode yang sudah lulus format, analisis, dan test.

`*.g.dart` masuk `.gitignore` karena berkas itu hasil generasi dari kelas model, jadi bisa dibuat ulang kapan saja dan hanya menambah noise di riwayat Git. CI tidak masalah karena `build_runner` dijalankan dulu sebelum analisis dan *build*. Di lokal, perintah yang sama dijalankan setelah *clone* seperti di README.

## AI Disclosure Tugas 9

**Tools:** Gemini student plus Hydrogen

**Bagian yang dibantu AI:**

- Perubahan form Tambah Pengalaman agar mengirim ke API, termasuk menghapus field tanggal mulai.
- Test baru di `test/experience_model_test.dart`, `test/experience_list_screen_test.dart`, dan tambahan di `test/api_client_test.dart`, serta penyesuaian test lama.
- Diskusi teori dan penyusunan draf jawaban reflektif.

**Keterbatasan AI yang ditemukan dan perbaikannya:**

- AI tidak bisa menjalankan emulator maupun GitHub Actions, jadi verifikasi tampilan hanya lewat widget test. Pengecekan di emulator atau Chrome, termasuk skenario token dihapus lewat Django Admin, dan status CI saya lakukan sendiri. 
- AI juga sering beberapa kali melakukan import module dan packages serta konsep infrastruktur yang diluar scope tutorial dan tugas sehingga perlu divalidasi manual kembali sebelum di push

**Log prompting:**

https://share.gemini.google/etseNgKRV80u
