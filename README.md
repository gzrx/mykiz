# MyKIZ — Pengurusan Penginapan Pelajar Berdigital untuk Kolej Ibu Zain

> 🌐 **Bahasa:** Bahasa Melayu (halaman ini) · [English](README.en.md)

> Sebuah platform digital sehenti yang mengubah cara **Kolej Ibu Zain (KIZ)**, sebuah kolej kediaman premier di **Universiti Kebangsaan Malaysia (UKM)**, menguruskan penginapan pelajar — sekali gus merapatkan hubungan antara penghuninya, yang sebahagian besarnya merupakan pelajar antarabangsa, dengan pihak pentadbiran kolej.

---

## 📌 Maklumat Projek Akademik

Sistem ini dibangunkan sebagai **Projek Ilmiah Tahun Akhir (PITA)** bagi memenuhi sebahagian daripada syarat penganugerahan **Ijazah Sarjana Muda Kejuruteraan Perisian dengan Kepujian (Pembangunan Sistem Maklumat)**.

| | |
|---|---|
| **Pelajar** | Muhammad Isaac Furqan bin Hali @ Haillin |
| **Fakulti** | Fakulti Teknologi dan Sains Maklumat (FTSM) |
| **Universiti** | Universiti Kebangsaan Malaysia (UKM), Bangi |
| **Klien / Pihak Berkepentingan Projek** | Ts. Dr. Nurhidayah binti Bahar — Pengetua Kolej Ibu Zain & Pensyarah Kanan, FTSM |
| **Domain** | Sistem Pengurusan Penginapan Pelajar |

---

## 1. Ringkasan Eksekutif

**Kolej Ibu Zain (KIZ)** ialah sebuah kolej kediaman premier di UKM yang komunitinya sebahagian besar terdiri daripada **pelajar antarabangsa**. Pada masa ini, sebahagian besar pentadbiran penginapan kolej — permohonan bilik, daftar masuk, tempahan kemudahan, aduan, serta hebahan harian — masih diuruskan melalui saluran yang manual, berasaskan kertas, dan berselerak (borang fizikal, kunjungan sendiri, dan mesej sembang tidak rasmi).

**MyKIZ** mendigitalkan keseluruhan proses ini ke dalam satu platform yang bersepadu. Ia menyediakan **pentadbir Pejabat KIZ** dengan alat untuk menguruskan penginapan secara menyeluruh, dan memberikan **penghuni KIZ** sebuah aplikasi mudah alih moden untuk memohon bilik, mendaftar masuk, melaporkan masalah kemudahan, menempah kemudahan bersama, dan sentiasa mendapat maklumat terkini — kesemuanya di satu tempat. Dengan itu, MyKIZ bertindak sebagai **jambatan komunikasi** antara pejabat kolej dengan populasi pelajar yang sering kali baharu menyesuaikan diri dengan negara dan bahasa yang asing bagi mereka.

---

## 2. Latar Belakang Masalah

Menguruskan sebuah kolej kediaman yang sibuk melibatkan aliran permintaan dan maklumat yang berterusan antara kakitangan dengan ratusan penghuni. Di KIZ, keadaan ini menjadi lebih mencabar disebabkan tiga realiti berikut:

- **Proses manual dan berselerak.** Permohonan penginapan, rekod daftar masuk, dan aduan dijejaki menerusi borang kertas, hamparan, dan aplikasi pemesejan — menyebabkan rekod sukar dicari, mudah hilang, dan sukar diaudit.
- **Populasi penghuni yang majoritinya antarabangsa.** Pelajar antarabangsa baharu tidak biasa dengan prosedur kampus, menghadapi halangan bahasa, dan memerlukan saluran digital layan diri yang jelas berbanding beratur di kaunter pejabat.
- **Keterlihatan yang terhad bagi pentadbir.** Kakitangan tiada pandangan masa nyata terhadap penghunian bilik, permohonan yang tertunggak, dan aduan yang belum diselesaikan, lalu memperlahankan pembuatan keputusan dan perancangan sumber.

Jurang ini membawa kepada kelewatan, kerja berganda, penyimpanan rekod yang lemah, serta tanggapan pertama yang mengecewakan bagi pelajar yang baharu tiba dari luar negara.

---

## 3. Objektif Projek

