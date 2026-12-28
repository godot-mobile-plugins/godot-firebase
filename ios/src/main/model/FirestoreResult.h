//
// © 2026-present Firebase Team https://github.com/firebase-team
//

#import <Foundation/Foundation.h>

@class FirestoreDocument;

NS_ASSUME_NONNULL_BEGIN

@interface FirestoreResult : NSObject

- (instancetype)initWithCollection:(NSString *)collection
						 documents:(nullable void *)documents NS_DESIGNATED_INITIALIZER;

- (instancetype)init;

@property(nonatomic, copy) NSString *collection;

/// Returns the documents field as a Godot Dictionary pointer.
- (void *)documents;
- (void)setDocuments:(void *)documents;

/// Returns the backing Dictionary.
- (void *)getRawData;

// -------------------------------------------------------------------------
// Swift / Firebase interop
// -------------------------------------------------------------------------

/// Populates the documents field from a typed NSDictionary keyed by Firestore
/// document ID (value type: the document's fields). Each entry is stored as a
/// whole document, { collection, document_id, document_data }, the shape that
/// Android sends and single-document reads use.
///
/// Named `populateDocuments:` (not `…FromDictionary:`) to avoid the Swift 3
/// renaming rule that rewrites `setFoo:fromDictionary:` selectors.
- (void)populateDocuments:(NSDictionary<NSString *, id> *)dictionary;

/// The document stored under `documentId`, or nil.
- (nullable FirestoreDocument *)documentWithId:(NSString *)documentId;

@end

NS_ASSUME_NONNULL_END
