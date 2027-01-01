extends RefCounted

const Prefs := preload("res://systems/GameSettings.gd")

static func details() -> String:
	var sections := PackedStringArray()
	sections.append("[b]Forsaken Wiki  /  Noli[/b]\n"+Prefs.phrase(
		"Original rules. Select Hushline for the skills in this build.",
		"Aturan versi Forsaken. Pilih Hushline untuk melihat skill yang aktif di game ini.",
		"Forsaken 版の仕様です。現在のスキルは Hushline で確認できます。"))
	sections.append("[color=#e6b6ff][b]Hallucinations[/b][/color]  ·  "+Prefs.phrase("Passive","Pasif","パッシブ")+"\n"+Prefs.phrase(
		"Noli sees the aura of affected survivors. The effect is hidden. I distorts the timer and objective count and plays false chase music. II adds fake items. III adds a pursuing illusion of Noli. Illusory damage and healing revert when the effect ends.",
		"Noli melihat aura survivor yang terkena halusinasi. Efek ini tersembunyi. Level I mengacaukan waktu dan jumlah objektif serta memutar musik pengejaran palsu. Level II menambah benda palsu. Level III memunculkan Noli palsu yang mengejar korban. Damage dan pemulihan palsu hilang saat efek berakhir.",
		"対象のオーラがノリに見える。効果は非表示。I はタイマーと目標数を乱し、偽の追跡音を流す。II は偽のアイテムを追加。III は幻のノリが追跡する。幻によるダメージと回復は効果終了時に元に戻る。"))
	sections.append("[color=#e6b6ff][b]Prankster[/b][/color]  ·  "+Prefs.phrase("Passive","Pasif","パッシブ")+"\n"+Prefs.phrase(
		"Two fake generators spawn at unused sites. Each puzzle adds one Hallucination level without a reward. Finishing the last puzzle gives level III. Look for stained black wires.",
		"Dua generator palsu muncul di lokasi kosong. Setiap teka-teki yang selesai menaikkan halusinasi satu level tanpa hadiah. Penyelesai teka-teki terakhir langsung terkena level III. Perhatikan kabel bernoda hitam.",
		"空き地点に偽の発電機が2台出現。パズルごとに幻覚が1段階上がり、報酬はない。最後のパズルを解くと即座にIIIになる。黒く汚れた配線が目印。"))
	sections.append("[color=#e6b6ff][b]Stab[/b][/color]  ·  25 HP  ·  CD 1.8 s\n"+Prefs.phrase(
		"After 0.35 s, stab one survivor within 8 studs. The hitbox lasts 0.25 s. A hit clears all Hallucination levels.",
		"Setelah persiapan 0,35 detik, tusuk satu survivor dalam jangkauan 8 stud. Serangan aktif 0,25 detik. Tusukan yang mengenai target menghapus seluruh level halusinasi.",
		"0.35秒後に8スタッド以内の1人を突く。攻撃判定は0.25秒間。命中すると対象の幻覚をすべて解除。"))
	sections.append("[color=#e6b6ff][b]Void Rush[/b][/color]  ·  CD 20 s\n"+Prefs.phrase(
		"Available after 10 s. Charge for 1 s, then rush for up to 3.5 s. Cancel during charge for a 1.2 s cooldown. Stamina recovery stops. Steering is strongest for 1.5 s. Walls, stun or release stop the rush.\nTargets without Hallucination or below 10 HP take 10 damage and receive Hallucination II for 20 s. After 0.85 s, rush again within 2 s. Against level II or III, deal 10 damage then slam for 30 plus 3.5 per prior hit, ending the chain.",
		"Siap 10 detik setelah ronde dimulai. Tahan 1 detik untuk menerjang hingga 3,5 detik. Membatalkan persiapan memberi cooldown 1,2 detik. Regenerasi stamina berhenti. Belok paling mudah selama 1,5 detik pertama. Lepas tombol, kena stun, atau tabrak dinding untuk berhenti.\nTarget tanpa halusinasi atau dengan HP di bawah 10 menerima 10 damage dan terkena halusinasi II selama 20 detik. Setelah 0,85 detik, kamu punya 2 detik untuk menerjang lagi. Pada target level II atau III, berikan 10 damage lalu banting dengan 30 damage ditambah 3,5 per hit sebelumnya. Bantingan mengakhiri kombo.",
		"開始10秒後に解禁。1秒溜めて最長3.5秒突進。溜め中の中止は再使用まで1.2秒。スタミナ回復が止まり、最初の1.5秒は旋回しやすい。壁、スタン、ボタンを離すと終了。\n幻覚なし、またはHP10未満なら10ダメージと幻覚IIを20秒付与。0.85秒後から2秒間は再突進可能。幻覚II以上の相手には10ダメージの後、30＋直前までの命中数×3.5の叩きつけで終了。"))
	sections.append("[color=#e6b6ff][b]Nova[/b][/color]  ·  15 HP  ·  CD 12 s\n"+Prefs.phrase(
		"After 0.7 s, throw the Void Star. An impact on a survivor or wall pulls targets inward within 26 studs (7.28 m). Ground impacts and manual detonation after 0.9 s have a smaller radius. Cooldown starts on detonation.",
		"Setelah 0,7 detik, lempar Void Star. Benturan dengan survivor atau dinding menarik korban ke pusat ledakan dalam radius 26 stud (7,28 m). Benturan di lantai atau peledakan manual setelah 0,9 detik menghasilkan radius lebih kecil. Cooldown dimulai saat ledakan.",
		"0.7秒後にヴォイドスターを投げる。壁か生存者への命中で半径26スタッド（7.28m）の対象を引き寄せる。地面への着弾や0.9秒後からの手動起爆では範囲縮小。起爆時から再使用時間を計測。"))
	sections.append("[color=#e6b6ff][b]Observant[/b][/color]  ·  CD 30 s\n"+Prefs.phrase(
		"Available after 15 s. Move slowly without sprinting and select a highlighted generator beyond close range. Teleport after 1.45 s. Nearby survivors receive a warning. Stun interrupts the skill. Cancel for a 15 s cooldown.\nHallucination by distance from the destination in studs: under 20 none, 20–60 I, 60–100 II, over 100 III.",
		"Siap setelah 15 detik. Noli melambat dan tak bisa sprint. Pilih generator yang disorot dan cukup jauh. Teleportasi perlu 1,45 detik. Survivor di sekitar tujuan mendapat peringatan. Stun menggagalkan skill. Pembatalan memberi cooldown 15 detik.\nJarak survivor dari tujuan menentukan halusinasi. Di bawah 20 stud aman, 20–60 level I, 60–100 level II, di atas 100 level III.",
		"開始15秒後に解禁。低速で走れず、近すぎない発電機を選び1.45秒後に転移。周囲の生存者に警告が出る。スタンで中断。キャンセル時の再使用は15秒後。\n転移先から20スタッド未満なら幻覚なし。20～60でI、60～100でII、100超でIII。"))
	sections.append("forsaken.wiki/Noli  ·  #109352")
	return "\n\n".join(sections)
