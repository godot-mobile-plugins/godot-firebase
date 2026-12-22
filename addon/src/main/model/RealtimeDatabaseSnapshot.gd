#
# © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#

class_name RealtimeDatabaseSnapshot extends RefCounted

const PATH_PROPERTY := &"path"
const KEY_PROPERTY := &"key"
const VALUE_PROPERTY := &"value"
const EXISTS_PROPERTY := &"exists"

var _data: Dictionary


func _init(a_data: Dictionary = {}):
	_data = a_data


## Path of the database location, relative to the database root (e.g. "players/alice").
func get_path() -> String:
	return _data[PATH_PROPERTY] if _data.has(PATH_PROPERTY) else ""


func set_path(a_path: String) -> RealtimeDatabaseSnapshot:
	_data[PATH_PROPERTY] = a_path
	return self


## Last segment of the path (e.g. "alice" for "players/alice"); for push_value() results, the generated key.
func get_key() -> String:
	return _data[KEY_PROPERTY] if _data.has(KEY_PROPERTY) else ""


## Value at the location: null, bool, int, float, String, Array or Dictionary.
func get_value() -> Variant:
	return _data[VALUE_PROPERTY] if _data.has(VALUE_PROPERTY) else null


func set_value(a_value: Variant) -> RealtimeDatabaseSnapshot:
	_data[VALUE_PROPERTY] = a_value
	return self


## Returns the child value stored under a_key when the value is a Dictionary, otherwise null.
func get_child_value(a_key: String) -> Variant:
	var __value: Variant = get_value()
	if __value is Dictionary and __value.has(a_key):
		return __value[a_key]
	return null


## Whether data exists at the location.
func exists() -> bool:
	return _data[EXISTS_PROPERTY] if _data.has(EXISTS_PROPERTY) else false


func get_raw_data() -> Dictionary:
	return _data
