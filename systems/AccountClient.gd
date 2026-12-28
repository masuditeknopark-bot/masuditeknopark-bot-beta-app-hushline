extends Node
## HTTPS client for hosted Auth and account progress. Tokens live in memory.
## Configure with the project's public publishable key, never a server key.

var endpoint := ""
var publishable_key := ""
var access_token := ""
var refresh_token := ""
var request_pending := false

func register(email: String, password: String) -> Dictionary:
	return await send("/auth/v1/signup", {"email": email, "password": password}, false)

func login(email: String, password: String) -> Dictionary:
	var result := await send("/auth/v1/token?grant_type=password",
		{"email": email, "password": password}, false)
	accept_session(result)
	return result

func refresh_session() -> Dictionary:
	var result := await send("/auth/v1/token?grant_type=refresh_token",
		{"refresh_token": refresh_token}, false)
	accept_session(result)
	return result

func accept_session(result: Dictionary):
	if result.ok:
		access_token = result.data.get("access_token", "")
		refresh_token = result.data.get("refresh_token", "")

func progress() -> Dictionary:
	return await send("/rest/v1/rpc/hushline_progress", {}, true)

func buy(character_id: int) -> Dictionary:
	return await send("/rest/v1/rpc/hushline_buy", {"character_to_buy": character_id}, true)

func send(path: String, payload: Dictionary, authenticated: bool) -> Dictionary:
	if request_pending or not endpoint.begins_with("https://") or not publishable_key.begins_with("sb_publishable_"):
		return {"ok": false, "status": 0, "data": {}}
	if authenticated and access_token.is_empty():
		return {"ok": false, "status": 401, "data": {}}
	var headers := PackedStringArray(["Content-Type: application/json", "apikey: " + publishable_key])
	if authenticated:
		headers.append("Authorization: Bearer " + access_token)
	var request := HTTPRequest.new()
	request.timeout = 12
	request.max_redirects = 0
	request.body_size_limit = 32768
	add_child(request)
	request_pending = true
	var started := request.request(endpoint.trim_suffix("/") + path, headers,
		HTTPClient.METHOD_POST, JSON.stringify(payload))
	if started != OK:
		request_pending = false
		request.queue_free()
		return {"ok": false, "status": 0, "data": {}}
	var response: Array = await request.request_completed
	request.queue_free()
	request_pending = false
	var status: int = response[1]
	var decoded = JSON.parse_string(response[3].get_string_from_utf8())
	return {"ok": response[0] == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300,
		"status": status, "data": decoded if decoded is Dictionary else {}}
