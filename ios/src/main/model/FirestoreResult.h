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

/// Stores the documents' ids in query order: `documents` is keyed by id, so
/// it cannot keep the order of an ordered query.
- (void)populateDocumentIds:(NSArray<NSString *> *)documentIds NS_SWIFT_NAME(populateDocumentIds(_:));

/// The ids stored by populateDocumentIds:, or an empty array.
- (NSArray<NSString *> *)documentIds;

@end

NS_ASSUME_NONNULL_END
