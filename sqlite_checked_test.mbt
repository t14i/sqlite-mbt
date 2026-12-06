///|
test "checked sqlite calls preserve the originating primary and extended error" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  db.exec_checked("CREATE TABLE t (val TEXT UNIQUE)").unwrap()
  db.exec_checked("INSERT INTO t VALUES ('value')").unwrap()
  let insert = db.prepare_checked("INSERT INTO t VALUES ('value')").unwrap()
  let violation = match insert.step_checked() {
    Err(error) => error
    Ok(_) => abort("UNIQUE violation should be a SQLite error")
  }
  assert_eq(violation.code, 19)
  assert_eq(violation.extended_code, 2067)
  assert_true(violation.message.length() > 0)
  assert_eq(db.errcode(), 19)
  assert_eq(db.extended_errcode(), 2067)
  insert.finalize_checked() |> ignore
  assert_true(db.prepare_checked("SELECT FROM broken_sql") is Err(_))
  assert_true(violation.message.length() > 0)
  db.close_checked().unwrap()
}

///|
test "checked close retains the original database until its statements are finalized" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  let stmt = db.prepare_checked("SELECT 1").unwrap()
  let busy = match db.close_checked() {
    Err(error) => error
    Ok(_) => abort("close should refuse a live statement")
  }
  assert_eq(busy.code, 5)
  assert_true(stmt.step_checked() is Ok(Row))
  assert_true(stmt.step_checked() is Ok(Done))
  stmt.finalize_checked().unwrap()
  stmt.finalize_checked().unwrap()
  assert_true(stmt.step_checked() is Err(_))
  db.close_checked().unwrap()
  db.close_checked().unwrap()
  assert_true(db.exec_checked("SELECT 1") is Err(_))
}

///|
test "checked SQLite errors retain primary-key and lock codes" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  db
  .exec_checked(
    "CREATE TABLE ids (id INTEGER PRIMARY KEY); INSERT INTO ids VALUES (1), (2);",
  )
  .unwrap()
  match db.exec_checked("INSERT INTO ids VALUES (1)") {
    Err(error) => {
      assert_eq(error.code, 19)
      assert_eq(error.extended_code, 1555)
    }
    Ok(_) => abort("Duplicate primary key should fail")
  }
  let stmt = db.prepare_checked("SELECT id FROM ids").unwrap()
  assert_true(stmt.step_checked() is Ok(Row))
  match db.exec_checked("DROP TABLE ids") {
    Err(error) => assert_eq(error.code, 6)
    Ok(_) => abort("A table with an active reader should be locked")
  }
  stmt.finalize_checked().unwrap()
  db.exec_checked("DROP TABLE ids").unwrap()
  db.close_checked().unwrap()
}

///|
test "checked SQLite errors retain the full code when the page limit is reached" {
  let db = @sqlite.Database::open_checked(":memory:").unwrap()
  db
  .exec_checked("CREATE TABLE payload (value BLOB); PRAGMA max_page_count=2;")
  .unwrap()
  match db.exec_checked("INSERT INTO payload VALUES (zeroblob(1048576))") {
    Err(error) => assert_eq(error.code, 13)
    Ok(_) => abort("A BLOB exceeding the page limit should fail")
  }
  db.close_checked().unwrap()
}
