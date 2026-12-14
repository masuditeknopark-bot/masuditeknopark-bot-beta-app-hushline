# Hushline · Glass House

Prototipe survival lokal untuk Godot 4.7.2 dengan renderer Compatibility. Glass House adalah arena aktif dengan dua paviliun kaca, halaman terbuka, dan dek bertingkat yang dapat dicapai dari dua rampa.

### Mainkan

Ekstrak ZIP ke folder yang dapat diakses Godot Android Editor 4.7.2 atau Godot desktop. Impor project.godot lalu tekan Play (F5). Di lobby, pilih **Survivor / Dummy** dan tekan **Mulai Bertahan Hidup**. Timer ronde dimulai pada 3 menit 25 detik. Setiap survivor yang gugur menambah sisa waktu sebanyak 35 detik. Gunakan pintu paviliun dan kedua rampa untuk mencari jalur memutar, atau alihkan Bara dengan TIPU. Jika HP mencapai nol, kamu langsung kembali ke lobby. Tombol mulai terkunci sampai hitung mundur ronde yang sama habis. Jika kamu bertahan hingga timer nol, kamu otomatis kembali ke lobby dan bisa langsung memulai ronde baru.

- Sentuh joystick kiri untuk berjalan, geser sisi kanan untuk melihat, ketuk Lari atau Jongkok untuk beralih.
- Desktop memakai WASD, mouse, Shift dan Ctrl.
- Hemat membatasi 30 FPS dengan skala 3D 75% dan tanpa bayangan dinamis. Tinggi membatasi 60 FPS dengan resolusi penuh dan bayangan. Kinerja bergantung perangkat.

### Uji dan ekspor debug

Di mesin cloud ini, jalankan dari /workspace/beta-app dalam Bash.

```bash
source /workspace/android/activate
for suite in phase1 dummy killer glass_house; do
  godot --headless --fixed-fps 60 --script "tests/$suite.gd"
done
bash tools/apk.sh
adb install -r build/Hushline.apk
```

Perintah terakhir memerlukan perangkat ARM64 Android 10+ dengan USB debugging yang telah disetujui. Untuk mesin Linux lain, sediakan Godot 4.7.2 dengan Android Export Templates versi sama, Python 3, JDK 17, Android SDK dan Build Tools 35.0.0. Atur lokasi JDK dan SDK pada Editor Settings > Export > Android dan tambahkan build-tools serta platform-tools ke PATH.

Preset standar Godot memakai API 24. Skrip membuat salinan lokal template debug dengan minSdkVersion 29, menyelaraskannya dengan zipalign, lalu menjalankan ekspor Godot dan memeriksa tanda tangan, ABI, serta minimum SDK. Template asli tetap utuh. Setelah build pertama, preset Android dapat dipakai untuk ekspor debug dengan template lokal build/android10.apk. Folder build diabaikan Git. ZIP sumber dapat dijalankan tanpa template. Ekspor rilis dengan kunci produksi belum disiapkan. Gradle tidak diperlukan untuk jalur ekspor ini.

## Survivor · Dummy

Dummy tersedia sebagai survivor di lobby Glass House. Tekan Q atau ketuk TIPU untuk melesat mengikuti arah gerak (arah kamera saat diam). Di jalur bebas Dummy bergerak 4,2 meter selama 0,3 detik. Kembaran tanpa collision memancing Bara jika terlihat dan berada dalam radius 12 meter. Kembaran bertahan selama 4 detik atau sampai dipukul. Waktu tunggu 12 detik dihitung sejak aktivasi. Kemampuan berjalan secara lokal.

Profil berada di characters/survivors/dummy.tres. Jalankan juga `godot --headless --fixed-fps 60 --script tests/dummy.gd`.


## Killer · Bara

Pilih **Killer / Bara** di lobby, lalu tekan **Latihan Killer**. Mode latihan lokal menyediakan empat Dummy dan selesai saat semua target ditangkap atau timer habis. Setiap target yang gugur menambah 35 detik. Gunakan tombol sentuh di sisi kanan atau angka 1–4 pada keyboard.

| Tombol | Kemampuan | Efek | Cooldown |
|---|---|---|---|
| 1 | Tag | Serangan jarak dekat, 25 damage. Dinding memblokir serangan. | 0,99 detik |
| 2 | Overdrive | Dash searah kamera selama 0,25 detik dengan kecepatan 6× lari dan 40 damage per survivor. Dinding menghentikan dash. | 15 detik |
| 3 | Kurir Bara | Dua bot mengejar survivor terdekat yang bisa dijangkau. Serangan bot memberi 5 damage dan membakar target selama 7 detik dengan 3 damage per detik. Serangan beruntun menyegarkan durasi terbakar. | 24 detik |
| 4 | Sinyal | Menyorot survivor aktif melalui dinding selama 9 detik. | 22 detik |

Profil dan nilai skill berada di `characters/killers/bara.tres`. Uji killer dengan `godot --headless --fixed-fps 60 --script tests/killer.gd`.

## Multiplayer

1. Sambungkan perangkat ke jaringan yang sama. Di layar utama, pilih **Multiplayer**.
2. Host memilih port UDP, secara default `7777`, lalu menekan **Buat Room**.
3. Pemain lain memasukkan alamat IP host dan port yang sama, menekan **Gabung Room**, lalu menekan **Siap**.
4. Host memilih pemain yang menjadi killer, memilih Bara atau 4Dimensional, lalu menekan **Mulai Ronde**.

