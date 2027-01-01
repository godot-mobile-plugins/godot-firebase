#
# © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#

## Failure of a [FirebaseAuth] call, as reported by [signal FirebaseAuth.auth_error].
class_name FirebaseAuthError extends RefCounted

const OPERATION_PROPERTY := &"operation"
const CODE_PROPERTY := &"code"
const MESSAGE_PROPERTY := &"message"

# The codes, the same on Android and iOS. Any other failure reports UNKNOWN.

## The user closed the account picker. On Android, Google reports some setup mistakes the same way, e.g. a
## missing or wrong SHA-1 fingerprint.
const CANCELLED := "cancelled"
## The device has no Google account to sign in with (Android only).
const NO_CREDENTIAL := "no_credential"
## The device can't show the account picker (Android only).
const UNAVAILABLE := "unavailable"
## Google sign-in isn't set up, e.g. the web client ID (Android) or the client ID or its URL scheme (iOS) is missing.
const NOT_CONFIGURED := "not_configured"
## Firebase couldn't be reached, e.g. without internet or after a timeout. On Android, a connection that is
## refused or breaks off reports [constant UNKNOWN] instead.
const NETWORK := "network"
## Too many requests from this device, or the project's quota is used up. On iOS, too many password reset
## emails report [constant UNKNOWN].
const TOO_MANY_REQUESTS := "too_many_requests"
## The Google account belongs to another Firebase user.
const CREDENTIAL_ALREADY_IN_USE := "credential_already_in_use"
const EMAIL_ALREADY_IN_USE := "email_already_in_use"
const ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL := "account_exists_with_different_credential"
## The call needs a recent sign-in, e.g. deleting the user.
const REQUIRES_RECENT_LOGIN := "requires_recent_login"
## The credential isn't the signed-in user's, or the signed-in user changed before the call ended.
const USER_MISMATCH := "user_mismatch"
## The sign-in provider, or creating or deleting accounts, is turned off in the Firebase console.
const OPERATION_NOT_ALLOWED := "operation_not_allowed"
## Malformed or expired. With email enumeration protection on, also a wrong password or an unknown email address.
const INVALID_CREDENTIAL := "invalid_credential"
## Empty or malformed.
const INVALID_EMAIL := "invalid_email"
## The password is empty, or it is wrong. The latter only without email enumeration protection; see
## [constant INVALID_CREDENTIAL].
const WRONG_PASSWORD := "wrong_password"
## The new account's password is empty or too weak.
const WEAK_PASSWORD := "weak_password"
const USER_DISABLED := "user_disabled"
## The signed-in user no longer exists, or no account has the email address. The latter only without email
## enumeration protection; see [constant INVALID_CREDENTIAL]. On Android, a re-authentication also reports it for a
## Google account that was unlinked from the user elsewhere. On iOS, it reports a user who no longer exists as
## [constant USER_MISMATCH].
const USER_NOT_FOUND := "user_not_found"
const USER_TOKEN_EXPIRED := "user_token_expired"
## The call needs a signed-in user, who stays signed in until it ends.
const NO_USER := "no_user"
## Only an anonymous user can be linked.
const NOT_ANONYMOUS := "not_anonymous"
## An anonymous sign-in needs nobody signed in.
const ALREADY_SIGNED_IN := "already_signed_in"
## [method FirebaseAuth.sign_in_with_pending_credential] found no credential kept, or one kept for another
## user.
const NO_PENDING_CREDENTIAL := "no_pending_credential"
const UNKNOWN := "unknown"

var _data: Dictionary


func _init(a_data: Dictionary = {}):
	_data = a_data


## Name of the [FirebaseAuth] method that failed, such as [code]sign_in_with_google[/code].
func get_operation() -> String:
	return _data[OPERATION_PROPERTY] if _data.has(OPERATION_PROPERTY) else ""


## One of the code constants of this class.
func get_code() -> String:
	return _data[CODE_PROPERTY] if _data.has(CODE_PROPERTY) else ""


## The native error's own text, for logs: its wording differs between platforms and SDK versions.
func get_message() -> String:
	return _data[MESSAGE_PROPERTY] if _data.has(MESSAGE_PROPERTY) else ""


func get_raw_data() -> Dictionary:
	return _data
