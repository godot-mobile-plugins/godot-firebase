#
# © 2026-present https://github.com/firebase-team
#

# Checks how the Firebase nodes behave when the mobile (Android/iOS) part of the plugin is
# missing, as on a desktop build: the modules must report the missing singleton and fail safely.
# The tests run on a Godot editor build, like a project run from the editor, so the missing
# singleton is reported as a warning; exported builds report it as an error.
extends IntegrationTest

const SINGLETON_NAME: String = "FirebasePlugin"
const SINGLETON_WARNING: String = "FirebasePlugin singleton not found on this platform!"

var _node: Firebase


func before_each() -> void:
	_node = Firebase.new()


func after_each() -> void:
	if is_instance_valid(_node):
		_node.free()
	_node = null


func test_native_singleton_is_not_available() -> void:
	assert_false(Engine.has_singleton(SINGLETON_NAME), "no native plugin is expected in headless desktop Godot")


func test_firebase_node_alone_does_not_look_up_singleton() -> void:
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING, 0)
	assert_true(_node.auth == null, "no FirebaseAuth child")
	assert_true(_node.firestore == null, "no Firestore child")
	assert_true(_node.database == null, "no RealtimeDatabase child")


func test_modules_warn_about_missing_singleton() -> void:
	_node.add_child(FirebaseAuth.new())
	_node.add_child(Firestore.new())
	_node.add_child(RealtimeDatabase.new())
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING, 3)


func test_firebase_node_tracks_module_children() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	var __firestore: Firestore = Firestore.new()
	_node.add_child(__auth)
	_node.add_child(__firestore)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING, 2)
	assert_true(_node.auth == __auth, "the FirebaseAuth child must be tracked")
	assert_true(_node.firestore == __firestore, "the Firestore child must be tracked")

	_node.remove_child(__auth)
	_node.remove_child(__firestore)
	assert_true(_node.auth == null, "a removed FirebaseAuth child must no longer be tracked")
	assert_true(_node.firestore == null, "a removed Firestore child must no longer be tracked")
	__auth.free()

	var __second: RealtimeDatabase = RealtimeDatabase.new()
	_node.add_child(RealtimeDatabase.new())
	_node.add_child(__second)
	assert_true(
		"2 RealtimeDatabase nodes detected" in "\n".join(_node._get_configuration_warnings()),
		"two RealtimeDatabase nodes must warn"
	)
	__firestore.free()


func test_auth_calls_without_singleton_are_safe() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	_node.add_child(__auth)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	assert_false(__auth.is_signed_in(), "nobody is signed in without the native plugin")
	assert_true(__auth.get_current_user() == null, "there is no current user without the native plugin")
	assert_false(__auth.has_pending_credential(), "no credential is kept without the native plugin")
	assert_false(__auth.is_provider_available("password"), "no provider is available without the native plugin")
	__auth.sign_in("user@example.com", "password")
	__auth.reauthenticate_with_google()
	__auth.sign_in_with_pending_credential()
	__auth.sign_out()


func test_auth_passes_on_native_answers() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	var __native: NativeAnswers = NativeAnswers.new()
	__auth._plugin_singleton = __native
	var __kept: bool = __auth.has_pending_credential()
	var __google: bool = __auth.is_provider_available("google.com")
	var __apple: bool = __auth.is_provider_available("apple.com")
	__auth.free()
	__native.free()

	assert_true(__kept, "the native plugin keeps a credential")
	assert_true(__google, "the native plugin offers Google")
	assert_false(__apple, "the native plugin does not offer Apple")


func test_auth_wraps_native_errors() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	var __native: Object = _fake_native_plugin(__auth)
	var __received: Array = []
	__auth.auth_error.connect(func(a_error): __received.append(a_error))
	__native.emit_signal(&"auth_error", {"operation": "sign_in_with_google", "code": "cancelled", "message": "Closed"})
	__auth.free()
	__native.free()

	assert_eq(__received.size(), 1)
	var __error: FirebaseAuthError = __received[0]
	assert_eq(__error.get_operation(), "sign_in_with_google")
	assert_eq(__error.get_code(), FirebaseAuthError.CANCELLED)
	assert_eq(__error.get_message(), "Closed")


