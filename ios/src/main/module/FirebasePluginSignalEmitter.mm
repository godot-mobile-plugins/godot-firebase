//
// © 2026-present Firebase Team https://github.com/firebase-team
//

#import "FirebasePluginSignalEmitter.h"

// Full model headers — required here because the emit methods call getRawData
// on concrete instances.  SignalEmitting.h only forward-declares these classes,
// which is insufficient for message sends.
#import "FirestoreDocument.h"
#import "FirestoreError.h"
#import "FirestoreResult.h"
#import "RealtimeDatabaseError.h"
#import "RealtimeDatabaseSnapshot.h"

#import "firebase_plugin.h"

// Shared Firestore signal name constants (also used by firebase_plugin.mm).
#include "FirestoreSignals.h"
#include "RealtimeDatabaseSignals.h"

// ---------------------------------------------------------------------------

@interface FirebasePluginSignalEmitter ()
@property(nonatomic, assign) FirebasePlugin *plugin;
@end

// ---------------------------------------------------------------------------

@implementation FirebasePluginSignalEmitter

const String SIGNAL_AUTH_SUCCESS = "auth_success";
const String SIGNAL_AUTH_FAILURE = "auth_failure";
const String SIGNAL_LINK_SUCCESS = "link_with_google_success";
const String SIGNAL_LINK_FAILURE = "link_with_google_failure";
const String SIGNAL_SIGN_OUT_SUCCESS = "sign_out_success";
const String SIGNAL_PASSWORD_RESET_SENT = "password_reset_sent";
const String SIGNAL_EMAIL_VERIFICATION_SENT = "email_verification_sent";
const String SIGNAL_USER_DELETED = "user_deleted";
const String SIGNAL_AUTH_ERROR = "auth_error";
const String SIGNAL_REAUTHENTICATE_SUCCESS = "reauthenticate_success";
const String SIGNAL_REAUTHENTICATE_FAILURE = "reauthenticate_failure";

static const MethodInfo AUTH_SIGNALS[] = { MethodInfo(SIGNAL_AUTH_SUCCESS, PropertyInfo(Variant::DICTIONARY, "a_user")),
	MethodInfo(SIGNAL_AUTH_FAILURE, PropertyInfo(Variant::STRING, "a_error")),
	MethodInfo(SIGNAL_LINK_SUCCESS, PropertyInfo(Variant::DICTIONARY, "a_user")),
	MethodInfo(SIGNAL_LINK_FAILURE, PropertyInfo(Variant::STRING, "a_error")),
	MethodInfo(SIGNAL_SIGN_OUT_SUCCESS, PropertyInfo(Variant::BOOL, "a_success")),
	MethodInfo(SIGNAL_PASSWORD_RESET_SENT, PropertyInfo(Variant::BOOL, "a_success")),
	MethodInfo(SIGNAL_EMAIL_VERIFICATION_SENT, PropertyInfo(Variant::BOOL, "a_success")),
	MethodInfo(SIGNAL_USER_DELETED, PropertyInfo(Variant::BOOL, "a_success")),
	MethodInfo(SIGNAL_AUTH_ERROR, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_REAUTHENTICATE_SUCCESS, PropertyInfo(Variant::DICTIONARY, "a_user")),
	MethodInfo(SIGNAL_REAUTHENTICATE_FAILURE, PropertyInfo(Variant::STRING, "a_error")) };

// Keys of the auth_error payload, read by FirebaseAuthError.gd.
static const String AUTH_ERROR_OPERATION_PROPERTY = "operation";
static const String AUTH_ERROR_CODE_PROPERTY = "code";
static const String AUTH_ERROR_MESSAGE_PROPERTY = "message";

