//
// © 2026-present https://github.com/firebase-team
//

#ifndef firebase_plugin_h
#define firebase_plugin_h

#import <Foundation/Foundation.h>

#include "core/object/class_db.h"
#include "core/object/object.h"

@class Firebase;
@class FirebasePluginSignalEmitter;
@class Authentication;
@class Firestore;
@class RealtimeDatabase;

// Notes for plugin authors targeting Godot 4.8+:
// - GDCLASS types are no longer copy-assignable (the macro deletes operator=).
//   Keep engine objects behind pointers, as this singleton does; never assign one
//   Object-derived instance to another.
// - The memdelete_notnull() macro was removed. memdelete() now ignores nullptr,
//   so guard with a plain null check or call memdelete() directly.
class FirebasePlugin : public Object {
	GDCLASS(FirebasePlugin, Object);

private:
	static FirebasePlugin *instance; // Singleton instance
	static FirebasePluginSignalEmitter *signalEmitter; // Signal emitter instance
	static Authentication *authentication; // Authentication handler
	static Firestore *firestore; // Firestore handler
	static RealtimeDatabase *database; // Realtime Database handler

	static void _bind_methods();

public:
	// Authentication methods
	void create_user(String email, String password);
	void link_anonymous_with_google();
	void sign_in(String email, String password);
	void sign_in_with_google();
	void sign_in_anonymously();
	void reauthenticate_with_google();
	bool has_pending_credential() const;
	void sign_in_with_pending_credential();
	bool is_provider_available(String providerId) const;
	bool is_signed_in() const;
	void sign_out();
	void send_verification_email();
	void send_password_reset_email(String email);
	Dictionary get_current_user() const;
	void delete_current_user();

	// Firestore methods
	void add_document(Dictionary document);
	void set_document(Dictionary document, bool merge);
	void get_document(String collection, String documentId);
	void get_collection(String collection);
	void update_document(Dictionary document);
	void delete_document(String collection, String documentId);
	void track_document(String collection, String documentId);
	void stop_tracking_document(String collection, String documentId);
	void run_query(String requestId, String collection, String queryJson);
	void run_count(String requestId, String collection, String queryJson);

	// Realtime Database methods
	void database_set_value(Dictionary request);
	void database_push_value(Dictionary request);
	void database_update_children(Dictionary request);
	void database_get_value(String path);
	void database_remove_value(String path);
	void database_track_value(String path);
	void database_stop_tracking_value(String path);

	FirebasePlugin();
	~FirebasePlugin();
};

#endif /* firebase_plugin_h */
