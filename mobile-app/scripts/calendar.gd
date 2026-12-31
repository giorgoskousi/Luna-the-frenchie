extends "res://scripts/screen.gd"
## Calendar & reminders, all kept on the phone by LocalStore.

@onready var _title_edit: LineEdit = %TitleEdit
@onready var _category: OptionButton = %CategoryOption
@onready var _day: OptionButton = %DayOption
@onready var _month: OptionButton = %MonthOption
@onready var _year: OptionButton = %YearOption
@onready var _hour: OptionButton = %HourOption
@onready var _minute: OptionButton = %MinuteOption
@onready var _note: TextEdit = %NoteEdit
@onready var _yearly: CheckButton = %YearlyCheck
@onready var _phone: CheckButton = %PhoneCheck
@onready var _save: Button = %SaveButton
@onready var _message: Label = %MessageLabel
@onready var _list: VBoxContainer = %List
@onready var _list_scroll: ScrollContainer = %ListScroll
@onready var _form_scroll: ScrollContainer = %FormScroll
@onready var _luna: BoxContainer = %Luna

const PORTRAIT_LIST_HEIGHT := 260.0  # a longer list scrolls inside itself, so Luna stays in view


func title() -> Array:
	return ["Ημερολόγιο", "Calendar"]


func _ready() -> void:
	super()
	_title_edit.placeholder_text = UI.pick(["Τίτλος", "Title"])
	_note.placeholder_text = UI.pick(["Σημείωση (προαιρετική)", "Note (optional)"])
	%CategoryLabel.text = UI.pick(["Κατηγορία", "Category"])
	%DateLabel.text = UI.pick(["Ημέρα / Μήνας / Έτος", "Day / Month / Year"])
	%TimeLabel.text = UI.pick(["Ώρα", "Time"])
	%ListLabel.text = UI.pick(["Οι υπενθυμίσεις μου", "My reminders"])
	_yearly.text = UI.pick(["Κάθε χρόνο", "Every year"])
	_phone.text = UI.pick(["📲 Και στο ημερολόγιο του κινητού", "📲 Also in the phone's calendar"])
	_phone.visible = OS.get_name() == "Android"
	_save.text = UI.pick(["➕ Αποθήκευση", "➕ Save"])
	_fill_options()
	_category.item_selected.connect(func(index: int) -> void:
		_yearly.button_pressed = LocalStore.CATEGORIES[index] == "birthday")
	_note.text_changed.connect(_limit_note)
	_save.pressed.connect(_on_save)
	LocalStore.reminders_changed.connect(_rebuild)
	_list.minimum_size_changed.connect(_fit_list)
	_luna.petted.connect(func() -> void: _luna.say(_summary))
	_rebuild()
	_luna.say(_summary)


## Side by side when wide: the list over Luna on the left, the form on the right, each scrolling
## on its own. Upright: one page, list, Luna, form.
func _layout() -> void:
	super()
	var wide := size.x > size.y
	page.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if wide else ScrollContainer.SCROLL_MODE_AUTO
	_form_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if wide else ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	_luna.visible = not (wide and _keyboard > 0)  # no room beside an open keyboard
	sky.luna = _luna if wide and _luna.visible else null  # upright she moves with the page
	_fit_list()


func _fit_list() -> void:
	var wide := size.x > size.y
	_list_scroll.custom_minimum_size.y = 0.0 if wide \
			else minf(_list.get_combined_minimum_size().y, PORTRAIT_LIST_HEIGHT)


# ---------- What Luna says ----------

## Today's reminders and the next two.
func _summary() -> String:
	var today: Array[String] = []
	var coming: Array[String] = []
	for item in LocalStore.get_reminders():
		if item.is_today:
			today.append("%02d:%02d %s" % [item.hour, item.minute, UI.reminder_title(item)])
		elif not item.is_past and coming.size() < 2:
			coming.append("%s %s" % [_short_date(item.next_day), UI.reminder_title(item)])
	var text := UI.pick(["Γαβ! Σήμερα δεν έχεις κάτι.", "Woof! Nothing for today."]) if today.is_empty() \
			else UI.pick(["Γαβ! Σήμερα: ", "Woof! Today: "]) + ", ".join(today) + "."
	if not coming.is_empty():
		text += UI.pick(["\nΈρχονται: ", "\nComing up: "]) + ", ".join(coming) + "."
	return text


func _short_date(day: String) -> String:
	var parts := day.split("-")
	return "%s/%s/%s" % [parts[2], parts[1], parts[0]]


func _saved_line(id: int) -> String:
	for item in LocalStore.get_reminders():
		if item.id == id:
			return UI.pick(["Γαβ! Το σημείωσα: «%s» στις %s, %02d:%02d.", "Woof! Noted: \"%s\" on %s at %02d:%02d."]) \
					% [UI.reminder_title(item), _short_date(item.next_day), item.hour, item.minute]
	return ""


