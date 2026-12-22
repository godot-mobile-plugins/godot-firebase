//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Failure of a Realtime Database operation, backed by the Godot Dictionary that GDScript's
/// RealtimeDatabaseError wraps (keys: path, error).
@interface RealtimeDatabaseError : NSObject

- (instancetype)initWithPath:(NSString *)path error:(NSString *)error NS_DESIGNATED_INITIALIZER;

- (instancetype)init;

@property(nonatomic, copy) NSString *path;
@property(nonatomic, copy) NSString *error;

/// Returns the backing Godot Dictionary.
- (void *)getRawData;

@end

NS_ASSUME_NONNULL_END