1. **Mendigitalkan** proses teras pengurusan penginapan pelajar Pejabat KIZ — bermula daripada permohonan dan pengagihan bilik sehinggalah daftar masuk, penjejakan penghunian, dan daftar keluar.
2. **Mewujudkan jambatan komunikasi langsung** antara pentadbir dengan penghuni menerusi hebahan, pelaporan aduan berserta penjejakan status, dan direktori kolej.
3. **Memperkasakan penghuni dengan layan diri**, dengan menyediakan pelajar antarabangsa sebuah aplikasi mudah alih untuk menguruskan penginapan, menempah kemudahan, dan mencapai maklumat kecemasan secara berdikari.
4. **Menyediakan pentadbir keterlihatan operasi masa nyata** menerusi papan pemuka yang merangkumi penghunian, permohonan, tempahan, dan aduan.

---

## 4. Skop Projek

MyKIZ dihasilkan sebagai **tiga aplikasi yang saling berhubung dan berkongsi satu bahagian belakang (backend)**, dengan setiap satunya menyasarkan pengguna KIZ yang berbeza:

| Aplikasi | Pengguna | Tujuan |
|-------------|-------|---------|
| 📱 **MyKIZ Siswa** (aplikasi mudah alih pelajar) | Penghuni KIZ | Memohon penginapan, mendaftar masuk melalui QR, melaporkan aduan, menempah kemudahan, melihat hebahan & maklumat kecemasan |
| 💻 **MyKIZ Admin** (portal web) | Kakitangan Pejabat KIZ | Menguruskan permohonan, bilik, penghunian, tempahan, aduan, hebahan, dan rekod pelajar |
| ⚙️ **MyKIZ Backend** (API REST) | — | Perkhidmatan pusat yang menguatkuasakan keselamatan, peraturan perniagaan, dan integriti data bagi kedua-dua aplikasi |

---

## 5. Ciri dan Modul Utama

MyKIZ disusun ke dalam modul berfungsi yang mencerminkan aliran kerja sebenar pejabat kolej.

### 🏠 Pengurusan Penginapan & Bilik
Nadi sistem ini. Pelajar mengemukakan **permohonan bilik**; pentadbir **menyemak, meluluskan, atau menolak** permohonan tersebut. Pelajar yang diluluskan diagihkan kepada struktur fizikal **blok → bilik → katil** yang boleh diuruskan terus oleh pentadbir. Pentadbir dapat melihat **paparan penghunian** secara langsung yang menunjukkan siapa menghuni di mana dan katil mana yang masih kosong.

### 📲 Daftar Masuk / Daftar Keluar Berasaskan QR
Sebaik tiba, pelajar melengkapkan **daftar masuk tanpa sentuh** dengan mengimbas kod QR, lalu merekodkan kemasukannya secara digital tanpa kertas atau beratur di pejabat. Daftar keluar dikendalikan dengan cara yang sama, lantas mengekalkan ketepatan rekod penghunian pada masa nyata.

### 🛠️ Pengurusan Aduan
Penghuni melaporkan masalah kemudahan (berserta **kategori, lokasi, dan foto**) terus daripada telefon mereka. Setiap aduan mengikut kitaran hayat yang jelas — **dikemukakan → dalam tindakan → selesai** — berserta **garis masa peristiwa** yang lengkap dan nota penyelesaian, supaya pelajar sentiasa mengetahui status permintaan mereka dan kakitangan mengekalkan jejak yang boleh diaudit.

### 📢 Hebahan
Pentadbir menyiarkan hebahan seluruh kolej (berserta imej) yang muncul serta-merta pada papan pemuka setiap penghuni — menggantikan papan kenyataan dan kumpulan sembang yang berselerak dengan satu saluran yang dipercayai.

### 📅 Tempahan Kemudahan
Penghuni menempah kemudahan bersama menerusi sistem **ketersediaan slot masa**. Pentadbir meluluskan atau menolak tempahan, menyekat slot yang tidak tersedia, memproses **ketidakhadiran (no-show)**, dan menyemak **laporan penggunaan** serta eksport data bagi tujuan perancangan.

### 👥 Pengurusan Pelajar & Profil
Sebuah daftar pusat penghuni yang dipautkan dengan data rujukan **fakulti dan program** masing-masing, memberikan pentadbir sebuah direktori badan pelajar yang boleh dicari dan menyediakan setiap pelajar profil peribadi.

### 🧭 Direktori Kolej
Direktori **tempat dan kemudahan** KIZ (berserta imej) yang boleh dilayari — membantu pelajar antarabangsa yang baharu tiba menyesuaikan diri dengan persekitaran kolej.

