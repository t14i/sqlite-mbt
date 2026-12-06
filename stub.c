#include <sqlite3.h>
#include <moonbit.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

// Helper to convert MoonBit Bytes to C string
// @encoding.encode_utf8() returns UTF-8 encoded bytes, so we copy directly and add NULL terminator
static char* bytes_to_cstring(moonbit_bytes_t bytes) {
    size_t len = (size_t)Moonbit_array_length(bytes);
    char* str = malloc(len + 1);
    if (str == NULL) return NULL;
    memcpy(str, bytes, len);
    str[len] = '\0';
    return str;
}

// SQLite owns the original pointer. Copy the bytes while its owner is live.
static moonbit_bytes_t copy_cstring(const char* string) {
    size_t length = string == NULL ? 0 : strlen(string);
    if (length == 0 || length > INT32_MAX) return moonbit_make_bytes(0, 0);
    moonbit_bytes_t copy = moonbit_make_bytes((int32_t)length, 0);
    memcpy(copy, string, length);
    return copy;
}

// Open database (returns db on success, NULL on failure)
sqlite3* sqlite_open(moonbit_bytes_t filename) {
    char* fname = bytes_to_cstring(filename);
    if (fname == NULL) return NULL;
    sqlite3* db = NULL;
    int rc = sqlite3_open(fname, &db);
    free(fname);
    if (rc != SQLITE_OK) {
        sqlite3_close(db);
        return NULL;
    }
    return db;
}

// The caller owns any returned handle, including one carrying an open error.
sqlite3* sqlite_open_retained(moonbit_bytes_t filename, int32_t flags, int32_t* code) {
    char* path = bytes_to_cstring(filename);
    if (path == NULL) {
        *code = SQLITE_NOMEM;
        return NULL;
    }
    sqlite3* db = NULL;
    *code = sqlite3_open_v2(path, &db, flags, NULL);
    free(path);
    if (*code != SQLITE_OK && db != NULL) *code = sqlite3_extended_errcode(db);
    return db;
}

// Open database with extended options
sqlite3* sqlite_open_v2(moonbit_bytes_t filename, int32_t flags, moonbit_bytes_t vfs) {
    char* fname = bytes_to_cstring(filename);
    if (fname == NULL) return NULL;
    char* vfs_str = NULL;
    if (Moonbit_array_length(vfs) > 0) {
        vfs_str = bytes_to_cstring(vfs);
        if (vfs_str == NULL) {
            free(fname);
            return NULL;
        }
    }

    sqlite3* db = NULL;
    int rc = sqlite3_open_v2(fname, &db, flags, vfs_str);

    free(fname);
    if (vfs_str) free(vfs_str);

    if (rc != SQLITE_OK) {
        sqlite3_close(db);
        return NULL;
    }
    return db;
}

// Check if pointer is NULL
int32_t sqlite_is_null(void* ptr) {
    return ptr == NULL ? 1 : 0;
}

int32_t sqlite_stmt_is_null(sqlite3_stmt* ptr) {
    return ptr == NULL ? 1 : 0;
}

// Close database
int32_t sqlite_close(sqlite3* db) {
    return sqlite3_close(db);
}

// Execute SQL (no result). Returns 0 on success
int32_t sqlite_exec(sqlite3* db, moonbit_bytes_t sql) {
    char* sql_str = bytes_to_cstring(sql);
    if (sql_str == NULL) return SQLITE_NOMEM;
    char* err_msg = NULL;
    int rc = sqlite3_exec(db, sql_str, NULL, NULL, &err_msg);
    free(sql_str);
    if (err_msg) {
        sqlite3_free(err_msg);
    }
    return rc;
}

// Create prepared statement (returns NULL on failure)
sqlite3_stmt* sqlite_prepare(sqlite3* db, moonbit_bytes_t sql) {
    char* sql_str = bytes_to_cstring(sql);
    if (sql_str == NULL) return NULL;
    sqlite3_stmt* stmt = NULL;
    int rc = sqlite3_prepare_v2(db, sql_str, -1, &stmt, NULL);
    free(sql_str);
    if (rc != SQLITE_OK) {
        return NULL;
    }
    return stmt;
}