static const MethodInfo FIRESTORE_SIGNALS[] = { MethodInfo(SIGNAL_DOCUMENT_WRITTEN,
														PropertyInfo(Variant::DICTIONARY, "a_document")),
	MethodInfo(SIGNAL_DOCUMENT_WRITE_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_DOCUMENT_UPDATED, PropertyInfo(Variant::DICTIONARY, "a_document")),
	MethodInfo(SIGNAL_DOCUMENT_UPDATE_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_DOCUMENT_DELETED, PropertyInfo(Variant::DICTIONARY, "a_document")),
	MethodInfo(SIGNAL_DOCUMENT_DELETE_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_DOCUMENT_CHANGED, PropertyInfo(Variant::DICTIONARY, "a_document")),
	MethodInfo(SIGNAL_DOCUMENT_QUERY_COMPLETED, PropertyInfo(Variant::DICTIONARY, "a_document")),
	MethodInfo(SIGNAL_DOCUMENT_QUERY_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_COLLECTION_QUERY_COMPLETED, PropertyInfo(Variant::DICTIONARY, "a_result")),
	MethodInfo(SIGNAL_COLLECTION_QUERY_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_QUERY_COMPLETED, PropertyInfo(Variant::DICTIONARY, "a_result")),
	MethodInfo(SIGNAL_COUNT_COMPLETED, PropertyInfo(Variant::DICTIONARY, "a_result")),
	MethodInfo(SIGNAL_QUERY_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")) };

// Extra keys of the run_query / run_count payloads.
static const String QUERY_REQUEST_ID_PROPERTY = "request_id";
static const String QUERY_COLLECTION_PROPERTY = "collection";
static const String QUERY_COUNT_PROPERTY = "count";

static const MethodInfo DATABASE_SIGNALS[] = { MethodInfo(SIGNAL_DATABASE_VALUE_WRITTEN,
													   PropertyInfo(Variant::DICTIONARY, "a_snapshot")),
	MethodInfo(SIGNAL_DATABASE_WRITE_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_DATABASE_CHILDREN_UPDATED, PropertyInfo(Variant::DICTIONARY, "a_snapshot")),
	MethodInfo(SIGNAL_DATABASE_UPDATE_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_DATABASE_VALUE_REMOVED, PropertyInfo(Variant::DICTIONARY, "a_snapshot")),
	MethodInfo(SIGNAL_DATABASE_REMOVE_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_DATABASE_VALUE_QUERY_COMPLETED, PropertyInfo(Variant::DICTIONARY, "a_snapshot")),
	MethodInfo(SIGNAL_DATABASE_VALUE_QUERY_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")),
	MethodInfo(SIGNAL_DATABASE_VALUE_CHANGED, PropertyInfo(Variant::DICTIONARY, "a_snapshot")),
	MethodInfo(SIGNAL_DATABASE_TRACKING_FAILED, PropertyInfo(Variant::DICTIONARY, "a_error")) };

- (instancetype)initWithPlugin:(void *)plugin {
	self = [super init];
	if (self) {
		_plugin = (FirebasePlugin *)plugin;
	}
	return self;
}

// ---------------------------------------------------------------------------
// Authentication signals
// ---------------------------------------------------------------------------

- (void)emitAuthSuccess:(GodotFirebaseUser *)user {
	self.plugin->emit_signal(SIGNAL_AUTH_SUCCESS, *(Dictionary *)[user getRawData]);
}

- (void)emitAuthFailure:(NSString *)error {
	self.plugin->emit_signal(SIGNAL_AUTH_FAILURE, String::utf8([error UTF8String]));
}

- (void)emitLinkSuccess:(GodotFirebaseUser *)user {
	self.plugin->emit_signal(SIGNAL_LINK_SUCCESS, *(Dictionary *)[user getRawData]);
}

- (void)emitLinkFailure:(NSString *)error {
	self.plugin->emit_signal(SIGNAL_LINK_FAILURE, String::utf8([error UTF8String]));
}

- (void)emitSignOutSuccess:(BOOL)success {
	self.plugin->emit_signal(SIGNAL_SIGN_OUT_SUCCESS, (bool)success);
}

- (void)emitPasswordResetSent:(BOOL)success {
	self.plugin->emit_signal(SIGNAL_PASSWORD_RESET_SENT, (bool)success);
}

- (void)emitEmailVerificationSent:(BOOL)success {
	self.plugin->emit_signal(SIGNAL_EMAIL_VERIFICATION_SENT, (bool)success);
}

- (void)emitUserDeleted:(BOOL)success {
	self.plugin->emit_signal(SIGNAL_USER_DELETED, (bool)success);
}

- (void)emitAuthError:(NSString *)operation code:(NSString *)code message:(NSString *)message {
	Dictionary data;
	data[AUTH_ERROR_OPERATION_PROPERTY] = String::utf8([operation UTF8String]);
	data[AUTH_ERROR_CODE_PROPERTY] = String::utf8([code UTF8String]);
	data[AUTH_ERROR_MESSAGE_PROPERTY] = String::utf8([message UTF8String]);
	self.plugin->emit_signal(SIGNAL_AUTH_ERROR, data);
}

- (void)emitReauthenticateSuccess:(GodotFirebaseUser *)user {
	self.plugin->emit_signal(SIGNAL_REAUTHENTICATE_SUCCESS, *(Dictionary *)[user getRawData]);
}

- (void)emitReauthenticateFailure:(NSString *)error {
	self.plugin->emit_signal(SIGNAL_REAUTHENTICATE_FAILURE, String::utf8([error UTF8String]));
}

+ (const MethodInfo *)getAuthSignals {
	return AUTH_SIGNALS;
}

+ (int)getAuthSignalsCount {
	return sizeof(AUTH_SIGNALS) / sizeof(MethodInfo);
}

// ---------------------------------------------------------------------------
// Firestore signals
// ---------------------------------------------------------------------------

- (void)emitDocumentWritten:(FirestoreDocument *)document {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_WRITTEN, *(Dictionary *)[document getRawData]);
}

- (void)emitDocumentWriteFailed:(FirestoreError *)error {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_WRITE_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitDocumentUpdated:(FirestoreDocument *)document {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_UPDATED, *(Dictionary *)[document getRawData]);
}

- (void)emitDocumentUpdateFailed:(FirestoreError *)error {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_UPDATE_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitDocumentDeleted:(FirestoreDocument *)document {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_DELETED, *(Dictionary *)[document getRawData]);
}

- (void)emitDocumentDeleteFailed:(FirestoreError *)error {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_DELETE_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitDocumentChanged:(FirestoreDocument *)document {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_CHANGED, *(Dictionary *)[document getRawData]);
}

- (void)emitDocumentQueryCompleted:(FirestoreDocument *)document {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_QUERY_COMPLETED, *(Dictionary *)[document getRawData]);
}

- (void)emitDocumentQueryFailed:(FirestoreError *)error {
	self.plugin->emit_signal(SIGNAL_DOCUMENT_QUERY_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitCollectionQueryCompleted:(FirestoreResult *)result {
	self.plugin->emit_signal(SIGNAL_COLLECTION_QUERY_COMPLETED, *(Dictionary *)[result getRawData]);
}

- (void)emitCollectionQueryFailed:(FirestoreError *)error {
	self.plugin->emit_signal(SIGNAL_COLLECTION_QUERY_FAILED, *(Dictionary *)[error getRawData]);
}

// The payloads copy the model's data, so the model keeps no request id.
- (void)emitQueryCompleted:(NSString *)requestId result:(FirestoreResult *)result {
	Dictionary data = ((Dictionary *)[result getRawData])->duplicate();
	data[QUERY_REQUEST_ID_PROPERTY] = String::utf8([requestId UTF8String]);
	self.plugin->emit_signal(SIGNAL_QUERY_COMPLETED, data);
}

- (void)emitCountCompleted:(NSString *)requestId collection:(NSString *)collection count:(int64_t)count {
	Dictionary data;
	data[QUERY_REQUEST_ID_PROPERTY] = String::utf8([requestId UTF8String]);
	data[QUERY_COLLECTION_PROPERTY] = String::utf8([collection UTF8String]);
	data[QUERY_COUNT_PROPERTY] = count;
	self.plugin->emit_signal(SIGNAL_COUNT_COMPLETED, data);
}

- (void)emitQueryFailed:(NSString *)requestId error:(FirestoreError *)error {
	Dictionary data = ((Dictionary *)[error getRawData])->duplicate();
	data[QUERY_REQUEST_ID_PROPERTY] = String::utf8([requestId UTF8String]);
	self.plugin->emit_signal(SIGNAL_QUERY_FAILED, data);
}

+ (const MethodInfo *)getFirestoreSignals {
	return FIRESTORE_SIGNALS;
}

+ (int)getFirestoreSignalsCount {
	return sizeof(FIRESTORE_SIGNALS) / sizeof(MethodInfo);
}

// ---------------------------------------------------------------------------
// Realtime Database signals
// ---------------------------------------------------------------------------

- (void)emitDatabaseValueWritten:(RealtimeDatabaseSnapshot *)snapshot {
	self.plugin->emit_signal(SIGNAL_DATABASE_VALUE_WRITTEN, *(Dictionary *)[snapshot getRawData]);
}

- (void)emitDatabaseWriteFailed:(RealtimeDatabaseError *)error {
	self.plugin->emit_signal(SIGNAL_DATABASE_WRITE_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitDatabaseChildrenUpdated:(RealtimeDatabaseSnapshot *)snapshot {
	self.plugin->emit_signal(SIGNAL_DATABASE_CHILDREN_UPDATED, *(Dictionary *)[snapshot getRawData]);
}

- (void)emitDatabaseUpdateFailed:(RealtimeDatabaseError *)error {
	self.plugin->emit_signal(SIGNAL_DATABASE_UPDATE_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitDatabaseValueRemoved:(RealtimeDatabaseSnapshot *)snapshot {
	self.plugin->emit_signal(SIGNAL_DATABASE_VALUE_REMOVED, *(Dictionary *)[snapshot getRawData]);
}

- (void)emitDatabaseRemoveFailed:(RealtimeDatabaseError *)error {
	self.plugin->emit_signal(SIGNAL_DATABASE_REMOVE_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitDatabaseValueQueryCompleted:(RealtimeDatabaseSnapshot *)snapshot {
	self.plugin->emit_signal(SIGNAL_DATABASE_VALUE_QUERY_COMPLETED, *(Dictionary *)[snapshot getRawData]);
}

- (void)emitDatabaseValueQueryFailed:(RealtimeDatabaseError *)error {
	self.plugin->emit_signal(SIGNAL_DATABASE_VALUE_QUERY_FAILED, *(Dictionary *)[error getRawData]);
}

- (void)emitDatabaseValueChanged:(RealtimeDatabaseSnapshot *)snapshot {
	self.plugin->emit_signal(SIGNAL_DATABASE_VALUE_CHANGED, *(Dictionary *)[snapshot getRawData]);
}

- (void)emitDatabaseTrackingFailed:(RealtimeDatabaseError *)error {
	self.plugin->emit_signal(SIGNAL_DATABASE_TRACKING_FAILED, *(Dictionary *)[error getRawData]);
}

+ (const MethodInfo *)getDatabaseSignals {
	return DATABASE_SIGNALS;
}

+ (int)getDatabaseSignalsCount {
	return sizeof(DATABASE_SIGNALS) / sizeof(MethodInfo);
}

@end
