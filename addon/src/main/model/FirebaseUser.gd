#
# © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
#

## Profile of a Firebase user. A value the native plugin didn't send, or sent as null, reads as an
## empty string, [code]false[/code] or an empty array.
class_name FirebaseUser extends RefCounted

const USER_ID_PROPERTY := &"user_id"
const NAME_PROPERTY := &"name"
const EMAIL_PROPERTY := &"email"
const PHOTO_URL_PROPERTY := &"photo_url"
const IS_EMAIL_VERIFIED_PROPERTY := &"is_email_verified"
const IS_ANONYMOUS_PROPERTY := &"is_anonymous"
const PROVIDER_IDS_PROPERTY := &"provider_ids"

var _data: Dictionary


func _init(a_data: Dictionary = {}):
	_data = a_data


func get_user_id() -> String:
	return _get_string(USER_ID_PROPERTY)


func set_user_id(a_user_id: String) -> void:
	_data[USER_ID_PROPERTY] = a_user_id


func get_name() -> String:
	return _get_string(NAME_PROPERTY)


func set_name(a_name: String) -> void:
	_data[NAME_PROPERTY] = a_name


func get_email() -> String:
	return _get_string(EMAIL_PROPERTY)


func set_email(a_email: String) -> void:
	_data[EMAIL_PROPERTY] = a_email


func get_photo_url() -> String:
	return _get_string(PHOTO_URL_PROPERTY)


func set_photo_url(a_photo_url: String) -> void:
	_data[PHOTO_URL_PROPERTY] = a_photo_url


func get_is_email_verified() -> bool:
	return _get_bool(IS_EMAIL_VERIFIED_PROPERTY)


func set_is_email_verified(a_is_email_verified: bool) -> void:
	_data[IS_EMAIL_VERIFIED_PROPERTY] = a_is_email_verified


func get_is_anonymous() -> bool:
	return _get_bool(IS_ANONYMOUS_PROPERTY)


func set_is_anonymous(a_is_anonymous: bool) -> void:
	_data[IS_ANONYMOUS_PROPERTY] = a_is_anonymous


## IDs of the providers the user can sign in with, such as [code]google.com[/code] or
## [code]password[/code], sorted. Empty for an anonymous user.
func get_provider_ids() -> PackedStringArray:
	var __value: Variant = _data.get(PROVIDER_IDS_PROPERTY)
	if __value is PackedStringArray or __value is Array:
		return PackedStringArray(__value)
	return PackedStringArray()


func set_provider_ids(a_provider_ids: PackedStringArray) -> void:
	_data[PROVIDER_IDS_PROPERTY] = a_provider_ids


# Android sends null for a name, email or photo URL the user doesn't have.
func _get_string(a_key: StringName) -> String:
	var __value: Variant = _data.get(a_key)
	return __value if __value is String else ""


func _get_bool(a_key: StringName) -> bool:
	var __value: Variant = _data.get(a_key)
	return __value if __value is bool else false