func test_auth_wraps_reauthentication() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	var __native: Object = _fake_native_plugin(__auth)
	var __users: Array = []
	var __failures: Array = []
	__auth.reauthenticate_success.connect(func(a_user): __users.append(a_user))
	__auth.reauthenticate_failure.connect(func(a_message): __failures.append(a_message))
	__native.emit_signal(&"reauthenticate_success", {"user_id": "uid-1", "is_anonymous": false})
	__native.emit_signal(&"reauthenticate_failure", "Mismatch")
	__auth.free()
	__native.free()

	assert_eq(__users.size(), 1)
	var __user: FirebaseUser = __users[0]
	assert_eq(__user.get_user_id(), "uid-1")
	assert_eq(__failures, ["Mismatch"])


func test_auth_reads_missing_user_fields_as_defaults() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	var __native: Object = _fake_native_plugin(__auth)
	var __users: Array = []
	__auth.auth_success.connect(func(a_user): __users.append(a_user))
	# What Android sends for an anonymous user: null for the fields it doesn't have
	var __anonymous: Dictionary = {
		"user_id": "uid-1",
		"name": null,
		"email": null,
		"photo_url": null,
		"is_email_verified": false,
		"is_anonymous": true,
		"provider_ids": PackedStringArray(),
	}
	__native.emit_signal(&"auth_success", __anonymous)
	__auth.free()
	__native.free()

	assert_eq(__users.size(), 1)
	var __user: FirebaseUser = __users[0]
	assert_eq(__user.get_user_id(), "uid-1")
	assert_eq(__user.get_name(), "")
	assert_eq(__user.get_email(), "")
	assert_eq(__user.get_photo_url(), "")
	assert_true(__user.get_is_anonymous(), "the user is anonymous")
	assert_eq(__user.get_provider_ids(), PackedStringArray())


func test_user_defaults() -> void:
	var __user := FirebaseUser.new()
	assert_eq(__user.get_user_id(), "")
	assert_eq(__user.get_name(), "")
	assert_eq(__user.get_email(), "")
	assert_eq(__user.get_photo_url(), "")
	assert_false(__user.get_is_email_verified(), "a new user's email is not verified")
	assert_false(__user.get_is_anonymous(), "a new user is not anonymous")
	assert_eq(__user.get_provider_ids(), PackedStringArray())


func test_user_provider_ids() -> void:
	var __user := FirebaseUser.new({"provider_ids": PackedStringArray(["google.com", "password"])})
	assert_eq(__user.get_provider_ids(), PackedStringArray(["google.com", "password"]))
	assert_eq(FirebaseUser.new({"provider_ids": ["google.com"]}).get_provider_ids(), PackedStringArray(["google.com"]))
	assert_eq(FirebaseUser.new({"provider_ids": null}).get_provider_ids(), PackedStringArray())
	__user.set_provider_ids(PackedStringArray(["password"]))
	assert_eq(__user.get_provider_ids(), PackedStringArray(["password"]))


func test_auth_error_defaults() -> void:
	var __error := FirebaseAuthError.new()
	assert_eq(__error.get_operation(), "")
	assert_eq(__error.get_code(), "")
	assert_eq(__error.get_message(), "")


func test_firestore_calls_without_singleton_are_safe() -> void:
	var __firestore: Firestore = Firestore.new()
	_node.add_child(__firestore)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	__firestore.get_document("users", "alice")
	__firestore.get_collection("users")
	__firestore.run_query("query-1", "users", {"limit": 1})
	__firestore.run_count("count-1", "users")
	__firestore.delete_document("users", "alice")


func test_firebase_node_tracks_database_child() -> void:
	var __database: RealtimeDatabase = RealtimeDatabase.new()
	_node.add_child(__database)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	assert_true(_node.database == __database, "the RealtimeDatabase child must be tracked")

	_node.remove_child(__database)
	assert_true(_node.database == null, "a removed RealtimeDatabase child must no longer be tracked")
	__database.free()