// Finalize statement
int32_t sqlite_finalize(sqlite3_stmt* stmt) {
    return sqlite3_finalize(stmt);
}

// Bind parameter (1-indexed)
int32_t sqlite_bind_int(sqlite3_stmt* stmt, int32_t idx, int32_t value) {
    return sqlite3_bind_int(stmt, idx, value);
}

int32_t sqlite_bind_double(sqlite3_stmt* stmt, int32_t idx, double value) {
    return sqlite3_bind_double(stmt, idx, value);
}

int32_t sqlite_bind_text(sqlite3_stmt* stmt, int32_t idx, moonbit_bytes_t text) {
    sqlite3_uint64 length = (sqlite3_uint64)Moonbit_array_length(text);
    return sqlite3_bind_text64(stmt, idx, (const char*)text, length,
                               SQLITE_TRANSIENT, SQLITE_UTF8);
}

// Step to next row. 100=SQLITE_ROW (has data), 101=SQLITE_DONE (finished)
int32_t sqlite_step(sqlite3_stmt* stmt) {
    return sqlite3_step(stmt);
}

// Get column value (0-indexed)
int32_t sqlite_column_int(sqlite3_stmt* stmt, int32_t col) {
    return sqlite3_column_int(stmt, col);
}

double sqlite_column_double(sqlite3_stmt* stmt, int32_t col) {
    return sqlite3_column_double(stmt, col);
}

// Return SQLite text column as MoonBit Bytes
// moonbit_bytes_t is a length-prefixed byte array
moonbit_bytes_t sqlite_column_text(sqlite3_stmt* stmt, int32_t col) {
    const unsigned char* text = sqlite3_column_text(stmt, col);
    int len = sqlite3_column_bytes(stmt, col);
    if (text == NULL || len == 0) {
        return moonbit_make_bytes(0, 0);
    }
    moonbit_bytes_t result = moonbit_make_bytes(len, 0);
    memcpy(result, text, len);
    return result;
}

// Reset statement (make it reusable)
int32_t sqlite_reset(sqlite3_stmt* stmt) {
    return sqlite3_reset(stmt);
}

// Error handling
int32_t sqlite_errcode(sqlite3* db) {
    return sqlite3_errcode(db);
}

moonbit_bytes_t sqlite_errmsg(sqlite3* db) {
    return copy_cstring(sqlite3_errmsg(db));
}

// Additional bind functions
int32_t sqlite_bind_null(sqlite3_stmt* stmt, int32_t idx) {
    return sqlite3_bind_null(stmt, idx);
}

// Note: Using int64_t for idx to avoid ABI issues with mixed 32/64-bit parameters
// on some platforms (Linux x86-64). MoonBit may pass parameters differently
// when mixing Int and Int64 types.
int32_t sqlite_bind_int64(sqlite3_stmt* stmt, int64_t idx, int64_t value) {
    return sqlite3_bind_int64(stmt, (int)idx, value);
}

int32_t sqlite_bind_blob(sqlite3_stmt* stmt, int32_t idx, moonbit_bytes_t blob) {
    int32_t len = Moonbit_array_length(blob);
    return sqlite3_bind_blob(stmt, idx, blob, len, SQLITE_TRANSIENT);
}

// Additional column getter functions
int64_t sqlite_column_int64(sqlite3_stmt* stmt, int32_t col) {
    return sqlite3_column_int64(stmt, col);
}

// Return SQLite BLOB column as MoonBit Bytes
moonbit_bytes_t sqlite_column_blob(sqlite3_stmt* stmt, int32_t col) {
    const void* blob = sqlite3_column_blob(stmt, col);
    int len = sqlite3_column_bytes(stmt, col);
    if (blob == NULL || len == 0) {
        return moonbit_make_bytes(0, 0);
    }
    moonbit_bytes_t result = moonbit_make_bytes(len, 0);
    memcpy(result, blob, len);
    return result;
}

int32_t sqlite_column_bytes(sqlite3_stmt* stmt, int32_t col) {
    return sqlite3_column_bytes(stmt, col);
}