Room menerima 2–5 pemain manusia. Bot mengisi slot survivor yang kosong hingga selalu ada satu killer dan empat survivor. Host menghitung pergerakan, serangan, cooldown, HP, efek status dan waktu ronde. Survivor yang tereliminasi kembali ke room dan menunggu hingga ronde selesai, termasuk saat survivor itu adalah host. Ronde dimulai pada **03:25** dan mendapat **35 detik** untuk tiap eliminasi survivor. Semua survivor gugur memberi kemenangan kepada killer. Timer habis memberi kemenangan kepada survivor.

Permainan memakai koneksi langsung ENet melalui UDP. Untuk bermain dari luar jaringan lokal, host perlu alamat yang dapat dijangkau dan penerusan port UDP pada router jika berada di balik NAT. Build ini mengambil alamat dan port secara manual di menu room.

## 4Dimensional

| Tombol | Skill | Efek | Cooldown |
|---|---|---|---|
| 1 | Slash | 26 damage. Glitch hijau menutup 50% layar selama 0,09 detik pada ayunan dan pada target yang kena. | 1,2 detik |
| 2 | Mass Infection | Gelombang maju dengan lebar sekitar 5,85 meter dan jangkauan 21 meter. Memberikan 35 damage dan glitch hijau pada 75% layar selama 3 detik. | 14 detik |
| 3 | Entaglement | Menarik survivor terdekat segaris hingga sepertiga jarak awal, dengan 10 damage. Survivor melambat selama 2 detik dan killer selama 0,5 detik. Dinding bisa menghentikan tarikan. | 12 detik |
| 4 | FourthDimensional | Saat menjauh dari portal aktif, tekan untuk memasang portal. Saat berdiri dekat portal dengan minimal dua portal aktif, tekan untuk berpindah ke portal berikutnya. Maksimal empat portal. Tiap portal bertahan 15,5 detik. | Jeda input 0,35 detik |

Bara memberi **40 damage per survivor yang tersentuh dalam satu Overdrive**. Dummy masih memiliki TIPU dan bisa menekan **G** atau tombol **Ghostburger** untuk menghilang selama **7 detik**, dengan cooldown **25,5 detik**. Serangan area masih dapat mengenai survivor yang sedang menghilang. Bot latihan berpatroli dalam arena, berlari ketika mendeteksi killer, dan mencari jalur ke area yang lebih aman.

### Uji kemampuan dan koneksi lokal

```bash
godot --headless --fixed-fps 60 --script tests/abilities.gd --quit-after 4300
bash tests/network.sh
```

Uji jaringan menjalankan room dua pemain dan room penuh lima pemain dengan proses Godot terpisah yang terhubung melalui ENet di loopback. Gunakan `bash tests/network.sh 17678` bila port uji standar sedang dipakai.

## Rework 0.3.0

- Aktifkan **Shift Lock** dengan **V** atau tombol di kiri atas. Kamera bergeser ke bahu dan karakter menghadap arah bidik. **Shift** tetap dipakai untuk sprint.
- Bar kuning menunjukkan stamina survivor dan killer. Sprint menguras 24 stamina per detik dari 100. Setelah jeda 0,8 detik, stamina pulih 18 per detik. Setelah habis, sprint tersedia lagi saat stamina mencapai 25.
- Mode bertahan lokal memilih Bara atau 4Dimensional secara acak. AI memakai kemampuan dan cooldown karakter yang terpilih.
- Lebar Mass Infection naik dari 3,9 menjadi 5,85 meter. Serangan menguji kapsul target, termasuk tinggi saat jongkok, dan dinding menghalangi hit.

**SwordmasterDummy** bisa dipilih sebagai survivor di lobby atau room multiplayer. **Q / Slash** memberi stun 5,7 detik dan memulihkan 5–10 HP saat mengenai killer, dengan cooldown 20 detik. **G / Stab** melesat dengan kecepatan empat kali sprint dan memberi stun 8 detik, dengan cooldown 20,1 detik. Jika meleset, gerak SwordmasterDummy menjadi setengah cepat selama 5 detik.

**Dummy** dapat menekan **E / Stamina Cola**. Minum memerlukan 3 detik, lalu stamina tidak terkuras dan kecepatan bergerak dikalikan 1,7 selama 9 detik. Cooldown 21 detik dihitung sejak mulai minum.

## Ekspansi Glass House 0.4.0

Area permainan naik dari **48 × 44 m** menjadi **120 × 88 m**, atau lima kali luas sebelumnya. Jalur dari halaman lama tersambung ke Kebun Pinus, Pelataran Muat dengan dek dan dua rampa, Rumah Bibit dan Konservatorium di utara, serta Taman Selatan. Ukuran pemain, kecepatan gerak, dan skala objek lama tetap sama. Spawn multiplayer tersebar ke beberapa sektor. Navmesh dibangun sekali per sesi dan dipakai kembali untuk ronde berikutnya.

Uji rute, rampa, dan batas arena dengan `godot --headless --fixed-fps 60 --script tests/map_expansion.gd`.
