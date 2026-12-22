//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

#ifndef VariantConversion_h
#define VariantConversion_h

#import <Foundation/Foundation.h>

#include "core/variant/array.h"
#include "core/variant/dictionary.h"
#include "core/variant/variant.h"

// Variant ↔ NSObject conversion shared by the Objective-C++ model classes.
// Only include this header from .mm files: it uses Godot C++ types.

/// Recursively converts a Godot Variant to an NSObject that the Firebase SDKs accept:
///   String               → NSString
///   int                  → NSNumber (longLong)
///   float                → NSNumber (double)
///   bool                 → NSNumber (BOOL)
///   Dictionary           → NSDictionary<NSString *, id> (recursive)
///   Array / packed array → NSArray (recursive)
///   nil / other          → NSNull
static inline id GFBVariantToNSObject(const Variant &v) {
	switch (v.get_type()) {
		case Variant::STRING:
		case Variant::STRING_NAME:
			return [NSString stringWithUTF8String:((String)v).utf8().get_data()];

		case Variant::INT:
			return [NSNumber numberWithLongLong:(int64_t)v];

		case Variant::FLOAT:
			return [NSNumber numberWithDouble:(double)v];

		case Variant::BOOL:
			return [NSNumber numberWithBool:(bool)v];

		case Variant::DICTIONARY: {
			Dictionary dict = v;
			Array keys = dict.keys();
			NSMutableDictionary *result = [NSMutableDictionary dictionaryWithCapacity:keys.size()];
			for (int i = 0; i < keys.size(); i++) {
				NSString *key = [NSString stringWithUTF8String:((String)keys[i]).utf8().get_data()];
				result[key] = GFBVariantToNSObject(dict[keys[i]]);
			}
			return result;
		}

		case Variant::ARRAY:
		case Variant::PACKED_INT32_ARRAY:
		case Variant::PACKED_INT64_ARRAY:
		case Variant::PACKED_FLOAT32_ARRAY:
		case Variant::PACKED_FLOAT64_ARRAY:
		case Variant::PACKED_STRING_ARRAY: {
			Array arr = v;
			NSMutableArray *result = [NSMutableArray arrayWithCapacity:arr.size()];
			for (int i = 0; i < arr.size(); i++) {
				[result addObject:GFBVariantToNSObject(arr[i])];
			}
			return result;
		}

		default:
			return [NSNull null];
	}
}

/// Recursively converts an NSObject (NSDictionary, NSArray, NSString, NSNumber, NSNull) to a
/// Godot Variant.
static inline Variant GFBNSObjectToVariant(id obj) {
	if (!obj || obj == [NSNull null]) {
		return Variant();
	}

	if ([obj isKindOfClass:[NSString class]]) {
		return String::utf8([(NSString *)obj UTF8String]);
	}

	if ([obj isKindOfClass:[NSNumber class]]) {
		NSNumber *n = (NSNumber *)obj;
		// BOOL is encoded as 'c' (char) on Apple platforms.
		if (strcmp([n objCType], @encode(BOOL)) == 0) {
			return (bool)[n boolValue];
		}
		if (strcmp([n objCType], @encode(double)) == 0 || strcmp([n objCType], @encode(float)) == 0) {
			return (double)[n doubleValue];
		}
		return (int64_t)[n longLongValue];
	}

	if ([obj isKindOfClass:[NSDictionary class]]) {
		Dictionary dict;
		NSDictionary *nsDict = (NSDictionary *)obj;
		for (id key in nsDict) {
			dict[String::utf8([[key description] UTF8String])] = GFBNSObjectToVariant(nsDict[key]);
		}
		return dict;
	}

	if ([obj isKindOfClass:[NSArray class]]) {
		Array arr;
		for (id item in (NSArray *)obj) {
			arr.append(GFBNSObjectToVariant(item));
		}
		return arr;
	}

	return Variant();
}

#endif /* VariantConversion_h */
