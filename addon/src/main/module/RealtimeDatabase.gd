#
# © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#

@tool
@icon("../icon.png")
class_name RealtimeDatabase extends FirebaseModule

## Emitted when set_value() or push_value() succeeds. For push_value(), the snapshot's key is the generated key.
signal value_written(snapshot: RealtimeDatabaseSnapshot)
signal write_failed(error: RealtimeDatabaseError)
## Emitted when update_children() succeeds. The snapshot's value holds the updates that were applied.
signal children_updated(snapshot: RealtimeDatabaseSnapshot)
signal update_failed(error: RealtimeDatabaseError)
signal value_removed(snapshot: RealtimeDatabaseSnapshot)
signal remove_failed(error: RealtimeDatabaseError)
## Emitted when get_value() completes. A location without data gives a snapshot whose exists() is false.
signal value_query_completed(snapshot: RealtimeDatabaseSnapshot)
signal value_query_failed(error: RealtimeDatabaseError)
## Emitted with the current value when track_value() starts, and again each time the tracked location changes.
signal value_changed(snapshot: RealtimeDatabaseSnapshot)
## Emitted when a tracked location can no longer be listened to (e.g. permission denied). Tracking stops.
signal tracking_failed(error: RealtimeDatabaseError)

# Native signal name -> local signal name. Native names carry a "database_" prefix because all
# modules share the plugin singleton.
const NATIVE_SIGNALS: Dictionary = {
	&"database_value_written": &"value_written",
	&"database_write_failed": &"write_failed",
	&"database_children_updated": &"children_updated",
	&"database_update_failed": &"update_failed",
	&"database_value_removed": &"value_removed",
	&"database_remove_failed": &"remove_failed",
	&"database_value_query_completed": &"value_query_completed",
	&"database_value_query_failed": &"value_query_failed",
	&"database_value_changed": &"value_changed",
	&"database_tracking_failed": &"tracking_failed",
}

const ERROR_SIGNALS: Array[StringName] = [
	&"write_failed", &"update_failed", &"remove_failed", &"value_query_failed", &"tracking_failed"
]


func _connect_signals() -> void:
	if not _plugin_singleton:
		return
	for __native_signal in NATIVE_SIGNALS:
		_plugin_singleton.connect(String(__native_signal), _on_native_signal.bind(NATIVE_SIGNALS[__native_signal]))


## Writes a_value (null, bool, int, float, String, Array or Dictionary) to a_path, replacing any data there.
## Writing null deletes the data. Emits value_written or write_failed.
func set_value(a_path: String, a_value: Variant) -> void:
	if _plugin_singleton:
		_plugin_singleton.database_set_value(_make_request(a_path, a_value))


## Adds a_value under a new, chronologically ordered key generated as a child of a_path.
## Emits value_written, whose snapshot carries the generated key, or write_failed.
func push_value(a_path: String, a_value: Variant) -> void:
	if _plugin_singleton:
		_plugin_singleton.database_push_value(_make_request(a_path, a_value))


## Updates only the children of a_path named in a_values, leaving the others unchanged. Keys may be
## relative paths (e.g. "stats/score") to update deeper locations in one atomic write.
## Emits children_updated or update_failed.
func update_children(a_path: String, a_values: Dictionary) -> void:
	if _plugin_singleton:
		_plugin_singleton.database_update_children(_make_request(a_path, a_values))


## Reads the value at a_path once. Emits value_query_completed or value_query_failed.
func get_value(a_path: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.database_get_value(a_path)


## Deletes the data at a_path and all of its children. Emits value_removed or remove_failed.
func remove_value(a_path: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.database_remove_value(a_path)


## Starts listening to a_path. Emits value_changed with the current value and on every change, or
## tracking_failed if listening is refused. Tracking a path that is already tracked does nothing.
func track_value(a_path: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.database_track_value(a_path)


## Stops listening to a_path. Does nothing if a_path is not tracked.
func stop_tracking_value(a_path: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.database_stop_tracking_value(a_path)


func _make_request(a_path: String, a_value: Variant) -> Dictionary:
	return RealtimeDatabaseSnapshot.new().set_path(a_path).set_value(a_value).get_raw_data()


func _on_native_signal(a_data: Dictionary, a_signal: StringName) -> void:
	if a_signal in ERROR_SIGNALS:
		emit_signal(a_signal, RealtimeDatabaseError.new(a_data))
	else:
		emit_signal(a_signal, RealtimeDatabaseSnapshot.new(a_data))
