# MonSI Dosen — Aplikasi Android Pembimbing Skripsi

Aplikasi Flutter Android untuk Dosen Pembimbing yang terhubung ke REST API Laravel (`10.5.6.104`).

## Fitur Utama
- **Login Dosen (Sanctum Token)** dengan pengaturan alamat server fleksibel (default `http://10.5.6.104`).
- **Pantauan Lab Live**: melihat mahasiswa bimbingan yang sedang online di Wi-Fi lab, IP perangkat, durasi berjalan, target harian, dan skor fokus.
- **Daftar Mahasiswa Bimbingan**: progress bar durasi harian, tahap skripsi, jumlah badge, status logbook.
- **Detail Mahasiswa**: ringkasan aktivitas domain DNS (7 hari), riwayat kehadiran dan logbook (14 hari), serta kirim **Catatan Bimbingan** langsung dari HP.
- **Persetujuan Izin & Feed Pencapaian**: setujui/tolak izin mahasiswa dan pantau milestone/badge terbaru di lab.
- **Notifikasi**: peringatan otomatis mahasiswa absen berturut-turut dan kabar pencapaian lab.

## Cara Build File `.apk` Otomatis Tanpa Android Studio (via GitHub Actions)

1. Buat repository baru di GitHub (misal `monsi-dosen-android`).
2. Push folder ini dari PowerShell Windows:
   ```powershell
   Set-Location 'C:\Users\user\.gemini\antigravity\scratch\monsi-dosen-android'
   git init
   git branch -M main
   git add .
   git commit -m "Initial MonSI Dosen Android app"
   git remote add origin https://github.com/USERNAME_KAMU/monsi-dosen-android.git
   git push -u origin main
   ```
3. Buka tab **Actions** di repository GitHub kamu. Workflow **Build MonSI Dosen Android APK** otomatis berjalan (sekitar 3–5 menit).
4. Setelah hijau (selesai), klik run tersebut lalu unduh artifact **`monsi-dosen-android-apk`** di bagian bawah halaman.
5. Ekstrak ZIP-nya, kirim `app-release.apk` ke HP Android dosen, lalu instal.

## Catatan Koneksi Jaringan
- Pastikan HP Android terhubung ke jaringan Wi-Fi/LAN kampus yang bisa mengakses `http://10.5.6.104`.
- Workflow otomatis mengaktifkan `android:usesCleartextTraffic="true"` agar komunikasi HTTP lokal kampus berjalan lancar.