### 🚨 Maklumat Kecemasan
Capaian pantas kepada hubungan kecemasan dan panduan di dalam aplikasi pelajar, sebuah jaringan keselamatan penting bagi penghuni yang jauh daripada keluarga.

### 📊 Papan Pemuka Pentadbiran
Kedua-dua portal pentadbir dan aplikasi pelajar dibuka dengan **papan pemuka** yang memaparkan maklumat paling relevan secara sepintas lalu — permohonan yang tertunggak, penghunian, hebahan terkini, dan aduan yang belum selesai.

### 🔐 Keselamatan & Kawalan Capaian
Semua capaian dilindungi oleh **pengesahan JWT** dengan **kawalan capaian berasaskan peranan**, memisahkan dengan jelas antara perkara yang boleh dilihat dan dilakukan oleh seorang *pelajar* dan seorang *pentadbir*.

---

## 6. Kepentingan Projek

- **Bagi Pejabat KIZ:** menggantikan kerja kertas yang manual dan terdedah kepada kesilapan dengan satu sistem yang boleh diaudit, mengurangkan beban kerja pentadbiran, serta menyediakan keterlihatan masa nyata terhadap penghunian dan operasi.
- **Bagi penghuni KIZ (khususnya pelajar antarabangsa):** menghapuskan halangan bahasa dan prosedur dengan menawarkan aliran kerja digital layan diri yang jelas dan boleh dicapai pada bila-bila masa daripada telefon mudah alih — sebuah pengalaman pertama kehidupan kampus yang mesra.
- **Bagi UKM:** menonjolkan sebuah model moden yang boleh diguna semula bagi mendigitalkan pentadbiran kolej kediaman, yang berpotensi diperluas kepada kolej lain di dalam kampus.

---

## 7. Seni Bina Sistem

MyKIZ mengikut **seni bina pelanggan–pelayan (client–server)** yang dibina sebagai sebuah repositori tunggal (monorepo). Dua aplikasi hadapan (front-end) Flutter berkongsi model data sepunya dan sebuah klien API bertaip, lalu berkomunikasi dengan satu bahagian belakang Dart yang memiliki keseluruhan logik perniagaan dan data.

```
┌─────────────────────────────────────────────────────────┐
│                    Aplikasi Pelanggan                   │
│   ┌──────────────────┐        ┌──────────────────────┐  │
│   │   MyKIZ Admin    │        │    MyKIZ Siswa       │  │
│   │  (Flutter Web)   │        │  (Flutter Mudah Alih)│  │
│   └────────┬─────────┘        └──────────┬───────────┘  │
└────────────┼─────────────────────────────┼──────────────┘
             │     Pakej Dikongsi Bersama  │
             │  ┌──────────────┐  ┌───────────────────┐   │
             │  │  api_client  │→ │    shared_core    │   │
             │  │ (klien API)  │  │  (model domain)   │   │
             │  └──────┬───────┘  └───────────────────┘   │
             ▼         ▼
┌─────────────────────────────────────────────────────────┐
│             Backend — API REST (Dart Frog)              │
│   Auth · Penginapan · Tempahan · Aduan ·                │
│   Hebahan · Direktori · Pelajar · Kecemasan             │
└───────────────┬─────────────────────────┬───────────────┘
                ▼                         ▼
        ┌──────────────┐         ┌──────────────────┐
        │  PostgreSQL  │         │      MinIO       │
        │ (pangkalan   │         │  (storan imej/   │
        │    data)     │         │     objek)       │
        └──────────────┘         └──────────────────┘
```

---

## 8. Timbunan Teknologi

| Lapisan | Teknologi | Rasional |
|-------|-----------|-----------|
| **Hadapan mudah alih & web** | Flutter (Riverpod, GoRouter) | Satu bahasa dan sistem reka bentuk untuk kedua-dua aplikasi; mudah alih tulen + web daripada satu pangkalan kod |
| **API backend** | Dart Frog | API REST yang selamat jenis (type-safe) dan berprestasi tinggi, berkongsi bahasa yang sama dengan bahagian hadapan |
| **Pangkalan data** | PostgreSQL | Storan hubungan yang boleh dipercayai untuk penginapan, tempahan, dan rekod pelajar |
| **Storan fail** | MinIO | Storan objek serasi S3 untuk imej aduan dan hebahan |
| **Keselamatan** | JWT (HMAC-SHA256), bcrypt | Pengesahan tanpa keadaan (stateless) dan pencincangan kata laluan yang selamat |
| **Kod dikongsi** | Freezed, json_serializable | Model domain yang konsisten dan tak boleh ubah merentas semua aplikasi |
| **Perkakas** | Melos (monorepo), Docker Compose | Pembangunan berbilang pakej yang diselaraskan dan infrastruktur setempat satu arahan |
| **Kualiti** | glados (ujian berasaskan sifat), mocktail | Pengesahan automatik terhadap sifat ketepatan dan tingkah laku |

