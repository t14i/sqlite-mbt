// Node.js SQLite bindings.

///|
extern "js" fn node_sqlite_constructor() -> JsAny =
  #| () => process.getBuiltinModule("node:sqlite").DatabaseSync

///|
let default_sqlite_constructor : JsAny = node_sqlite_constructor()

///|
#borrow(target, method, args)
extern "js" fn sqlite_js_call(
  target : JsAny,
  method : String,
  args : FixedArray[JsAny],
) -> JsAny =
  #| (target, method, args) => {
  #|   try {
  #|     return {value: method === "" ? new target(...args) : Reflect.apply(target[method], target, args)};
  #|   } catch (error) {
  #|     const code = Number.isInteger(error?.errcode) ? error.errcode : 21;
  #|     return {failure: true, code, message: String(error?.message ?? error)};
  #|   }
  #| }

///|
fn call_checked(
  target : JsAny,
  method : String,
  args : FixedArray[JsAny],
) -> Result[JsAny, SqliteError] {
  let result = sqlite_js_call(target, method, args)
  if is_nullish(js_get(result, "failure")) {
    Ok(js_get(result, "value"))
  } else {
    let code = from_any_int(js_get(result, "code"))
    Err(
      sqlite_error(
        code,
        string_to_bytes(from_any_string(js_get(result, "message"))),
      ),
    )
  }
}

///|
#borrow(item)
extern "js" fn iterator_done(item : JsAny) -> Bool =
  #| (item) => item.done === true

///|
#borrow(v)
extern "js" fn from_any_array(v : JsAny) -> FixedArray[JsAny] =
  #| (v) => v

// High-level API compatible with native

///|
pub fn sql_value_to_any(value : SqlValue) -> JsAny {
  match value {
    Null => js_null()
    Int(v) => to_any_int(v)
    Int64(v) => to_any_int64(v)
    Double(v) => to_any_double(v)
    Text(v) => to_any_string(bytes_to_string(v))
    Blob(v) => to_any_bytes(v)
  }
}

///|
pub fn any_to_sql_value(value : JsAny) -> SqlValue {
  if is_nullish(value) {
    Null
  } else {
    let kind = typeof_(value)
    if kind == "number" {
      Double(from_any_double(value))
    } else if kind == "bigint" {
      Int64(from_any_int64(value))
    } else if kind == "string" {
      Text(string_to_bytes(from_any_string(value)))
    } else if is_uint8array(value) {
      Blob(from_any_bytes(value))
    } else {
      Null
    }
  }
}

///|
fn any_to_bytes(value : JsAny) -> Bytes {
  if is_nullish(value) {
    string_to_bytes("")
  } else {
    let kind = typeof_(value)
    if kind == "string" {
      string_to_bytes(from_any_string(value))
    } else if is_uint8array(value) {
      from_any_bytes(value)
    } else {
      string_to_bytes("")
    }
  }
}

///|
priv struct StatementState {
  mut stmt : JsAny?
  owner : Database
  bound : Array[SqlValue]
  mut cursor : JsAny?
  mut current_row : JsAny?
  mut done : Bool
}

///|
fn statement_state_new(stmt : JsAny, owner : Database) -> StatementState {
  {
    stmt: Some(stmt),
    owner,
    bound: [],
    cursor: None,
    current_row: None,
    done: false,
  }
}

///|
fn statement_bound_params(state : StatementState) -> FixedArray[JsAny] {
  FixedArray::makei(state.bound.length(), fn(index) {
    sql_value_to_any(state.bound[index])
  })
}

///|
fn statement_reset_state(state : StatementState) -> Unit {
  state.cursor = None
  state.current_row = None
  state.done = false
}

///|
fn StatementState::finish_cursor(
  self : StatementState,
) -> Result[Unit, SqliteError] {
  match self.cursor {
    Some(cursor) =>
      match self.owner.state.record(call_checked(cursor, "return", [])) {
        Ok(_) => {
          self.cursor = None
          Ok(())
        }
        Err(error) => Err(error)
      }
    None => Ok(())
  }
}

///|
fn StatementState::call(
  self : StatementState,
  method : String,
  args : FixedArray[JsAny],
) -> Result[JsAny, SqliteError] {
  match self.stmt {
    Some(stmt) => self.owner.state.record(call_checked(stmt, method, args))
    None => self.owner.state.record(Err(closed_error()))
  }
}

///|
pub struct Database {
  priv db : JsAny
  priv state : DbState
}

