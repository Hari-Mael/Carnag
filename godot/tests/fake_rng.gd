class_name FakeRng
extends RefCounted

var roll: float = 0.99


func _init(value: float = 0.99) -> void:
	roll = value


func randf() -> float:
	return roll


func randf_range(from: float, _to: float) -> float:
	return from
