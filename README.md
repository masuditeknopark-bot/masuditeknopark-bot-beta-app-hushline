# Hushline · SOMEONE ARIVE! · 0.2.0 beta

Beta ini membawa perbaikan ramp dan AI, indikator HP dan stamina (termasuk dummy Trick), serta pengaturan stamina dan stun immunity dari snapshot. Musik c00lkidd dan 1x1x1x1 memakai ambang 59,1 / 40,9 / 22 / 16 m. Azure memakai 118,2 / 81,8 / 32 m. Saat LMS dimulai, musik pengejaran berhenti dan tema Noob, Soldier, atau Caretaker dipilih berdasarkan survivor terakhir.

Game survival asimetris untuk Godot 4.7.2 dan Android 10+ ARM64. Satu killer memburu survivor di Glass House, arena 160 × 132 m (10× luas prototipe 48 × 44 m) dengan paviliun kaca, Kebun Pinus, Rumah Bibit, Pelataran Muat, Konservatorium dan Taman Selatan. Rampa kini memiliki pagar untuk memandu bot menuju dek.
Jalur keliling menghubungkan rumah kaca utara dan gudang peralatan dengan area lama. Dinding berbentuk L, peti, bak tanaman, dan pohon memberi perlindungan dan beberapa jalur memutar.

## Mainkan

