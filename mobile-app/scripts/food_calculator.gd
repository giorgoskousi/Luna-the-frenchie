extends "res://scripts/screen.gd"
## Daily calories, dry food and water, worked out on the phone.

const AGES := ["puppy", "adult", "senior"]
const AGE_NAMES := [["Κουτάβι", "Puppy"], ["Ενήλικος", "Adult"], ["Ηλικιωμένος", "Senior"]]
const ACTIVITIES := ["low", "normal", "high"]
const ACTIVITY_NAMES := [["Χαμηλή", "Low"], ["Κανονική", "Normal"], ["Υψηλή", "High"]]

@onready var _name: LineEdit = %NameEdit
@onready var _weight: LineEdit = %WeightEdit
@onready var _age: OptionButton = %AgeOption
@onready var _activity: OptionButton = %ActivityOption
@onready var _calculate: Button = %CalculateButton
@onready var _result: Label = %ResultLabel


func title() -> Array:
	return ["Υπολογιστής Τροφής", "Food Calculator"]


func _ready() -> void:
	super()
	_name.placeholder_text = UI.pick(["Όνομα σκύλου (για αποθήκευση)", "Dog's name (to save)"])
	_weight.placeholder_text = UI.pick(["Βάρος σε κιλά", "Weight in kg"])
	%AgeLabel.text = UI.pick(["Ηλικία", "Age"])
	%ActivityLabel.text = UI.pick(["Δραστηριότητα", "Activity"])
	_calculate.text = UI.pick(["Υπολόγισε", "Calculate"])
	for pair: Array in AGE_NAMES:
		_age.add_item(UI.pick(pair))
	for pair: Array in ACTIVITY_NAMES:
		_activity.add_item(UI.pick(pair))
	_age.select(1)
	_activity.select(1)
	_result.text = UI.pick(["Συμπλήρωσε το βάρος και πάτα «Υπολόγισε».", "Enter the weight and tap Calculate."])
	_calculate.pressed.connect(_on_calculate)
	_weight.text_submitted.connect(func(_text: String) -> void: _on_calculate())

	var dog := LocalStore.get_dog()
	if not dog.is_empty():
		_name.text = dog.name
		_weight.text = str(dog.weight)
		_age.select(AGES.find(dog.age))
		_activity.select(ACTIVITIES.find(dog.activity))
		_on_calculate()


func _on_calculate() -> void:
	var text := _weight.text.strip_edges().replace(",", ".")  # Greek decimals
	var weight := text.to_float() if text.is_valid_float() else 0.0
	var age: String = AGES[_age.selected]
	var activity: String = ACTIVITIES[_activity.selected]
	var needs := LocalStore.daily_needs(weight, age, activity)
	if needs.is_empty():
		_result.text = UI.pick(["Γράψε βάρος από 0,5 έως 100 κιλά.", "Enter a weight from 0.5 to 100 kg."])
		return
	var saved := LocalStore.save_dog(_name.text, weight, age, activity)
	var lines: Array[String] = [
		UI.pick(["🔥 Θερμίδες: %d kcal", "🔥 Calories: %d kcal"]) % needs.calories,
		UI.pick(["🍖 Ξηρά τροφή: %d g", "🍖 Dry food: %d g"]) % needs.food_grams,
		UI.pick(["💧 Νερό: %d ml", "💧 Water: %d ml"]) % needs.water_ml,
		"",
		UI.pick(["Την ημέρα. Είναι εκτίμηση για υγιή σκύλο, όχι κτηνιατρική συμβουλή.",
				"Per day. An estimate for a healthy dog, not veterinary advice."]),
	]
	if saved:
		lines.append(UI.pick(["✔ Ο σκύλος αποθηκεύτηκε.", "✔ Dog saved."]))
	_result.text = "\n".join(lines)
