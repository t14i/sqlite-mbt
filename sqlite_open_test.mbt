///|
test "opening an existing database refuses a missing path" {
  let missing = "/:sqlite-binding-test-no-such-parent:/missing.sqlite"
  for mode in [@sqlite.OpenMode::ReadOnly, @sqlite.OpenMode::ReadWriteExisting] {
    match @sqlite.Database::open_with_mode(missing, mode) {
      Err(error) => assert_eq(error.code, 14)
      Ok(_) =>
        abort("Existing-only SQLite open unexpectedly created a database")
    }
  }
}

///|
test "SQLite open distinguishes in-memory creation and malformed paths" {
  assert_true(
    @sqlite.Database::open_with_mode(":memory:", ReadWriteExisting) is Err(_),
  )
  match @sqlite.Database::open_checked(":memory:\u0000ignored") {
    Err(error) => assert_eq(error.code, 21)
    Ok(_) => abort("SQLite path handling must reject an embedded NUL")
  }
  let db = @sqlite.Database::open_with_mode(":memory:", ReadWriteCreate).unwrap()
  db.close_checked().unwrap()
}
