///|
test "SQLite steps one row before observing an error in the following row" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  let stmt = db
    .prepare_checked("SELECT 1 UNION ALL SELECT abs(-9223372036854775808)")
    .unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  assert_eq(stmt.column_int(0), 1)
  assert_true(stmt.step_checked() is Err(_))
  stmt.finalize_checked() |> ignore
  db.close_checked().unwrap()
}

///|
test "SQLite cursor releases a partially read statement on reset and finalize" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  let stmt = db.prepare_checked("SELECT 1 UNION ALL SELECT 2").unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  assert_eq(stmt.column_int(0), 1)
  stmt.reset_checked().unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  assert_eq(stmt.column_int(0), 1)
  stmt.finalize_checked().unwrap()
  db.close_checked().unwrap()
}
