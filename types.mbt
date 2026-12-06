// SQLite common types for MoonBit

///|
pub(all) enum SqlValue {
  Null
  Int(Int32)
  Int64(Int64)
  Double(Double)
  Text(Bytes)
  Blob(Bytes)
}

///|
/// The primary and extended SQLite result codes captured at the failing call.
pub(all) struct SqliteError {
  code : Int32
  extended_code : Int32
  message : Bytes
}

///|
pub(all) enum StepResult {
  Row
  Done
}

///|
priv struct DbState {
  mut closed : Bool
  mut statements : Int32
  mut last_error : SqliteError?
}

///|
fn DbState::new() -> DbState {
  { closed: false, statements: 0, last_error: None, }
}

///|
fn[T] DbState::record(
  self : DbState,
  result : Result[T, SqliteError],
) -> Result[T, SqliteError] {
  self.last_error = match result {
    Ok(_) => None
    Err(error) => Some(error)
  }
  result
}

///|
fn sqlite_error(code : Int32, message : Bytes) -> SqliteError {
  { code: code & 255, extended_code: code, message, }
}

///|
fn closed_error() -> SqliteError {
  sqlite_error(21, b"SQLite handle is closed")
}

///|
fn close_busy_error() -> SqliteError {
  sqlite_error(5, b"SQLite statements must be finalized before close")
}

///|
fn[T] checked_option(result : Result[T, SqliteError]) -> T? {
  match result {
    Ok(value) => Some(value)
    Err(_) => None
  }
}

///|
pub(all) enum OpenMode {
  ReadOnly
  ReadWriteExisting
  ReadWriteCreate
}

///|
fn invalid_open_path(path : String, mode : OpenMode) -> SqliteError? {
  if path.contains("\u0000") {
    Some(sqlite_error(21, b"SQLite path contains NUL"))
  } else if path == ":memory:" && !(mode is ReadWriteCreate) {
    Some(sqlite_error(14, b"The in-memory database must be created"))
  } else {
    None
  }
}
