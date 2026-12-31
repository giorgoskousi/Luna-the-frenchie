extends Node
## Autoload "Api": the only place that talks to the server.
##
## Every call is awaited and returns the same shape:
##   {ok: bool, status: int, data: Variant, code: String, retry_after: int}
## code is the server's error code (e.g. "bad_credentials"), or "network_error", "timeout",
## "invalid" (rejected input) or "server_error".

signal session_changed(username: String)  # "" for a guest

const SESSION_PATH := "user://session.cfg"
const TIMEOUT := 15.0
const CHAT_TIMEOUT := 30.0  # the server itself waits up to 20 s for the AI
const HISTORY_MAX := 6  # earlier messages the server accepts
# What the screens read from a reply: a type, {key: shape} or [shape of each item].
# JSON numbers are always floats.
const TEXTS := {"el": TYPE_STRING, "en": TYPE_STRING}
const WEATHER := {"city": TEXTS, "country": TEXTS, "description": TEXTS,
		"temperature": TYPE_FLOAT, "condition": TYPE_STRING}
const ANSWER := {"answer": TYPE_STRING}
const USER := {"username": TYPE_STRING}
const TOP := [{"name": TYPE_STRING, "score": TYPE_FLOAT}]
const RANK := {"rank": TYPE_FLOAT}
const SCORE_PATHS := {
	"runner": "/api/scores",
	"space": "/api/space-scores",
	"frogger": "/api/frogger-scores",
	"catch": "/api/catch-scores",
	"memory": "/api/memory-scores",
}

var base_url := "https://naughtyluna.com"  # change only for local testing
var username := ""
var chat_history: Array[Dictionary] = []  # [{role, text}], kept only while the app is open
var _chat := 0  # changes when the conversation is cleared
var _token := ""  # the server's session cookie; it lasts 7 days


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SESSION_PATH) == OK:
		_token = file.get_value("session", "token", "")
		username = file.get_value("session", "username", "")


func is_logged_in() -> bool:
	return not _token.is_empty()


# ---------- Endpoints ----------

## data: {city: {el, en}, country: {el, en}, description: {el, en}, temperature, condition, is_day}
func get_weather(city: String) -> Dictionary:
	return await _send(HTTPClient.METHOD_GET, "/api/weather?city=" + city.strip_edges().uri_encode(),
			null, TIMEOUT, WEATHER)


## question: 2-300 characters. data: {answer}
## The last messages go along, so that follow-up questions make sense.
func ask_luna(question: String) -> Dictionary:
	var chat := _chat
	var asked := question.strip_edges()
	var reply := await _send(HTTPClient.METHOD_POST, "/api/chat",
			{"question": asked, "history": chat_history}, CHAT_TIMEOUT, ANSWER)
	if reply.ok and chat == _chat:  # not if it was cleared while waiting
		chat_history.append({"role": "user", "text": asked})
		chat_history.append({"role": "assistant", "text": reply.data.answer})
		while chat_history.size() > HISTORY_MAX:
			chat_history.pop_front()
	return reply


func clear_chat() -> void:
	_chat += 1
	chat_history.clear()


## data: {username, is_admin}
func login(user: String, password: String) -> Dictionary:
	var reply := await _send(HTTPClient.METHOD_POST, "/api/auth/login",
			{"username": user, "password": password}, TIMEOUT, USER)
	if reply.ok:
		username = reply.data.username
		_store_session()
	return reply


## Asks the server whether the saved session still counts. Offline, it is kept.
func check_session() -> void:
	if _token.is_empty():
		return
	var reply := await _send(HTTPClient.METHOD_GET, "/api/auth/me")
	if reply.ok and reply.data == null:
		logout()


func logout() -> void:
	_token = ""
	username = ""
	clear_chat()  # the next person starts afresh
	DirAccess.remove_absolute(SESSION_PATH)
	session_changed.emit("")


