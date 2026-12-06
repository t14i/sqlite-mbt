// SQLite bindings for MoonBit (Native backend via C FFI)

// Opaque external types (corresponding to C pointers)

///|
type Sqlite3

///|
type Sqlite3Stmt

// Low-level extern declarations
// #borrow: Treats arguments as borrowed, MoonBit automatically manages memory

///|
#borrow(filename, vfs)
pub extern "C" fn sqlite_open_v2(
  filename : Bytes,
  flags : Int32,
  vfs : Bytes,
) -> Sqlite3 = "sqlite_open_v2"

///|
#borrow(ptr)
extern "C" fn sqlite_is_null(ptr : Sqlite3) -> Int32 = "sqlite_is_null"

///|
#borrow(db)
extern "C" fn sqlite_close(db : Sqlite3) -> Int32 = "sqlite_close"

///|
#borrow(db, sql)
extern "C" fn sqlite_exec(db : Sqlite3, sql : Bytes) -> Int32 = "sqlite_exec"

///|
#borrow(db, sql)
pub extern "C" fn sqlite_prepare(db : Sqlite3, sql : Bytes) -> Sqlite3Stmt = "sqlite_prepare"

///|
#borrow(stmt)
pub extern "C" fn sqlite_stmt_is_null(stmt : Sqlite3Stmt) -> Int32 = "sqlite_stmt_is_null"

///|
#borrow(stmt)
pub extern "C" fn sqlite_finalize(stmt : Sqlite3Stmt) -> Int32 = "sqlite_finalize"

///|
#borrow(stmt)
pub extern "C" fn sqlite_bind_int(
  stmt : Sqlite3Stmt,
  idx : Int32,
  value : Int32,
) -> Int32 = "sqlite_bind_int"

///|
#borrow(stmt, text)
pub extern "C" fn sqlite_bind_text(
  stmt : Sqlite3Stmt,
  idx : Int32,
  text : Bytes,
) -> Int32 = "sqlite_bind_text"

///|
#borrow(stmt)
pub extern "C" fn sqlite_step(stmt : Sqlite3Stmt) -> Int32 = "sqlite_step"

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_int(stmt : Sqlite3Stmt, col : Int32) -> Int32 = "sqlite_column_int"

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_text(stmt : Sqlite3Stmt, col : Int32) -> Bytes = "sqlite_column_text"

///|
#borrow(stmt)
extern "C" fn sqlite_reset(stmt : Sqlite3Stmt) -> Int32 = "sqlite_reset"

// Error handling

///|
#borrow(db)
pub extern "C" fn sqlite_errcode(db : Sqlite3) -> Int32 = "sqlite_errcode"

///|
#borrow(db)
pub extern "C" fn sqlite_errmsg(db : Sqlite3) -> Bytes = "sqlite_errmsg"

///|
#borrow(db)
pub extern "C" fn sqlite_extended_errcode(db : Sqlite3) -> Int32 = "sqlite_extended_errcode"

///|
pub extern "C" fn sqlite_errstr(errcode : Int32) -> Bytes = "sqlite_errstr"

// Additional bind functions

///|
#borrow(stmt)
pub extern "C" fn sqlite_bind_null(stmt : Sqlite3Stmt, idx : Int32) -> Int32 = "sqlite_bind_null"

///|
#borrow(stmt)
extern "C" fn sqlite_bind_int64_ffi(
  stmt : Sqlite3Stmt,
  idx : Int64,
  value : Int64,
) -> Int32 = "sqlite_bind_int64"

///|
pub fn sqlite_bind_int64(
  stmt : Sqlite3Stmt,
  idx : Int32,
  value : Int64,
) -> Int32 {
  sqlite_bind_int64_ffi(stmt, idx.to_int64(), value)
}

///|
#borrow(stmt)
pub extern "C" fn sqlite_bind_double(
  stmt : Sqlite3Stmt,
  idx : Int32,
  value : Double,
) -> Int32 = "sqlite_bind_double"

///|
#borrow(stmt, blob)
pub extern "C" fn sqlite_bind_blob(
  stmt : Sqlite3Stmt,
  idx : Int32,
  blob : Bytes,
) -> Int32 = "sqlite_bind_blob"

