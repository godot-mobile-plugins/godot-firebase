//
// © 2026-present Firebase Team https://github.com/firebase-team
//

#import <Foundation/Foundation.h>

#import "DatabaseSignalEmitting.h"
#import "GodotFirebaseUser.h"
#import "SignalEmitting.h"

NS_ASSUME_NONNULL_BEGIN

/// Concrete signal emitter that forwards every Firebase auth event to the
/// Godot engine via FirebasePlugin::emit_signal.
/// Conforms to SignalEmitting so Authentication.swift can hold only
/// a protocol reference, enabling mock substitution in unit tests.
///
/// NOTE: getAuthSignals / getAuthSignalsCount return the Godot C++ MethodInfo
/// type and are therefore declared only as a private class extension inside
/// FirebasePluginSignalEmitter.mm, which is compiled as Objective-C++.
/// They must never appear here because this header is pulled into the Swift
/// bridging header, where C++ types are not available.
@interface FirebasePluginSignalEmitter : NSObject <SignalEmitting, DatabaseSignalEmitting>

- (instancetype)initWithPlugin:(void *)plugin;

// Authentication signals
- (void)emitAuthSuccess:(GodotFirebaseUser *)user;
- (void)emitAuthFailure:(NSString *)error;
- (void)emitLinkSuccess:(GodotFirebaseUser *)user;
- (void)emitLinkFailure:(NSString *)error;
- (void)emitSignOutSuccess:(BOOL)success;
- (void)emitPasswordResetSent:(BOOL)success;
- (void)emitEmailVerificationSent:(BOOL)success;
- (void)emitUserDeleted:(BOOL)success;
- (void)emitAuthError:(NSString *)operation
				 code:(NSString *)code
			  message:(NSString *)message NS_SWIFT_NAME(emitAuthError(_:code:message:));
- (void)emitReauthenticateSuccess:(GodotFirebaseUser *)user;
- (void)emitReauthenticateFailure:(NSString *)error;

// Firestore signals
- (void)emitDocumentWritten:(FirestoreDocument *)document;
- (void)emitDocumentWriteFailed:(FirestoreError *)error;
- (void)emitDocumentUpdated:(FirestoreDocument *)document;
- (void)emitDocumentUpdateFailed:(FirestoreError *)error;
- (void)emitDocumentDeleted:(FirestoreDocument *)document;
- (void)emitDocumentDeleteFailed:(FirestoreError *)error;
- (void)emitDocumentChanged:(FirestoreDocument *)result;
- (void)emitDocumentQueryCompleted:(FirestoreDocument *)result;
- (void)emitDocumentQueryFailed:(FirestoreError *)error;
- (void)emitCollectionQueryCompleted:(FirestoreResult *)result;
- (void)emitCollectionQueryFailed:(FirestoreError *)error;

// Query signals
- (void)emitQueryCompleted:(NSString *)requestId result:(FirestoreResult *)result;
- (void)emitCountCompleted:(NSString *)requestId collection:(NSString *)collection count:(int64_t)count;
- (void)emitQueryFailed:(NSString *)requestId error:(FirestoreError *)error;

// Realtime Database signals
- (void)emitDatabaseValueWritten:(RealtimeDatabaseSnapshot *)snapshot;
- (void)emitDatabaseWriteFailed:(RealtimeDatabaseError *)error;
- (void)emitDatabaseChildrenUpdated:(RealtimeDatabaseSnapshot *)snapshot;
- (void)emitDatabaseUpdateFailed:(RealtimeDatabaseError *)error;
- (void)emitDatabaseValueRemoved:(RealtimeDatabaseSnapshot *)snapshot;
- (void)emitDatabaseRemoveFailed:(RealtimeDatabaseError *)error;
- (void)emitDatabaseValueQueryCompleted:(RealtimeDatabaseSnapshot *)snapshot;
- (void)emitDatabaseValueQueryFailed:(RealtimeDatabaseError *)error;
- (void)emitDatabaseValueChanged:(RealtimeDatabaseSnapshot *)snapshot;
- (void)emitDatabaseTrackingFailed:(RealtimeDatabaseError *)error;

@end

NS_ASSUME_NONNULL_END
