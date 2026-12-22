//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

#import "RealtimeDatabaseError.h"

#include "core/object/class_db.h"

static const String GFBPathProperty = "path";
static const String GFBErrorProperty = "error";

@interface RealtimeDatabaseError ()
@property(nonatomic, assign) Dictionary data;
@end

@implementation RealtimeDatabaseError

- (instancetype)initWithPath:(NSString *)path error:(NSString *)error {
	self = [super init];
	if (self) {
		_data = Dictionary();
		self.path = path;
		self.error = error;
	}
	return self;
}

- (instancetype)init {
	return [self initWithPath:@"" error:@""];
}

- (NSString *)path {
	return _data.has(GFBPathProperty)
			? [NSString stringWithUTF8String:((String)_data[GFBPathProperty]).utf8().get_data()]
			: @"";
}

- (void)setPath:(NSString *)path {
	_data[GFBPathProperty] = String::utf8([(path ?: @"") UTF8String]);
}

- (NSString *)error {
	return _data.has(GFBErrorProperty)
			? [NSString stringWithUTF8String:((String)_data[GFBErrorProperty]).utf8().get_data()]
			: @"";
}

- (void)setError:(NSString *)error {
	_data[GFBErrorProperty] = String::utf8([(error ?: @"") UTF8String]);
}

- (void *)getRawData {
	return (void *)&_data;
}

@end