> **Nota kejuruteraan:** keseluruhan platform — backend, web, dan mudah alih — ditulis dalam **satu bahasa tunggal (Dart)**, satu pilihan yang disengajakan bagi memaksimumkan penggunaan semula kod (model dan klien API yang dikongsi) dan mengekalkan produktiviti seorang pembangun tunggal merentas keseluruhan tindanan (full stack).

---

## 9. Struktur Repositori

```
mykiz/
├── docker-compose.yml     # Infrastruktur setempat: PostgreSQL + MinIO
├── melos.yaml             # Konfigurasi ruang kerja monorepo
├── migrations/            # Skema SQL berversi (penginapan, tempahan, aduan, …)
└── packages/
    ├── backend/           # API REST Dart Frog (logik perniagaan & perkhidmatan)
    ├── admin_web/         # MyKIZ Admin — portal Flutter Web
    ├── student_app/       # MyKIZ Siswa — aplikasi mudah alih Flutter
    ├── shared_core/       # Model domain & enum dikongsi bersama
    └── api_client/        # Klien HTTP bertaip yang dikongsi kedua-dua aplikasi
```

---

## 10. Memulakan (Pembangunan Setempat)

**Prasyarat:** [Dart SDK](https://dart.dev/get-dart) ≥ 3.0, [Flutter](https://flutter.dev) (stabil), [Docker](https://docs.docker.com/get-docker/), dan Melos (`dart pub global activate melos`).

```bash
# 1. Klon dan konfigurasi
git clone https://github.com/gzrx/mykiz.git
cd mykiz
cp .env.example .env

# 2. Mulakan infrastruktur (PostgreSQL + MinIO). Migrasi berjalan secara automatik.
docker compose up -d

# 3. Pasang kebergantungan & jana model
melos bootstrap
melos run build_runner

# 4. Semai akaun demo dan data sampel
melos run seed

# 5. Jalankan aplikasi
cd packages/backend   && dart_frog dev                          # API  → :8080
cd packages/admin_web && flutter run -d chrome --web-port 3000  # Admin → :3000
cd packages/student_app && flutter run                          # Aplikasi pelajar
```

**Akaun demo** (dihasilkan oleh skrip semaian):

| Peranan | Pengecam | Kata Laluan |
|------|-----------|----------|
| Pelajar | `A123456` | `password123` |
| Pentadbir | `S98765` | `password123` |

---

## 11. Jaminan Kualiti

MyKIZ disokong oleh satu suite ujian automatik yang menyeluruh (**140+ fail ujian** merentas monorepo) menggunakan **strategi dwiarah**:

- **Ujian berasaskan sifat** (glados) mengesahkan sifat ketepatan sejagat (contohnya, status aduan tidak boleh berundur ke belakang).
- **Ujian unit** mengesahkan tingkah laku khusus dan kes tepi merentas backend, model dikongsi, dan kedua-dua aplikasi.

```bash
melos run test      # Jalankan keseluruhan suite merentas semua pakej
melos run analyze   # Analisis statik
```

---

## 12. Penghargaan

Setinggi-tinggi penghargaan ditujukan kepada **Ts. Dr. Nurhidayah binti Bahar**, Pengetua Kolej Ibu Zain dan Pensyarah Kanan di FTSM, atas peranan beliau sebagai klien projek serta sumbangan konteks, keperluan, dan maklum balas dunia sebenar yang membentuk sistem ini — dan kepada **Fakulti Teknologi dan Sains Maklumat, Universiti Kebangsaan Malaysia**, atas sokongan terhadap Projek Ilmiah Tahun Akhir ini.

---

## Lesen

Dibangunkan sebagai Projek Ilmiah Tahun Akhir untuk Kolej Ibu Zain, Universiti Kebangsaan Malaysia. Segala hak terpelihara oleh penulis dan pihak berkepentingan.
