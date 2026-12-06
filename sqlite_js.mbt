// Node.js SQLite bindings

///|
#external
pub type NodeDatabaseSync

///|
#borrow(path, opts)
extern "js" fn new_database_sync(
  path : String,
  opts : JsAny,
) -> NodeDatabaseSync =
  #| (path, opts) => new (process.getBuiltinModule("node:sqlite").DatabaseSync)(path, opts)

///|
pub fn NodeDatabaseSync::new(
  path : String,
  returnArrays? : Bool = false,
) -> NodeDatabaseSync {
  let opts = js_new_object()
  js_set(opts, "returnArrays", to_any_bool(returnArrays))
  new_database_sync(path, opts)
}

///|
pub fn NodeDatabaseSync::close(self : NodeDatabaseSync) -> Unit {
  js_call0(to_any_node_db(self), "close") |> ignore
}

///|
pub fn NodeDatabaseSync::exec(self : NodeDatabaseSync, sql : String) -> Unit {
  js_call1(to_any_node_db(self), "exec", to_any_string(sql)) |> ignore
}

///|
pub fn NodeDatabaseSync::prepare(
  self : NodeDatabaseSync,
  sql : String,
) -> NodeStatementSync {
  from_any_stmt(js_call1(to_any_node_db(self), "prepare", to_any_string(sql)))
}

///|
fn NodeDatabaseSync::prepare_values(
  self : NodeDatabaseSync,
  sql : String,
) -> NodeStatementSync {
  let stmt = self.prepare(sql)
  let value = to_any_stmt(stmt)
  js_call1(value, "setReturnArrays", to_any_bool(true)) |> ignore
  js_call1(value, "setReadBigInts", to_any_bool(true)) |> ignore
  stmt
}

///|
extern "js" fn to_any_node_db(v : NodeDatabaseSync) -> JsAny =
  #| (v) => v

///|
#borrow(v)
extern "js" fn from_any_stmt(v : JsAny) -> NodeStatementSync =
  #| (v) => v

///|
#external
pub type NodeStatementSync

///|
extern "js" fn to_any_stmt(v : NodeStatementSync) -> JsAny =
  #| (v) => v

///|
#borrow(v)
extern "js" fn from_any_array(v : JsAny) -> FixedArray[JsAny] =
  #| (v) => v

///|
fn sqlite_arguments(parameters : Array[JsAny]) -> JsAny {
  let args = js_new_array()
  for parameter in parameters {
    js_array_push(args, parameter)
  }
  args
}

///|
pub fn NodeStatementSync::run(
  self : NodeStatementSync,
  anonymous_parameters? : Array[JsAny] = [],
) -> JsAny {
  js_apply(to_any_stmt(self), "run", sqlite_arguments(anonymous_parameters))
}

///|
pub fn NodeStatementSync::all(
  self : NodeStatementSync,
  anonymous_parameters? : Array[JsAny] = [],
) -> Array[JsAny] {
  let args = sqlite_arguments(anonymous_parameters)
  Array::from_fixed_array(from_any_array(js_apply(to_any_stmt(self), "all", args)))
}

///|
pub fn NodeStatementSync::columns(self : NodeStatementSync) -> Array[JsAny] {
  Array::from_fixed_array(from_any_array(js_call0(to_any_stmt(self), "columns")))
}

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
      if is_integer(value) {
        Int(from_any_int(value))
      } else {
        Double(from_any_double(value))
      }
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
  stmt : NodeStatementSync
  owner : Database
  mut bound : Array[SqlValue]
  mut cursor : JsAny?
  mut current_row : JsAny?
  mut done : Bool
}

///|
fn statement_state_new(stmt : NodeStatementSync, owner : Database) -> StatementState {
  { stmt, owner, bound: [], cursor: None, current_row: None, done: false }
}

///|
fn statement_bound_params(state : StatementState) -> Array[JsAny] {
  let params : Array[JsAny] = []
  for value in state.bound {
    params.push(sql_value_to_any(value))
  }
  params
}

