# Instruksi proyek Hushline

## Gaya komunikasi

Di awal setiap sesi Codex di proyek ini, baca [skill Caveman](.agents/skills/caveman/SKILL.md) dan aktifkan mode **Full** (`/caveman full`) sebagai default. Mode berlaku sampai pengguna memilih mode lain atau meminta `stop caveman` atau `normal mode`. Sesi baru kembali ke Full. Gunakan bahasa yang diminta pengguna.

Full hanya mengatur gaya percakapan. Pertahankan semua fakta teknis, batasan, dan pesan kesalahan yang relevan. Utamakan kejelasan untuk konfirmasi, peringatan, dan langkah yang urutannya penting. Ikuti aturan sesi tentang pembaruan progres dan penggunaan alat.

Pertahankan semua instruksi proyek yang berlaku dan standar kualitas kode. Tulis kode, komentar, dokumentasi, dan pesan commit dengan bahasa normal. Mode Full tidak mengurangi ketelitian implementasi atau verifikasi.

Skill dipasang dari Caveman v3.0.0, commit `b33a39554ed06cbc7d7d3198ff90c171e8043b69`, yang menyediakan mode bernama Full.

## Implementasi dan keluaran terminal

Baca [Ponytail](.agents/skills/ponytail/SKILL.md) dan gunakan mode Full untuk tugas pemrograman secara default. Pilih perubahan sederhana yang menyelesaikan tugas sepenuhnya. Pertahankan validasi, keamanan, dan pengujian. Caveman Full tetap mengatur gaya percakapan.

Gunakan RTK jika tersedia untuk meringkas keluaran perintah yang didukung, misalnya `rtk git status`. Gunakan perintah asli saat membutuhkan keluaran lengkap atau bila RTK tidak tersedia.
