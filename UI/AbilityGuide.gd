extends AcceptDialog

const NOTES := [
	["Klon berlari dan mengalihkan perhatian killer.","Redupkan tubuh untuk menghindari deteksi.","Lari lebih cepat tanpa menghabiskan stamina.","Sorot pemain terdekat. Tekan lagi untuk berhenti."],
	["Pukul sekali untuk 26 damage. Jangkauan 1,54 m.","Lempar bata untuk 15 damage, perlambat 4 dtk dan sorot 10 dtk.","Terjang lurus. Setelah membentur dinding, tekan lagi dalam 1,5 dtk hingga dua kali.","Panggil dua kurir. Bidik survivor dan tekan lagi untuk mengarahkan keduanya.","Phase menembus dinding dan survivor. Ricochet terbakar setelah 2 pantulan dan meledak pada pantulan ke-5.","Setelah 3 dtk, gandakan damage, sorot survivor dan beri Darkness I selama 10 dtk. Stamina maksimum naik ke 120."],
	["Tebasan jarak dekat yang membuat layar target glitch.","Kirim gelombang yang menembus dinding.","Tarik survivor ke arahmu.","Letakkan portal untuk berpindah.","Bangkitkan survivor yang gugur sebagai zombie.","Sorot semua survivor selama sembilan detik."],
	["Dash ke depan hingga 5 m dan tusuk killer. Jika meleset, gerakmu melambat.","Buat killer stun dan buta sementara.","Tembakan jarak jauh membuat killer stun.","Berdoa untuk mendapatkan efek acak."],
	["Lempar ramuan pemulih HP untuk survivor di area.","Lihat sorotan pemain lain secara pribadi.","Buat killer di sekitarmu stun dan buta."],
	["M1 memberi 0,5 Oblation per survivor yang terkena.","Tanam Bulb. Setiap hit memberi 0,2 Oblation.","Tanam jerat. Setiap hit memberi 1 Oblation.","Tarik survivor hingga 5 detik. Tekan M1 untuk lempar dan memberi 20 damage.","Panggil Golem dengan 15 Oblation. Golem punya pukulan, hantaman area, gelombang perlambatan, dan Burrowing."],
	["Serang untuk 30 damage dan Darkness I.","Arahkan hingga 50 duri solid dengan kamera sepanjang lintasan maksimal 50 m. Tiap survivor kena 25 damage dan terdorong ke samping hingga 10 m sekali per gelombang.","Tanam maksimal tiga pohon berdiameter 4 m dan tinggi 16 m. Tiap pohon dalam jarak 55 m menambah kecepatan dan damage.","Bidik pohon tujuan dalam jarak 55 m. Masuk 1 detik dan keluar 1 detik.","Ubah area diameter 15 m menjadi kayu selama 10 detik. Damage dasar 20 saat muncul dan 10 tiap kali masuk.","Sekali pakai saat LMS. Kecepatan III selama 10 detik. Langit merah dan Darkness I sampai ronde berakhir."],
	["Tebas 20–28 damage.","Sorot semua survivor selama 5 detik.","Pilih tubuh korban selama 10 detik. Stun membatalkan penyamaran. Hit (1) memberi 10–25 damage atau Explode (2) memberi 30 damage dalam radius 18 m."],
	["Tandai satu rekan terdekat dalam area 4×4 m. Maksimal 4 rekan.", "Panggil rekan bertanda ke sisimu.", "Kejutan 5×5 m di setiap tanda. Stun killer 2 detik dan kilatan 1 detik.", "Pulihkan 2 HP per detik selama 5 detik untuk semua rekan bertanda."],
	["Lentera mengikuti Deivy. Selama 10 detik, rekan terdekat di area 5×5 m menerima heal dan percepatan cooldown. Satu hit menghapus satu lentera.", "Pasang dua obor. Masuk kembali untuk berpindah dan mempercepat cooldown sendiri.", "Tiru skill terakhir rekan terdekat dalam area 10×10 m, termasuk cooldown dan windup.", "Terbang dengan joystick. Lari untuk naik, jongkok untuk turun. Tekan lagi untuk kembali. Jaga tubuhmu tetap hidup."],
	["Tebasan 22 damage dan glitch singkat.","Arahkan dengan kamera hingga 8 detik pada 2× kecepatan sprint. Hit pertama 30 damage. Saat berhenti sejenak, putar kamera untuk lanjut. Hantam lagi survivor yang sama untuk 90 damage dan mengakhiri Rush.","Bidik dengan kamera selama 1,5 detik. Jangkauan 16 m. Nova menarik survivor dalam radius 7,28 m saat mengenai survivor atau dinding, 1,275 m di lantai atau akhir jangkauan. 15 damage dan glitch 2 detik.","Bidik GEN kuning minimal 5 m lalu tekan Observant. Teleport setelah 1,45 detik dan sorot survivor selama 5 detik."],
	["Tebas tiga kali untuk 6, 6, lalu 18 damage. Kombo reset setelah 3 detik.","Sapu 4,2 m. Jarak dekat memberi 25 damage dan mengunci skill 5 detik, jarak jauh 10 damage dan 3 detik.","Bidik dinding atau plafon untuk menempel. Tekan Slash untuk menghantam tanah atau Wall Grab untuk lepas.","Tekan sekali untuk angkat batu, lalu tekan lagi untuk lempar. Ledakan memberi 20 damage.","Gelapkan pandangan survivor selama 12 detik dan sorot mereka tiap 1,5 detik."]
]

