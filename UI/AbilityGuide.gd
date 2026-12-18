extends AcceptDialog

const NOTES := [
	["Klon berlari dan mengalihkan perhatian killer.","Redupkan tubuh untuk menghindari deteksi.","Lari lebih cepat tanpa menghabiskan stamina.","Sorot pemain terdekat. Tekan lagi untuk berhenti."],
	["Pukul survivor di depan.","Lakukan dash. Hit menimbulkan efek terbakar.","Kirim dua minion pengejar. Serangan mereka membakar survivor.","Setelah 3 detik, gandakan damage, sorot survivor, dan beri Darkness I selama 10 detik."],
	["Tebasan jarak dekat yang membuat layar target glitch.","Kirim gelombang yang menembus dinding.","Tarik survivor ke arahmu.","Letakkan portal untuk berpindah.","Bangkitkan survivor yang gugur sebagai zombie.","Sorot semua survivor selama sembilan detik."],
	["Dash ke depan hingga 5 m dan tusuk killer. Jika meleset, gerakmu melambat.","Buat killer stun dan buta sementara.","Tembakan jarak jauh membuat killer stun.","Berdoa untuk mendapatkan efek acak."],
	["Lempar ramuan pemulih HP untuk survivor di area.","Lihat sorotan pemain lain secara pribadi.","Buat killer di sekitarmu stun dan buta."],
	["M1 memberi 0,5 Oblation per survivor yang terkena.","Tanam Bulb. Setiap hit memberi 0,2 Oblation.","Tanam jerat. Setiap hit memberi 1 Oblation.","Tarik survivor hingga 5 detik. Tekan M1 untuk lempar dan memberi 20 damage.","Panggil Golem dengan 15 Oblation. Golem punya pukulan, hantaman area, gelombang perlambatan, dan Burrowing."]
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
