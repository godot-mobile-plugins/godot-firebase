#
# © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#

# Checks what Firestore's queries and counts exchange with the mobile (Android/iOS) part of the
# plugin: the query text and the answers. A stand-in takes the place of that part.
extends IntegrationTest


func test_floats_keep_all_their_digits() -> void:
	var __native: NativeQueries = NativeQueries.new()
	var __firestore: Firestore = Firestore.new()
	__firestore._plugin_singleton = __native
	# 0.1 + 0.2 isn't exactly 0.3, so a filter for 0.3 would miss a document that holds the sum
	var __query: Dictionary = {"where": [["ratio", "==", 0.1 + 0.2]]}
	__firestore.run_query("query-1", "players", __query)
	__firestore.run_count("count-1", "players", __query)
	var __received: Array[String] = __native.received
	__firestore.free()
	__native.free()

	var __json: String = '{"where":[["ratio","==",0.30000000000000004]]}'
	assert_eq(__received, ["query-1 players " + __json, "count-1 players " + __json])


# The documents map is keyed by id and tells no order, so the order of a query is only in document_ids.
func test_answers_carry_their_request_id() -> void:
	var __native: Object = Object.new()
	var __firestore: Firestore = Firestore.new()
	for __signal in __firestore.get_script().get_script_signal_list():
		__native.add_user_signal(__signal.name)
	__firestore._plugin_singleton = __native
	__firestore._connect_signals()
	var __answers: Array = []
	__firestore.query_completed.connect(
		func(a_request_id, a_result): __answers.append([a_request_id, a_result.get_all_document_ids()])
	)
	__firestore.count_completed.connect(func(a_request_id, a_count): __answers.append([a_request_id, a_count]))
	__firestore.query_failed.connect(func(a_request_id, a_error): __answers.append([a_request_id, a_error.get_error()]))
	var __players: Dictionary = {
		"request_id": "query-1",
		"collection": "players",
		"documents": {"alice": {"document_id": "alice"}, "bob": {"document_id": "bob"}},
		"document_ids": PackedStringArray(["bob", "alice"]),
	}
	__native.emit_signal(&"query_completed", __players)
	__native.emit_signal(&"count_completed", {"request_id": "count-1", "collection": "players", "count": 2})
	__native.emit_signal(
		&"query_failed", {"request_id": "query-2", "collection": "players", "error": "Permission denied"}
	)
	__firestore.free()
	__native.free()

	assert_eq(__answers, [["query-1", ["bob", "alice"]], ["count-1", 2], ["query-2", "Permission denied"]])


class NativeQueries:
	extends Object

	var received: Array[String] = []

	func run_query(a_request_id: String, a_collection: String, a_query_json: String) -> void:
		received.append("%s %s %s" % [a_request_id, a_collection, a_query_json])

	func run_count(a_request_id: String, a_collection: String, a_query_json: String) -> void:
		received.append("%s %s %s" % [a_request_id, a_collection, a_query_json])
