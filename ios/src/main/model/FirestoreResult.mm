//
// © 2026-present Firebase Team https://github.com/firebase-team
//

#import "FirestoreResult.h"

#import "FirestoreDocument.h"

#include "core/object/class_db.h"
#include "core/variant/array.h"

// ---------------------------------------------------------------------------
// Data key constants
// ---------------------------------------------------------------------------

static const String GFBCollectionProperty = "collection";
static const String GFBDocumentsProperty = "documents";
static const String GFBDocumentIdsProperty = "document_ids";

// ---------------------------------------------------------------------------

// The package-private initialiser that firebase_plugin.mm exposes the same way.
@interface FirestoreDocument ()
- (instancetype)initWithDictionary:(Dictionary)dictionary;
@end

@interface FirestoreResult ()
@property(nonatomic, assign) Dictionary data;
@end

@implementation FirestoreResult

- (instancetype)initWithCollection:(NSString *)collection documents:(nullable void *)documents {
	self = [super init];
	if (self) {
		_data = Dictionary();
		self.collection = collection;
		if (documents != nullptr) {
			_data[GFBDocumentsProperty] = *(Dictionary *)documents;
		}
	}
	return self;
}

- (instancetype)init {
	return [self initWithCollection:@"" documents:nullptr];
}

// ---------------------------------------------------------------------------
// Properties
// ---------------------------------------------------------------------------

- (NSString *)collection {
	return _data.has(GFBCollectionProperty)
			? [NSString stringWithUTF8String:((String)_data[GFBCollectionProperty]).utf8().get_data()]
			: @"";
}

- (void)setCollection:(NSString *)collection {
	if (collection != nil) {
		_data[GFBCollectionProperty] = String::utf8([collection UTF8String]);
	}
}

- (void *)documents {
	if (!_data.has(GFBDocumentsProperty)) {
		_data[GFBDocumentsProperty] = Dictionary();
	}
	return (void *)&_data[GFBDocumentsProperty];
}

- (void)setDocuments:(void *)documents {
	if (documents != nullptr) {
		_data[GFBDocumentsProperty] = *(Dictionary *)documents;
	}
}

- (void *)getRawData {
	return (void *)&_data;
}

// ---------------------------------------------------------------------------
// Swift / Firebase interop
// ---------------------------------------------------------------------------

- (void)populateDocuments:(NSDictionary<NSString *, id> *)dictionary {
	if (dictionary == nil) {
		return;
	}
	Dictionary documents;
	for (NSString *documentId in dictionary) {
		FirestoreDocument *document = [[FirestoreDocument alloc] initWithCollection:self.collection
																		 documentId:documentId
																	   documentData:nullptr];
		id fields = dictionary[documentId];
		if ([fields isKindOfClass:[NSDictionary class]]) {
			[document populateDocumentData:fields];
		}
		documents[String::utf8([documentId UTF8String])] = *(Dictionary *)[document getRawData];
	}
	_data[GFBDocumentsProperty] = documents;
}

- (nullable FirestoreDocument *)documentWithId:(NSString *)documentId {
	Dictionary documents = _data.get(GFBDocumentsProperty, Dictionary());
	Variant document = documents.get(String::utf8([documentId UTF8String]), Variant());
	if (document.get_type() != Variant::DICTIONARY) {
		return nil;
	}
	return [[FirestoreDocument alloc] initWithDictionary:(Dictionary)document];
}

// NSString compares two ids literally, as Firestore does, so this dictionary keeps every document.
// The ids are a PackedStringArray, as on Android, where the JNI bridge converts the String[] to one.
- (void)populateDocuments:(NSArray<NSDictionary<NSString *, id> *> *)documents
				  withIds:(NSArray<NSString *> *)documentIds {
	[self populateDocuments:[NSDictionary dictionaryWithObjects:documents forKeys:documentIds]];
	PackedStringArray ids;
	for (NSString *documentId in documentIds) {
		ids.push_back(String::utf8([documentId UTF8String]));
	}
	_data[GFBDocumentIdsProperty] = ids;
}

- (NSArray<NSString *> *)documentIds {
	NSMutableArray<NSString *> *ids = [NSMutableArray array];
	if (_data.has(GFBDocumentIdsProperty)) {
		PackedStringArray stored = _data[GFBDocumentIdsProperty];
		for (const String &documentId : stored) {
			[ids addObject:[NSString stringWithUTF8String:documentId.utf8().get_data()]];
		}
	}
	return ids;
}

@end
