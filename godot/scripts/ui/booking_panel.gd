class_name BookingPanel
extends PanelContainer

signal booking_done(message: String)

var _sim: TaxiSimulation
var _name_edit: LineEdit
var _destination: OptionButton
var _days: SpinBox
var _method: OptionButton
var _status: Label


func setup(sim: TaxiSimulation) -> void:
	_sim = sim
	var box := VBoxContainer.new()
	add_child(box)
	box.add_child(_title("Réserver une place"))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Nom du passager"
	box.add_child(_name_edit)
	_destination = OptionButton.new()
	box.add_child(_labelled("Destination", _destination))
	_days = SpinBox.new()
	_days.min_value = 1
	_days.max_value = GameData.MAX_BOOKING_DAYS
	_days.value = 1
	_days.step = 1
	box.add_child(_labelled("Jours avant le départ", _days))
	_method = OptionButton.new()
	for method_id in GameData.purchase_methods():
		_method.add_item(GameData.purchase_label(String(method_id)))
	box.add_child(_labelled("Mode d'achat", _method))
	var confirm := Button.new()
	confirm.text = "Confirmer"
	confirm.pressed.connect(_on_confirm)
	box.add_child(confirm)
	_status = Label.new()
	box.add_child(_status)
	refresh()


func refresh() -> void:
	_destination.clear()
	for option in range(_sim.cities().size()):
		if option > _sim.current_step():
			_destination.add_item(String(_sim.cities()[option]["name"]))
			_destination.set_item_metadata(_destination.item_count - 1, option)
	_destination.disabled = _destination.item_count == 0


func _on_confirm() -> void:
	if _destination.item_count == 0:
		_status.text = "Aucune destination disponible."
		return
	var destination: int = int(_destination.get_item_metadata(_destination.selected))
	var method_id: String = String(GameData.purchase_methods()[_method.selected])
	var booked := _sim.book_ticket(_name_edit.text, int(_days.value), destination, method_id)
	_status.text = "Réservation confirmée." if booked else "Réservation refusée (voir le journal)."
	if booked:
		_name_edit.text = ""
	booking_done.emit(_status.text)


func _title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	return label


func _labelled(text: String, control: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	var caption := Label.new()
	caption.text = text
	box.add_child(caption)
	box.add_child(control)
	return box