const STALKER_EN := ["Slash for 6, 6, then 18 damage. Resets after 3 s.","Sweep 4.2 m. Close hits deal 25 and disable skills for 5 s, outer hits deal 10 and disable for 3 s.","Aim at a wall or ceiling to cling. Slash to slam or press Wall Grab to drop.","Press once to lift a rock and again to throw it for 20 area damage.","Darken survivor vision for 12 s and reveal survivors every 1.5 s."]
const STALKER_JA := ["3連撃で6、6、18ダメージ。3秒でリセット。","4.2mの範囲を攻撃。近距離は25ダメージと5秒のスキル封印、遠距離は10ダメージと3秒の封印。","壁や天井に張り付く。斬撃で急降下、再使用で離れる。","岩を持ち上げ、再使用で投げて範囲内に20ダメージ。","12秒間視界を暗くし、1.5秒ごとに生存者を表示。"]

const NOLI_EN := [
	"Slash for 22 damage and a brief glitch.",
	"Steer with the camera for up to 8 s at twice sprint speed. Each first hit deals 30 damage. Turn during the pause to redirect. Hit the same survivor again for 90 damage to end the rush.",
	"Aim with the camera for 1.5 s. Range 16 m. Pulls survivors within 7.28 m on a survivor or wall hit, or 1.275 m on floor impact or expiry. Deals 15 damage and glitches targets for 2 s.",
	"Aim at a yellow GEN at least 5 m away and press Observant. Teleport after 1.45 s and reveal survivors for 5 s."
]
const NOLI_JA := [
	"斬撃で22ダメージを与え、短時間グリッチを起こす。",
	"カメラで方向を変えながらダッシュ速度の2倍で最長8秒突進。各相手に30ダメージ。停止中にカメラで方向転換。同じ相手に再び当たると90ダメージを与えて突進終了。",
	"1.5秒間カメラで狙い、最大16m飛ぶ光球を放つ。壁か生存者に命中すると半径7.28m、地面への着弾や射程限界では半径1.275mの生存者を引き寄せる。15ダメージと2秒間のグリッチ。",
	"5m以上離れた黄色のGENを狙い、Observantを押す。1.45秒後に転移し、生存者を5秒間表示。"
]

const BARA_EN := [
	"Punch once for 26 damage within 1.54 m.",
	"Throw a brick for 15 damage. Slow for 4 s and reveal for 10 s.",
	"Dash straight. After a wall hit, press again within 1.5 s, up to twice.",
	"Summon two couriers. Aim at a survivor and press again to redirect both.",
	"Phase pierces walls and survivors. Ricochet ignites after two bounces and explodes on the fifth.",
	"Charge for 3 s. For 10 s, double damage, reveal survivors, inflict Darkness I and raise max stamina to 120."
]
const BARA_JA := [
	"1.54m以内の相手を殴り、26ダメージ。",
	"レンガで15ダメージ。4秒間減速させ、10秒間位置を表示。",
	"直進する。壁に当たってから1.5秒以内に再使用可能（最大2回）。",
	"配達員を2体召喚。生存者を狙い再使用すると2体とも追跡する。",
	"Phaseは壁と生存者を貫通。Ricochetは2回反射すると発火し、5回目で爆発。",
	"3秒後、10秒間ダメージが2倍になり、最大スタミナが120に上昇。生存者の位置を表示し、暗闇Iを付与。"
]

func open_for(index: int, profile: Resource):
	var key := "skill_labels" if profile.has_meta("controller") else "survivor_labels"
	var labels: PackedStringArray = profile.get_meta(key)
	var cooldowns: PackedFloat32Array = profile.get_meta("cooldowns",PackedFloat32Array())
	var lines := PackedStringArray()
	for i in labels.size():
		var description: String = NOTES[index][i]
		var cooldown := "  ·  %s dtk" % str(snappedf(cooldowns[i],.01)) if i<cooldowns.size() and cooldowns[i]>0 else ""
		if profile.resource_name in ["Noli","The Stalker","c00lkidd"]:
			if profile.resource_name == "c00lkidd":
				description = Prefs.phrase(BARA_EN[i],description,BARA_JA[i])
			elif profile.resource_name == "Noli":
				description = Prefs.phrase(NOLI_EN[i],description,NOLI_JA[i])
			else:
				description = Prefs.phrase(STALKER_EN[i],description,STALKER_JA[i])
			cooldown = "  ·  %s %s" % [str(snappedf(cooldowns[i],.01)),Prefs.phrase("s","dtk","秒")]
		if i < cooldowns.size() and cooldowns[i] == 0: cooldown = ""
		lines.append("%d. %s%s\n%s" % [i+1,labels[i],cooldown,description])
	title = "Ability  /  "+profile.resource_name
	match_text = "\n\n".join(lines)
	wiki_button.visible = profile.resource_name == "Noli"
	min_size = Vector2i(590,460) if wiki_button.visible else Vector2i.ZERO
	show_reference(false)
	dialog_autowrap = true
	ok_button_text = Prefs.phrase("Close","Tutup","閉じる")
	popup_centered(Vector2i(590,460))

const Prefs := preload("res://systems/GameSettings.gd")
var wiki_button: Button
var wiki_text: RichTextLabel
var match_text := ""

func _ready():
	wiki_button = add_button("Forsaken Wiki",true,"wiki")
	wiki_button.visible = false
	wiki_text = RichTextLabel.new()
	wiki_text.bbcode_enabled = true
	wiki_text.add_theme_font_size_override("normal_font_size",18)
	wiki_text.hide()
	add_child(wiki_text)
	custom_action.connect(func(action):
		if action == "wiki":
			show_reference(not wiki_text.visible)
	)

func show_reference(enabled: bool):
	wiki_text.visible = enabled
	dialog_text = "" if enabled else match_text
	get_label().visible = not enabled
	wiki_button.text = "Hushline" if enabled else "Forsaken Wiki"
	if enabled:
		wiki_text.text = preload("res://UI/NoliReference.gd").details()
		wiki_text.scroll_to_line(0)