## data: [{id, name, score}, ...] with up to 10 rows. game: one of SCORE_PATHS.
func get_top_scores(game: String) -> Dictionary:
	if not SCORE_PATHS.has(game):
		return _failure(0, "invalid")
	return await _send(HTTPClient.METHOD_GET, SCORE_PATHS[game], null, TIMEOUT, TOP)


## data: {id, rank, scores}. Guests must give a name (3-12 characters).
## Codes: "name_required", "name_registered", "not_top_10".
func submit_score(game: String, score: int, player: String = "") -> Dictionary:
	if not SCORE_PATHS.has(game):
		return _failure(0, "invalid")
	# An expired session would post as a guest without a name, so check it first.
	await check_session()
	var body: Dictionary = {"score": score}  # the server accepts integers only
	if not player.strip_edges().is_empty():
		body["name"] = player
	return await _send(HTTPClient.METHOD_POST, SCORE_PATHS[game], body, TIMEOUT, RANK)


# ---------- HTTP ----------

func _send(method: HTTPClient.Method, path: String, body: Variant = null,
		timeout: float = TIMEOUT, shape: Variant = null) -> Dictionary:
	# One node per request, so that calls can run side by side.
	var http := HTTPRequest.new()
	http.timeout = timeout
	http.max_redirects = 0  # never carry the cookie to another address
	http.body_size_limit = 1024 * 1024
	add_child(http)

	var headers := PackedStringArray(["Accept: application/json"])
	if not _token.is_empty():
		headers.append("Cookie: session=" + _token)
	var payload := ""
	if body != null:
		headers.append("Content-Type: application/json")
		payload = JSON.stringify(body)

	if http.request(base_url + path, headers, method, payload) != OK:
		http.queue_free()
		return _failure(0, "network_error")

	var response: Array = await http.request_completed
	http.queue_free()

	var result: int = response[0]
	var status: int = response[1]
	if result != HTTPRequest.RESULT_SUCCESS:
		return _failure(0, "timeout" if result == HTTPRequest.RESULT_TIMEOUT else "network_error")

	var retry_after := 0
	for header: String in response[2]:
		var key := header.get_slice(":", 0).strip_edges().to_lower()
		var value := header.substr(header.find(":") + 1).strip_edges()
		if key == "set-cookie" and value.begins_with("session="):
			_token = value.get_slice(";", 0).trim_prefix("session=").trim_prefix("\"").trim_suffix("\"")
		elif key == "retry-after":
			retry_after = value.to_int()

	var data: Variant = null
	var text: String = response[3].get_string_from_utf8()
	var json := JSON.new()
	if not text.is_empty() and json.parse(text) == OK:
		data = json.data

	if status >= 200 and status < 300:
		if data == null and text.strip_edges() != "null" and status != 204:
			return _failure(status, "server_error")  # e.g. an HTML page instead of JSON
		if shape != null and not _shaped(data, shape):
			return _failure(status, "server_error")  # JSON, but not what the screen reads
		return {"ok": true, "status": status, "data": data, "code": "", "retry_after": 0}

	var code := "server_error"
	if data is Dictionary and data.get("detail") is String:
		code = data.detail
	elif status == 422:
		code = "invalid"
	return _failure(status, code, retry_after)


func _shaped(value: Variant, shape: Variant) -> bool:
	if shape is Array:
		return value is Array and value.all(func(item: Variant) -> bool: return _shaped(item, shape[0]))
	if shape is Dictionary:
		return value is Dictionary and shape.keys().all(
				func(key: String) -> bool: return _shaped(value.get(key), shape[key]))
	return typeof(value) == shape


func _failure(status: int, code: String, retry_after: int = 0) -> Dictionary:
	return {"ok": false, "status": status, "data": null, "code": code, "retry_after": retry_after}


func _store_session() -> void:
	var file := ConfigFile.new()
	file.set_value("session", "token", _token)
	file.set_value("session", "username", username)
	file.save(SESSION_PATH)
	session_changed.emit(username)
