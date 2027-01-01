#
# © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#

# Checks the query text that Firestore hands to the mobile (Android/iOS) part of the plugin.
# A stand-in takes the place of that part and keeps what it gets.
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


class NativeQueries:
	extends Object

	var received: Array[String] = []

	func run_query(a_request_id: String, a_collection: String, a_query_json: String) -> void:
		received.append("%s %s %s" % [a_request_id, a_collection, a_query_json])

	func run_count(a_request_id: String, a_collection: String, a_query_json: String) -> void:
		received.append("%s %s %s" % [a_request_id, a_collection, a_query_json])
