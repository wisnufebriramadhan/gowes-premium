# Gowes Premium

Aplikasi pencatatan perjalanan sepeda (mirip Strava) yang dibangun dengan **Flutter**.
Peta memakai **OpenStreetMap** versi open source — tanpa API key dan tanpa layanan berbayar.

## Fitur

- **Pencatatan perjalanan real-time**: jarak, durasi, kecepatan saat ini, kecepatan maksimum, dan elevasi.
- **Peta open source**: OpenStreetMap, Humanitarian (HOT), dan OpenTopoMap dengan jejak rute (polyline) serta penanda posisi.
- **Jeda & lanjut** perjalanan tanpa kehilangan rekaman.
- **Ringkasan setelah gowes**: statistik lengkap, grafik kecepatan, simpan dengan nama sendiri.
- **Riwayat** perjalanan per bulan, bisa dibuka detailnya (peta rute, split per km/mil, profil kecepatan) dan dihapus.
- **Rekor pribadi**: jarak terjauh, rata-rata tercepat, tanjakan terbesar, durasi terlama, kecepatan puncak, grafik volume 8 minggu.
- **Target mingguan** dengan progres di beranda.
- **Tema terang/gelap**, satuan km atau mil.
- **Mode simulasi GPS** untuk mencoba aplikasi tanpa sinyal GPS (mis. di dalam ruangan atau di web).
- Semua data tersimpan **lokal** di perangkat (SharedPreferences, format JSON).

## Menjalankan

```bash
flutter pub get
flutter run
```

Untuk web (peta dan GPS butuh `localhost` atau HTTPS):

```bash
flutter run -d chrome
```

Izin yang dibutuhkan di Android: `ACCESS_FINE_LOCATION` dan `ACCESS_COARSE_LOCATION`
(sudah disetel di `android/app/src/main/AndroidManifest.xml`).

## Struktur

```
lib/
  main.dart                  # entry point + provider
  theme.dart                 # tema premium terang/gelap
  models/                    # Ride, TrackPoint
  services/                  # storage, settings, repository, RideTracker (GPS/simulasi)
  screens/                   # beranda, live ride, ringkasan, riwayat, detail, rekor, setelan
  widgets/                   # peta, kartu statistik, grafik kecepatan, panel
  utils/                     # formatter Indonesia, haversine, daftar tile peta
```

## Catatan

- Data peta © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) (ODbL).
  Gunakan aplikasi secara wajar; untuk pemakaian berat sebarkan tile sendiri.
- Kalori adalah estimasi (asumsi berat pengendara 72 kg).
- Rekaman GPS memakai filter jarak untuk membuang lompatan sinyal yang tidak wajar.
# gowes-premium
