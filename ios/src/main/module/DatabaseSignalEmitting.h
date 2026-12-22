//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

#ifndef DatabaseSignalEmitting_h
#define DatabaseSignalEmitting_h

#import <Foundation/Foundation.h>

@class RealtimeDatabaseSnapshot;
@class RealtimeDatabaseError;

NS_ASSUME_NONNULL_BEGIN

/// Realtime Database signal emission. RealtimeDatabase.swift depends only on this protocol, so
/// tests can substitute a mock without a live FirebasePlugin Godot object.
@protocol DatabaseSignalEmitting <NSObject>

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

#endif /* DatabaseSignalEmitting_h */