///|
fn statement_reset_state(state : StatementState) -> Bool {
  state.current_row = None
  if state.cursor is Some(cursor) {
    match sqlite_attempt(fn() { js_call0(cursor, "return") |> ignore }) {
      Ok(_) => state.cursor = None
      Err(error) => {
        state.owner.last_error = Some(error)
        state.done = true
        return false
      }
    }
  }
  state.done = false
  true
}

///|
priv struct JsSqliteError {
  extended_code : Int
  message : Bytes
}

///|
extern "js" fn catch_sqlite_error(action : () -> Unit) -> JsAny =
  #| (action) => {
  #|   try {
  #|     action();
  #|     return null;
  #|   } catch (error) {
  #|     const code = Number.isInteger(error?.errcode) ? error.errcode : 1;
  #|     return {code, message: String(error?.message ?? error)};
  #|   }
  #| }

///|
fn[T] sqlite_attempt(action : () -> T) -> Result[T, JsSqliteError] {
  let mut value = None
  let error = catch_sqlite_error(fn() { value = Some(action()) })
  if is_nullish(error) {
    Ok(value.unwrap())
  } else {
    Err({
      extended_code: from_any_int(js_get(error, "code")),
      message: string_to_bytes(from_any_string(js_get(error, "message"))),
    })
  }
}

///|
pub struct Database {
  priv db : NodeDatabaseSync
  priv mut last_error : JsSqliteError?
}

///|
fn[T] Database::attempt(self : Database, action : () -> T) -> T? {
  match sqlite_attempt(action) {
    Ok(value) => {
      self.last_error = None
      Some(value)
    }
    Err(error) => {
      self.last_error = Some(error)
      None
    }
  }
}

///|
pub fn Database::open(path : String) -> Database? {
  match sqlite_attempt(fn() { NodeDatabaseSync::new(path) }) {
    Ok(db) => Some({ db, last_error: None })
    Err(_) => None
  }
}

///|
pub fn Database::close(self : Database) -> Unit {
  self.attempt(fn() { self.db.close() }) |> ignore
}

///|
pub fn Database::exec(self : Database, sql : String) -> Bool {
  self.attempt(fn() { self.db.exec(sql) }) is Some(_)
}

///|
pub fn Database::prepare(self : Database, sql : String) -> Statement? {
  match self.attempt(fn() { self.db.prepare_values(sql) }) {
    Some(stmt) => Some({ state: statement_state_new(stmt, self) })
    None => None
  }
}

///|
pub fn Database::query(self : Database, sql : String) -> Statement? {
  self.prepare(sql)
}

///|
pub fn Database::errcode(self : Database) -> Int {
  self.extended_errcode() & 255
}

///|
pub fn Database::errmsg(self : Database) -> Bytes {
  match self.last_error {
    Some(error) => error.message
    None => b""
  }
}

///|
pub fn Database::extended_errcode(self : Database) -> Int {
  match self.last_error {
    Some(error) => error.extended_code
    None => 0
  }
}

///|
fn Database::scalar_int64(self : Database, sql : String) -> Int64 {
  match self.attempt(fn() {
    let stmt = self.db.prepare_values(sql)
    js_call0(to_any_stmt(stmt), "get")
  }) {
    Some(row) if !is_nullish(row) =>
      match any_to_sql_value(js_get_index(row, 0)) {
        Int64(value) => value
        _ => 0L
      }
    _ => 0L
  }
}

///|
pub fn Database::changes(self : Database) -> Int {
  self.scalar_int64("SELECT changes()").to_int()
}

///|
pub fn Database::last_insert_rowid(self : Database) -> Int64 {
  self.scalar_int64("SELECT last_insert_rowid()")
}

///|
pub fn Database::busy_timeout(self : Database, ms : Int) -> Bool {
  let _ = self
  let _ = ms
  false
}

