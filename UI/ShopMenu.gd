extends AcceptDialog

signal purchased

const Wallet := preload("res://systems/PlayerPoints.gd")
const Roster := preload("res://characters/Roster.gd")
const Prefs := preload("res://systems/GameSettings.gd")
var balance_label := Label.new()
var buttons := {}
var tabs := TabContainer.new()

func _ready():
	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(620,275)
	add_child(panel)
	balance_label.add_theme_font_size_override("font_size",25)
	panel.add_child(balance_label)
	panel.add_child(tabs)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for category in ["Killer","Survivor"]:
		var row := HBoxContainer.new()
		row.name = category
		row.add_theme_constant_override("separation",12)
		tabs.add_child(row)
		for id in Wallet.PRICES:
			if Roster.is_killer(id) != (category=="Killer"):
				continue
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var style := StyleBoxFlat.new()
			style.bg_color = Color("231823") if category=="Killer" else Color("152528")
			style.border_color = Color("ac526c") if category=="Killer" else Color("5a9c92")
			style.set_border_width_all(1)
			style.set_content_margin_all(18)
			card.add_theme_stylebox_override("panel",style)
			row.add_child(card)
			var content := VBoxContainer.new()
			content.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(content)
			var heading := Label.new()
			heading.text = Roster.PROFILES[id].resource_name
			heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			heading.add_theme_font_size_override("font_size",23)
			content.add_child(heading)
			var button := Button.new()
			button.custom_minimum_size.y = 54
			content.add_child(button)
			buttons[id] = button
			button.pressed.connect(buy.bind(id))

func open():
	refresh()
	popup_centered()

func buy(id: int):
	Wallet.buy(id)
	refresh()
	purchased.emit()

func refresh():
	Wallet.load_wallet()
	title = Prefs.phrase("Shop","Toko","ショップ")
	ok_button_text = Prefs.phrase("Close","Tutup","閉じる")
	balance_label.text = "%d Player Point" % Wallet.balance
	for id in buttons:
		var owned := Wallet.owns(id)
		buttons[id].disabled = owned or Wallet.balance < Wallet.PRICES[id]
		buttons[id].text = Prefs.phrase("Owned","Sudah dimiliki","購入済み") if owned else "%s   ·   %d PP" % [Prefs.phrase("Buy","Beli","購入"),Wallet.PRICES[id]]
		buttons[id].tooltip_text = Prefs.phrase("Not enough points","Poin belum cukup","ポイント不足") if not owned and buttons[id].disabled else ""
