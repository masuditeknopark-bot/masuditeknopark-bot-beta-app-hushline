extends ConfirmationDialog

const Prefs := preload("res://systems/GameSettings.gd")
const RELEASES := "https://github.com/masuditeknopark-bot/masuditeknopark-bot-beta-app-hushline/releases/download/"
const CURRENT := "application/config/version"
var picker := OptionButton.new()
var warning_label := Label.new()

func _ready():
	title = "Game Version"
	name = "GameVersion"
	get_ok_button().custom_minimum_size = Vector2(200,48)
	get_cancel_button().custom_minimum_size = Vector2(130,48)
	var box := VBoxContainer.new()
	add_child(box)
	box.add_theme_constant_override("separation",16)
	var current := Label.new()
	current.text = "HUSHLINE   /   " + str(ProjectSettings.get_setting(CURRENT)) + "\n" + str(ProjectSettings.get_setting("hushline/update_name"))
	current.add_theme_font_size_override("font_size",24)
	box.add_child(current)
	box.add_child(picker)
	picker.custom_minimum_size.y = 54
	picker.add_theme_font_size_override("font_size",22)
	picker.get_popup().add_theme_constant_override("v_separation",18)
	# Only releases with verified ARM64 APK assets.
	var installed := str(ProjectSettings.get_setting(CURRENT)).get_slice("-",0).split(".")
	for patch in range(48,42,-1):
		if installed[0] == "0" and installed[1] == "2" and patch >= int(installed[2]):
			continue
		picker.add_item("0.2.%d-beta    /    Android ARM64" % patch,patch)
	warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning_label.custom_minimum_size.x = 560
	warning_label.add_theme_font_size_override("font_size",19)
	warning_label.modulate = Color("ffcc9e")
	box.add_child(warning_label)
	dialog_hide_on_ok = false
	confirmed.connect(download)

func open():
	ok_button_text = Prefs.phrase("Download APK","Unduh APK","APKをダウンロード")
	cancel_button_text = Prefs.phrase("Close","Tutup","閉じる")
	warning_label.text = Prefs.phrase(
		"Install the APK from GitHub manually. Android may require uninstalling the current version first. Uninstalling deletes local progress and Player Points.",
		"Pasang APK dari GitHub secara manual. Android mungkin meminta kamu menghapus versi sekarang dulu. Menghapus aplikasi akan menghapus progres dan Player Point lokal.",
		"GitHubからAPKを手動でインストールしてください。Androidでは現在のアプリの削除が必要な場合があります。削除すると端末内の進行状況とポイントが失われます。")
	popup_centered(Vector2i(620,320))

func download():
	var version := "0.2.%d-beta" % picker.get_selected_id()
	if OS.shell_open(RELEASES + "v%s/Hushline-%s.apk" % [version,version]) == OK:
		hide()
	else:
		warning_label.text = Prefs.phrase("Cannot open browser.","Browser tidak bisa dibuka.","ブラウザを開けません。")
