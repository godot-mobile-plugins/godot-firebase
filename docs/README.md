<div align="center">

![](https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/demo/assets/firebase-android.png) &nbsp;&nbsp;&nbsp;&nbsp;&nbsp; ![](https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/demo/assets/firebase-ios.png)

</div>

<div align="center">
	<a href="https://github.com/godot-mobile-plugins/godot-firebase"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-firebase?label=Stars&style=plastic" height="40"/></a>
	<img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-firebase?label=Latest%20Release&style=plastic" height="40"/>
	<img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-firebase/latest/total?label=Downloads&style=plastic" height="40"/>
	<img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-firebase/total?label=Total%20Downloads&style=plastic" height="40"/>
</div>

<br>

<table>
	<tr>
		<td width="99999" align="center">Development of this project is entirely funded by the community. <b><a href="https://github.com/sponsors/cengiz-pz">Consider donating to support!</a></b></td>
	</tr>
</table>

<br>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="24"> Godot Firebase Plugin

A Godot plugin that provides a unified GDScript interface for **Firebase** services on **Android** and **iOS**, with a modular node-based architecture that makes it easy to add and manage Firebase features directly in your scene tree. Supported services include **Firebase Authentication**, **Cloud Firestore**, and **Firebase Realtime Database**.

**Key Features:**
- **Firebase Authentication** — email/password, Google Sign-In, and anonymous sign-in
- **User Management** — create accounts, sign in/out, delete users, send verification and password-reset emails
- **Account Linking** — link anonymous accounts to Google credentials; when the Google account already has a Firebase user of its own, switch to it without showing the account picker again
- **Re-authentication** — confirm the user's Google account again before calls that need a recent sign-in, such as deleting the account
- **Authentication Error Codes** — every failed authentication call also reports a `FirebaseAuthError` whose code is the same on Android and iOS
- **Cloud Firestore** — add, set, get, update, and delete documents; query entire collections; filter, order, limit, and count documents on the server; and subscribe to real-time document change notifications
- **Typed Firestore Results** — all Firestore responses are wrapped in `FirestoreDocument`, `FirestoreResult`, or `FirestoreError` objects rather than raw dictionaries
- **Firebase Realtime Database** — set, push, update, read, and remove values at any database path, and track locations for real-time changes
- **Typed Realtime Database Results** — values arrive as `RealtimeDatabaseSnapshot` objects and failures as `RealtimeDatabaseError` objects
- **Modular Architecture** — each Firebase service is a self-contained child node of the `Firebase` root node (e.g. `FirebaseAuth`, `Firestore`, `RealtimeDatabase`), making it easy to add only the modules you need
- **Signal-Based API** — all async operations emit typed GDScript signals for clean, decoupled code
- **Cross-Platform** — single GDScript interface for both Android and iOS native SDKs

