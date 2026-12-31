extends "res://scripts/screen.gd"
## "Ask Luna": the question goes to our server, the answer into her bubble.

const GREETING := ["Γαβ! Ρώτα με ό,τι θες για ζώα!", "Woof! Ask me anything about animals!"]
const THINKING := ["Χμμ... για να σκεφτώ...", "Hmm... let me think..."]
const SHORT := ["Γράψε μια ερώτηση πρώτα!", "Type a question first!"]
const ERRORS := {
	"rate_limited": ["Ουφ, πολλές ερωτήσεις! Δοκίμασε σε %d δευτερόλεπτα.",
			"Phew, so many questions! Try again in %d seconds."],
	"quota_exceeded": ["Κουράστηκα για σήμερα. Ρώτα με αργότερα!", "I'm worn out for now. Ask me later!"],
	"chat_unavailable": ["Δεν μπορώ να απαντήσω τώρα.", "I can't answer right now."],
	"chat_not_configured": ["Δεν μπορώ να απαντήσω τώρα.", "I can't answer right now."],
	"no_answer": ["Δεν βρήκα απάντηση. Ρώτα με αλλιώς!", "I have no answer. Try asking differently!"],
	"invalid": ["Η ερώτηση θέλει 2 έως 300 χαρακτήρες.", "A question needs 2 to 300 characters."],
}
const OFFLINE := ["Δεν βρίσκω τον server. Έχεις internet;", "I can't reach the server. Are you online?"]

@onready var _luna: BoxContainer = %Luna
@onready var _question: LineEdit = %QuestionEdit
@onready var _send: Button = %SendButton
@onready var _clear: Button = %ClearButton
@onready var _form: VBoxContainer = %Form


func title() -> Array:
	return ["Ρώτα τη Luna", "Ask Luna"]


func _ready() -> void:
	super()
	_question.placeholder_text = UI.pick(["Η ερώτησή σου...", "Your question..."])
	_send.text = UI.pick(["💬 Ρώτα", "💬 Ask"])
	_send.pressed.connect(_ask)
	_question.text_submitted.connect(func(_text: String) -> void: _ask())
	_clear.text = UI.pick(["🗑 Νέα συζήτηση", "🗑 New chat"])
	_clear.pressed.connect(_on_clear)
	sky.luna = _luna
	if Api.chat_history.is_empty():
		_luna.say(UI.pick.bind(GREETING))
	else:  # pick the conversation up where it was left
		var last: String = Api.chat_history.back().text
		_luna.say(func() -> String: return last)
	_update_clear()


## Sideways: Luna on the left, her answer over the question on the right.
func _layout() -> void:
	super()
	if size.x > size.y:
		_luna.place_bubble(_form, 0)
	else:
		_luna.place_bubble(_luna, 1)


func _update_clear() -> void:
	_clear.disabled = Api.chat_history.is_empty()


func _on_clear() -> void:
	Api.clear_chat()
	_question.clear()
	_luna.say(UI.pick.bind(GREETING))
	_update_clear()


func _ask() -> void:
	if _send.disabled:
		return
	var question := _question.text.strip_edges()
	if question.length() < 2:
		_luna.say(UI.pick.bind(SHORT))
		return
	_send.disabled = true
	_luna.say(UI.pick.bind(THINKING))
	var reply := await Api.ask_luna(question)
	_send.disabled = false
	_update_clear()
	if reply.ok:
		var answer: String = reply.data.answer
		_question.clear()
		_luna.say(func() -> String: return answer)
		return
	var text := UI.pick(ERRORS.get(reply.code, OFFLINE))
	if reply.code == "rate_limited":
		text = text % reply.retry_after
	_luna.say(func() -> String: return text)
