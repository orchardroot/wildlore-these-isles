class_name Turf
extends MultiMeshInstance3D
## Short tufts over the open grass (ZoneBuilder.turf): Medium and High only, so Low draws exactly what it always did.
## Reads the quality from the Settings autoload by path, not by name, so the validator can still load ZoneBuilder.

func _ready() -> void:
	_refresh()
	var bus := get_node_or_null("/root/Bus")
	if bus and bus.has_signal("settings_changed"):
		bus.connect("settings_changed", _refresh)

func _refresh() -> void:
	var settings := get_node_or_null("/root/Settings")
	visible = settings == null or str(settings.get("quality")) != "low"
