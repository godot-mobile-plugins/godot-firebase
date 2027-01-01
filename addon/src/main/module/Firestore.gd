#
# © 2026-present https://github.com/firebase-team
#

@tool
@icon("../icon.png")
class_name Firestore extends FirebaseModule

signal document_written(result: FirestoreDocument)
signal document_write_failed(error: FirestoreError)
signal document_updated(result: FirestoreDocument)
signal document_update_failed(error: FirestoreError)
signal document_deleted(result: FirestoreDocument)
signal document_delete_failed(error: FirestoreError)
signal document_changed(document: FirestoreDocument)
signal document_query_completed(result: FirestoreDocument)
signal document_query_failed(error: FirestoreError)
signal collection_query_completed(result: FirestoreResult)
signal collection_query_failed(error: FirestoreError)
signal query_completed(request_id: String, result: FirestoreResult)
signal count_completed(request_id: String, count: int)
signal query_failed(request_id: String, error: FirestoreError)

const REQUEST_ID_PROPERTY := &"request_id"
const COUNT_PROPERTY := &"count"


func _connect_signals() -> void:
	if not _plugin_singleton:
		return
	_plugin_singleton.connect(String(document_written.get_name()), _on_document_written)
	_plugin_singleton.connect(String(document_write_failed.get_name()), _on_document_write_failed)
	_plugin_singleton.connect(String(document_updated.get_name()), _on_document_updated)
	_plugin_singleton.connect(String(document_update_failed.get_name()), _on_document_update_failed)
	_plugin_singleton.connect(String(document_deleted.get_name()), _on_document_deleted)
	_plugin_singleton.connect(String(document_delete_failed.get_name()), _on_document_delete_failed)
	_plugin_singleton.connect(String(document_changed.get_name()), _on_document_changed)
	_plugin_singleton.connect(String(document_query_completed.get_name()), _on_document_query_completed)
	_plugin_singleton.connect(String(document_query_failed.get_name()), _on_document_query_failed)
	_plugin_singleton.connect(String(collection_query_completed.get_name()), _on_collection_query_completed)
	_plugin_singleton.connect(String(collection_query_failed.get_name()), _on_collection_query_failed)
	_plugin_singleton.connect(String(query_completed.get_name()), _on_query_completed)
	_plugin_singleton.connect(String(count_completed.get_name()), _on_count_completed)
	_plugin_singleton.connect(String(query_failed.get_name()), _on_query_failed)


func add_document(document: FirestoreDocument) -> void:
	if _plugin_singleton:
		_plugin_singleton.add_document(document.get_raw_data())


func set_document(document: FirestoreDocument, merge: bool = false) -> void:
	if _plugin_singleton:
		_plugin_singleton.set_document(document.get_raw_data(), merge)


func get_document(collection: String, documentId: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.get_document(collection, documentId)


func get_collection(collection: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.get_collection(collection)


# [param query] may hold "where" ([field, op, value] lists; op is "==", "<", "<=", ">", ">=" or "in"),
# "order_by" ([field, "asc" or "desc"] lists) and "limit" (a positive int). The field "__name__" is the
# document id. The answer is query_completed or query_failed, tagged with [param request_id].
func run_query(request_id: String, collection: String, query: Dictionary = {}) -> void:
	if _plugin_singleton:
		_plugin_singleton.run_query(request_id, collection, _query_to_json(query))


# Counts the documents [param query] matches on the server (its "limit", if any, caps the count)
# without downloading them. The answer is count_completed or query_failed.
func run_count(request_id: String, collection: String, query: Dictionary = {}) -> void:
	if _plugin_singleton:
		_plugin_singleton.run_count(request_id, collection, _query_to_json(query))


func update_document(document: FirestoreDocument) -> void:
	if _plugin_singleton:
		_plugin_singleton.update_document(document.get_raw_data())


func delete_document(collection: String, documentId: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.delete_document(collection, documentId)


func track_document(collection: String, documentId: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.track_document(collection, documentId)


func stop_tracking_document(collection: String, documentId: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.stop_tracking_document(collection, documentId)


# With full_precision, because JSON.stringify() rounds floats otherwise, and a filter for a rounded
# number misses documents that hold the exact one.
func _query_to_json(query: Dictionary) -> String:
	return JSON.stringify(query, "", true, true)


func _on_document_written(document: Dictionary) -> void:
	emit_signal(document_written.get_name(), FirestoreDocument.new(document))


func _on_document_write_failed(error: Dictionary) -> void:
	emit_signal(document_write_failed.get_name(), FirestoreError.new(error))


func _on_document_updated(document: Dictionary) -> void:
	emit_signal(document_updated.get_name(), FirestoreDocument.new(document))


func _on_document_update_failed(error: Dictionary) -> void:
	emit_signal(document_update_failed.get_name(), FirestoreError.new(error))


func _on_document_deleted(document: Dictionary) -> void:
	emit_signal(document_deleted.get_name(), FirestoreDocument.new(document))


func _on_document_delete_failed(error: Dictionary) -> void:
	emit_signal(document_delete_failed.get_name(), FirestoreError.new(error))


func _on_document_changed(document: Dictionary) -> void:
	emit_signal(document_changed.get_name(), FirestoreDocument.new(document))


func _on_document_query_completed(document: Dictionary) -> void:
	emit_signal(document_query_completed.get_name(), FirestoreDocument.new(document))


func _on_document_query_failed(error: Dictionary) -> void:
	emit_signal(document_query_failed.get_name(), FirestoreError.new(error))


func _on_collection_query_completed(result: Dictionary) -> void:
	emit_signal(collection_query_completed.get_name(), FirestoreResult.new(result))


func _on_collection_query_failed(error: Dictionary) -> void:
	emit_signal(collection_query_failed.get_name(), FirestoreError.new(error))


func _on_query_completed(result: Dictionary) -> void:
	emit_signal(query_completed.get_name(), result.get(REQUEST_ID_PROPERTY, ""), FirestoreResult.new(result))


func _on_count_completed(result: Dictionary) -> void:
	emit_signal(count_completed.get_name(), result.get(REQUEST_ID_PROPERTY, ""), int(result.get(COUNT_PROPERTY, 0)))


func _on_query_failed(error: Dictionary) -> void:
	emit_signal(query_failed.get_name(), error.get(REQUEST_ID_PROPERTY, ""), FirestoreError.new(error))
