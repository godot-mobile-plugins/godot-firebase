#
# © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#

class_name RealtimeDatabaseError extends RefCounted

const PATH_PROPERTY := &"path"
const ERROR_PROPERTY := &"error"

var _data: Dictionary


func _init(a_data: Dictionary = {}):
	_data = a_data


## Path of the database location that the failed operation targeted.
func get_path() -> String:
	return _data[PATH_PROPERTY] if _data.has(PATH_PROPERTY) else ""


## Description of the error.
func get_error() -> String:
	return _data[ERROR_PROPERTY] if _data.has(ERROR_PROPERTY) else ""


func get_raw_data() -> Dictionary:
	return _data