func _fill_options() -> void:
	for category in LocalStore.CATEGORIES:
		_category.add_item(UI.pick(UI.CATEGORY_NAMES[category]))
	_category.select(LocalStore.CATEGORIES.find("pet"))
	var now := Time.get_datetime_dict_from_system()
	for day in range(1, 32):
		_day.add_item("%02d" % day, day)
	for month in range(1, 13):
		_month.add_item("%02d" % month, month)
	for year in range(now.year - 30, now.year + 11):  # past years for birthdays
		_year.add_item(str(year), year)
	for hour in 24:
		_hour.add_item("%02d" % hour, hour)
	for minute in range(0, 60, 5):
		_minute.add_item(":%02d" % minute, minute)
	_day.select(now.day - 1)
	_month.select(now.month - 1)
	_year.select(30)
	_hour.select(mini(now.hour + 1, 23))
	_minute.select(0)


func _limit_note() -> void:
	if _note.text.length() > 500:
		_note.text = _note.text.left(500)
		_note.set_caret_line(_note.get_line_count() - 1)
		_note.set_caret_column(500)


func _on_save() -> void:
	var day := "%04d-%02d-%02d" % [_year.get_selected_id(), _month.get_selected_id(), _day.get_selected_id()]
	if _title_edit.text.strip_edges().is_empty():
		_show_message(["Γράψε έναν τίτλο.", "Enter a title."])
		return
	if not _yearly.button_pressed and day < LocalStore.today():
		_show_message(["Η ημερομηνία έχει περάσει.", "That date is in the past."])
		return
	var id := LocalStore.add_reminder(_title_edit.text, LocalStore.CATEGORIES[_category.selected], day,
			_hour.get_selected_id(), _note.text, _yearly.button_pressed, _minute.get_selected_id())
	if id == 0:
		_show_message(["Μη έγκυρη ημερομηνία.", "That date does not exist."])
		return
	_title_edit.clear()
	_note.clear()
	_luna.say(_saved_line.bind(id))
	if size.x <= size.y:  # upright, she is above the form
		page.ensure_control_visible.call_deferred(_luna)
	if _phone.visible and _phone.button_pressed:
		_show_message(["Αποθηκεύτηκε! Πάτα «Αποθήκευση» και στο ημερολόγιο του κινητού.",
				"Saved! Now tap Save in your phone's calendar too."])
		for item in LocalStore.get_reminders():
			if item.id == id:
				_add_to_phone(item)
	else:
		_show_message(["Αποθηκεύτηκε!", "Saved!"])


func _show_message(pair: Array) -> void:
	_message.text = UI.pick(pair)
	_message.show()


func _rebuild() -> void:
	for child in _list.get_children():
		child.queue_free()
	for item in LocalStore.get_reminders():
		_list.add_child(_card(item))
	pass_drags(_list)


func _card(item: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	card.add_child(box)

	var parts: PackedStringArray = item.next_day.split("-")
	var when := "%s/%s/%s · %02d:%02d · %s" % [parts[2], parts[1], parts[0], item.hour, item.minute,
			UI.pick(UI.CATEGORY_NAMES[item.category])]
	if item.yearly:
		when += UI.pick([" · κάθε χρόνο", " · every year"])
	if item.is_today:
		when = UI.pick(["ΣΗΜΕΡΑ · ", "TODAY · "]) + when
	for text: String in [UI.reminder_title(item), when, item.note]:
		if text.is_empty():
			continue
		var label := Label.new()
		label.text = text
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	if item.is_past:
		card.modulate.a = 0.55

	var actions := HFlowContainer.new()
	box.add_child(actions)
	if OS.get_name() == "Android" and not item.is_past:
		actions.add_child(_button(UI.pick(["📲 Στο κινητό", "📲 To phone"]), _add_to_phone.bind(item)))
	if not item.builtin:
		var delete := _button(UI.pick(["🗑 Διαγραφή", "🗑 Delete"]), Callable())
		delete.pressed.connect(_on_delete.bind(delete, item.id))
		actions.add_child(delete)
	return card


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 48)
	if action.is_valid():
		button.pressed.connect(action)
	return button


## The first tap asks, the second deletes.
func _on_delete(button: Button, id: int) -> void:
	if button.has_meta("sure"):
		LocalStore.remove_reminder(id)
		return
	button.set_meta("sure", true)
	button.text = UI.pick(["Σίγουρα;", "Sure?"])


## Opens Android's calendar with the event filled in; its own alarm then rings.
func _add_to_phone(item: Dictionary) -> void:
	var android := Engine.get_singleton("AndroidRuntime")
	if android == null:
		return
	var parts: PackedStringArray = item.next_day.split("-")
	var calendar = JavaClassWrapper.wrap("java.util.Calendar").getInstance()
	calendar.set(parts[0].to_int(), parts[1].to_int() - 1, parts[2].to_int(), item.hour, item.minute, 0)
	var start: int = calendar.getTimeInMillis()

	var extras = JavaClassWrapper.wrap("android.os.Bundle").Bundle()
	extras.putString("title", UI.reminder_title(item))
	extras.putString("description", item.note)
	extras.putLong("beginTime", start)
	extras.putLong("endTime", start + 3_600_000)
	if item.yearly:
		extras.putString("rrule", "FREQ=YEARLY")

	var intent_class = JavaClassWrapper.wrap("android.content.Intent")
	var intent = intent_class.Intent()
	intent.setAction("android.intent.action.INSERT")
	intent.setData(JavaClassWrapper.wrap("android.net.Uri").parse("content://com.android.calendar/events"))
	intent.putExtras(extras)
	android.getActivity().startActivity(intent)