///|
#borrow(db)
extern "js" fn node_get_autocommit(db : NodeDatabaseSync) -> Bool =
  #| (db) => !db.isOpen || !db.isTransaction

///|
pub fn Database::get_autocommit(self : Database) -> Bool {
  node_get_autocommit(self.db)
}

///|
pub fn Database::total_changes(self : Database) -> Int {
  self.scalar_int64("SELECT total_changes()").to_int()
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
#borrow(result)
extern "js" fn cursor_done(result : JsAny) -> Bool =
  #| (result) => result.done

///|
pub fn Statement::step(self : Statement) -> Bool {
  let state = self.state
  if state.done {
    return false
  }
  let cursor = match state.cursor {
    Some(cursor) => cursor
    None => {
      let arguments = sqlite_arguments(statement_bound_params(state))
      match state.owner.attempt(fn() {
        js_apply(to_any_stmt(state.stmt), "iterate", arguments)
      }) {
        Some(cursor) => {
          state.cursor = Some(cursor)
          cursor
        }
        None => {
          state.done = true
          return false
        }
      }
    }
  }
  state.current_row = None
  match state.owner.attempt(fn() { js_call0(cursor, "next") }) {
    Some(result) if !cursor_done(result) => {
      state.current_row = Some(js_get(result, "value"))
      true
    }
    Some(_) => {
      state.cursor = None
      state.done = true
      false
    }
    None => {
      state.done = true
      false
    }
  }
}

///|
pub fn Statement::execute(self : Statement) -> Bool {
  if !statement_reset_state(self.state) {
    return false
  }
  self.state.owner.attempt(fn() {
    self.state.stmt.run(anonymous_parameters=statement_bound_params(self.state))
  }) is Some(_)
}

///|
extern "js" fn to_any_js(v : JsAny) -> JsAny =
  #| (v) => v

///|
pub fn Statement::column_int(self : Statement, col : Int) -> Int {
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
pub fn Statement::column_text(self : Statement, col : Int) -> Bytes {
  match self.state.current_row {
    Some(row) => any_to_bytes(js_get_index(to_any_js(row), col))
    None => string_to_bytes("")
  }
}

///|
pub fn Statement::column_count(self : Statement) -> Int {
  match self.state.owner.attempt(fn() { self.state.stmt.columns() }) {
    Some(columns) => columns.length()
    None => 0
  }
}

///|
/// Return the declared name of the `col`-th column in the result set.
/// Returns "" when `col` is out of range. Mirrors sqlite3_column_name.
pub fn Statement::column_name(self : Statement, col : Int) -> String {
  match self.state.owner.attempt(fn() { self.state.stmt.columns() }) {
    Some(columns) if col >= 0 && col < columns.length() =>
      from_any_string(js_get(columns[col], "name"))
    _ => ""
  }
}

///|
pub fn Statement::bind(self : Statement, idx : Int, value : SqlValue) -> Bool {
  if idx <= 0 {
    return false
  }
  let target = idx - 1
  while self.state.bound.length() <= target {
    self.state.bound.push(Null)
  }
  self.state.bound[target] = value
  true
}

///|
pub fn Statement::bind_all(self : Statement, values : Array[SqlValue]) -> Bool {
  self.state.bound = values
  true
}

///|
pub fn Statement::column(self : Statement, col : Int) -> SqlValue {
  match self.state.current_row {
    Some(row) => any_to_sql_value(js_get_index(to_any_js(row), col))
    None => Null
  }
}

///|
pub fn Statement::reset(self : Statement) -> Unit {
  statement_reset_state(self.state) |> ignore
}

///|
pub fn Statement::finalize(self : Statement) -> Unit {
  statement_reset_state(self.state) |> ignore
}

///|
pub fn Statement::iter(self : Statement) -> Iter[Statement] {
  self.reset()
  Iter::new(fn() { if self.step() { Some(self) } else { None } })
}
