//
// © 2026-present Firebase Team https://github.com/firebase-team
//

#ifndef SignalEmitting_h
#define SignalEmitting_h

#import <Foundation/Foundation.h>

@class GodotFirebaseUser;
@class FirestoreDocument;
@class FirestoreError;
@class FirestoreResult;

/// ObjC protocol that mirrors every signal-emission method on
/// FirebasePluginSignalEmitter.  Authentication.swift and Firestore.swift
/// depend only on this protocol, so tests can substitute lightweight mocks
/// without needing a live FirebasePlugin Godot object.
NS_ASSUME_NONNULL_BEGIN

@protocol SignalEmitting <NSObject>

// Authentication signals
- (void)emitAuthSuccess:(GodotFirebaseUser *)user;
- (void)emitAuthFailure:(NSString *)error;
- (void)emitLinkSuccess:(GodotFirebaseUser *)user;
- (void)emitLinkFailure:(NSString *)error;
- (void)emitSignOutSuccess:(BOOL)success;
- (void)emitPasswordResetSent:(BOOL)success;
- (void)emitEmailVerificationSent:(BOOL)success;
- (void)emitUserDeleted:(BOOL)success;
// Goes out before a failed call's own failure signals; operation is the GDScript method name.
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

// Query signals; each payload also carries the caller's request id.
- (void)emitQueryCompleted:(NSString *)requestId
					result:(FirestoreResult *)result NS_SWIFT_NAME(emitQueryCompleted(_:result:));
- (void)emitCountCompleted:(NSString *)requestId
				collection:(NSString *)collection
					 count:(int64_t)count NS_SWIFT_NAME(emitCountCompleted(_:collection:count:));
- (void)emitQueryFailed:(NSString *)requestId error:(FirestoreError *)error NS_SWIFT_NAME(emitQueryFailed(_:error:));

@end

NS_ASSUME_NONNULL_END

#endif /* SignalEmitting_h */
