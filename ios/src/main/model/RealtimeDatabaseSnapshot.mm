//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

#import "RealtimeDatabaseSnapshot.h"

#import "VariantConversion.h"

#include "core/object/class_db.h"

static const String GFBPathProperty = "path";
static const String GFBKeyProperty = "key";
static const String GFBValueProperty = "value";
static const String GFBExistsProperty = "exists";

@interface RealtimeDatabaseSnapshot ()
@property(nonatomic, assign) Dictionary data;
@end

@implementation RealtimeDatabaseSnapshot

- (instancetype)initWithPath:(NSString *)path
						 key:(nullable NSString *)key
					   value:(nullable id)value
					  exists:(BOOL)exists {
	self = [super init];
	if (self) {
		_data = Dictionary();
		self.path = path;
		self.key = key ?: @"";
		_data[GFBValueProperty] = GFBNSObjectToVariant(value);
		self.exists = exists;
	}
	return self;
}

- (instancetype)initWithDictionary:(Dictionary)dictionary {
	self = [self initWithPath:@"" key:nil value:nil exists:NO];
	if (self) {
		_data = dictionary;
	}
	return self;
}

- (instancetype)init {
	return [self initWithPath:@"" key:nil value:nil exists:NO];
}

- (NSString *)path {
	return _data.has(GFBPathProperty)
			? [NSString stringWithUTF8String:((String)_data[GFBPathProperty]).utf8().get_data()]
			: @"";
}

- (void)setPath:(NSString *)path {
	_data[GFBPathProperty] = String::utf8([(path ?: @"") UTF8String]);
}

- (NSString *)key {
	return _data.has(GFBKeyProperty) ? [NSString stringWithUTF8String:((String)_data[GFBKeyProperty]).utf8().get_data()]
									 : @"";
}

- (void)setKey:(NSString *)key {
	_data[GFBKeyProperty] = String::utf8([(key ?: @"") UTF8String]);
}

- (BOOL)exists {
	return _data.has(GFBExistsProperty) ? (bool)_data[GFBExistsProperty] : NO;
}

- (void)setExists:(BOOL)exists {
	_data[GFBExistsProperty] = (bool)exists;
}

- (nullable id)valueAsObject {
	if (!_data.has(GFBValueProperty) || _data[GFBValueProperty].get_type() == Variant::NIL) {
		return nil;
	}
	return GFBVariantToNSObject(_data[GFBValueProperty]);
}

- (void *)getRawData {
	return (void *)&_data;
}

@end