// Additional column retrieval functions

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_int64(stmt : Sqlite3Stmt, col : Int32) -> Int64 = "sqlite_column_int64"

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_double(
  stmt : Sqlite3Stmt,
  col : Int32,
) -> Double = "sqlite_column_double"

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_blob(stmt : Sqlite3Stmt, col : Int32) -> Bytes = "sqlite_column_blob"

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_bytes(stmt : Sqlite3Stmt, col : Int32) -> Int32 = "sqlite_column_bytes"

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_type(stmt : Sqlite3Stmt, col : Int32) -> Int32 = "sqlite_column_type"

// Metadata functions

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_count(stmt : Sqlite3Stmt) -> Int32 = "sqlite_column_count"

///|
#borrow(stmt)
pub extern "C" fn sqlite_column_name(stmt : Sqlite3Stmt, col : Int32) -> Bytes = "sqlite_column_name"

///|
#borrow(db)
pub extern "C" fn sqlite_changes(db : Sqlite3) -> Int32 = "sqlite_changes"

///|
#borrow(db)
pub extern "C" fn sqlite_last_insert_rowid(db : Sqlite3) -> Int64 = "sqlite_last_insert_rowid"

// Statement clear

///|
#borrow(stmt)
pub extern "C" fn sqlite_clear_bindings(stmt : Sqlite3Stmt) -> Int32 = "sqlite_clear_bindings"

// Concurrency control

///|
#borrow(db)
pub extern "C" fn sqlite_busy_timeout(db : Sqlite3, ms : Int32) -> Int32 = "sqlite_busy_timeout"

// Transaction management

///|
#borrow(db)
pub extern "C" fn sqlite_get_autocommit(db : Sqlite3) -> Int32 = "sqlite_get_autocommit"

///|
#borrow(db)
pub extern "C" fn sqlite_total_changes(db : Sqlite3) -> Int32 = "sqlite_total_changes"

// Statement introspection

///|
#borrow(stmt)
pub extern "C" fn sqlite_sql(stmt : Sqlite3Stmt) -> Bytes = "sqlite_sql"

///|
#borrow(stmt)
pub extern "C" fn sqlite_bind_parameter_count(stmt : Sqlite3Stmt) -> Int32 = "sqlite_bind_parameter_count"

///|
#borrow(stmt)
pub extern "C" fn sqlite_stmt_readonly(stmt : Sqlite3Stmt) -> Int32 = "sqlite_stmt_readonly"

// Parameter names and indices

///|
#borrow(stmt)
pub extern "C" fn sqlite_bind_parameter_name(
  stmt : Sqlite3Stmt,
  idx : Int32,
) -> Bytes = "sqlite_bind_parameter_name"

///|
#borrow(stmt, name)
pub extern "C" fn sqlite_bind_parameter_index(
  stmt : Sqlite3Stmt,
  name : Bytes,
) -> Int32 = "sqlite_bind_parameter_index"

// Database metadata

///|
#borrow(db, dbname)
pub extern "C" fn sqlite_db_filename(db : Sqlite3, dbname : Bytes) -> Bytes = "sqlite_db_filename"

///|
#borrow(db, dbname)
pub extern "C" fn sqlite_db_readonly(db : Sqlite3, dbname : Bytes) -> Int32 = "sqlite_db_readonly"

// SQL expansion

///|
#borrow(stmt)
pub extern "C" fn sqlite_expanded_sql(stmt : Sqlite3Stmt) -> Bytes = "sqlite_expanded_sql"

// Query control

///|
#borrow(db)
pub extern "C" fn sqlite_interrupt(db : Sqlite3) -> Unit = "sqlite_interrupt"

// Resource limits

///|
#borrow(db)
pub extern "C" fn sqlite_limit(
  db : Sqlite3,
  id : Int32,
  newVal : Int32,
) -> Int32 = "sqlite_limit"

// Constants

///|
const SQLITE_OK : Int32 = 0

///|
pub const SQLITE_ROW : Int32 = 100

///|
pub const SQLITE_DONE : Int32 = 101

// SQLite type constants

///|
pub const SQLITE_INTEGER : Int32 = 1

///|
pub const SQLITE_FLOAT : Int32 = 2

///|
pub const SQLITE_TEXT : Int32 = 3

///|
pub const SQLITE_BLOB : Int32 = 4

///|
pub const SQLITE_NULL : Int32 = 5

// sqlite3_open_v2 flags

///|
pub const SQLITE_OPEN_READONLY : Int32 = 0x00000001

///|
pub const SQLITE_OPEN_READWRITE : Int32 = 0x00000002