int32_t sqlite_column_type(sqlite3_stmt* stmt, int32_t col) {
    return sqlite3_column_type(stmt, col);
}

// Metadata functions
int32_t sqlite_column_count(sqlite3_stmt* stmt) {
    return sqlite3_column_count(stmt);
}

// Return a MoonBit-owned copy of the column name. Plain `const char*`
// passed back as moonbit_bytes_t is UB — Bytes reads a length prefix
// before the pointer, so the caller hits random memory. Copy into a
// proper moonbit_make_bytes(len) buffer instead (same pattern as
// sqlite_column_text above).
moonbit_bytes_t sqlite_column_name(sqlite3_stmt* stmt, int32_t col) {
    return copy_cstring(sqlite3_column_name(stmt, col));
}

int32_t sqlite_changes(sqlite3* db) {
    return sqlite3_changes(db);
}

int64_t sqlite_last_insert_rowid(sqlite3* db) {
    return sqlite3_last_insert_rowid(db);
}

// Clear statement bindings
int32_t sqlite_clear_bindings(sqlite3_stmt* stmt) {
    return sqlite3_clear_bindings(stmt);
}

// Concurrency control
int32_t sqlite_busy_timeout(sqlite3* db, int32_t ms) {
    return sqlite3_busy_timeout(db, ms);
}

// Transaction management
int32_t sqlite_get_autocommit(sqlite3* db) {
    return sqlite3_get_autocommit(db);
}

int32_t sqlite_total_changes(sqlite3* db) {
    return sqlite3_total_changes(db);
}

// Statement introspection
moonbit_bytes_t sqlite_sql(sqlite3_stmt* stmt) {
    return copy_cstring(sqlite3_sql(stmt));
}

int32_t sqlite_bind_parameter_count(sqlite3_stmt* stmt) {
    return sqlite3_bind_parameter_count(stmt);
}

int32_t sqlite_stmt_readonly(sqlite3_stmt* stmt) {
    return sqlite3_stmt_readonly(stmt);
}

// Extended error handling
int32_t sqlite_extended_errcode(sqlite3* db) {
    return sqlite3_extended_errcode(db);
}

moonbit_bytes_t sqlite_errstr(int32_t errcode) {
    return copy_cstring(sqlite3_errstr(errcode));
}

moonbit_bytes_t sqlite_bind_parameter_name(sqlite3_stmt* stmt, int32_t idx) {
    return copy_cstring(sqlite3_bind_parameter_name(stmt, idx));
}

int32_t sqlite_bind_parameter_index(sqlite3_stmt* stmt, moonbit_bytes_t name) {
    char* name_str = bytes_to_cstring(name);
    if (name_str == NULL) return 0;
    int idx = sqlite3_bind_parameter_index(stmt, name_str);
    free(name_str);
    return idx;
}

moonbit_bytes_t sqlite_db_filename(sqlite3* db, moonbit_bytes_t dbname) {
    char* dbname_str = bytes_to_cstring(dbname);
    if (dbname_str == NULL) return moonbit_make_bytes(0, 0);
    moonbit_bytes_t filename = copy_cstring(sqlite3_db_filename(db, dbname_str));
    free(dbname_str);
    return filename;
}

int32_t sqlite_db_readonly(sqlite3* db, moonbit_bytes_t dbname) {
    char* dbname_str = bytes_to_cstring(dbname);
    if (dbname_str == NULL) return -1;
    int readonly = sqlite3_db_readonly(db, dbname_str);
    free(dbname_str);
    return readonly;
}

moonbit_bytes_t sqlite_expanded_sql(sqlite3_stmt* stmt) {
    char* sql = sqlite3_expanded_sql(stmt);
    moonbit_bytes_t expanded = copy_cstring(sql);
    sqlite3_free(sql);
    return expanded;
}

// Interrupt running query
void sqlite_interrupt(sqlite3* db) {
    sqlite3_interrupt(db);
}

// Set/get resource limits
int32_t sqlite_limit(sqlite3* db, int32_t id, int32_t newVal) {
    return sqlite3_limit(db, id, newVal);
}
