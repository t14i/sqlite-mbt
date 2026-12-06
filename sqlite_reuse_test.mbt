///|
test "reset keeps bindings until explicitly cleared" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  let stmt = db.prepare_checked("SELECT ?1").unwrap()
  stmt.bind_checked(1, Int(23)).unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  assert_eq(stmt.column_int(0), 23)
  stmt.reset_checked().unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  assert_eq(stmt.column_int(0), 23)
  stmt.reset_checked().unwrap()
  stmt.clear_bindings_checked().unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  assert_true(stmt.column(0) is Null)
  stmt.finalize_checked().unwrap()
  db.close_checked().unwrap()
}
