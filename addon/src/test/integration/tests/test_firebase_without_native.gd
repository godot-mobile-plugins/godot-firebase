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


func test_modules_warn_about_missing_singleton() -> void:
	_node.add_child(FirebaseAuth.new())
	_node.add_child(Firestore.new())
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING, 2)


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
	__firestore.free()


func test_auth_calls_without_singleton_are_safe() -> void:
	var __auth: FirebaseAuth = FirebaseAuth.new()
	_node.add_child(__auth)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	assert_false(__auth.is_signed_in(), "nobody is signed in without the native plugin")
	assert_true(__auth.get_current_user() == null, "there is no current user without the native plugin")
	__auth.sign_in("user@example.com", "password")
	__auth.sign_out()


func test_firestore_calls_without_singleton_are_safe() -> void:
	var __firestore: Firestore = Firestore.new()
	_node.add_child(__firestore)
	tree.root.add_child(_node)
	await wait_frames()
	expect_warning(SINGLETON_WARNING)
	__firestore.get_document("users", "alice")
	__firestore.get_collection("users")
	__firestore.delete_document("users", "alice")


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
