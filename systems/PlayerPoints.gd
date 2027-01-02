extends RefCounted

const WHIMISCAL := 1001
const AZURE_CLASSIC := 1005
const PRICES := {WHIMISCAL:1000,AZURE_CLASSIC:1000,2:1560,5:2280,6:2640,7:2300,10:2500,11:2010,4:600,3:600,9:700,8:800}
const FILE := "user://player_points.cfg"
static var infinite := false
static var balance := 0
static var purchased: Array = []
static var active := false
static var loaded := false

static func load_wallet():
	if loaded:
		return
	loaded = true
	# Keep the local developer entitlement independent of wallet saves and updates.
	const DEV_FILE := "user://infinite_money.cfg"
	infinite = FileAccess.file_exists(DEV_FILE)
	if OS.has_feature("infinite_money") and not infinite:
		var marker := ConfigFile.new()
		marker.set_value("dev", "enabled", true)
		infinite = marker.save(DEV_FILE) == OK
		if not infinite:
			push_error("Failed to persist developer mode")
	var config := ConfigFile.new()
	if config.load(FILE) == OK:
		balance = maxi(0,int(config.get_value("shop","balance",0)))
		purchased = config.get_value("shop","purchased",[])
		if config.get_value("shop","active",false):
			balance += 50
			save_wallet()

static func save_wallet():
	var config := ConfigFile.new()
	config.set_value("shop","balance",balance)
	config.set_value("shop","purchased",purchased)
	config.set_value("shop","active",active)
	config.save(FILE)

static func owns(id: int) -> bool:
	load_wallet()
	return not PRICES.has(id) or id in purchased

static func add(amount: int):
	load_wallet()
	if amount > 0:
		balance += amount
		save_wallet()

static func buy(id: int):
	if owns(id) or (not infinite and balance < PRICES[id]):
		return
	if not infinite:
		balance -= PRICES[id]
	purchased.append(id)
	save_wallet()

static func set_active(value: bool):
	load_wallet()
	if value != active:
		active = value
		save_wallet()

static func next_owned(current: int, roster: Array) -> int:
	for offset in range(1,roster.size()+1):
		var id: int = roster[posmod(roster.find(current)+offset,roster.size())]
		if owns(id):
			return id
	return roster[0]

const EXTRA_SKINS := {
	0:["Sixer"], 1:["Whimiscal","P4rtypwny"], 2:["Hacklord","Classic","Opera GX","Toon 1x1x1x1"],
	3:["Guard Guest 1337","Guest 1337 MS4"], 4:["Elliot","Dued1","Monster Elliot"], 5:["Azure Classic","Traffic"], 6:["Geometry","Noir","Toon John Doe","Obby John Doe"], 8:["Hacker"]
}

static func available_skins(character: int, unlocks: Array) -> Dictionary:
	var options := {0:"Default",1:"Ice",2:"Dusk"}
	if PRICES.has(character) and character not in unlocks:
		return options
	var extra: Array = EXTRA_SKINS.get(character,[])
	for i in extra.size():
		if character == 1 and i == 0 and WHIMISCAL not in unlocks: continue
		if character == 5 and i == 0 and AZURE_CLASSIC not in unlocks: continue
		options[i+3] = extra[i]
	return options
