# Akun HUSHLINE

Supabase Auth mengelola pendaftaran email, verifikasi, login, dan penerbitan sesi. Aktifkan konfirmasi email dan konfigurasi pengiriman email serta rate limit di proyek Supabase sebelum membuka pendaftaran.

1. Jalankan schema.sql sekali di SQL Editor proyek Supabase baru.
2. Konfigurasikan AccountClient.gd dengan URL HTTPS proyek dan publishable key.
3. Sambungkan layar akun ke register dan login. Anggap pendaftaran selesai setelah email dikonfirmasi dan login berhasil.
4. Sambungkan Shop online ke progress dan buy. Data tersimpan berdasarkan ID akun, sehingga pengguna dapat login kembali setelah mengganti perangkat. Dompet offline jangan diimpor sebagai saldo tepercaya.
5. Sebelum mengaktifkan akun di ruang publik, gunakan layanan HTTPS untuk menerbitkan tiket masuk sekali pakai setelah memvalidasi sesi pengguna. Ikat tiket ke ruang dan identitas koneksi. Jangan kirim password, access token, atau refresh token lewat RPC ENet biasa.
6. Sambungkan hadiah dari dedicated server ke hushline_reward setelah identitas pemain diverifikasi. Gunakan ID acara yang stabil pada percobaan ulang. Simpan kredensial server di pengelola secrets dan siapkan backup serta uji pemulihan PostgreSQL.

Migrasi ini menyediakan dompet, pembelian atomik dan hadiah yang aman diulang. Menu akun, tiket masuk, sinkronisasi Shop dan pemberian hadiah dari pertandingan masih perlu disambungkan. Session.gd saat ini masih menerima klaim kepemilikan dari klien untuk prototipe multiplayer. Jalur itu harus diganti dengan data akun yang diverifikasi sebelum memakai ekonomi online.

## Hosting

- Kandidat server pertandingan adalah Oracle Cloud Always Free Compute di Singapore jika region tersebut tersedia sebagai home region dan shape gratis tersedia. Oracle dapat mengambil kembali instance Always Free yang idle. Uji ping dari jaringan pemain sebelum memilih region.
- Deploy Godot headless menggunakan deploy/compose.yaml. Buka UDP 7778–7780 di firewall VM dan jaringan cloud untuk Alpha, Beta, dan Ultra.
- Supabase hanya untuk akun dan PostgreSQL. Paket gratis bisa dijeda saat tidak aktif. Server gameplay tetap berjalan terpisah.

Dokumentasi Oracle Always Free ada di https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm.