///|
pub const SQLITE_OPEN_CREATE : Int32 = 0x00000004

///|
pub const SQLITE_OPEN_MEMORY : Int32 = 0x00000080

///|
pub const SQLITE_OPEN_NOMUTEX : Int32 = 0x00008000

///|
pub const SQLITE_OPEN_FULLMUTEX : Int32 = 0x00010000

// sqlite3_limit ID constants

///|
pub const SQLITE_LIMIT_LENGTH : Int32 = 0

///|
pub const SQLITE_LIMIT_SQL_LENGTH : Int32 = 1

///|
pub const SQLITE_LIMIT_COLUMN : Int32 = 2

///|
pub const SQLITE_LIMIT_EXPR_DEPTH : Int32 = 3

///|
pub const SQLITE_LIMIT_COMPOUND_SELECT : Int32 = 4

///|
pub const SQLITE_LIMIT_VDBE_OP : Int32 = 5

///|
pub const SQLITE_LIMIT_FUNCTION_ARG : Int32 = 6

///|
pub const SQLITE_LIMIT_ATTACHED : Int32 = 7

///|
pub const SQLITE_LIMIT_LIKE_PATTERN_LENGTH : Int32 = 8

///|
pub const SQLITE_LIMIT_VARIABLE_NUMBER : Int32 = 9

///|
pub const SQLITE_LIMIT_TRIGGER_DEPTH : Int32 = 10

// String -> Bytes conversion helper (UTF-8 encoding)

///|
fn cstring(s : String) -> Bytes {
  @utf8.encode(s)
}

// High-level API

///|
#borrow(filename, code)
extern "C" fn sqlite_open_retained(
  filename : Bytes,
  flags : Int32,
  code : FixedArray[Int32],
) -> Sqlite3 = "sqlite_open_retained"

///|
fn connection_error(db : Sqlite3, code : Int32) -> SqliteError {
  let extended = sqlite_extended_errcode(db)
  if (extended & 255) == (code & 255) {
    sqlite_error(extended, sqlite_errmsg(db))
  } else {
    sqlite_error(code, sqlite_errstr(code))
  }
}

///|
pub struct Database {
  priv handle : Sqlite3
  priv state : DbState
}

///|
fn Database::record_code(
  self : Database,
  code : Int32,
) -> Result[Unit, SqliteError] {
  self.state.record(
    if code == SQLITE_OK {
      Ok(())
    } else {
      Err(connection_error(self.handle, code))
    },
  )
}

///|
pub fn Database::open_checked(path : String) -> Result[Database, SqliteError] {
  Database::open_with_mode(path, ReadWriteCreate)
}

///|
pub fn Database::open_with_mode(
  path : String,
  mode : OpenMode,
  no_follow~ : Bool = false,
) -> Result[Database, SqliteError] {
  if invalid_open_path(path, mode) is Some(error) {
    return Err(error)
  }
  let access = match mode {
    ReadOnly => SQLITE_OPEN_READONLY
    ReadWriteExisting => SQLITE_OPEN_READWRITE
    ReadWriteCreate => SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE
  }
  let flags = access | (if no_follow { 0x01000000 } else { 0 })
  let codes : FixedArray[Int32] = [0]
  let db = sqlite_open_retained(cstring(path), flags, codes)
  let code = codes[0]
  if code == SQLITE_OK {
    return Ok({ handle: db, state: DbState::new(), })
  }
  let error = if sqlite_is_null(db) == 1 {
    sqlite_error(code, sqlite_errstr(code))
  } else {
    let error = connection_error(db, code)
    sqlite_close(db) |> ignore
    error
  }
  Err(error)
}

///|
pub fn Database::open(path : String) -> Database? {
  checked_option(Database::open_checked(path))
}

///|
pub fn Database::close_checked(self : Database) -> Result[Unit, SqliteError] {
  if self.state.closed {
    return Ok(())
  }
  if self.state.statements != 0 {
    return self.state.record(Err(close_busy_error()))
  }
  let code = sqlite_close(self.handle)
  if code == SQLITE_OK {
    self.state.closed = true
    self.state.record(Ok(()))
  } else {
    self.record_code(code)
  }
}

///|
pub fn Database::close(self : Database) -> Unit {
  self.close_checked() |> ignore
}

///|
pub fn Database::exec_checked(
  self : Database,
  sql : String,
) -> Result[Unit, SqliteError] {
  if self.state.closed {
    return self.state.record(Err(closed_error()))
  }
  self.record_code(sqlite_exec(self.handle, cstring(sql)))
}

