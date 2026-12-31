extends Control
## Login form, or the profile of whoever is logged in.

const TEXTS := {
	"login": ["Σύνδεση", "Log in"],
	"profile": ["Προφίλ: %s", "Profile: %s"],
	"user": ["Όνομα χρήστη", "Username"],
	"password": ["Κωδικός", "Password"],
	"logout": ["Αποσύνδεση", "Log out"],
	"close": ["Κλείσιμο", "Close"],
	"wait": ["Σύνδεση...", "Logging in..."],
	"bad_credentials": ["Λάθος όνομα ή κωδικός.", "Wrong username or password."],
	"offline": ["Δεν υπάρχει σύνδεση με τον server.", "Cannot reach the server."],
	"empty": ["Γράψε όνομα και κωδικό.", "Enter a username and a password."],
}

@onready var _title: Label = %TitleLabel
@onready var _user: LineEdit = %UserEdit
@onready var _password: LineEdit = %PasswordEdit
@onready var _message: Label = %MessageLabel
@onready var _submit: Button = %SubmitButton
@onready var _logout: Button = %LogoutButton
@onready var _close: Button = %CloseButton

var _error := ""


func _ready() -> void:
	_submit.pressed.connect(_on_submit)
	_password.text_submitted.connect(func(_typed: String) -> void: _on_submit())
	_logout.pressed.connect(Api.logout)
	_close.pressed.connect(hide)
	Api.session_changed.connect(func(_name: String) -> void: refresh())
	LocalStore.language_changed.connect(func(_language: String) -> void: refresh())
	refresh()


func open() -> void:
	_error = ""
	_password.clear()
	refresh()
	show()


func _text(key: String) -> String:
	return TEXTS[key][1 if LocalStore.language == "en" else 0]


func refresh() -> void:
	var logged_in := Api.is_logged_in()
	_title.text = _text("profile") % Api.username if logged_in else _text("login")
	_user.placeholder_text = _text("user")
	_password.placeholder_text = _text("password")
	_submit.text = _text("login")
	_logout.text = _text("logout")
	_close.text = _text("close")
	_user.visible = not logged_in
	_password.visible = not logged_in
	_submit.visible = not logged_in
	_logout.visible = logged_in
	_message.text = "" if _error.is_empty() else _text(_error)
	_message.visible = not _error.is_empty()


func _on_submit() -> void:
	if _submit.disabled:
		return
	if _user.text.strip_edges().is_empty() or _password.text.is_empty():
		_error = "empty"
		refresh()
		return
	_submit.disabled = true
	_error = "wait"
	refresh()
	var reply := await Api.login(_user.text, _password.text)
	_submit.disabled = false
	_password.clear()
	_error = "" if reply.ok else ("bad_credentials" if reply.code == "bad_credentials" else "offline")
	refresh()