<br>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Table of Contents
- [Installation](#installation)
- [Usage](#usage)
- [Signals](#signals)
- [Methods](#methods)
- [Classes](#classes)
- [Nodes](#nodes)
- [Platform-Specific Notes](#platform-specific-notes)
- [Links](#links)
- [All Plugins](#all-plugins)
- [Credits](#credits)
- [Contributing](#contributing)

<br>

<a name="installation"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Installation
_Before installing this plugin, make sure to uninstall any previous versions of the same plugin._

_If installing both Android and iOS versions of the plugin in the same project, then make sure that both versions use the same addon interface version._

There are 3 ways to install the `Firebase` plugin into your project:
- Through the GMP Menu (recommended)
- Manually by downloading archives from GitHub
- Through the Godot Asset Store, in Godot 4.7 and later

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="18"> Installing via GMP Menu (recommended)
GMP Menu lists the versions of the plugin with the Godot versions they support, and installs the one you select.

Steps:
- install [GMP Menu](https://github.com/godot-mobile-plugins/gmp-menu) if it isn't in your project yet: download its archive from [GitHub](https://github.com/godot-mobile-plugins/gmp-menu/releases) or the [Godot Asset Store](https://store.godotengine.org/asset/cengiz/gmp-menu), and copy the contents of its `res` folder into your project's root directory
- enable `GMP Menu` via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor, if not enabled
- select `Firebase Plugin` from `Godot Editor`'s `GMP` menu
- select desired plugin version and archive type (`Android`, `iOS` or `Multi`)
- click `Download` button
- once the download has completed, click `Install` button
- enable `Firebase` via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="18"> Installing manually
Steps:
- download the Android, iOS or Multi (both platforms) archive of the release from [GitHub](https://github.com/godot-mobile-plugins/godot-firebase/releases)
- unzip the release archive
- copy the contents of its `res` folder (`addons`, and `ios` in iOS and Multi archives) to your Godot project's root directory, merging them with any existing folders
- enable the plugin via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="18"> Installing via Godot Asset Store
For Godot 4.7 and later.

Steps:
- search for `Firebase` in the `Asset Store` tab of the Godot Editor and select the plugin
- select the Android, iOS or Multi version of the release, then click `Download` button
- on the installation dialog...
	- keep `Change Install Folder` setting pointing to your project's root directory
	- keep `Ignore asset root` checkbox checked
	- click `Install` button
- enable the plugin via the `Plugins` tab of `Project->Project Settings...` menu, in the Godot Editor

You can also download the archive from the plugin's [Asset Store page](https://store.godotengine.org/asset/cengiz/firebase-plugin) and install it manually.

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="18"> Installing both Android and iOS versions of the plugin in the same project
The `Multi` archive contains both versions. If you install the Android and iOS versions one after the other via the Asset Store, the installer may display a warning that states "_[x number of]_ files conflict with your project and won't be installed." You can ignore this warning since both versions use the same addon code.

<a name="usage"></a>


## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Usage

Add a `Firebase` node to your main scene (or an autoload global scene), then add `FirebaseAuth`, `Firestore`, and/or `RealtimeDatabase` nodes as children of `Firebase` to enable the services your project needs. Each Firebase module is a separate child node — only add the ones you use.

- Connect to signals on the module nodes before calling any methods
- Call methods directly on the `FirebaseAuth`, `Firestore`, or `RealtimeDatabase` node
- Use the returned `FirebaseUser`, `FirestoreDocument`, `FirestoreResult`, and `RealtimeDatabaseSnapshot` objects to access data

### Authentication Example
```gdscript
@onready var firebase: Firebase = $Firebase
@onready var auth: FirebaseAuth = $Firebase/FirebaseAuth

func _ready() -> void:
	auth.auth_success.connect(_on_auth_success)
	auth.auth_failure.connect(_on_auth_failure)
	auth.auth_error.connect(_on_auth_error)
	auth.sign_out_success.connect(_on_sign_out_success)

	# Check if a user is already signed in
	if auth.is_signed_in():
		var user: FirebaseUser = auth.get_current_user()
		print("Already signed in as: %s (%s)" % [user.get_name(), user.get_email()])
	else:
		auth.sign_in("user@example.com", "password123")

func _on_auth_success(user: FirebaseUser) -> void:
	print("Signed in: %s (verified: %s)" % [user.get_email(), user.get_is_email_verified()])

func _on_auth_failure(error_message: String) -> void:
	print("Auth failed: %s" % error_message)

# Arrives just before auth_failure, with a code to act on
func _on_auth_error(error: FirebaseAuthError) -> void:
	if error.get_code() == FirebaseAuthError.CANCELLED:
		return # The user closed the account picker: nothing went wrong
	print("%s failed: %s" % [error.get_operation(), error.get_code()])

func _on_sign_out_success(success: bool) -> void:
	print("Signed out successfully: %s" % success)
```

### Google Account Example
```gdscript
@onready var auth: FirebaseAuth = $Firebase/FirebaseAuth

func _ready() -> void:
	auth.link_with_google_success.connect(_on_linked)
	auth.reauthenticate_success.connect(_on_reauthenticated)
	auth.auth_error.connect(_on_auth_error)
	# Offer Google only when it is set up for this app
	$GoogleButton.visible = auth.is_provider_available("google.com")
	# A ConfirmationDialog that asks the player before the switch to another account
	$SwitchDialog.confirmed.connect(auth.sign_in_with_pending_credential)

func _on_google_button_pressed() -> void:
	auth.link_anonymous_with_google() # The anonymous user keeps its uid and data

func _on_delete_button_pressed() -> void:
	auth.delete_current_user()

func _on_linked(user: FirebaseUser) -> void:
	print("Linked: %s" % user.get_email())

func _on_reauthenticated(_user: FirebaseUser) -> void:
	auth.delete_current_user() # Signed in again: the deletion can go through now

func _on_auth_error(error: FirebaseAuthError) -> void:
	if error.get_code() == FirebaseAuthError.CREDENTIAL_ALREADY_IN_USE and auth.has_pending_credential():
		# The Google account has a Firebase user of its own. Switching to it leaves the
		# anonymous user's data behind, so ask first; auth_success follows a yes:
		$SwitchDialog.popup_centered()
	elif error.get_code() == FirebaseAuthError.REQUIRES_RECENT_LOGIN:
		auth.reauthenticate_with_google()
```

### Firestore Example
```gdscript
@onready var firestore: Firestore = $Firebase/Firestore

func _ready() -> void:
	firestore.document_written.connect(_on_document_written)
	firestore.document_write_failed.connect(_on_document_write_failed)
	firestore.document_query_completed.connect(_on_document_query_completed)
	firestore.collection_query_completed.connect(_on_collection_query_completed)
	firestore.document_changed.connect(_on_document_changed)

	# Write a document
	var doc := FirestoreDocument.new()
	doc.set_collection("players").set_document_id("player_1").set_value("score", 9001)
	firestore.set_document(doc)

	# Read a document
	firestore.get_document("players", "player_1")

	# Query an entire collection
	firestore.get_collection("players")

	# Subscribe to real-time updates
	firestore.track_document("players", "player_1")

func _on_document_written(result: FirestoreDocument) -> void:
	print("Written to %s / %s" % [result.get_collection(), result.get_document_id()])

func _on_document_write_failed(error: FirestoreError) -> void:
	print("Write failed: %s" % error.get_error())

func _on_document_query_completed(result: FirestoreDocument) -> void:
	print("Score: %s" % result.get_value("score"))

func _on_collection_query_completed(result: FirestoreResult) -> void:
	for doc_id in result.get_all_document_ids():
		var doc: FirestoreDocument = result.get_document(doc_id)
		print("%s -> score: %s" % [doc_id, doc.get_value("score")])

func _on_document_changed(document: FirestoreDocument) -> void:
	print("Live update for %s: score = %s" % [document.get_document_id(), document.get_value("score")])
```

### Realtime Database Example
```gdscript
@onready var database: RealtimeDatabase = $Firebase/RealtimeDatabase

func _ready() -> void:
	database.value_written.connect(_on_value_written)
	database.write_failed.connect(_on_write_failed)
	database.value_query_completed.connect(_on_value_query_completed)
	database.value_changed.connect(_on_value_changed)

	# Replace the data at a path
	database.set_value("players/player_1", {"name": "Alice", "score": 100})

	# Change only some children; keys may be deeper paths
	database.update_children("players/player_1", {"score": 120, "stats/level": 3})

	# Add a child under a generated, chronologically ordered key
	database.push_value("messages", {"from": "player_1", "text": "Hello!"})

	# Read once
	database.get_value("players/player_1")

	# Listen for changes; value_changed fires with the current value and on every change
	database.track_value("players/player_1/score")

func _on_value_written(snapshot: RealtimeDatabaseSnapshot) -> void:
	print("Written at %s (key: %s)" % [snapshot.get_path(), snapshot.get_key()])

func _on_write_failed(error: RealtimeDatabaseError) -> void:
	print("Write to %s failed: %s" % [error.get_path(), error.get_error()])

func _on_value_query_completed(snapshot: RealtimeDatabaseSnapshot) -> void:
	if snapshot.exists():
		print("%s has score %s" % [snapshot.get_key(), snapshot.get_child_value("score")])
	else:
		print("Nothing at %s" % snapshot.get_path())

func _on_value_changed(snapshot: RealtimeDatabaseSnapshot) -> void:
	print("Score is now %s" % snapshot.get_value())
```

<a name="signals"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Signals

### FirebaseAuth Signals

| Signal | Parameters | Description |
| :--- | :--- | :--- |
| `auth_success` | `user: FirebaseUser` | Emitted when a sign-in or account creation succeeds. The resulting `FirebaseUser` object contains the authenticated user's profile. |
| `auth_failure` | `error_message: String` | Emitted when a sign-in or account creation attempt fails. |
| `link_with_google_success` | `user: FirebaseUser` | Emitted when an anonymous account is successfully linked to a Google credential. |
| `link_with_google_failure` | `error_message: String` | Emitted when linking an anonymous account to Google fails. |
| `sign_out_success` | `success: bool` | Emitted once per `sign_out()` call: `true` when the user is signed out, `false` when signing out failed (followed by `auth_failure`). |
| `password_reset_sent` | `success: bool` | Emitted after attempting to send a password-reset email, indicating whether it was sent successfully. |
| `email_verification_sent` | `success: bool` | Emitted after attempting to send a verification email to the current user, indicating whether it was sent successfully. |
| `user_deleted` | `success: bool` | Emitted after attempting to delete the current user's account, indicating whether the deletion succeeded. |
| `auth_error` | `error: FirebaseAuthError` | Emitted for every failed call, just before the call's own failure signals (`auth_failure`, `link_with_google_failure`, `reauthenticate_failure`, or a `false` result), with a code that is the same on Android and iOS. See [FirebaseAuthError](#firebaseautherror). |
| `reauthenticate_success` | `user: FirebaseUser` | Emitted when `reauthenticate_with_google()` has signed the current user in again. |
| `reauthenticate_failure` | `error_message: String` | Emitted when `reauthenticate_with_google()` fails. |

### Firestore Signals

| Signal | Parameters | Description |
| :--- | :--- | :--- |
| `document_written` | `document: FirestoreDocument` | Emitted when a document is successfully written (via `add_document`, `set_document`, or `set_document_with_merge`). Returns the written document. |
| `document_write_failed` | `error: FirestoreError` | Emitted when a document write operation fails. |
| `document_query_completed` | `document: FirestoreDocument` | Emitted when a `get_document` call succeeds. Returns the retrieved document. |
| `document_query_failed` | `error: FirestoreError` | Emitted when a `get_document` call fails. |
| `collection_query_completed` | `result: FirestoreResult` | Emitted when a `get_collection` call succeeds. Returns a `FirestoreResult` containing all documents in the collection. |
| `collection_query_failed` | `error: FirestoreError` | Emitted when a `get_collection` call fails. |
| `query_completed` | `request_id: String, result: FirestoreResult` | Emitted when a `run_query` call succeeds. `result.get_all_document_ids()` lists the matching documents in query order. |
| `count_completed` | `request_id: String, count: int` | Emitted when a `run_count` call succeeds, with the number of matching documents. |
| `query_failed` | `request_id: String, error: FirestoreError` | Emitted when a `run_query` or `run_count` call fails, including when the query itself is invalid. |
| `document_updated` | `document: FirestoreDocument` | Emitted when an `update_document` call succeeds. Returns the updated document. |
| `document_update_failed` | `error: FirestoreError` | Emitted when an `update_document` call fails. |
| `document_deleted` | `document: FirestoreDocument` | Emitted when a `delete_document` call succeeds. Returns the document that was deleted. |
| `document_delete_failed` | `error: FirestoreError` | Emitted when a `delete_document` call fails. |
| `document_changed` | `document: FirestoreDocument` | Emitted whenever a tracked document changes in Firestore (real-time listener). |

### RealtimeDatabase Signals

| Signal | Parameters | Description |
| :--- | :--- | :--- |
| `value_written` | `snapshot: RealtimeDatabaseSnapshot` | Emitted when `set_value` or `push_value` succeeds. For `push_value`, the snapshot's key and path include the generated key. |
| `write_failed` | `error: RealtimeDatabaseError` | Emitted when `set_value` or `push_value` fails. |
| `children_updated` | `snapshot: RealtimeDatabaseSnapshot` | Emitted when `update_children` succeeds. The snapshot's value holds the updates that were applied. |
| `update_failed` | `error: RealtimeDatabaseError` | Emitted when `update_children` fails. |
| `value_removed` | `snapshot: RealtimeDatabaseSnapshot` | Emitted when `remove_value` succeeds. |
| `remove_failed` | `error: RealtimeDatabaseError` | Emitted when `remove_value` fails. |
| `value_query_completed` | `snapshot: RealtimeDatabaseSnapshot` | Emitted when `get_value` completes. A location without data gives a snapshot whose `exists()` is `false`. |
| `value_query_failed` | `error: RealtimeDatabaseError` | Emitted when `get_value` fails (e.g. the device is offline and the value is not cached). |
| `value_changed` | `snapshot: RealtimeDatabaseSnapshot` | Emitted with the current value when `track_value` starts, and again each time the tracked location changes. |
| `tracking_failed` | `error: RealtimeDatabaseError` | Emitted when a tracked location can no longer be listened to (e.g. permission denied). Tracking of that path stops. |

<a name="methods"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Methods

### FirebaseAuth Methods

`sign_in_with_google()`, `link_anonymous_with_google()` and `reauthenticate_with_google()` show Google's account picker. Start one of them at a time, and wait for its success or failure signal before you start another. On iOS, Google Sign-In remembers only the newest call: an earlier one that is still waiting for Google never answers, and the account chosen for it can go to the newer call.

| Method | Returns | Description |
| :--- | :---: | :--- |
| `create_user(email: String, password: String)` | `void` | Creates a new Firebase user account with the given email and password. Emits `auth_success` or `auth_failure`. |
| `sign_in(email: String, password: String)` | `void` | Signs in an existing user with email and password. Emits `auth_success` or `auth_failure`. |
| `sign_in_with_google()` | `void` | Shows Google's account picker (Credential Manager on Android) and signs in with the chosen account. Emits `auth_success` or `auth_failure`. |
| `sign_in_anonymously()` | `void` | Signs in the user anonymously. Emits `auth_success` or `auth_failure`. |
| `link_anonymous_with_google()` | `void` | Links the currently signed-in anonymous account to a Google credential. Emits `link_with_google_success` or `link_with_google_failure`. When the Google account already belongs to another Firebase user (`credential_already_in_use`), keeps its credential for `sign_in_with_pending_credential()`. When the user signs out or another user signs in before Firebase answers, it fails with `no_user` or `user_mismatch` and keeps no credential, although Firebase may have linked the first user. Firebase signs out a user it no longer accepts (on Android, whoever is signed in by then): if nobody is signed in after that, the link fails with the reason, e.g. `user_not_found` or `user_token_expired`. |
| `has_pending_credential()` | `bool` | Returns `true` while a credential is kept for `sign_in_with_pending_credential()`. It is kept until it is used, `sign_out()` is called, another Google sign-in, link or re-authentication starts, or any sign-in succeeds, `create_user()` included. It stays when `create_user()`, `sign_in()` or `sign_in_anonymously()` fails, and after `delete_current_user()`, so a game can delete the anonymous user before it switches. |
| `sign_in_with_pending_credential()` | `void` | Signs in to the Firebase user that owns the Google account a link found in use, without showing the account picker again. Emits `auth_success` or `auth_failure`; with no credential kept, it fails with `no_pending_credential`. |
| `reauthenticate_with_google()` | `void` | Shows Google's account picker and signs the current user in again, as calls such as `delete_current_user()` need when the last sign-in is some time ago (`requires_recent_login`). Emits `reauthenticate_success` or `reauthenticate_failure`; a Google account that isn't linked to the user fails with `user_mismatch`, and the user stays signed in. Android compares the chosen account with the one the app last loaded. If the user's Google account was unlinked or replaced elsewhere since then, a new one is refused as `user_mismatch` until the user signs in with `sign_in_with_google()`, and the old one can fail with `user_not_found`, which signs the user out. On Android, Firebase signs out a user it no longer accepts: nobody is signed in after `user_not_found`, `user_disabled` or `user_token_expired`. On iOS, such a user stays signed in. |
| `is_provider_available(provider_id: String)` | `bool` | Returns `true` when this app can sign in with the provider: `google.com` once Google sign-in is set up (see [Platform-Specific Notes](#platform-specific-notes)), `password` and `anonymous` always. A provider turned off in the Firebase console still fails with `operation_not_allowed`. |
| `is_signed_in()` | `bool` | Returns `true` if a user is currently signed in, `false` otherwise. |
| `get_current_user()` | `FirebaseUser` | Returns a `FirebaseUser` for the currently signed-in user, or `null` if no user is signed in. |
| `sign_out()` | `void` | Signs out the current user. Emits `sign_out_success`. |
| `send_password_reset_email(email: String)` | `void` | Sends a password-reset email to the given address. Emits `password_reset_sent`. |
| `send_verification_email()` | `void` | Sends an email-verification message to the current user's email address. Emits `email_verification_sent`. |
| `delete_current_user()` | `void` | Permanently deletes the currently signed-in user's account. Emits `user_deleted`. |

### Firestore Methods

| Method | Returns | Description |
| :--- | :---: | :--- |
| `add_document(document: FirestoreDocument)` | `void` | Adds a new document to the specified collection, letting Firestore auto-generate its ID. Emits `document_written` or `document_write_failed`. |
| `set_document(document: FirestoreDocument)` | `void` | Writes a document at the specified collection/document-ID path, overwriting any existing data. Emits `document_written` or `document_write_failed`. |
| `set_document_with_merge(document: FirestoreDocument)` | `void` | Writes a document with merge enabled — existing fields not present in `document` are preserved. Emits `document_written` or `document_write_failed`. |
| `get_document(collection: String, document_id: String)` | `void` | Fetches a single document by collection and ID. Emits `document_query_completed` or `document_query_failed`. |
| `get_collection(collection: String)` | `void` | Fetches all documents in the specified collection. Emits `collection_query_completed` or `collection_query_failed`. |
| `run_query(request_id: String, collection: String, query: Dictionary = {})` | `void` | Fetches the documents that match `query` (see [Query format](#query-format)). Emits `query_completed` or `query_failed` with the same `request_id`. |
| `run_count(request_id: String, collection: String, query: Dictionary = {})` | `void` | Counts the documents that match `query` on the server without downloading them. Firestore bills one document read per batch of up to 1,000 matches. Emits `count_completed` or `query_failed` with the same `request_id`. |
| `update_document(document: FirestoreDocument)` | `void` | Updates only the fields present in `document`, leaving all other fields unchanged. Emits `document_updated` or `document_update_failed`. |
| `delete_document(collection: String, document_id: String)` | `void` | Deletes the document at the specified path. Emits `document_deleted` or `document_delete_failed`. |
| `track_document(collection: String, document_id: String)` | `void` | Attaches a real-time listener to the specified document. Emits `document_changed` whenever the document is modified in Firestore. |

#### Query format

`run_query` and `run_count` take a dictionary with any of these keys:

| Key | Value | Example |
| :--- | :--- | :--- |
| `where` | A list of `[field, operator, value]` filters that must all match. The operator is `==`, `<`, `<=`, `>`, `>=`, or `in` (with a list of up to 30 values). | `[["country", "==", "RO"], ["stars", ">", 10]]` |
| `order_by` | A list of `[field, direction]` pairs, where the direction is `asc` or `desc`. | `[["stars", "desc"]]` |
| `limit` | The most documents to return, as a positive int. | `100` |

Use `__name__` as the field to filter or order by document ID, and dots to reach nested fields (`stats.level`). An invalid query emits `query_failed` instead of crashing. A query that mixes filters and orders on different fields may need a composite index; Firestore's error message links to the console page that creates it.

```gdscript
firestore.run_query("top", "players", {"order_by": [["score", "desc"]], "limit": 10})
```

### RealtimeDatabase Methods

Paths are relative to the database root and use `/` between segments (e.g. `"players/player_1"`); `""` is the root. Paths must not contain `.`, `#`, `$`, `[` or `]`. Values may be `null`, `bool`, `int`, `float`, `String`, `Array`, or `Dictionary` (with `String` keys), nested to any depth.

| Method | Returns | Description |
| :--- | :---: | :--- |
| `set_value(path: String, value: Variant)` | `void` | Writes `value` at `path`, replacing any data there. Writing `null` deletes the data. Emits `value_written` or `write_failed`. |
| `push_value(path: String, value: Variant)` | `void` | Writes `value` under a new, chronologically ordered key generated as a child of `path`. Emits `value_written` (carrying the generated key) or `write_failed`. |
| `update_children(path: String, values: Dictionary)` | `void` | Updates only the children of `path` named in `values`, leaving the others unchanged. Keys may be relative paths (e.g. `"stats/level"`) to update deeper locations in one atomic write. Emits `children_updated` or `update_failed`. |
| `get_value(path: String)` | `void` | Reads the value at `path` once. Emits `value_query_completed` or `value_query_failed`. |
| `remove_value(path: String)` | `void` | Deletes the data at `path` and all of its children. Emits `value_removed` or `remove_failed`. |
| `track_value(path: String)` | `void` | Starts listening to `path`. Emits `value_changed` with the current value and on every change, or `tracking_failed`. Tracking a path that is already tracked does nothing. |
| `stop_tracking_value(path: String)` | `void` | Stops listening to `path`. Does nothing if `path` is not tracked. |

<a name="classes"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Classes

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> FirebaseUser
Extends `RefCounted`. Encapsulates the profile data of an authenticated Firebase user. Instances are returned by `FirebaseAuth.get_current_user()` and carried by the `auth_success`, `link_with_google_success` and `reauthenticate_success` signals. A value the native plugin didn't send, or sent as `null`, reads as an empty string, `false` or an empty array.

| Method | Returns | Description |
| :--- | :---: | :--- |
| `get_user_id()` | `String` | The unique Firebase UID for this user. |
| `set_user_id(a_user_id: String)` | `void` | Sets the user's UID. |
| `get_name()` | `String` | The user's display name. |
| `set_name(a_name: String)` | `void` | Sets the user's display name. |
| `get_email()` | `String` | The user's email address. |
| `set_email(a_email: String)` | `void` | Sets the user's email address. |
| `get_photo_url()` | `String` | URL of the user's profile photo. |
| `set_photo_url(a_photo_url: String)` | `void` | Sets the user's profile photo URL. |
| `get_is_email_verified()` | `bool` | Returns `true` if the user's email address has been verified. |
| `set_is_email_verified(a_is_email_verified: bool)` | `void` | Sets the email-verified flag. |
| `get_is_anonymous()` | `bool` | Returns `true` if the user is signed in anonymously. |
| `set_is_anonymous(a_is_anonymous: bool)` | `void` | Sets the anonymous flag. |
| `get_provider_ids()` | `PackedStringArray` | IDs of the providers the user can sign in with, such as `google.com` or `password`, sorted. Empty for an anonymous user. |
| `set_provider_ids(a_provider_ids: PackedStringArray)` | `void` | Sets the provider IDs. |

---

<a name="firebaseautherror"></a>

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> FirebaseAuthError
Extends `RefCounted`. Describes a failed `FirebaseAuth` call. Carried by the `auth_error` signal, which goes out just before the call's own failure signals.

| Method | Returns | Description |
| :--- | :---: | :--- |
| `get_operation()` | `String` | Name of the `FirebaseAuth` method that failed, e.g. `sign_in_with_google`. |
| `get_code()` | `String` | One of the codes below, the same on Android and iOS. |
| `get_message()` | `String` | The native error's own text, for logs. Its wording differs between platforms and SDK versions: match on the code instead. |
| `get_raw_data()` | `Dictionary` | The underlying dictionary (`operation`, `code`, `message`). |

Each code is also a constant of the class, e.g. `FirebaseAuthError.CANCELLED` for `cancelled`.

| Code | Meaning |
| :--- | :--- |
| `cancelled` | The user closed the account picker. On Android, Google reports some setup mistakes the same way, e.g. a missing or wrong SHA-1 fingerprint: see [Platform-Specific Notes](#platform-specific-notes). |
| `no_credential` | The device has no Google account to sign in with (Android only). |
| `unavailable` | The device can't show the account picker (Android only). |
| `not_configured` | Google sign-in isn't set up, e.g. the web client ID is missing on Android, or the client ID or its URL scheme on iOS. |
| `network` | Firebase couldn't be reached, e.g. without internet or after a timeout. On Android, a connection that is refused or breaks off reports `unknown` instead. |
| `too_many_requests` | Firebase blocked the device after too many requests, or the project's quota is used up: try again later. On iOS, too many password reset emails report `unknown`. |
| `credential_already_in_use` | The Google account already belongs to another Firebase user. The link keeps the credential for `sign_in_with_pending_credential()`. |
| `email_already_in_use` | Another account uses the email address. |
| `account_exists_with_different_credential` | An account with the same email address signs in another way. |
| `requires_recent_login` | The call needs a recent sign-in, e.g. `delete_current_user()`. |
| `user_mismatch` | The credential isn't the signed-in user's, e.g. `reauthenticate_with_google()` with another Google account, or the signed-in user changed before `link_anonymous_with_google()` or `reauthenticate_with_google()` ended. |
| `operation_not_allowed` | The sign-in provider, or creating or deleting accounts, is turned off in the Firebase console. |
| `invalid_credential` | The credential is malformed or has expired. With email enumeration protection on, the default for projects created since September 2023, it also stands for a wrong password or an unknown email address. |
| `invalid_email` | The email address is empty or malformed. |
| `wrong_password` | The password is empty, or it is wrong (the latter only without email enumeration protection). |
| `weak_password` | The new account's password is empty or too weak. |
| `user_disabled` | The account is disabled. |
| `user_not_found` | The signed-in user no longer exists, or no account has the email address (the latter only without email enumeration protection). On Android, `reauthenticate_with_google()` also reports it for a Google account that was unlinked from the user elsewhere. On iOS, it reports a user who no longer exists as `user_mismatch`. |
| `user_token_expired` | The user's sign-in has expired: sign in again. |
| `no_user` | The call needs a signed-in user, who stays signed in until it ends. |
| `not_anonymous` | Only an anonymous user can be linked. |
| `already_signed_in` | `sign_in_anonymously()` needs nobody signed in. |
| `no_pending_credential` | `sign_in_with_pending_credential()` found no credential kept. |
| `unknown` | Any other failure; the message has the details. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> FirestoreDocument
Extends `RefCounted`. Represents a single Firestore document — its collection path, document ID, and all of its field values. Used as the input to write operations and returned by read operations and real-time listeners. Setter methods return `self` to enable method chaining.

| Method | Returns | Description |
| :--- | :---: | :--- |
| `get_collection()` | `String` | The Firestore collection this document belongs to. |
| `set_collection(a_collection: String)` | `FirestoreDocument` | Sets the collection name. Returns `self` for chaining. |
| `get_document_id()` | `String` | The document's unique ID within its collection. |
| `set_document_id(a_document_id: String)` | `FirestoreDocument` | Sets the document ID. Returns `self` for chaining. |
| `get_value(key: String)` | `Variant` | Returns the value stored under `key`, or `null` if the key does not exist. |
| `set_value(key: String, value: Variant)` | `FirestoreDocument` | Stores `value` under `key` in the document's data map. Returns `self` for chaining. |
| `get_data()` | `Dictionary` | Returns the full key/value data dictionary for this document. |
| `set_data(a_data: Dictionary)` | `FirestoreDocument` | Replaces the document's data with the provided dictionary. Returns `self` for chaining. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> FirestoreResult
Extends `RefCounted`. Wraps the response from a collection query (`get_collection` or `run_query`). Provides access to every document returned, either by iterating all IDs or by fetching a specific document by ID.

| Method | Returns | Description |
| :--- | :---: | :--- |
| `get_all_document_ids()` | `Array[String]` | Returns an array of all document IDs in this result set, in query order for a `run_query` result. |
| `get_document(document_id: String)` | `FirestoreDocument` | Returns the `FirestoreDocument` for the given ID, or `null` if not found. |
| `get_documents()` | `Dictionary` | Returns the full dictionary of all documents, keyed by document ID. |
| `set_documents(a_documents: Dictionary)` | `void` | Replaces the internal document map with the provided dictionary. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> FirestoreError
Extends `RefCounted`. Carries error information emitted by any failed Firestore operation signal (e.g. `document_write_failed`, `document_query_failed`).

| Method | Returns | Description |
| :--- | :---: | :--- |
| `get_error()` | `String` | A human-readable description of the error. |
| `set_error(a_error: String)` | `void` | Sets the error message. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> RealtimeDatabaseSnapshot
Extends `RefCounted`. The data at a Realtime Database location, carried by the `RealtimeDatabase` success signals.

| Method | Returns | Description |
| :--- | :---: | :--- |
| `get_path()` | `String` | Path of the location, relative to the database root. |
| `get_key()` | `String` | Last segment of the path; for `push_value` results, the generated key. Empty for the root. |
| `get_value()` | `Variant` | The value at the location: `null`, `bool`, `int`, `float`, `String`, `Array`, or `Dictionary`. |
| `get_child_value(key: String)` | `Variant` | The child stored under `key` when the value is a `Dictionary`, otherwise `null`. |
| `exists()` | `bool` | Whether data exists at the location. |
| `get_raw_data()` | `Dictionary` | The underlying dictionary (`path`, `key`, `value`, `exists`). |

> **Note:** The Realtime Database stores arrays as objects with integer keys. Data written as an `Array` is usually read back as an `Array`, but sparse arrays come back as a `Dictionary`.

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> RealtimeDatabaseError
Extends `RefCounted`. Carries the error emitted by any failed `RealtimeDatabase` operation (e.g. `write_failed`, `value_query_failed`).

| Method | Returns | Description |
| :--- | :---: | :--- |
| `get_path()` | `String` | Path that the failed operation targeted. |
| `get_error()` | `String` | A human-readable description of the error. |

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> FirebaseModule
Extends `Node`. Abstract base class for all Firebase feature module nodes (e.g. `FirebaseAuth`, `Firestore`, `RealtimeDatabase`). Handles locating and caching the native plugin singleton, and automatically re-acquires it when the app resumes from the background. All module nodes must be direct children of a `Firebase` node — the editor will display a configuration warning if this requirement is not met.

<a name="nodes"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Nodes

The plugin exposes its functionality through a tree of custom Godot nodes. Add the `Firebase` root node to your scene and attach only the module child nodes for the Firebase services your project uses.

> **Note:** Additional module nodes (extending `FirebaseModule`) will be added here as support for more Firebase services is introduced.

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> Firebase
**Extends:** `Node`

The root node for the entire plugin. Add this node to your main scene or an autoload scene. It automatically tracks all `FirebaseModule` child nodes as they enter and leave the scene tree, and surfaces editor configuration warnings when the node tree is set up incorrectly.

**Properties:**

| Property | Type | Description |
| :--- | :---: | :--- |
| `auth` | `FirebaseAuth` | Reference to the `FirebaseAuth` child node, or `null` if none is present. Updated automatically as children are added or removed. |
| `firestore` | `Firestore` | Reference to the `Firestore` child node, or `null` if none is present. Updated automatically as children are added or removed. |
| `database` | `RealtimeDatabase` | Reference to the `RealtimeDatabase` child node, or `null` if none is present. Updated automatically as children are added or removed. |

**Configuration warnings (shown in the Godot editor):**
- Shown when no `FirebaseAuth` child node is present (authentication features will be unavailable).
- Shown when more than one `FirebaseAuth` child node is detected (only one is supported at a time).
- Shown when more than one `Firestore` child node is detected (only one is supported at a time).
- Shown when more than one `RealtimeDatabase` child node is detected (only one is supported at a time).

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> FirebaseAuth
**Extends:** `FirebaseModule` → `Node`

Add this node as a direct child of `Firebase` to enable Firebase Authentication. It bridges GDScript signals and method calls to the underlying native Android/iOS Firebase Auth SDK via the plugin singleton.

**Signals:** see [Signals — FirebaseAuth](#signals) section above.

**Methods:** see [Methods — FirebaseAuth](#methods) section above.

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> Firestore
**Extends:** `FirebaseModule` → `Node`

Add this node as a direct child of `Firebase` to enable Cloud Firestore. It bridges GDScript signals and method calls to the underlying native Android/iOS Firestore SDK via the plugin singleton.

**Signals:** see [Signals — Firestore](#signals) section above.

**Methods:** see [Methods — Firestore](#methods) section above.

---

### <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="16"> RealtimeDatabase
**Extends:** `FirebaseModule` → `Node`

Add this node as a direct child of `Firebase` to enable the Firebase Realtime Database. It bridges GDScript signals and method calls to the underlying native Android/iOS Realtime Database SDK via the plugin singleton.

**Signals:** see [Signals — RealtimeDatabase](#signals) section above.

**Methods:** see [Methods — RealtimeDatabase](#methods) section above.

**Scene tree example:**
```
Main (Node)
└-- Firebase (Firebase)
    ├-- FirebaseAuth (FirebaseAuth)
    ├-- Firestore (Firestore)
    └-- RealtimeDatabase (RealtimeDatabase)
```

<a name="platform-specific-notes"></a>

## <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> Platform-Specific Notes

### Android
- Download Android export template and enable gradle build from export settings
- Log into the [Firebase Console](https://console.firebase.google.com/)
   - Create a Firebase project and register your Android app
		- Use same unique ID when exporting Godot app
   - Enable all necessary Firebase features (Email Auth, Google Auth, Firestore, Realtime Database, etc.) that you plan to use
   - Download `google-services.json` and place it in your project's `android/build/` directory prior to export
		- If you use the Realtime Database, create the database first and download the file afterwards, so that it contains the database URL (`firebase_url`)
   - For Google Sign-In, which uses Credential Manager and needs Google Play services on the device:
		- Enable the Google provider under Authentication > Sign-in method
		- Add the SHA-1 fingerprint of every key that signs your app (the debug keystore, your upload key and, with Play App Signing, the app signing key) in Project settings > Your apps. Without the fingerprint of the key that signed the installed build, the user can choose an account, but the call then fails with `cancelled`, usually with the message `[16] Account reauth failed.`
		- Download `google-services.json` after these steps, so that it contains the web client ID (`default_web_client_id`). Without it, `sign_in_with_google()`, `link_anonymous_with_google()` and `reauthenticate_with_google()` fail with `Google Sign-In not initialized.`, and `is_provider_available("google.com")` returns `false`
- The library behind Google Sign-In adds two permissions to your app, `USE_BIOMETRIC` and `USE_FINGERPRINT`, even if you don't use Google Sign-In. Android grants them without asking the user
   - Only password managers need them. If your game doesn't use them itself, you can remove them: return `<uses-permission android:name="android.permission.USE_BIOMETRIC" tools:node="remove" />`, and the same for `USE_FINGERPRINT`, from `_get_android_manifest_element_contents()` of an `EditorExportPlugin` whose `_supports_platform()` returns `true` for Android
- **Troubleshooting:**
- Logs: `adb logcat | grep 'godot'` (Linux), `adb.exe logcat | select-string "godot"` (Windows)
- You may find the following resources helpful:
	- https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
	- https://developer.android.com/tools/adb
	- https://developer.android.com/studio/debug
	- https://developer.android.com/courses

### iOS
- Follow instructions on [Exporting for iOS](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html)
- Log into the [Firebase Console](https://console.firebase.google.com/)
   - Create a Firebase project (or use existing project with Android app) and register your iOS app
   - Enable all necessary Firebase features (Auth, Firestore, Realtime Database, etc.) that you plan to use
   - Download `GoogleService-Info.plist` and add it to your exported Xcode project
		- If you use the Realtime Database, create the database first and download the file afterwards, so that it contains `DATABASE_URL`. Without it, `RealtimeDatabase` operations fail with an error.
   - For Google Sign-In:
		- Enable the Google provider under Authentication > Sign-in method, then download `GoogleService-Info.plist` again, so that it contains `CLIENT_ID` and `REVERSED_CLIENT_ID`. The plugin signs in with `CLIENT_ID` unless your `Info.plist` sets `GIDClientID`
		- Register `REVERSED_CLIENT_ID` as a URL scheme of your app, for example in the iOS export preset's Application > Additional Plist Content: `<key>CFBundleURLTypes</key><array><dict><key>CFBundleURLSchemes</key><array><string>com.googleusercontent.apps.YOUR-CLIENT-ID</string></array></dict></array>`
		- Without these, `sign_in_with_google()`, `link_anonymous_with_google()` and `reauthenticate_with_google()` fail with `Google Sign-In not initialized.`, `is_provider_available("google.com")` returns `false`, and the Xcode log gives the reason
- View Xcode logs while running the game for troubleshooting.
- See [Godot iOS Export Troubleshooting](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html#troubleshooting).

<br>

<a name="links"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="24"> Links

- [Asset Store Entry](https://store.godotengine.org/asset/cengiz/firebase-plugin)

<br>

<a name="all-plugins"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="24"> All Plugins

| ✦ | Plugin | Android | iOS | Latest Release | Downloads | Stars |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-admob/main/addon/src/main/icon.png" width="20"> | [Admob](https://github.com/godot-mobile-plugins/godot-admob) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-admob/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-admob?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-admob?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-admob/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-admob/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-admob/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-admob?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-connection-state/main/addon/src/main/icon.png" width="20"> | [Connection State](https://github.com/godot-mobile-plugins/godot-connection-state) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-connection-state/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-connection-state?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-connection-state?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-connection-state/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-connection-state/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-connection-state/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-connection-state?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-deeplink/main/addon/src/main/icon.png" width="20"> | [Deeplink](https://github.com/godot-mobile-plugins/godot-deeplink) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-deeplink/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-deeplink?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-deeplink?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-deeplink/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-deeplink/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-deeplink/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-deeplink?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="20"> | [Firebase](https://github.com/godot-mobile-plugins/godot-firebase) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-firebase/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-firebase?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-firebase?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-firebase/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-firebase/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-firebase/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-firebase?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-inapp-review/main/addon/src/main/icon.png" width="20"> | [In-App Review](https://github.com/godot-mobile-plugins/godot-inapp-review) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-inapp-review/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-inapp-review?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-inapp-review?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-inapp-review/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-inapp-review/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-inapp-review/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-inapp-review?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-native-camera/main/addon/src/main/icon.png" width="20"> | [Native Camera](https://github.com/godot-mobile-plugins/godot-native-camera) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-native-camera/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-native-camera?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-native-camera?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-native-camera/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-native-camera/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-native-camera/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-native-camera?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-notification-scheduler/main/addon/src/main/icon.png" width="20"> | [Notification Scheduler](https://github.com/godot-mobile-plugins/godot-notification-scheduler) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-notification-scheduler/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-notification-scheduler?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-notification-scheduler?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-notification-scheduler/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-notification-scheduler/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-notification-scheduler/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-notification-scheduler?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-oauth2/main/addon/src/main/icon.png" width="20"> | [OAuth 2.0](https://github.com/godot-mobile-plugins/godot-oauth2) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-oauth2/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-oauth2?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-oauth2?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-oauth2/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-oauth2/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-oauth2/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-oauth2?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-qr/main/addon/src/main/icon.png" width="20"> | [QR](https://github.com/godot-mobile-plugins/godot-qr) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-qr/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-qr?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-qr?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-qr/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-qr/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-qr/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-qr?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-share/main/addon/src/main/icon.png" width="20"> | [Share](https://github.com/godot-mobile-plugins/godot-share) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-share/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-share?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-share?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-share/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-share/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-share/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-share?style=plastic&label=%20" /></a> |
| <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-vision/main/addon/src/main/icon.png" width="20"> | [Vision](https://github.com/godot-mobile-plugins/godot-vision) | ✅ | ✅ | <a href="https://github.com/godot-mobile-plugins/godot-vision/releases"><img src="https://img.shields.io/github/release-date/godot-mobile-plugins/godot-vision?label=%20" /><img src="https://img.shields.io/github/v/release/godot-mobile-plugins/godot-vision?label=%20" hspace="4" /></a> | <a href="#"><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-vision/latest/total?label=latest" /><img src="https://img.shields.io/github/downloads/godot-mobile-plugins/godot-vision/total?label=total" hspace="4" /></a> | <a href="https://github.com/godot-mobile-plugins/godot-vision/stargazers"><img src="https://img.shields.io/github/stars/godot-mobile-plugins/godot-vision?style=plastic&label=%20" /></a> |

<br>

<a name="credits"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="24"> Credits

Developed by [Godot Firebase Team](https://github.com/orgs/godot-mobile-plugins/teams/firebase-team)

Based on [Godot Mobile Plugin Template v9](https://github.com/godot-mobile-plugins/godot-plugin-template/tree/v9)

Original repository: [Godot Firebase Plugin](https://github.com/godot-mobile-plugins/godot-firebase)

<br>

<a name="contributing"></a>

# <img src="https://raw.githubusercontent.com/godot-mobile-plugins/godot-firebase/main/addon/src/main/icon.png" width="24"> Contributing

Contributions are welcome. Please see the [contributing guide](https://github.com/godot-mobile-plugins/godot-firebase?tab=contributing-ov-file) in the repository for details.

<br>

# 💖 Support the Project

If this plugin has helped you, consider supporting its development! Every bit of support helps keep the plugin updated and bug-free.

| ✦ | Ways to Help | How to do it |
| :--- | :--- | :--- |
|✨⭐| **Spread the Word** | [Star this repo](https://github.com/godot-mobile-plugins/godot-firebase/stargazers) to help others find it. |
|💡✨| **Give Feedback** | [Open an issue](https://github.com/godot-mobile-plugins/godot-firebase/issues) or [suggest a feature](https://github.com/godot-mobile-plugins/godot-firebase/issues/new). |
|🧩| **Contribute** | [Submit a PR](https://github.com/godot-mobile-plugins/godot-firebase?tab=contributing-ov-file) to help improve the codebase. |
|❤️| **Buy a Coffee** | Support the maintainers on GitHub Sponsors or other platforms. |

## ⭐ Star History

[![Star History Chart](https://api.star-history.com/svg?repos=godot-mobile-plugins/godot-firebase&type=date&theme=dark&legend=top-left)](https://www.star-history.com/?repos=godot-mobile-plugins%2Fgodot-firebase&type=date&theme=dark&legend=top-left)