Unduh APK dari [APK Beta](https://github.com/masuditeknopark-bot/masuditeknopark-bot-beta-app-hushline/raw/refs/heads/beta-0.2.0/build/Hushline-0.2.0-beta.apk) dan buka langsung di Android. Untuk mengedit proyek, ekstrak ZIP sumber dan impor `project.godot` di Godot Android Editor atau Godot desktop. Tekan Play untuk memulai.

- Pilih karakter dengan panah kiri dan kanan di lobi. Pilih **Mulai Bertahan Hidup** untuk menghadapi killer acak, atau **Latihan Killer** untuk mengejar empat bot survivor.
- Ronde tim dimulai pada **03:25**. Saat tinggal satu survivor melawan killer, timer langsung menjadi **01:29**, termasuk bila survivor lain terputus. Mode solo survivor dimulai dengan tiga survivor bot dan satu killer bot. Di semua mode, eliminasi menambah **35 detik** bila masih ada minimal dua survivor. Killer menang jika semua survivor gugur. Survivor menang bila waktu habis. Jika survivor solo mati, ronde langsung selesai dan kamu bisa langsung main lagi dari lobi. Hanya pemain multiplayer yang harus menunggu ronde selesai.
- Geser joystick kiri untuk bergerak dan geser bagian layar yang kosong untuk mengarahkan kamera. Ketuk tombol lari, jongkok, Shift Lock atau skill di layar. Di desktop gunakan WASD, mouse, Shift, Ctrl dan V. Skill survivor memakai Q, G, E, R. Skill killer memakai angka 1–3 untuk c00lkidd dan 1–6 untuk 1x1x1x1.
- Grafis Hemat memakai resolusi 3D 75%, tanpa bayangan dinamis, maksimal 30 FPS. Grafis Tinggi memakai resolusi penuh dan bayangan, maksimal 60 FPS. Grafis Ultra menambah bayangan lampu di paviliun, bloom, dan pantulan di lantai dengan batas 60 FPS. Jendela interpolasi jaringan sekitar 75 ms meratakan pergerakan saat paket datang tidak teratur. Joystick menyaring gerak kecil di titik tengah.
- Stamina dasar 100, kecuali Caretaker 145. Sprint penuh bertahan 9,9 detik. Stamina pulih penuh dari kosong dalam 6,0999 detik setelah berhenti sprint.

## Kemampuan

Waktu persiapan dan cooldown di tabel dalam detik. Selama persiapan, kecepatan gerak semua karakter dibagi 1,5. Cooldown dihitung sejak tombol diterima server. Stun membatalkan persiapan. Waktu disimulasikan dalam langkah 1/60 detik, sehingga persiapan 0,002 detik selesai pada langkah berikutnya. Satu unit jarak karakter dihitung sebagai satu meter arena.

| Karakter | Skill | Persiapan | Cooldown | Efek |
|---|---|---:|---:|---|
| 1x1x1x1 | Slash | 1 | 1,2 | 25 damage, glitch 0,1 detik hanya pada survivor yang kena. Bisa menghancurkan portal atau melukai zombie. |
| 1x1x1x1 | Mass Infection | 1,999 | 18 | Gelombang selebar 3,9 m, 35 damage per target. Menembus dinding dan terus melaju hingga keluar arena. |
| 1x1x1x1 | Entaglement | 1 | 15 | Jalur selebar 11,2 m (8×) tanpa batas jarak, menembus penghalang. Target terdekat menerima 10 damage dan ditarik 2/3 jarak awal, dengan titik akhir aman. |
| 1x1x1x1 | Portal4 | 0 | 3 | Pasang hingga empat portal permanen per ronde. Keluar lalu masuk kembali untuk berpindah ke portal lain secara acak. |
| 1x1x1x1 | Entity4 | 0 | 0 | Setiap survivor yang gugur memberi satu kesempatan membangkitkan zombie di titik kematiannya. |
| c00lkidd | Tag | 0,1 | 0,9 | 20 damage pada target dekat di depan. |
| c00lkidd | Overdrive | 1,25 | 15 | Dash 8× kecepatan lari selama 0,5 detik (26,4 m tanpa halangan). Setiap target terkena sekali, 35 damage dan api III selama 5 detik. |
| c00lkidd | Pizza Delivery | 1,5 | 30 | Dua minion dari sisi kiri dan kanan mengejar survivor terdekat dengan kecepatan 5,4 m/s. Masing-masing memberi 5 damage dan api II selama 5 detik. |
| 1x1x1x1 | Unstable Eye | 0 | 22 | Menyorot survivor selama 9 detik. |
| Caretaker | Medicated | 2,1 | 17,5 | Lempar ramuan hingga 4,5 m. Kubah radius 8 m memulihkan 5 HP per denyut, lima kali, bagi survivor di dalamnya. |
| Caretaker | Monitor | 0,002 | 7,5 | Selama 3 detik hanya pengguna yang melihat sorotan semua pemain lain. |
| Caretaker | Slice | 1,1 | 20 | Serangan melingkar radius 4 m memberi stun 3,1 detik dan efek gelap dengan vignette 6 detik. |
| Noob | Trick | 0 | 15,5 | Dua klon berlari terpisah selama 5,999 detik atau hingga terkena serangan. |
| Noob | Ghostburger | 3,11 | 25,99 | Transparansi 75% selama 10 detik. |
| Noob | Cola | 3,10 | 25,55 | Maksimal 2× kecepatan jalan (7,2 m/s) termasuk saat sprint dan stamina bebas selama 11 detik. |
| Noob | Hear | 0 | 0 | Sorot pemain lain terdekat dalam 20 m. Gerak menjadi 1/5. Tekan lagi untuk berhenti. |
| Soldier | Stab | 0,9999 | 30 | Stun 2,99 detik diikuti kecepatan killer 1/10 selama 3 detik. Jika meleset, kecepatan Soldier menjadi 1/2 selama 2 detik. |
| Soldier | Behead | 1 | 30 | Stun 4 detik dan buta 4,01 detik. |
| Soldier | Shot! | 4 | 55 | Tanpa batas jangkauan, terhalang dinding. Stun 6 detik hingga 5 m, 4 detik hingga 10 m, lalu 2 detik untuk jarak lebih jauh. |
| Soldier | Pray | 2 | 40 | Satu hasil acak. Peluang mati tepat 1 dari 1.000.000 (0,0001%). |

Caretaker memiliki 90 HP. Noob dan Soldier memiliki 100 HP. Api II dan III memberi 2 dan 3 damage per detik. Api baru menyegarkan durasi. Pray membagi sisa peluang secara merata antara pemulihan 30 HP, perlindungan (damage ×0,5), kecepatan ×1,5, Ice Strike (+1 detik stun), sorotan bagi killer, kelemahan (damage ×1,5), kecepatan ×0,5, dan pendarahan 2 HP per detik. Efek berjangka Pray berlangsung 10 detik.

**Entity4** memakai satu kesempatan per ketukan, mulai dari survivor yang gugur paling awal. Zombie memiliki 40 HP, mengejar dalam radius 14 m dan menyerang dengan 10 damage tiap detik saat dekat. Dua Slash mengorbankan zombie dan memberi Speed II (1,5× kecepatan) selama 5 detik. Setiap pengorbanan tambahan memperpanjang durasi 5 detik. Zombie tidak menambah jumlah survivor atau waktu ronde.

Model 1x1x1x1 dibuat sebagai mesh low-poly dengan mahkota berlapis, zirah magenta, rangka dada emas, dan pedang kristal. Profil ada di `characters/survivors/` dan `characters/killers/`. Jalur aset lama dummy, swordmaster dan bara tetap dipakai untuk Noob, Soldier dan c00lkidd.

## Multiplayer

Gunakan versi game yang sama di semua perangkat. Server menghitung gerakan, hit, cooldown, HP, stamina, status, bot dan waktu. Pemain yang tereliminasi menunggu sampai ronde selesai. Room yang sedang bermain menolak pemain baru.

**Private Server** menerima 2–5 pemain. Host memilih port UDP (awal 7777), menekan **Buat Room**, lalu membagikan IP dan port. Tamu memasukkannya dan menekan **Gabung Room**. Host menentukan killer dan memulai setelah tamu siap. Slot survivor kosong diisi bot hingga total lima karakter.

**Public Server** memiliki Alpha, Beta, Ultra, dan Termos. Pilih **Internet**, isi domain atau IP server, lalu pilih room. Semua pemain memilih alamat dan room yang sama, termasuk jika memakai Wi-Fi yang berbeda atau data seluler. Alamat tersimpan setelah koneksi berhasil. Pilih **Wi-Fi Lokal** untuk membuka atau mencari room otomatis pada jaringan yang sama.

Termos disiapkan untuk uji Termux. Jalankan terpisah dengan argumen `--public-server=termos` pada server Godot headless (UDP 7781). Tiga layanan bawaan tetap berjalan seperti semula.

- Tiap orang memilih karakter survivor dan killer serta preferensi peran. Sistem mengundi satu killer dari peminat. Jika tak ada peminat, undian mencakup pemain yang memilih Acak dan bot. Jika semua memilih Survivor, killer dimainkan bot.
- Setelah semua siap, hitung mundur 3 detik dimulai. Mengubah pilihan membatalkan kesiapan. Batas 9 manusia dan total 10 karakter berarti 2 pemain mendapat 8 bot, 9 pemain mendapat 1 bot.
- Bot memilih karakter acak dan memakai aturan skill yang sama. AI mengukur jarak, mengecek pandangan, menghindari serangan, mengejar target, mencari perlindungan dan mencoba jalur lain saat tertahan.

### Server khusus untuk internet

Jalankan layanan di VPS Linux x86-64 dengan alamat publik. Jika memakai proyek Firebase di Google Cloud, gunakan VM Compute Engine untuk proses game UDP. Izinkan trafik masuk UDP 7778 (Alpha), 7779 (Beta), dan 7780 (Ultra) pada firewall jaringan VPS. Jika VPS berada di belakang router yang Anda kelola, teruskan port UDP yang sama ke mesin server. Mulai tiga layanan dengan Docker Compose dari akar repositori.

```bash
docker compose -f deploy/compose.yaml up --build -d
docker compose -f deploy/compose.yaml logs --tail 40
```

Alternatifnya, pasang Godot 4.7.2 pada server dan jalankan `godot --headless --editor --import --quit` di akar repositori. Jalankan `bash tools/public_servers.sh` dengan pengelola proses VPS agar proses tetap berjalan setelah keluar dari terminal.

Bagikan domain atau IP VPS tanpa port kepada para pemain. APK umum memakai isian alamat di menu. Untuk distribusi komunitas yang langsung menuju satu server, isi `public/host` dalam `project.godot` sebelum mengekspor APK. Klien desktop juga menerima `--public-host=HOST` atau variabel lingkungan `HUSHLINE_PUBLIC_HOST`. Gunakan versi game yang sama dengan versi yang dipakai server. Server khusus tidak mengambil kursi pemain.

## Uji dan build Android

Di mesin cloud proyek ini, jalankan dari `/workspace/beta-app-hushline`.

```bash
source /workspace/android/activate
godot --headless --editor --import
bash tests/all.sh
bash tools/apk.sh
adb install -r build/Hushline.apk
```

Langkah ADB memerlukan perangkat dengan USB debugging yang sudah disetujui. Uji otomatis memakai Godot headless termasuk proses ENet terpisah. Uji interpolasi menyimulasikan paket dengan jeda bervariasi pada 30, 60, 90 dan 120 Hz. Performa nyata perlu diukur di perangkat Android.

Untuk build Linux lain, siapkan Godot 4.7.2 dengan Android Export Templates versi sama, Python 3, JDK 17, SDK Android dan Build Tools 35.0.0. Atur lokasi JDK dan SDK di editor dan tambahkan Build Tools dan Platform Tools ke PATH. Skrip menghasilkan template lokal API 29 di `build/android10.apk`, mengekspor APK debug ARM64 dengan renderer Compatibility dan memeriksa tanda tangan, zipalign, versi minimum serta izin internet. Tidak diperlukan build Gradle khusus. Nomor versi internal naik menjadi 27 agar build Beta dan snapshot terdahulu dengan sertifikat yang sama bisa diperbarui. Simpan kunci penandatanganan di luar Git.

Azure dapat dipilih sebagai killer di lobi dan ruang multiplayer. Di mode Azure, tombol 1–5 mengaktifkan Perforating, Seeker's Bulb, Stigmatize, Enstrangle, dan Inflorescence. M1 yang mengenai survivor menambah 0,5 Oblation, hit Bulb menambah 0,2 dan hit Stigmatize menambah 1, dan setiap eliminasi menambah 5. Atropa menambah damage Perforating. Seeker’s Bulb mendeteksi survivor hingga 6,75 m lewat pandangan dan 3,375 m lewat suara. Stigmatize mendeteksi dan menjerat hingga 12 m. Enstrangle menarik survivor hingga sekitar 25,5 m dalam kerucut bidik dengan garis pandang terbuka lalu menahannya hingga 5 detik. Tekan M1 untuk melempar dan memberi 20 damage. Cooldown Enstrangle 20 detik. Inflorescence memakai 15 Oblation untuk memanggil Golem. Mode Golem memakai tombol 1–4 untuk Pummeling, Blooming, Unearthing, dan Burrowing. Burrowing mengembalikan kendali ke Azure dan menghentikan penghitungan waktu Golem. Tekan Inflorescence lagi untuk melanjutkan kendali setelah jeda 2,5 detik. Gunakan versi yang sama di server dan semua perangkat.

Pilih Glass House atau New Glass Houses di lobi. Tombol Info Ability menampilkan fungsi skill dan cooldown karakter terpilih.

### Generator

Di ronde solo sebagai survivor, dekati sisi depan, kiri, atau kanan generator. Tahan tombol perbaikan di layar atau tombol **T** selama satu detik. Bergerak, terkena serangan, atau menekan × akan membatalkan percobaan. Tahap yang sudah selesai tetap tersimpan.

- **Jalur titik**. Sambungkan angka kembar mengikuti kisi 7 × 7 tanpa memotong jalur lain.
- **Jalur bebas**. Seret dari satu angka ke pasangannya tanpa menyilangkan garis.
- **Roda gigi**. Ambil roda gigi di map lalu putar sesuai petunjuk. Setiap tahap membutuhkan satu roda.
- **Kunci**. Ketuk atau tekan Spasi saat jarum menyentuh garis putih. Tujuh ketukan tepat berturut-turut menyelesaikan satu tahap.

Lima generator asli masing-masing punya lima tahap. Setiap tahap memberi 2 PP dan memangkas 2,4 detik dari waktu ronde. Saat melawan Noli ada dua generator palsu dengan kabel bernoda dan indikator berbeda. Mesin palsu mengganggu tampilan waktu, tidak memberi PP, dan kembali ke nol setelah tahap kelima.

Mekanik diadaptasi dari [Setup Generators](https://forsaken.wiki/Setup_Generators). Mode jaringan lama tetap memakai perbaikan otomatis berdasarkan jarak.


Setelah stun berakhir, karakter kebal terhadap stun baru selama dua detik. Serangan selama stun aktif tidak memperpanjang durasinya. Pose sempoyongan tampil di arena dan ikut disinkronkan ke klien.

Saat ronde dimulai, banner menyebut nama killer. Last Man Standing menampilkan banner dan memberi sorotan timbal balik selama 6,7 detik. Dark Forest beralih ke malam setelah 90 detik permainan. Pilih skin Asli, Es, atau Senja di lobi dan coba emote Lambaian pada karakter yang dipilih. Golem kebal stun selama bentuknya aktif.

### Kredit model Azure

["milestone 4 azure"](https://skfb.ly/pLUAQ) oleh amogusstrikesback2, berlisensi [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). Adaptasi Hushline mencakup penyesuaian skala dan animasi tentakel.

["1x4 milestone 4"](https://sketchfab.com/3d-models/1x4-milestone-4-83e416aaa88c4409a80856a193aafd67) oleh amogusstrikesback2, berlisensi [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). Adaptasi Hushline mencakup pemasangan pedang pada tangan dan animasi.

### Rochas313

Rochas313 tersedia di Shop seharga 2.200 Player Point. Darkness I dari M1 berlangsung 3 detik dan zona kayu bertahan 10 detik. Setiap pohon dalam 55 m menambah 25% kecepatan dan damage dasar. Speed III menambah 75% kecepatan dasar. Untuk transit, bidik pohon dalam jarak 55 m.

Kredit: [Rochas313 (parasite)](https://sketchfab.com/3d-models/rochas313-parasite-44af02c18d6443fa8639145aff3f7f97) dan [Rochas313 Nosoi Tree](https://sketchfab.com/3d-models/rochas313-nosoi-tree-1ab8356193b1465998780b8d68e95528) oleh amogusstrikesback2, lisensi [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Model disesuaikan skalanya dan diberi animasi dalam Hushline.