///|
pub fn Database::exec(self : Database, sql : String) -> Bool {
  self.exec_checked(sql) is Ok(_)
}

///|
pub fn Database::prepare_checked(
  self : Database,
  sql : String,
) -> Result[Statement, SqliteError] {
  if self.state.closed {
    return self.state.record(Err(closed_error()))
  }
  let stmt = sqlite_prepare(self.handle, cstring(sql))
  if sqlite_stmt_is_null(stmt) == 1 {
    let code = sqlite_errcode(self.handle)
    return self.state.record(
      Err(
        if code == SQLITE_OK {
          sqlite_error(21, b"SQL did not produce a statement")
        } else {
          connection_error(self.handle, code)
        },
      ),
    )
  }
  self.state.statements += 1
  self.state.record(Ok({ stmt, owner: self, done: false, finalized: false, }))
}

///|
pub fn Database::prepare(self : Database, sql : String) -> Statement? {
  checked_option(self.prepare_checked(sql))
}

///|
pub fn Database::query(self : Database, sql : String) -> Statement? {
  self.prepare(sql)
}

///|
pub fn Database::errcode(self : Database) -> Int32 {
  match self.state.last_error {
    Some(error) => error.code
    None => 0
  }
}

///|
pub fn Database::errmsg(self : Database) -> Bytes {
  match self.state.last_error {
    Some(error) => error.message
    None => b""
  }
}

///|
pub fn Database::extended_errcode(self : Database) -> Int32 {
  match self.state.last_error {
    Some(error) => error.extended_code
    None => 0
  }
}

///|
pub fn Database::changes(self : Database) -> Int32 {
  if self.state.closed {
    0
  } else {
    sqlite_changes(self.handle)
  }
}

///|
pub fn Database::last_insert_rowid(self : Database) -> Int64 {
  if self.state.closed {
    0L
  } else {
    sqlite_last_insert_rowid(self.handle)
  }
}

///|
pub fn Database::busy_timeout(self : Database, ms : Int32) -> Bool {
  if self.state.closed {
    let failure : Result[Unit, SqliteError] = Err(closed_error())
    self.state.record(failure) |> ignore
    return false
  }
  self.record_code(sqlite_busy_timeout(self.handle, ms)) is Ok(_)
}

///|
pub fn Database::get_autocommit(self : Database) -> Bool {
  self.state.closed || sqlite_get_autocommit(self.handle) != 0
}

///|
pub fn Database::total_changes(self : Database) -> Int32 {
  if self.state.closed {
    0
  } else {
    sqlite_total_changes(self.handle)
  }
}

// Transaction API

///|
pub fn Database::begin(self : Database) -> Bool {
  self.exec("BEGIN")
}

///|
pub fn Database::begin_immediate(self : Database) -> Bool {
  self.exec("BEGIN IMMEDIATE")
}

///|
pub fn Database::begin_exclusive(self : Database) -> Bool {
  self.exec("BEGIN EXCLUSIVE")
}

///|
pub fn Database::commit(self : Database) -> Bool {
  self.exec("COMMIT")
}

///|
pub fn Database::rollback(self : Database) -> Bool {
  self.exec("ROLLBACK")
}

///|
pub fn Database::savepoint(self : Database, name : String) -> Bool {
  self.exec("SAVEPOINT " + name)
}

///|
pub fn Database::release(self : Database, name : String) -> Bool {
  self.exec("RELEASE " + name)
}

///|
pub fn Database::rollback_to(self : Database, name : String) -> Bool {
  self.exec("ROLLBACK TO " + name)
}

///|
pub struct Statement {
  priv stmt : Sqlite3Stmt
  priv owner : Database
  priv mut done : Bool
  priv mut finalized : Bool
}

///|
pub fn Statement::step_checked(
  self : Statement,
) -> Result[StepResult, SqliteError] {
  if self.finalized {
    return self.owner.state.record(Err(closed_error()))
  }
  if self.done {
    return Ok(Done)
  }
  let code = sqlite_step(self.stmt)
  self.done = code != SQLITE_ROW
  self.owner.state.record(
    match code {
      SQLITE_ROW => Ok(Row)
      SQLITE_DONE => Ok(Done)
      _ => Err(connection_error(self.owner.handle, code))
    },
  )
}

