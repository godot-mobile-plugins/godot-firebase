//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Value at a Realtime Database location, backed by the Godot Dictionary that GDScript's
/// RealtimeDatabaseSnapshot wraps (keys: path, key, value, exists).
///
/// Also carries requests from GDScript: set_value / push_value / update_children pass the
/// path and the value to write in this shape.
@interface RealtimeDatabaseSnapshot : NSObject

/// Builds a snapshot from Firebase values; `value` is converted to a Godot Variant
/// (NSDictionary → Dictionary, NSArray → Array, NSNumber → bool/int/float, NSString → String).
- (instancetype)initWithPath:(NSString *)path
						 key:(nullable NSString *)key
					   value:(nullable id)value
					  exists:(BOOL)exists NS_DESIGNATED_INITIALIZER;

- (instancetype)init;

@property(nonatomic, copy) NSString *path;
@property(nonatomic, copy) NSString *key;
@property(nonatomic, assign) BOOL exists;

/// The value converted for the Firebase SDK (Variant → NSObject), or nil when the value is null.
- (nullable id)valueAsObject;

/// Returns the backing Godot Dictionary.
- (void *)getRawData;

@end

NS_ASSUME_NONNULL_END
