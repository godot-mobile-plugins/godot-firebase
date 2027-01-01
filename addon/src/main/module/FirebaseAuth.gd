#
# © 2026-present https://github.com/firebase-team
#

@tool
@icon("../icon.png")
class_name FirebaseAuth extends FirebaseModule

signal auth_success(user: FirebaseUser)
signal auth_failure(error_message: String)
signal link_with_google_success(user: FirebaseUser)
signal link_with_google_failure(error_message: String)
signal sign_out_success(success: bool)
signal password_reset_sent(success: bool)
signal email_verification_sent(success: bool)
signal user_deleted(success: bool)
## Emitted for every failed call, before the call's own failure signals, with a code that is the same on
## Android and iOS.
signal auth_error(error: FirebaseAuthError)
## Emitted when [method reauthenticate_with_google] has signed the current user in again.
signal reauthenticate_success(user: FirebaseUser)
## Emitted when [method reauthenticate_with_google] fails; [signal auth_error] carries the code.
signal reauthenticate_failure(error_message: String)


func _connect_signals() -> void:
	if not _plugin_singleton:
		return
	_plugin_singleton.connect(String(auth_success.get_name()), _on_auth_success)
	_plugin_singleton.connect(String(auth_failure.get_name()), auth_failure.emit)
	_plugin_singleton.connect(String(link_with_google_success.get_name()), _on_link_with_google_success)
	_plugin_singleton.connect(String(link_with_google_failure.get_name()), link_with_google_failure.emit)
	_plugin_singleton.connect(String(sign_out_success.get_name()), sign_out_success.emit)
	_plugin_singleton.connect(String(password_reset_sent.get_name()), password_reset_sent.emit)
	_plugin_singleton.connect(String(email_verification_sent.get_name()), email_verification_sent.emit)
	_plugin_singleton.connect(String(user_deleted.get_name()), user_deleted.emit)
	_plugin_singleton.connect(String(auth_error.get_name()), _on_auth_error)
	_plugin_singleton.connect(String(reauthenticate_success.get_name()), _on_reauthenticate_success)
	_plugin_singleton.connect(String(reauthenticate_failure.get_name()), reauthenticate_failure.emit)


func create_user(email: String, password: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.create_user(email, password)


func link_anonymous_with_google() -> void:
	if _plugin_singleton:
		_plugin_singleton.link_anonymous_with_google()


func sign_in(email: String, password: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.sign_in(email, password)


func sign_in_with_google() -> void:
	if _plugin_singleton:
		_plugin_singleton.sign_in_with_google()


## Signs the current user in again with Google. Calls such as [method delete_current_user] fail with
## [constant FirebaseAuthError.REQUIRES_RECENT_LOGIN] once the last sign-in is some time ago. A Google account
## that isn't linked to the user fails with [constant FirebaseAuthError.USER_MISMATCH], and the user stays
## signed in. Android compares the chosen account with the one the app last loaded. If the user's Google
## account was unlinked or replaced elsewhere since then, a new one is refused the same way until the user
## signs in with [method sign_in_with_google], and the old one can fail with
## [constant FirebaseAuthError.USER_NOT_FOUND], which signs the user out. On Android, Firebase signs out a
## user it no longer accepts: nobody is signed in after [constant FirebaseAuthError.USER_NOT_FOUND],
## [constant FirebaseAuthError.USER_DISABLED] or [constant FirebaseAuthError.USER_TOKEN_EXPIRED]. On iOS, such
## a user stays signed in.
func reauthenticate_with_google() -> void:
	if _plugin_singleton:
		_plugin_singleton.reauthenticate_with_google()


## Whether a credential is kept for [method sign_in_with_pending_credential]. A link that fails with
## [constant FirebaseAuthError.CREDENTIAL_ALREADY_IN_USE] keeps the Google credential until it is used,
## [method sign_out] is called, or another Google sign-in, link or re-authentication starts. Only the user
## whose link was refused can use it: while another user is signed in, this returns [code]false[/code]. With
## nobody signed in it can be used too, so a game can delete the anonymous user before it switches.
func has_pending_credential() -> bool:
	var status := false
	if _plugin_singleton:
		status = _plugin_singleton.has_pending_credential()
	return status


## Signs in to the Firebase user that owns the Google account a link found in use, without showing the
## account picker again. While [method has_pending_credential] is [code]false[/code], [signal auth_error]
## reports [constant FirebaseAuthError.NO_PENDING_CREDENTIAL], then [signal auth_failure] follows.
func sign_in_with_pending_credential() -> void:
	if _plugin_singleton:
		_plugin_singleton.sign_in_with_pending_credential()


## Whether this app can sign in with the provider: [code]"google.com"[/code], [code]"password"[/code] or
## [code]"anonymous"[/code]. Google needs its client ID set up. A provider turned off in the Firebase
## console still fails with [constant FirebaseAuthError.OPERATION_NOT_ALLOWED].
func is_provider_available(provider_id: String) -> bool:
	var status := false
	if _plugin_singleton:
		status = _plugin_singleton.is_provider_available(provider_id)
	return status


func sign_in_anonymously() -> void:
	if _plugin_singleton:
		_plugin_singleton.sign_in_anonymously()


func is_signed_in() -> bool:
	var status := false
	if _plugin_singleton:
		status = _plugin_singleton.is_signed_in()
	return status


func sign_out() -> void:
	if _plugin_singleton:
		_plugin_singleton.sign_out()


func send_password_reset_email(email: String) -> void:
	if _plugin_singleton:
		_plugin_singleton.send_password_reset_email(email)


func send_verification_email() -> void:
	if _plugin_singleton:
		_plugin_singleton.send_verification_email()


func get_current_user() -> FirebaseUser:
	var __result
	if _plugin_singleton:
		__result = _plugin_singleton.get_current_user()
	return null if __result == null or __result.is_empty() else FirebaseUser.new(__result)


func delete_current_user() -> void:
	if _plugin_singleton:
		_plugin_singleton.delete_current_user()


func _on_auth_success(user_data: Dictionary) -> void:
	auth_success.emit(FirebaseUser.new(user_data))


func _on_link_with_google_success(user_data: Dictionary) -> void:
	link_with_google_success.emit(FirebaseUser.new(user_data))


func _on_auth_error(error_data: Dictionary) -> void:
	auth_error.emit(FirebaseAuthError.new(error_data))


func _on_reauthenticate_success(user_data: Dictionary) -> void:
	reauthenticate_success.emit(FirebaseUser.new(user_data))
