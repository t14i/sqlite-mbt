///|
test "SQLite INTEGER preserves signed 64-bit boundaries" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  let stmt = db.prepare_checked("SELECT ?1").unwrap()
  for
    expected in [
      9007199254740993L,
      -9007199254740993L,
      9223372036854775807L,
      -9223372036854775807L - 1L,
    ] {
    stmt.bind_checked(1, Int64(expected)).unwrap()
    assert_true(stmt.step_checked() is Ok(Row))
    match stmt.column(0) {
      Int64(actual) => assert_eq(actual, expected)
      _ => abort("SQLite INTEGER must be returned as Int64")
    }
    stmt.reset_checked().unwrap()
  }
  stmt.finalize_checked().unwrap()
  db.close_checked().unwrap()
}

///|
test "SQLite last insert rowid preserves integers beyond Number precision" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  db.exec_checked("CREATE TABLE t (id INTEGER PRIMARY KEY)").unwrap()
  db.exec_checked("INSERT INTO t VALUES (9007199254740993)").unwrap()
  assert_eq(db.last_insert_rowid(), 9007199254740993L)
  db.close_checked().unwrap()
}
