///|
test "SQLite exposes actual transaction state" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  assert_true(db.get_autocommit())
  db.exec_checked("BEGIN IMMEDIATE").unwrap()
  assert_false(db.get_autocommit())
  db.exec_checked("ROLLBACK").unwrap()
  assert_true(db.get_autocommit())
  db.exec_checked("BEGIN IMMEDIATE").unwrap()
  db.exec_checked("COMMIT").unwrap()
  assert_true(db.get_autocommit())
  db.close_checked().unwrap()
}

///|
test "SQLite applies the busy timeout to the database" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  assert_true(db.busy_timeout(123))
  let stmt = db.prepare_checked("PRAGMA busy_timeout").unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  assert_eq(stmt.column_int(0), 123)
  stmt.finalize_checked().unwrap()
  db.close_checked().unwrap()
}