///|
#borrow(path, mode)
extern "js" fn node_sqlite_file_uri(path : String, mode : String) -> String =
  #| (path, mode) => {
  #|   const url = process.getBuiltinModule("node:url").pathToFileURL(path);
  #|   url.searchParams.set("mode", mode);
  #|   return url.href;
  #| }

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
  if no_follow {
    return Err(
      sqlite_error(21, b"The Node SQLite API does not expose no-follow open"),
    )
  }
  let opts = js_new_object()
  js_set(opts, "returnArrays", to_any_bool(true))
  js_set(opts, "readOnly", to_any_bool(mode is ReadOnly))
  let mode = match mode {
    ReadOnly => "ro"
    ReadWriteExisting => "rw"
    ReadWriteCreate => "rwc"
  }
  let location = if path == ":memory:" {
    path
  } else {
    node_sqlite_file_uri(path, mode)
  }
  call_checked(default_sqlite_constructor, "", [to_any_string(location), opts]).map(fn(
      db,
    ) {
      { db, state: DbState::new(), }
    },
  )
}

///|
pub fn Database::open(path : String) -> Database? {
  checked_option(Database::open_checked(path))
}

///|
fn Database::call(
  self : Database,
  method : String,
  args : FixedArray[JsAny],
) -> Result[JsAny, SqliteError] {
  if self.state.closed {
    return self.state.record(Err(closed_error()))
  }
  self.state.record(call_checked(self.db, method, args))
}

