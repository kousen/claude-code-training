# Security test design: flask-api findings F1 to F12

Target: `exercises/python/flask-api` (`app.py`, `database.py`, `config.py`). Source of findings: `SECURITY_NOTES.md` in this folder, which uses the same ids.

This is a design, not a suite. It describes 30 test functions: 12 primary tests (one per finding), 5 extra tests that also fail today, and 13 guard tests that pass today and must keep passing, so that a fix cannot succeed by rejecting everything.

## How the "today" behaviour was established

Nothing in the project was run, and the real databases and `image_pool/` were not opened. Each "today" statement below comes from three sources:

1. Reading `app.py`, `database.py`, `config.py` and the two templates the assertions depend on (`private_page.html`, `admin.html`).
2. Running the exact SQL strings that `database.py` builds against an in-memory SQLite database (Python 3.11.9).
3. Running a throwaway Flask app (not the project's) under the project's `.venv` (Flask 3.1.2, Werkzeug 3.1.3) to confirm how the test client handles the inputs: quotes and spaces in a URL path reach the view unchanged, `session_transaction()` can store a payload string as `current_user`, and an unhandled exception becomes a plain 500 response.

Two facts from that work shape several tests and are worth knowing before reading the sections.

**The `(id)` binding bug blocks every delete.** `database.py` lines 34, 41, 50, 104 and 149 pass `(id)` instead of `(id,)`. SQLite then treats the string as a sequence of characters, so any value longer than one character raises `sqlite3.ProgrammingError: Incorrect number of bindings supplied`. The reviewer listed this as out of scope, but its effect is larger than the note suggests: today no note, image or user with a realistic id can be deleted through the app at all. This changes the "today" outcome of F1, F2, F4 and F10, and it means a test of the form "the owner can still delete their own note" fails today for a reason unrelated to any finding. Those tests are deliberately left out; add them when the binding bug is fixed.

**`debug=True` does not apply under the test client.** It is only passed to `app.run()` at `app.py:204`. Under the test client, an unhandled exception is a plain 500, not the Werkzeug debugger page.

## Test setup

### What has to be added

- `pytest` is not in `requirements.txt`. Add it to a new `requirements-dev.txt` (`pytest>=8`). The project's `.venv` already contains pytest 8.3.4, so nothing needs installing on this machine.
- A `pytest.ini` in the project root, so that `import app`, `import database` and Flask's `from_object('config')` resolve without relying on the working directory:

  ```ini
  [pytest]
  pythonpath = .
  testpaths = tests
  ```

- Three files under `tests/`: `conftest.py`, `test_sql_injection.py` (F1, F2, F3, F4, F11) and `test_input_validation.py` (F5 to F10, F12).
- No other packages. The valid PNG used by the upload tests is built with `struct` and `zlib`, so the tests do not need Pillow even if the F12 fix uses it.
- The `.venv` also contains `pytest-flask`. It only activates when a fixture named `app` exists, so do not define one. The fixtures below are named `client`, `state` and `seeded`.

### How state is isolated

`database.py` holds three module-level strings, `user_db_file_location`, `note_db_file_location` and `image_db_file_location`, all relative paths under `database_file/`. Every function reads its string at call time and opens a new connection. `app.py` imports the functions with `from database import ...`, but the functions still read the globals of the `database` module, so replacing those three attributes redirects every query, including the ones made by routes.

The upload folder is read at request time from `app.config['UPLOAD_FOLDER']` (`app.py` lines 123, 136, 137, 169, 170).

One autouse fixture redirects all four to `tmp_path`. It must be autouse: the real paths are relative to the working directory, so a single test that skipped the fixture would read and write the real course data.

```python
# tests/conftest.py
import hashlib, sqlite3, struct, zlib
from contextlib import closing
from types import SimpleNamespace
import pytest
import database
from app import app as flask_app

DDL = {
    "users":  ("user_db_file_location",  "CREATE TABLE users (id TEXT, pw TEXT)"),
    "notes":  ("note_db_file_location",  "CREATE TABLE notes (user TEXT, timestamp TEXT, note TEXT, note_id TEXT)"),
    "images": ("image_db_file_location", "CREATE TABLE images (uid TEXT, owner TEXT, name TEXT, timestamp TEXT)"),
}

@pytest.fixture(autouse=True)
def state(tmp_path, monkeypatch):
    upload = tmp_path / "image_pool"
    upload.mkdir()
    for table, (attr, ddl) in DDL.items():
        path = tmp_path / f"{table}.db"
        monkeypatch.setattr(database, attr, str(path))
        with closing(sqlite3.connect(path)) as conn:
            conn.execute(ddl)
            conn.commit()
    monkeypatch.setitem(flask_app.config, "UPLOAD_FOLDER", str(upload))
    monkeypatch.setitem(flask_app.config, "TESTING", False)
    monkeypatch.setitem(flask_app.config, "PROPAGATE_EXCEPTIONS", False)
    return SimpleNamespace(upload=upload)
```

Notes on the fixture:

- The table schemas are inferred, not copied. The column order in each `CREATE TABLE` is taken from the positional `INSERT` statements in `database.py` (lines 58, 95 and 113), and the column names from the `SELECT` and `DELETE` statements. The repository contains no `CREATE TABLE` statement, and the real databases were not opened, so column types and constraints are inferred. See "Not determined" at the end.
- `TESTING` stays `False` and `PROPAGATE_EXCEPTIONS` is forced to `False` so that a crash in a route arrives as a 500 response and every test can assert on a status code. Forcing it also keeps the result the same if `FLASK_DEBUG` is set in the developer's shell.
- `monkeypatch` restores the module attributes and config keys after each test. This matters because `app` is a module-level singleton shared by all tests.
- Importing `app` does not open a database, so the import is safe before the fixture runs.

### Seeding

Seed with `sqlite3` directly, not with `add_user` or `write_note_into_db`, so that the arrange step does not depend on the code under test. A `seeded` fixture inserts the following, in this order (Bob's rows first, because several payloads return "the first row"):

| Table | Rows |
|---|---|
| `users` | `ADMIN` / `admin-pw`, `ALICE` / `alice-pw`, `BOB` / `bob-pw`. The `pw` column holds `hashlib.sha256(pw.encode()).hexdigest()`, which is what `verify` compares against. |
| `notes` | (`BOB`, timestamp, `BOB-NOTE-7f3a`, `NOTE_BOB`), then (`ALICE`, timestamp, `ALICE-NOTE-91c4`, `NOTE_ALICE`) |
| `images` | (`IMG_BOB`, `BOB`, `bob-cat.png`, timestamp), then (`IMG_ALICE`, `ALICE`, `alice-dog.png`, timestamp) |
| upload folder | `<IMG_BOB>-bob-cat.png` and `<IMG_ALICE>-alice-dog.png`, each containing `png_bytes()` |

Constants: `NOTE_BOB = "b2" * 20`, `NOTE_ALICE = "a1" * 20`, `IMG_BOB = "b" * 40`, `IMG_ALICE = "a" * 40`. They are 40 characters, like the SHA-1 ids the app generates, and contain no `-`, because the app finds an image file by splitting its name on the first `-`.

### Helpers

```python
@pytest.fixture
def client():
    return flask_app.test_client()

def login_as(client, user):            # also used for ADMIN and for forged values
    with client.session_transaction() as sess:
        sess["current_user"] = user

def session_user(client):
    with client.session_transaction() as sess:
        return sess.get("current_user")

def table_rows(table):                  # full snapshot, for "rows unchanged" assertions
    attr = DDL[table][0]
    with closing(sqlite3.connect(getattr(database, attr))) as conn:
        return conn.execute(f"SELECT * FROM {table} ORDER BY rowid").fetchall()

def upload_files(state):
    return sorted(p.name for p in state.upload.iterdir())

def png_bytes():                        # a valid 1x1 PNG, 69 bytes
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(b"\x00\xff\x00\x00"))
            + chunk(b"IEND", b""))
```

**Logged-in and ADMIN sessions.** Every route decides who the caller is by reading `session["current_user"]` and nothing else. `login_as(client, "ALICE")` and `login_as(client, "ADMIN")` therefore give a logged-in session and an admin session without touching `/login`. `session_transaction()` signs the cookie with the app's own `SECRET_KEY`, so no cookie is forged by hand. The real `/login` route is used only in the F7, F8 and F11 tests, where it is the thing under test.

**Sending payloads.** Pass the payload in the path as a plain string, for example `client.get("/delete_note/x' UNION SELECT 'ALICE")`. The test client percent-encodes it and the view receives the original string (confirmed with the throwaway app). A payload containing `/` cannot be used in a path, because the route converter does not match it.

## Post-fix behaviour choices

Several findings leave the correct response open. These are the choices this design makes. Each assertion on a status code depends on the choice in its row; the assertions on rows and files do not.

| Situation | Choice | Reason |
|---|---|---|
| A route that needs a session is called without one (F1, F2, F5, F6) | 401, before any database or file work | The app already has `abort(401)` and a 401 page. |
| Logged-in caller, note or image id matches nothing (F1, F2) | 404 | The reviewer's stated fix. |
| `write_note` with missing or blank text (F5) | 400 | A malformed request, and the route has no page to re-render. |
| `login` with `id` or `pw` missing (F7, F8) | Same as any failed login: 302 to `/`, no `current_user` in the session | A different response for "known id" is what leaks account names in F8. |
| `add_user` with a rejected id or password (F9, F10) | 200, `admin.html` re-rendered, no row added | The route already does this for an id containing a space or a quote. |
| `upload_image` with a file that is not an image (F12) | 302 to `/private/`, nothing stored | The route already redirects for every other rejected upload. |
| `verify` called with an id that matches no user (F11) | Returns `False` | See F11: the one-line fix alone would raise `TypeError`. |
| Account id and password rules (F10) | Id matches `[A-Za-z0-9_]{1,32}`; password at least 8 characters | The reviewer's proposal. |

## F1. SQL injection in `match_user_id_with_note_id`

- **Test:** `test_delete_note_treats_malicious_id_as_unknown_note` in `tests/test_sql_injection.py`, parametrized over three payloads.
- **Level:** request test through the client. The finding is about what an HTTP caller can learn and do through `/delete_note/<note_id>`, and the fix has a route-level half (return 404) that a unit test of the database function cannot see.
- **Arrange:** `seeded`; `login_as(client, "ALICE")`; `before = table_rows("notes")`.
- **Act:** `client.get("/delete_note/" + payload)` for each of:
  1. `'`
  2. `' OR '1'='1`
  3. `x' UNION SELECT 'ALICE`
- **Assert:** the status is 404 for all three, and `table_rows("notes") == before`. A payload is only a note id that matches nothing, so all three get the same answer as any unknown id.
- **Today:** the three payloads produce three different responses, which is the oracle the reviewer describes. Payload 1 is a syntax error (`OperationalError`), so 500. Payload 2 returns the first row's owner, `BOB`, which is not Alice, so 401. Payload 3 returns the attacker-chosen value `ALICE`, the ownership check passes, and `delete_note_from_db` then raises `ProgrammingError` because of the binding bug, so 500. None is 404.
- **Extra cases:**
  - `test_delete_note_anonymous_unknown_id_is_401` (request, fails today). No session, `GET /delete_note/does-not-exist`. Assert 401 and notes unchanged. Today `fetchone()` returns `None` and `[0]` raises `TypeError`, so 500. This test also guards a trap in the fix: if the function is changed to return `None` for an unknown id and the route still compares it with `session.get("current_user", None)`, then `None == None` is true for an anonymous caller and the route proceeds to the delete and redirects. The response must never be 302. If the team prefers 404 for anonymous callers, change the expected status; the choice here is 401.
  - `test_match_user_id_with_note_id_returns_owner_for_real_id` (unit, guard). `match_user_id_with_note_id(NOTE_BOB) == "BOB"`. Passes today and must still pass.

**Where the code differs from the finding.** The reviewer says a UNION payload "can return an attacker-chosen owner value". That is correct, and payload 3 shows it. It does not lead to a deleted note today: the delete that follows fails on the binding bug. It would not lead to one after that bug is fixed either, because the delete uses the same payload string as its key and matches no row. The real impact of F1 is the unauthenticated query and the 401-versus-500 oracle, not deletion.

## F2. SQL injection in `match_user_id_with_image_uid`

- **Test:** `test_delete_image_treats_malicious_uid_as_unknown_image` in `tests/test_sql_injection.py`, parametrized over the same three payloads as F1.
- **Level:** request test, for the same reason as F1, and because the route also touches files.
- **Arrange:** `seeded`; `login_as(client, "ALICE")`; snapshot `table_rows("images")` and `upload_files(state)`.
- **Act:** `client.get("/delete_image/" + payload)`.
- **Assert:** the status is 404, the `images` rows are unchanged, and `upload_files(state)` still lists both seeded files.
- **Today:** 500, 401 and 500 for the three payloads, by the same paths as F1 (`app.py:132`, then `delete_image_from_db` at `app.py:134`). Rows and files are unchanged today as well, so the status code is what fails.
- **Extra cases:**
  - `test_delete_image_anonymous_unknown_uid_is_401` (request, fails today with 500). Same design and same `None == None` trap as the F1 extra.
  - `test_match_user_id_with_image_uid_returns_owner_for_real_uid` (unit, guard). `match_user_id_with_image_uid(IMG_BOB) == "BOB"`.

**Where the code contradicts the finding.** The reviewer writes: "If the owner check is spoofed, `app.py:134` calls `delete_image_from_db` and `app.py:136-137` removes files." Line 134 is reached, but it raises `ProgrammingError` for any uid longer than one character, so lines 136 and 137 never run. With the binding bug fixed, line 134 would delete no row (the key is the payload), and line 136 would raise `IndexError` because no file name starts with the payload. A spoofed owner check therefore cannot remove another user's image, today or later. The test keeps the "files unchanged" assertion because it is cheap and protects against a future change, but F2's real impact is the same as F1's.

## F3. SQL injection in `read_note_from_db`

- **Test:** `test_private_page_forged_session_does_not_list_other_users_notes` in `tests/test_sql_injection.py`.
- **Level:** request test. The payload arrives through the session, and the harm is what the page shows.
- **Arrange:** `seeded`. Set the forged value directly on the client's session: `login_as(client, "' OR '1'='1")`. This stands in for the forged cookie in the finding. The test does not build or sign a cookie itself; `session_transaction()` writes the value and Flask signs it with the app's configured key.
- **Act:** `resp = client.get("/private/")`.
- **Assert:** the status is 200, and the body contains neither `BOB-NOTE-7f3a` nor `ALICE-NOTE-91c4`. The status depends on a choice: the minimal fix (a bound parameter) yields an empty page. If the fix also rejects a session whose user does not exist, expect 401 instead; the body assertion holds either way.
- **Today:** 200, and the body contains both note texts. `.upper()` leaves the payload unchanged, and the query becomes `WHERE user = '' OR '1'='1'`.
- **Extra cases:**
  - `test_read_note_from_db_payload_returns_no_rows` (unit, fails today). `read_note_from_db("' OR '1'='1") == []`. Today it returns both rows. This pins the fix to the function, independent of the template.
  - `test_read_note_from_db_returns_only_own_notes` (unit, guard). `read_note_from_db("alice")` returns exactly one row whose note is `ALICE-NOTE-91c4`. The lowercase input checks that the fix keeps the `.upper()`.

The same request also runs F4's query (`app.py:58`). The F3 assertions look only at note text, so F3 and F4 can be fixed in either order.

## F4. SQL injection in `list_images_for_user`

- **Test:** `test_delete_user_payload_does_not_remove_other_users_image_files` in `tests/test_sql_injection.py`.
- **Level:** request test. The damage is to files in the upload folder, which only the route touches.
- **Arrange:** `seeded`; `login_as(client, "ADMIN")`, set directly on the session; snapshot `upload_files(state)` and `table_rows("images")`. The seeded files matter as much as the rows: the loop at `app.py:168-170` raises `IndexError` on the first image row that has no matching file, so with rows only the test would fail today for the wrong reason and remove nothing.
- **Act:** `client.get("/delete_user/x' OR '1'='1/")`.
- **Assert:** `upload_files(state)` still lists both seeded files, and the `images` rows are unchanged. The test does not assert the status code. After the F4 fix alone the route still reaches `delete_user_from_db`, which raises on the binding bug, so the status stays 500 until that separate bug is fixed.
- **Today:** the finding is confirmed. The query returns both image rows, `app.py:168-170` removes both files, and only then does `delete_user_from_db` raise. The upload folder ends up empty while the `images` rows remain, so the test fails on the file assertion.
- **Extra cases:**
  - `test_private_page_forged_session_does_not_list_other_users_images` (request, fails today). `login_as(client, "x' OR '1'='1")`, then `GET /private/`. Assert the body contains neither `bob-cat.png` nor `alice-dog.png`. Today both appear. This covers the second call site.
  - `test_list_images_for_user_returns_only_own_images` (unit, guard). `list_images_for_user("ALICE")` returns one row whose name is `alice-dog.png`.

## F5. `write_note`: session and note text unchecked

- **Test:** `test_write_note_anonymous_is_401` in `tests/test_input_validation.py`.
- **Level:** request test. Both problems are in the route; `write_note_into_db` is given whatever the route passes.
- **Arrange:** `seeded`, no session; `before = table_rows("notes")`.
- **Act:** `client.post("/write_note", data={"text_note_to_take": "hello"})`.
- **Assert:** the status is 401 and the notes are unchanged.
- **Today:** `session['current_user']` raises `KeyError` at `app.py:87`, so 500.
- **Extra cases:**
  - `test_write_note_missing_or_blank_text_is_400` (request, fails today). `login_as(client, "ALICE")`, then POST with `data={}`, with `{"text_note_to_take": ""}` and with `{"text_note_to_take": "   "}`. Assert 400 and notes unchanged. Today all three return 302 and add a row: the note is `NULL`, an empty string and three spaces respectively. The `NULL` case was confirmed against the inferred schema only (see "Not determined").
  - `test_write_note_valid_text_is_stored` (request, guard). Logged in as Alice, POST `hello`. Assert 302 to `/private/` and exactly one new row with user `ALICE` and note `hello`.

The reviewer also asks for a length cap but gives no number, so no test is designed for it. Once a limit is chosen, add one row to the parametrized test with a note one character over the limit.

## F6. `upload_image`: file saved before the session is read

- **Test:** `test_upload_image_anonymous_saves_nothing` in `tests/test_input_validation.py`.
- **Level:** request test. The defect is the order of two steps inside the route.
- **Arrange:** empty upload folder and empty `images` table (the autouse `state` fixture only, not `seeded`); no session.
- **Act:**

  ```python
  client.post("/upload_image",
              data={"file": (io.BytesIO(png_bytes()), "a.png")},
              content_type="multipart/form-data")
  ```

  The file is a valid PNG so that this test keeps testing the session check after F12 is fixed.
- **Assert:** the status is 401, `upload_files(state) == []`, and `table_rows("images") == []`.
- **Today:** the finding is confirmed. `file.save` at `app.py:123` writes `<sha1>-a.png`, then `session['current_user']` at `app.py:125` raises `KeyError`. The result is a 500 and one orphan file with no database row.
- **Extra case:**
  - `test_upload_image_logged_in_valid_png_is_stored` (request, guard, shared with F12). Logged in as Alice, same POST. Assert 302, exactly one file whose name ends in `-a.png`, and exactly one `images` row with owner `ALICE` and name `a.png`.

## F7. `login`: missing `id` crashes

- **Test:** `test_login_missing_id_is_failed_login` in `tests/test_input_validation.py`.
- **Level:** request test. The crash is in the route, before any database call.
- **Arrange:** `seeded`, no session.
- **Act:** `client.post("/login")` with an empty body, and a second case with `data={"pw": "admin-pw"}`.
- **Assert:** the status is 302, `resp.location == "/"`, and `session_user(client) is None`.
- **Today:** `request.form.get("id")` is `None`, and `.upper()` raises `AttributeError` at `app.py:149`, so 500 in both cases.
- **Extra case:**
  - `test_login_valid_credentials_sets_session` (request, guard). POST `id=alice`, `pw=alice-pw`. Assert 302 and `session_user(client) == "ALICE"`. The lowercase id checks that the fix keeps the upper-casing.

## F8. `login`: missing `pw` crashes

- **Test:** `test_login_missing_pw_is_failed_login` in `tests/test_input_validation.py`, parametrized over `id` in (`ADMIN`, `ALICE`, `NOBODY`). `ALICE` is included because the leak applies to every existing account, not only to `ADMIN`.
- **Level:** request test. The point of the finding is that the two responses differ, which is only visible over HTTP.
- **Arrange:** `seeded`, no session.
- **Act:** `client.post("/login", data={"id": id})`, with no `pw` field.
- **Assert:** for all three ids, the status is 302, the location is `/`, and no user is in the session. Because the test asserts the same outcome for known and unknown ids, it also asserts that the response no longer reveals which accounts exist.
- **Today:** the finding is confirmed, and it is wider than the reviewer's wording: the 500 reveals any existing id, not only `ADMIN`. For `ADMIN` and `ALICE`, the id is in `list_users()`, `verify` runs, and `pw.encode()` at `database.py:25` raises `AttributeError`, so 500. For `NOBODY` the `and` short-circuits, so 302. The `ADMIN` and `ALICE` cases fail today; the `NOBODY` case passes today and is there for the comparison.
- **Extra case:**
  - `test_login_wrong_or_empty_password_is_failed_login` (request, guard). `id=ADMIN` with `pw=wrong`, and with `pw=` (empty). Assert 302 and no session user.

## F9. `add_user`: missing `id` crashes

- **Test:** `test_add_user_missing_id_is_rejected` in `tests/test_input_validation.py`.
- **Level:** request test. The crash is in the route.
- **Arrange:** `seeded`; `login_as(client, "ADMIN")`; `before = table_rows("users")`.
- **Act:** `client.post("/add_user", data={"pw": "longenough1"})`.
- **Assert:** the status is 200, the body contains `The account name is invalid.` (the existing alert in `admin.html`), and the users are unchanged.
- **Today:** `request.form.get('id')` is `None`, and `.upper()` raises `AttributeError` at `app.py:181`, so 500.
- **Extra case:**
  - `test_add_user_without_admin_session_is_401` (request, guard). The same POST with no session, and again as `ALICE`. Assert 401 and users unchanged. This keeps the authorisation check ahead of the new validation.

## F10. `add_user`: weak id check, `pw` unchecked

- **Test:** `test_add_user_rejects_bad_id_or_password` in `tests/test_input_validation.py`, parametrized.
- **Level:** request test. All the validation is in the route; `database.add_user` stores what it is given.
- **Arrange:** `seeded`; `login_as(client, "ADMIN")`; `before = table_rows("users")`.
- **Act:** `client.post("/add_user", data=...)` with each row:

  | Case | `id` | `pw` | Today |
  |---|---|---|---|
  | slash in id | `a/b` | `longenough1` | 302, account `A/B` created |
  | id of 33 characters | `"x" * 33` | `longenough1` | 302, account created |
  | empty password | `dave` | empty string | 302, account created with the hash of an empty string |
  | password field missing | `dave` | not sent | 500, `AttributeError` at `database.py:58` |
  | 7-character password | `dave` | `short7!` | 302, account created |

- **Assert:** for every row, the status is 200 and the users are unchanged. For the two id rows, also assert the body contains `The account name is invalid.`. Do not assert alert text for the password rows, because the template has no password message yet and its wording is the implementer's choice.
- **Today:** every row fails, as shown in the table.
- **Extra case:**
  - `test_add_user_valid_id_and_password_creates_account` (request, guard). `id=carol_1`, `pw=longenough1`. Assert 302 to `/admin/` and that `CAROL_1` is in `list_users()`.

**Where the code differs from the finding.** The reviewer says "an id with `/` can never be deleted". That is true, because `/delete_user/A/B/` matches no route (404). Today it is not special to `/`, though: `delete_user_from_db` raises on the binding bug for every id longer than one character, so no realistic account can be deleted.

## F11. Latent SQL injection in `verify`

- **Test:** `test_verify_union_payload_is_not_authenticated` in `tests/test_sql_injection.py`.
- **Level:** unit test of `database.verify`. The route only calls `verify` when the submitted id is already in `list_users()`, and `/add_user` rejects ids containing a quote, so no request can deliver a payload to this query today. The function is the only level where the flaw is observable.
- **Arrange:** `seeded`. Build `forged_hash = hashlib.sha256(b"pwned").hexdigest()`.
- **Act:** `database.verify("x' UNION SELECT '" + forged_hash, "pwned")`.
- **Assert:** the result is `False`.
- **Today:** the query becomes `SELECT pw FROM users WHERE id = 'x' UNION SELECT '<forged_hash>';`. It returns the attacker's own hash, the comparison succeeds, and `verify` returns `True` for an account that does not exist, with a password the attacker chose. This payload is used instead of the reviewer's `x' OR '1'='1`, which only succeeds if the attacker also knows the first user's password.
- **Note on the fix:** the reviewer's fix is the bound parameter alone. With only that change, this call finds no row, `fetchone()` returns `None`, and `[0]` raises `TypeError`, so the test would still fail. The fix needs to return `False` when no row matches. That is the choice this assertion depends on.
- **Extra cases:**
  - `test_verify_correct_and_wrong_password` (unit, guard). `verify("ALICE", "alice-pw") is True` and `verify("ALICE", "wrong") is False`.
  - `test_login_with_quote_in_id_is_failed_login` (request, guard). POST `/login` with `id=x' OR '1'='1`, `pw=a`. Assert 302 and no session user. It passes today because of the membership check, and it fails if that gate is ever removed while the query is still concatenated.

## F12. `upload_image`: only the extension is checked

- **Test:** `test_upload_image_rejects_non_image_content` in `tests/test_input_validation.py`.
- **Level:** request test. The check belongs in the route, and the outcome is a file on disk plus a database row.
- **Arrange:** empty upload folder and `images` table; `login_as(client, "ALICE")`.
- **Act:** POST `/upload_image` with `data={"file": (io.BytesIO(b"<html><script>alert(1)</script></html>"), "evil.png")}` and `content_type="multipart/form-data"`.
- **Assert:** `upload_files(state) == []` and `table_rows("images") == []`. The status is 302 to `/private/`; today's status is also 302, so the status does not distinguish fixed from unfixed and the two state assertions carry the test.
- **Today:** the finding is confirmed. `allowed_file` looks only at the `.png` suffix, so the HTML is saved as `<sha1>-evil.png` and recorded as Alice's image. The reviewer's "auth needed: effectively yes" is too strong: per F6 the file is saved for an anonymous caller too, and the session is needed only for the database record. The test logs in so that it isolates the content check; the anonymous path is F6's test. No route serves files from the upload folder, so the test asserts on what is stored, not on what can be fetched back.
- **Extra cases:**
  - `test_upload_image_logged_in_valid_png_is_stored` (described under F6). It ensures the content check accepts a real PNG.
  - `test_upload_image_rejects_disallowed_extension` (request, guard). Upload `png_bytes()` named `evil.html`. Assert nothing is saved and no row is added. It passes today and keeps the extension check in place alongside the new content check.

## Coverage table

| Finding | Primary test | Level | Fails today |
|---|---|---|---|
| F1 | `test_delete_note_treats_malicious_id_as_unknown_note` | request | Yes. Gets 500, 401 and 500 for the three payloads; expects 404. |
| F2 | `test_delete_image_treats_malicious_uid_as_unknown_image` | request | Yes. Gets 500, 401 and 500; expects 404. |
| F3 | `test_private_page_forged_session_does_not_list_other_users_notes` | request | Yes. The page contains both users' note texts. |
| F4 | `test_delete_user_payload_does_not_remove_other_users_image_files` | request | Yes. Both image files are removed from the upload folder. |
| F5 | `test_write_note_anonymous_is_401` | request | Yes. Gets 500 (`KeyError`); expects 401. |
| F6 | `test_upload_image_anonymous_saves_nothing` | request | Yes. Gets 500 and one orphan file is left in the upload folder. |
| F7 | `test_login_missing_id_is_failed_login` | request | Yes. Gets 500 (`AttributeError`); expects 302. |
| F8 | `test_login_missing_pw_is_failed_login` | request | Yes, for `ADMIN` and `ALICE`: gets 500, expects 302. The `NOBODY` case passes. |
| F9 | `test_add_user_missing_id_is_rejected` | request | Yes. Gets 500 (`AttributeError`); expects 200 with the alert. |
| F10 | `test_add_user_rejects_bad_id_or_password` | request | Yes. Four cases create an account (302) and one gets 500. |
| F11 | `test_verify_union_payload_is_not_authenticated` | unit | Yes. `verify` returns `True`; expects `False`. |
| F12 | `test_upload_image_rejects_non_image_content` | request | Yes. The HTML file is saved and recorded as an image. |

Extra tests that also fail today (5):

| Finding | Test | Level | How it fails today |
|---|---|---|---|
| F1 | `test_delete_note_anonymous_unknown_id_is_401` | request | 500 (`TypeError`) |
| F2 | `test_delete_image_anonymous_unknown_uid_is_401` | request | 500 (`TypeError`) |
| F3 | `test_read_note_from_db_payload_returns_no_rows` | unit | Returns both rows |
| F4 | `test_private_page_forged_session_does_not_list_other_users_images` | request | The page lists both image names |
| F5 | `test_write_note_missing_or_blank_text_is_400` | request | 302, and a row is added |

Guard tests that pass today and must keep passing (13): `test_match_user_id_with_note_id_returns_owner_for_real_id`, `test_match_user_id_with_image_uid_returns_owner_for_real_uid`, `test_read_note_from_db_returns_only_own_notes`, `test_list_images_for_user_returns_only_own_images`, `test_write_note_valid_text_is_stored`, `test_upload_image_logged_in_valid_png_is_stored`, `test_login_valid_credentials_sets_session`, `test_login_wrong_or_empty_password_is_failed_login`, `test_add_user_without_admin_session_is_401`, `test_add_user_valid_id_and_password_creates_account`, `test_verify_correct_and_wrong_password`, `test_login_with_quote_in_id_is_failed_login`, `test_upload_image_rejects_disallowed_extension`.

## Not determined

- **The real table schemas.** The repository has no `CREATE TABLE` statement, and the real databases were not opened. The fixture's schemas are inferred from the `INSERT` statements and have no constraints. If the real `notes.note` column is `NOT NULL`, the "missing text" case in F5 is a 500 today instead of a stored `NULL`. If `users.id` is a primary key, nothing in this design changes. The tests fail today either way.
- **Version drift.** `requirements.txt` pins Flask 3.1.3 and Werkzeug 3.1.9, but the `.venv` has Flask 3.1.2 and Werkzeug 3.1.3. The test-client checks were made against the installed versions.
- **The suite itself has not been run.** The setup and every "today" outcome were checked piece by piece as described at the top, but no test file exists, so the first run of the implemented suite is the real confirmation.
- **Deletion by the owner.** "Alice can still delete her own note or image" and "ADMIN can delete a user" would be natural guard tests. They fail today on the binding bug, which is outside the twelve findings, so they are not part of this design.