///|
pub fn Statement::step(self : Statement) -> Bool {
  self.step_checked() is Ok(Row)
}

///|
pub fn Statement::execute_checked(
  self : Statement,
) -> Result[Unit, SqliteError] {
  self.step_checked().map(fn(_) { () })
}

///|
pub fn Statement::execute(self : Statement) -> Bool {
  self.execute_checked() is Ok(_)
}

///|
pub fn Statement::column_int(self : Statement, col : Int32) -> Int32 {
  if self.finalized {
    0
  } else {
    sqlite_column_int(self.stmt, col)
  }
}

///|
pub fn Statement::column_text(self : Statement, col : Int32) -> Bytes {
  if self.finalized {
    b""
  } else {
    sqlite_column_text(self.stmt, col)
  }
}

///|
pub fn Statement::column_count(self : Statement) -> Int32 {
  if self.finalized {
    0
  } else {
    sqlite_column_count(self.stmt)
  }
}

///|
/// Return the declared name of the `col`-th column in the result set.
/// Returns "" when `col` is out of range. Mirrors sqlite3_column_name.
pub fn Statement::column_name(self : Statement, col : Int32) -> String {
  if self.finalized || col < 0 || col >= sqlite_column_count(self.stmt) {
    return ""
  }
  let bytes = sqlite_column_name(self.stmt, col)
  @utf8.decode_lossy(bytes[:])
}

///|
pub fn Statement::bind_checked(
  self : Statement,
  idx : Int32,
  value : SqlValue,
) -> Result[Unit, SqliteError] {
  if self.finalized {
    return self.owner.state.record(Err(closed_error()))
  }
  let result = match value {
    Null => sqlite_bind_null(self.stmt, idx)
    Int(v) => sqlite_bind_int(self.stmt, idx, v)
    Int64(v) => sqlite_bind_int64(self.stmt, idx, v)
    Double(v) => sqlite_bind_double(self.stmt, idx, v)
    Text(s) => sqlite_bind_text(self.stmt, idx, s)
    Blob(b) => sqlite_bind_blob(self.stmt, idx, b)
  }
  self.owner.record_code(result)
}

///|
pub fn Statement::bind(self : Statement, idx : Int32, value : SqlValue) -> Bool {
  self.bind_checked(idx, value) is Ok(_)
}

///|
pub fn Statement::clear_bindings_checked(
  self : Statement,
) -> Result[Unit, SqliteError] {
  if self.finalized {
    return self.owner.state.record(Err(closed_error()))
  }
  self.owner.record_code(sqlite_clear_bindings(self.stmt))
}

///|
pub fn Statement::bind_all(self : Statement, values : Array[SqlValue]) -> Bool {
  for i = 0; i < values.length(); i = i + 1 {
    if !self.bind(i + 1, values[i]) {
      return false
    }
  }
  true
}

///|
pub fn Statement::column(self : Statement, col : Int32) -> SqlValue {
  if self.finalized {
    return Null
  }
  let col_type = sqlite_column_type(self.stmt, col)
  match col_type {
    SQLITE_NULL => Null
    SQLITE_INTEGER => Int64(sqlite_column_int64(self.stmt, col))
    SQLITE_FLOAT => Double(sqlite_column_double(self.stmt, col))
    SQLITE_TEXT => Text(sqlite_column_text(self.stmt, col))
    SQLITE_BLOB => Blob(sqlite_column_blob(self.stmt, col))
    _ => Null
  }
}

///|
pub fn Statement::reset_checked(self : Statement) -> Result[Unit, SqliteError] {
  if self.finalized {
    return self.owner.state.record(Err(closed_error()))
  }
  let code = sqlite_reset(self.stmt)
  self.done = false
  self.owner.record_code(code)
}

///|
pub fn Statement::reset(self : Statement) -> Unit {
  self.reset_checked() |> ignore
}

///|
pub fn Statement::finalize_checked(
  self : Statement,
) -> Result[Unit, SqliteError] {
  if self.finalized {
    return Ok(())
  }
  let code = sqlite_finalize(self.stmt)
  self.finalized = true
  self.owner.state.statements -= 1
  self.owner.record_code(code)
}

///|
pub fn Statement::finalize(self : Statement) -> Unit {
  self.finalize_checked() |> ignore
}

///|
pub fn Statement::iter(self : Statement) -> Iter[Statement] {
  self.reset()
  Iter(fn() { if self.step() { Some(self) } else { None } })
}
