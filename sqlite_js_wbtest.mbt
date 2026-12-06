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

///|
test "Node bound SQLite INTEGER preserves all signed Int64 bits" {
  let db = Database::open(":memory:").unwrap()
  defer db.close()
  assert_true(db.exec("CREATE TABLE integers (id INTEGER PRIMARY KEY) STRICT"))
  let insert = db.prepare("INSERT INTO integers VALUES (?)").unwrap()
  defer insert.finalize()
  let query = db.prepare("SELECT id FROM integers WHERE id = ?").unwrap()
  defer query.finalize()
  for expected in [
    9007199254740993L,
    -9007199254740993L,
    9223372036854775807L,
    -9223372036854775807L - 1L,
  ] {
    assert_true(insert.bind(1, Int64(expected)))
    assert_true(insert.execute())
    assert_eq(db.last_insert_rowid(), expected)
    assert_true(query.bind(1, Int64(expected)))
    assert_true(query.step())
    guard query.column(0) is Int64(value) else {
      abort("SQLite INTEGER must be returned as Int64")
    }
    assert_eq(value, expected)
    assert_eq(query.column_int(0), expected.to_int())
    assert_false(query.step())
    query.reset()
  }
}

///|
extern "js" fn count_sqlite_row_reads(db : NodeDatabaseSync) -> () -> Int =
  #| (db) => {
  #|   let reads = 0;
  #|   db.function("counted", {useBigIntArguments: true}, (value) => {
  #|     reads++;
  #|     return value;
  #|   });
  #|   return () => reads;
  #| }

///|
test "Node step evaluates one row at a time and releases a partly read statement" {
  let db = Database::open(":memory:").unwrap()
  defer db.close()
  assert_true(db.exec("CREATE TABLE sample (n INTEGER PRIMARY KEY)"))
  assert_true(db.exec("INSERT INTO sample VALUES (1), (2), (3)"))
  let reads = count_sqlite_row_reads(db.db)
  let query = db.prepare("SELECT counted(n) FROM sample ORDER BY n").unwrap()
  assert_eq(reads(), 0)
  for count in [1, 2, 3] {
    assert_true(query.step())
    assert_eq(query.column_int(0), count)
    assert_eq(reads(), count)
  }
  assert_false(query.step())
  assert_false(query.step())
  assert_eq(reads(), 3)

  query.reset()
  assert_true(query.step())
  assert_eq(query.column_int(0), 1)
  assert_eq(reads(), 4)
  query.reset()
  assert_true(query.step())
  assert_eq(query.column_int(0), 1)
  assert_eq(reads(), 5)
  query.finalize()
  assert_eq(reads(), 5)
  assert_true(db.exec("DROP TABLE sample"))
}

///|
test "Node reports a SQLite error when its iterator reaches the failing row" {
  let db = Database::open(":memory:").unwrap()
  defer db.close()
  let query = db
    .prepare("SELECT 1 UNION ALL SELECT abs(-9223372036854775808)")
    .unwrap()
  assert_true(query.step())
  assert_eq(query.column_int(0), 1)
  assert_false(query.step())
  assert_eq(db.errcode(), 1)
  assert_true(db.errmsg().length() > 0)
  assert_true(query.column(0) is Null)
  query.finalize()
  assert_eq(db.errcode(), 1)
}

///|
test "Node autocommit follows SQLite transactions and implicit rollback" {
  let db = Database::open(":memory:").unwrap()
  assert_true(db.get_autocommit())
  assert_true(db.begin_immediate())
  assert_false(db.get_autocommit())
  assert_true(db.savepoint("nested"))
  assert_false(db.get_autocommit())
  assert_true(db.release("nested"))
  assert_false(db.get_autocommit())
  assert_true(db.commit())
  assert_true(db.get_autocommit())

  assert_true(db.exec("BEGIN"))
  assert_false(db.get_autocommit())
  assert_true(db.rollback())
  assert_true(db.get_autocommit())

  assert_true(db.exec("CREATE TABLE unique_ids (id INTEGER PRIMARY KEY)"))
  assert_true(db.exec("INSERT INTO unique_ids VALUES (1)"))
  assert_true(db.exec("BEGIN"))
  assert_false(db.get_autocommit())
  assert_false(db.exec("INSERT OR ROLLBACK INTO unique_ids VALUES (1)"))
  assert_true(db.get_autocommit())
  assert_eq(db.extended_errcode(), 1555)
  db.close()
  assert_true(db.get_autocommit())
}
