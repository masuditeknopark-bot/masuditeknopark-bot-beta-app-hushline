extends RefCounted

const WHIMISCAL := 1001
const AZURE_CLASSIC := 1005
const PRICES := {WHIMISCAL:1000,AZURE_CLASSIC:1000,2:1560,5:2280,6:2640,7:2300,4:600,3:600,9:700,8:800}
const FILE := "user://player_points.cfg"
static var balance := 0
static var purchased: Array = []
static var active := false
static var loaded := false

static func load_wallet():
	if loaded:
		return
	loaded = true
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
	if owns(id) or balance < PRICES[id]:
		return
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