func test_database_calls_without_singleton_are_safe() -> void:
	var __database: RealtimeDatabase = RealtimeDatabase.new()
	_node.add_child(__database)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	__database.set_value("players/alice", {"score": 1})
	__database.push_value("messages", "hello")
	__database.update_children("players/alice", {"score": 2})
	__database.get_value("players/alice")
	__database.remove_value("players/alice")
	__database.track_value("players/alice")
	__database.stop_tracking_value("players/alice")


func test_database_wraps_native_results() -> void:
	var __database: RealtimeDatabase = RealtimeDatabase.new()
	var __received: Array = []
	__database.value_query_completed.connect(func(a_snapshot): __received.append(a_snapshot))
	__database.write_failed.connect(func(a_error): __received.append(a_error))
	__database._on_native_signal(
		{"path": "players/alice", "key": "alice", "value": {"score": 3}, "exists": true}, &"value_query_completed"
	)
	__database._on_native_signal({"path": "players/alice", "error": "Permission denied"}, &"write_failed")
	__database.free()

	assert_eq(__received.size(), 2)
	var __snapshot: RealtimeDatabaseSnapshot = __received[0]
	assert_eq(__snapshot.get_path(), "players/alice")
	assert_eq(__snapshot.get_key(), "alice")
	assert_true(__snapshot.exists(), "the snapshot must exist")
	assert_eq(__snapshot.get_child_value("score"), 3)
	var __error: RealtimeDatabaseError = __received[1]
	assert_eq(__error.get_error(), "Permission denied")


func test_database_native_signals_map_to_module_signals() -> void:
	var __database: RealtimeDatabase = RealtimeDatabase.new()
	for __native_signal in RealtimeDatabase.NATIVE_SIGNALS:
		assert_true(String(__native_signal).begins_with("database_"), "%s must be prefixed" % __native_signal)
		assert_true(__database.has_signal(RealtimeDatabase.NATIVE_SIGNALS[__native_signal]))
	for __signal in RealtimeDatabase.ERROR_SIGNALS:
		assert_true(__signal in RealtimeDatabase.NATIVE_SIGNALS.values(), "%s must be a mapped signal" % __signal)
	__database.free()


func test_snapshot_defaults() -> void:
	var __snapshot := RealtimeDatabaseSnapshot.new()
	assert_eq(__snapshot.get_path(), "")
	assert_eq(__snapshot.get_key(), "")
	assert_true(__snapshot.get_value() == null, "a new snapshot has no value")
	assert_false(__snapshot.exists(), "a new snapshot does not exist")
	assert_true(__snapshot.get_child_value("x") == null, "a non-Dictionary value has no children")
	var __request: Dictionary = __snapshot.set_path("a/b").set_value([1, 2]).get_raw_data()
	assert_eq(__request, {"path": "a/b", "value": [1, 2]})


func test_application_resumed_retries_singleton_lookup() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	_node.add_child(__auth)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	__auth.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	expect_warning(SINGLETON_WARNING)


func test_configuration_warnings() -> void:
	assert_true(
		"No FirebaseAuth node detected" in "\n".join(_node._get_configuration_warnings()),
		"a Firebase node without FirebaseAuth must warn"
	)
	var __auth: FirebaseAuth = FirebaseAuth.new()
	assert_true(
		"must be a child of a Firebase node" in "\n".join(__auth._get_configuration_warnings()),
		"a module outside a Firebase node must warn"
	)
	__auth.free()

	var __second: RealtimeDatabase = RealtimeDatabase.new()
	_node.add_child(RealtimeDatabase.new())
	_node.add_child(__second)
	assert_true(
		"2 RealtimeDatabase nodes detected" in "\n".join(_node._get_configuration_warnings()),
		"two RealtimeDatabase nodes must warn"
	)


## A stand-in for the native plugin with every signal of [param a_auth], which connects to it.
func _fake_native_plugin(a_auth: FirebaseAuth) -> Object:
	var __native: Object = Object.new()
	for __signal in a_auth.get_script().get_script_signal_list():
		__native.add_user_signal(__signal.name)
	a_auth._plugin_singleton = __native
	a_auth._connect_signals()
	return __native


## A stand-in for the native plugin that keeps a credential and offers only Google.
class NativeAnswers:
	extends Object

	func has_pending_credential() -> bool:
		return true

	func is_provider_available(a_provider_id: String) -> bool:
		return a_provider_id == "google.com"