///|
pub fn Database::close_checked(self : Database) -> Result[Unit, SqliteError] {
  if self.state.closed {
    return Ok(())
  }
  if self.state.statements != 0 {
    return self.state.record(Err(close_busy_error()))
  }
  match self.call("close", []) {
    Ok(_) => {
      self.state.closed = true
      Ok(())
    }
    Err(error) => Err(error)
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
  self.call("exec", [to_any_string(sql)]).map(fn(_) { () })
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
  match self.call("prepare", [to_any_string(sql)]) {
    Ok(stmt) =>
      self.state
      .record(call_checked(stmt, "setReadBigInts", [to_any_bool(true)]))
      .map(fn(_) {
        self.state.statements += 1
        { state: statement_state_new(stmt, self), }
      })
    Err(error) => Err(error)
  }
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
  match self.prepare("SELECT changes()") {
    Some(stmt) => {
      let mut result = 0
      if stmt.step() {
        result = stmt.column_int(0)
      }
      stmt.finalize()
      result
    }
    None => 0
  }
}

///|
pub fn Database::last_insert_rowid(self : Database) -> Int64 {
  match self.prepare("SELECT last_insert_rowid()") {
    Some(stmt) => {
      let mut result : Int64 = 0L
      if stmt.step() {
        result = match stmt.column(0) {
          Int64(value) => value
          _ => 0L
        }
      }
      stmt.finalize()
      result
    }
    None => 0L
  }
}

///|
pub fn Database::busy_timeout(self : Database, ms : Int32) -> Bool {
  self.exec_checked("PRAGMA busy_timeout = " + ms.to_string()) is Ok(_)
}

///|
#borrow(db)
extern "js" fn node_sqlite_in_transaction(db : JsAny) -> Bool =
  #| (db) => db.isTransaction === true

///|
pub fn Database::get_autocommit(self : Database) -> Bool {
  self.state.closed || !node_sqlite_in_transaction(self.db)
}

///|
pub fn Database::total_changes(self : Database) -> Int32 {
  match self.prepare("SELECT total_changes()") {
    Some(stmt) => {
      let mut result = 0
      if stmt.step() {
        result = stmt.column_int(0)
      }
      stmt.finalize()
      result
    }
    None => 0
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
  priv state : StatementState
}

///|
pub fn Statement::step_checked(
  self : Statement,
) -> Result[StepResult, SqliteError] {
  let state = self.state
  if state.stmt is None {
    return state.owner.state.record(Err(closed_error()))
  }
  if state.done {
    return Ok(Done)
  }
  let cursor = match state.cursor {
    Some(cursor) => cursor
    None =>
      match state.call("iterate", statement_bound_params(state)) {
        Ok(cursor) => {
          state.cursor = Some(cursor)
          cursor
        }
        Err(error) => return Err(error)
      }
  }
  state.current_row = None
  match state.owner.state.record(call_checked(cursor, "next", [])) {
    Ok(item) =>
      if iterator_done(item) {
        state.cursor = None
        state.done = true
        Ok(Done)
      } else {
        state.current_row = Some(js_get(item, "value"))
        Ok(Row)
      }
    Err(error) => {
      state.done = true
      Err(error)
    }
  }
}

///|
pub fn Statement::step(self : Statement) -> Bool {
  self.step_checked() is Ok(Row)
}

///|
pub fn Statement::execute_checked(
  self : Statement,
) -> Result[Unit, SqliteError] {
  if self.state.cursor is Some(_) {
    return self.state.owner.state.record(
      Err(sqlite_error(21, b"Reset the active SQLite cursor before execute")),
    )
  }
  let result = self.state
    .call("run", statement_bound_params(self.state))
    .map(fn(_) { () })
  statement_reset_state(self.state)
  result
}

///|
pub fn Statement::execute(self : Statement) -> Bool {
  self.execute_checked() is Ok(_)
}

///|
extern "js" fn to_any_js(v : JsAny) -> JsAny =
  #| (v) => v

///|
pub fn Statement::column_int(self : Statement, col : Int32) -> Int32 {
  match self.state.current_row {
    Some(row) => {
      let value = js_get_index(to_any_js(row), col)
      let kind = typeof_(value)
      if kind == "number" {
        from_any_int(value)
      } else if kind == "bigint" {
        bigint_to_number(value)
      } else {
        0
      }
    }
    None => 0
  }
}

///|
pub fn Statement::column_text(self : Statement, col : Int32) -> Bytes {
  match self.state.current_row {
    Some(row) => any_to_bytes(js_get_index(to_any_js(row), col))
    None => string_to_bytes("")
  }
}

///|
pub fn Statement::column_count(self : Statement) -> Int32 {
  match self.state.call("columns", []) {
    Ok(cols) => from_any_array(cols).length()
    Err(_) => 0
  }
}

///|
/// Return the declared name of the `col`-th column in the result set.
/// Returns "" when `col` is out of range. Mirrors sqlite3_column_name.
pub fn Statement::column_name(self : Statement, col : Int32) -> String {
  let cols = match self.state.call("columns", []) {
    Ok(cols) => from_any_array(cols)
    Err(_) => return ""
  }
  if col < 0 || col >= cols.length() {
    return ""
  }
  from_any_string(js_get(cols[col], "name"))
}

///|
pub fn Statement::bind_checked(
  self : Statement,
  idx : Int32,
  value : SqlValue,
) -> Result[Unit, SqliteError] {
  if self.state.stmt is None {
    return self.state.owner.state.record(Err(closed_error()))
  }
  if idx <= 0 || idx > 32766 {
    return self.state.owner.state.record(
      Err(sqlite_error(25, b"Invalid SQLite parameter index")),
    )
  }
  let target = idx - 1
  while self.state.bound.length() <= target {
    self.state.bound.push(Null)
  }
  self.state.bound[target] = value
  self.state.owner.state.record(Ok(()))
}

///|
pub fn Statement::bind(self : Statement, idx : Int32, value : SqlValue) -> Bool {
  self.bind_checked(idx, value) is Ok(_)
}

///|
pub fn Statement::clear_bindings_checked(
  self : Statement,
) -> Result[Unit, SqliteError] {
  let state = self.state
  if state.stmt is None {
    return state.owner.state.record(Err(closed_error()))
  }
  if state.cursor is Some(_) {
    return state.owner.state.record(
      Err(
        sqlite_error(
          21, b"Reset the active SQLite cursor before clearing bindings",
        ),
      ),
    )
  }
  state.bound.clear()
  state.owner.state.record(Ok(()))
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
  match self.state.current_row {
    Some(row) => any_to_sql_value(js_get_index(to_any_js(row), col))
    None => Null
  }
}

///|
pub fn Statement::reset_checked(self : Statement) -> Result[Unit, SqliteError] {
  if self.state.stmt is None {
    return self.state.owner.state.record(Err(closed_error()))
  }
  match self.state.finish_cursor() {
    Ok(_) => {
      statement_reset_state(self.state)
      self.state.owner.state.record(Ok(()))
    }
    Err(error) => Err(error)
  }
}

///|
pub fn Statement::reset(self : Statement) -> Unit {
  self.reset_checked() |> ignore
}

///|
pub fn Statement::finalize_checked(
  self : Statement,
) -> Result[Unit, SqliteError] {
  if self.state.stmt is None {
    return Ok(())
  }
  match self.reset_checked() {
    Ok(_) => {
      self.state.stmt = None
      self.state.owner.state.statements -= 1
      Ok(())
    }
    Err(error) => Err(error)
  }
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
