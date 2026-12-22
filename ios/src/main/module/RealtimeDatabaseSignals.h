//
// © 2026-present Godot Mobile Plugins (https://github.com/godot-mobile-plugins)
//

#ifndef RealtimeDatabaseSignals_h
#define RealtimeDatabaseSignals_h

#include "core/string/ustring.h"

// Realtime Database signal names. The "database_" prefix keeps them distinct from the other
// modules' signals, which share the plugin singleton.

static const String SIGNAL_DATABASE_VALUE_WRITTEN = "database_value_written";
static const String SIGNAL_DATABASE_WRITE_FAILED = "database_write_failed";
static const String SIGNAL_DATABASE_CHILDREN_UPDATED = "database_children_updated";
static const String SIGNAL_DATABASE_UPDATE_FAILED = "database_update_failed";
static const String SIGNAL_DATABASE_VALUE_REMOVED = "database_value_removed";
static const String SIGNAL_DATABASE_REMOVE_FAILED = "database_remove_failed";
static const String SIGNAL_DATABASE_VALUE_QUERY_COMPLETED = "database_value_query_completed";
static const String SIGNAL_DATABASE_VALUE_QUERY_FAILED = "database_value_query_failed";
static const String SIGNAL_DATABASE_VALUE_CHANGED = "database_value_changed";
static const String SIGNAL_DATABASE_TRACKING_FAILED = "database_tracking_failed";

#endif /* RealtimeDatabaseSignals_h */
