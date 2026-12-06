///|
test "Node reports primary and extended SQLite codes for expected conflicts" {
  let db = Database::open(":memory:").unwrap()
  assert_true(
    db.exec("CREATE TABLE records (id INTEGER PRIMARY KEY, value TEXT UNIQUE)"),
  )
  assert_true(db.exec("INSERT INTO records VALUES (1, 'one')"))

  let insert = db.prepare("INSERT INTO records VALUES (1, 'two')").unwrap()
  assert_false(insert.execute())
  assert_eq(db.errcode(), 19)
  assert_eq(db.extended_errcode(), 1555)
  assert_true(db.errmsg().length() > 0)
  insert.finalize()

  let returning = db
    .prepare("INSERT INTO records VALUES (2, 'one') RETURNING id")
    .unwrap()
  assert_false(returning.step())
  assert_eq(db.errcode(), 19)
  assert_eq(db.extended_errcode(), 2067)
  returning.finalize()

  assert_true(db.exec("INSERT INTO records VALUES (2, 'two')"))
  assert_eq(db.errcode(), 0)
  db.close()
}

///|
test "Node open and prepare return failure through the MoonBit API" {
  assert_true(Database::open("/:sqlite-test-does-not-exist:/db.sqlite") is None)
  let db = Database::open(":memory:").unwrap()
  assert_true(db.prepare("SELECT FROM malformed_sql") is None)
  assert_eq(db.errcode(), 1)
  assert_true(db.errmsg().length() > 0)
  db.close()
  assert_false(db.exec("SELECT 1"))
  assert_true(db.errcode() != 0)
}
