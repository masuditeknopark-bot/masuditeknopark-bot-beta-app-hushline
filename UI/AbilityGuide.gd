extends AcceptDialog

const NOTES := [
	["Klon berlari dan mengalihkan perhatian killer.","Redupkan tubuh untuk menghindari deteksi.","Lari lebih cepat tanpa menghabiskan stamina.","Sorot pemain terdekat. Tekan lagi untuk berhenti."],
	["Pukul survivor di depan.","Lakukan dash. Hit menimbulkan efek terbakar.","Kirim dua minion pengejar. Serangan mereka membakar survivor.","Setelah 3 detik, gandakan damage, sorot survivor, dan beri Darkness I selama 10 detik."],
	["Tebasan jarak dekat yang membuat layar target glitch.","Kirim gelombang yang menembus dinding.","Tarik survivor ke arahmu.","Letakkan portal untuk berpindah.","Bangkitkan survivor yang gugur sebagai zombie.","Sorot semua survivor selama sembilan detik."],
	["Dash ke depan hingga 5 m dan tusuk killer. Jika meleset, gerakmu melambat.","Buat killer stun dan buta sementara.","Tembakan jarak jauh membuat killer stun.","Berdoa untuk mendapatkan efek acak."],
	["Lempar ramuan pemulih HP untuk survivor di area.","Lihat sorotan pemain lain secara pribadi.","Buat killer di sekitarmu stun dan buta."],
	["M1 memberi 0,5 Oblation per survivor yang terkena.","Tanam Bulb. Setiap hit memberi 0,2 Oblation.","Tanam jerat. Setiap hit memberi 1 Oblation.","Tarik survivor hingga 5 detik. Tekan M1 untuk lempar dan memberi 20 damage.","Panggil Golem dengan 15 Oblation. Golem punya pukulan, hantaman area, gelombang perlambatan, dan Burrowing."],
	["Serang untuk 30 damage dan Darkness I.","Arahkan hingga 50 duri solid dengan kamera sepanjang lintasan maksimal 50 m. Tiap survivor kena 25 damage dan terdorong ke samping hingga 10 m sekali per gelombang.","Tanam maksimal tiga pohon berdiameter 4 m dan tinggi 16 m. Tiap pohon dalam jarak 55 m menambah kecepatan dan damage.","Bidik pohon tujuan dalam jarak 55 m. Masuk 1 detik dan keluar 1 detik.","Ubah area diameter 15 m menjadi kayu selama 10 detik. Damage dasar 20 saat muncul dan 10 tiap kali masuk.","Sekali pakai saat LMS. Kecepatan III selama 10 detik. Langit merah dan Darkness I sampai ronde berakhir."],
	["Tebas 20–28 damage.","Sorot semua survivor selama 5 detik.","Pilih tubuh korban selama 10 detik. Stun membatalkan penyamaran. Hit (1) memberi 10–25 damage atau Explode (2) memberi 30 damage dalam radius 18 m."],
	["Tandai satu rekan terdekat dalam area 4×4 m. Maksimal 4 rekan.", "Panggil rekan bertanda ke sisimu.", "Kejutan 5×5 m di setiap tanda. Stun killer 2 detik dan kilatan 1 detik.", "Pulihkan 2 HP per detik selama 5 detik untuk semua rekan bertanda."],
	["Lentera mengikuti Deivy. Selama 10 detik, rekan terdekat di area 5×5 m menerima heal dan percepatan cooldown. Satu hit menghapus satu lentera.", "Pasang dua obor. Masuk kembali untuk berpindah dan mempercepat cooldown sendiri.", "Tiru skill terakhir rekan terdekat dalam area 10×10 m, termasuk cooldown dan windup.", "Terbang dengan joystick. Lari untuk naik, jongkok untuk turun. Tekan lagi untuk kembali. Jaga tubuhmu tetap hidup."]
]

func open_for(index: int, profile: Resource):
	var key := "skill_labels" if profile.has_meta("controller") else "survivor_labels"
	var labels: PackedStringArray = profile.get_meta(key)
	var cooldowns: PackedFloat32Array = profile.get_meta("cooldowns",PackedFloat32Array())
	var lines := PackedStringArray()
	for i in labels.size():
		var description: String = NOTES[index][i]
		var cooldown := "  ·  %s dtk" % str(snappedf(cooldowns[i],.01)) if i<cooldowns.size() and cooldowns[i]>0 else ""
		lines.append("%d. %s%s\n%s" % [i+1,labels[i],cooldown,description])
	title = "Ability  /  "+profile.resource_name
	dialog_text = "\n\n".join(lines)
	dialog_autowrap = true
	ok_button_text = "Tutup"
	popup_centered(Vector2i(590,460))
