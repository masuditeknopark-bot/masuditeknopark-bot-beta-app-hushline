extends RefCounted

# A short, versioned UDP probe keeps ENet off the discovery socket.
# A client can only join the replying peer on the selected room's fixed port.
const PublicRooms := preload("res://multiplayer/PublicRooms.gd")
const PROTOCOL := "HL015"
const DISCOVERY_OFFSET := 10
const SEARCH_MS := 1100
const RETRY_MS := 160
const MAX_PACKETS := 24

var socket := PacketPeerUDP.new()
var port: int
var token := ""
var deadline := 0
var retry := 0
var max_deadline := 0
var can_host := false
var outcome := ""
var address := ""

func search(room: int) -> bool:
	port = PublicRooms.BASE_PORT+room+DISCOVERY_OFFSET
	can_host = socket.bind(port,"0.0.0.0") == OK
	# Another local game instance may already own this discovery port.
	if not can_host and socket.bind(0,"0.0.0.0") != OK:
		return false
	socket.set_broadcast_enabled(true)
	token = "%08x" % randi()
	deadline = Time.get_ticks_msec()+SEARCH_MS*(1 if can_host else 2)
	max_deadline = Time.get_ticks_msec()+4*SEARCH_MS
	return true

func close():
	socket.close()

func poll(host: bool, busy: bool, full: bool):
	var now := Time.get_ticks_msec()
	if not host and now >= retry:
		var probe := (PROTOCOL+"?"+token).to_ascii_buffer()
		for destination in ["255.255.255.255","127.0.0.1"]:
			if socket.set_dest_address(destination,port) == OK:
				socket.put_packet(probe)
		retry = now+RETRY_MS
	for index in mini(socket.get_available_packet_count(),MAX_PACKETS):
		var packet := socket.get_packet()
		if packet.size() != PROTOCOL.length()+9:
			continue
		var message := packet.get_string_from_ascii()
		if not message.begins_with(PROTOCOL):
			continue
		var code := message[PROTOCOL.length()]
		var sender := message.right(8)
		var remote_port := socket.get_packet_port()
		var remote_address := socket.get_packet_ip()
		if host:
			if code == "?" and socket.set_dest_address(remote_address,remote_port)==OK:
				var status := "B" if busy else ("F" if full else "J")
				socket.put_packet((PROTOCOL+status+sender).to_ascii_buffer())
		elif code == "?" and remote_port == port and sender > token:
			# When two devices open a new room together, give the higher
			# token enough time to start advertising before hosting ourselves.
			deadline = mini(max_deadline,now+SEARCH_MS)
		elif sender == token and remote_port == port and code in ["B","F","J"]:
			address = remote_address
			outcome = code
			return
	if not host and now >= deadline:
		outcome = "H" if can_host else "E"
