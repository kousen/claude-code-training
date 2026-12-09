# Security notes: flask-api

This file records the security problems found in `app.py` and `database.py` on 2026-12-09. An automated review produced the findings, and a second pass then re-read every cited line and the route that reaches it. Nothing was run against the app itself; a few SQL statements were tried against a throwaway in-memory SQLite database to confirm how they behave.

This app is an intentionally flawed teaching example. None of the issues below are fixed in this directory.

## How to read this file

- The app is a small Flask site. A logged-in user can save text notes and upload images. The `ADMIN` user can add and delete accounts. Data lives in three SQLite files (`users.db`, `notes.db`, `images.db`), and uploaded files live in `image_pool/`.
- Ids (F1 to F12) and severities are the reviewer's. Twelve findings were reported and all twelve were found in the code. Four needed a detail corrected, and the corrected version is what appears here.
- "What the code does" is traced from the source. Where a line raises an exception that nothing catches, Flask answers with a 500 response. Those status codes were not observed, because the app was not run.
- "Session" means Flask's login cookie. The cookie stores `current_user` and is signed with `SECRET_KEY`, so anyone who knows the key can create a cookie with any `current_user` value. The key is hardcoded (see R1), and F3 and F4 depend on that.
- A **parameterized query** passes values to the database separately from the SQL text, using `?` placeholders. The database then treats the value only as data. The injectable queries below instead build the SQL text by joining strings, so a quote character in the input ends the string and the rest of the input is read as SQL.

## Summary

| Id | Severity | Location | Problem | Login needed? |
|----|----------|----------|---------|---------------|
| F1 | Critical | `database.py:81` | SQL injection through the note id in the URL | No |
| F2 | Critical | `database.py:136` | SQL injection through the image id in the URL | No |
| F3 | High | `database.py:67` | SQL injection through the session user name when listing notes | Yes, with a forged cookie |
| F4 | High | `database.py:122` | SQL injection through the owner name when listing images | Yes: `ADMIN`, or a forged cookie |
| F5 | Medium | `app.py:87` | Saving a note does not check the login or the note text | No to crash it, yes to store a note |
| F6 | Medium | `app.py:123` | An uploaded file is saved before the login is checked | No |
| F7 | Medium | `app.py:149` | Login crashes when `id` is missing | No |
| F8 | Medium | `app.py:150` | Login crashes when `pw` is missing, which reveals valid user ids | No |
| F9 | Medium | `app.py:181` | Adding a user crashes when `id` is missing | Yes: `ADMIN` |
| F10 | Medium | `app.py:187`, `app.py:194` | New user ids are barely checked and passwords are not checked | Yes: `ADMIN` |
| F11 | Medium | `database.py:24` | Injectable login query, currently shielded by an earlier check | No (not exploitable today) |
| F12 | Low | `app.py:118` | Uploads are checked by file extension only | No to store a file |

## Findings

### F1. SQL injection through the note id (Critical)

- **Location:** `database.py:81`, in `match_user_id_with_note_id`
- **Code:**
  ```python
  command = "SELECT user FROM notes WHERE note_id = '" + note_id + "';" 
  ```
- **Reached by:** `GET /delete_note/<note_id>`, function `FUN_delete_note` (`app.py:91`), which calls it at `app.py:93`.
- **Who can reach it:** anyone. Line 93 runs the query in order to compare its result with the session user, so the query runs before any login check.
- **Why it is a problem:** the note id from the URL is joined into the SQL text, so the caller controls the query.
- **Example input:** `GET /delete_note/' OR '1'='1` (spaces sent as `%20`).
- **What the code does:**
  - The query becomes `... WHERE note_id = '' OR '1'='1';` and returns the owner of the first note in the table. For a visitor who is not that owner the comparison fails and the route calls `abort(401)`.
  - A condition that matches no row makes `fetchone()` return `None`, and `[0]` on line 83 raises `TypeError` (a 500).
  - The difference between 401 and 500 answers any yes/no question about the contents of `notes.db`, so every user's notes can be read out one character at a time without logging in. For example `' OR (SELECT substr(note,1,1) FROM notes WHERE user='ALICE')='a' --` gives a 401 when the guess is right and a 500 when it is wrong.
  - `' UNION SELECT 'MALLORY` makes the function return a value the attacker chose, so a logged-in attacker can make the ownership check pass. The delete that follows still fails, because `delete_note_from_db` raises on any id that is not exactly one character long (see R3).
  - The reach is limited to `notes.db`: the connection is opened on that file only, and SQLite's `execute` refuses a second statement, so input such as `x'; DELETE FROM notes; --` raises an error and changes nothing.
- **Fix:** use a parameterized query and handle "no such note". Check the login first, because once the function returns `None` for a missing note, a visitor with no session would otherwise compare `None == None` and pass.
  ```python
  # database.py
  _c.execute("SELECT user FROM notes WHERE note_id = ?;", (note_id,))
  row = _c.fetchone()
  result = row[0] if row else None

  # app.py
  user = session.get("current_user")
  if user is None:
      return abort(401)
  owner = match_user_id_with_note_id(note_id)
  if owner is None:
      return abort(404)
  if owner != user:
      return abort(401)
  ```

### F2. SQL injection through the image id (Critical)

- **Location:** `database.py:136`, in `match_user_id_with_image_uid`
- **Code:**
  ```python
  command = "SELECT owner FROM images WHERE uid = '" + image_uid + "';" 
  ```
- **Reached by:** `GET /delete_image/<image_uid>`, function `FUN_delete_image` (`app.py:130`), which calls it at `app.py:132`.
- **Who can reach it:** anyone, for the same reason as F1.
- **Why it is a problem:** the image id from the URL is joined into the SQL text.
- **Example input:** `GET /delete_image/' OR '1'='1`
- **What the code does:** the same as F1, against `images.db`. The query returns the first image's owner, a visitor who is not that owner gets `abort(401)`, and a condition matching no row raises `TypeError` on line 138. The 401 versus 500 difference lets anyone read the `images` table (ids, owners, file names, timestamps) one character at a time.
- **Correction to the original report:** the report said that once the ownership check is passed, `app.py:134` deletes the database record and `app.py:136-137` remove the file. The code does not get that far. Line 134 calls `delete_image_from_db`, which raises `sqlite3.ProgrammingError` for any id that is not exactly one character long (see R3), so lines 136 and 137 are not reached. No file is removed through this route today. That protection is an accident of another bug and disappears when R3 is fixed.
- **Fix:** the same shape as F1.
  ```python
  _c.execute("SELECT owner FROM images WHERE uid = ?;", (image_uid,))
  row = _c.fetchone()
  result = row[0] if row else None
  ```
  Check the login first in `FUN_delete_image` and return 404 when the owner is `None`.

### F3. SQL injection when listing notes (High)

- **Location:** `database.py:67`, in `read_note_from_db`
- **Code:**
  ```python
  command = "SELECT note_id, timestamp, note FROM notes WHERE user = '" + id.upper() + "';" 
  ```
- **Reached by:** `GET /private/`, function `FUN_private` (`app.py:49`), which calls it at `app.py:52` with `session['current_user']`.
- **Who can reach it:** a request whose session has `current_user` set. A normal login only ever stores an existing user id, and ids containing `'` are rejected when accounts are created (`app.py:187`), so the attack needs a forged session cookie. Forging is possible because the signing key is hardcoded (R1).
- **Why it is a problem:** the user name from the session is joined into the SQL text.
- **Example input:** a forged cookie whose `current_user` is `' OR '1'='1`.
- **What the code does:** the query becomes `... WHERE user = '' OR '1'='1';` and returns every user's notes, which `private_page.html` then shows in the notes table. `.upper()` does not help, because SQL keywords work in upper case. A `UNION SELECT` with three columns puts any other data from `notes.db` into the same table. The same forged value also reaches F4 on line 58, so the page lists every user's images as well.
- **Fix:**
  ```python
  _c.execute("SELECT note_id, timestamp, note FROM notes WHERE user = ?;", (id.upper(),))
  ```
  Also replace the hardcoded key (R1).

### F4. SQL injection when listing images (High)

- **Location:** `database.py:122`, in `list_images_for_user`
- **Code:**
  ```python
  command = "SELECT uid, timestamp, name FROM images WHERE owner = '{0}'".format(owner)
  ```
- **Reached by:** two routes.
  - `GET /delete_user/<id>/`, function `FUN_delete_user` (`app.py:160`), at `app.py:167`, with the id from the URL.
  - `GET /private/`, function `FUN_private`, at `app.py:58`, with `session['current_user']`.
- **Who can reach it:** `/delete_user/` requires the session user to be `ADMIN`. That means the real administrator, or anyone who forges an `ADMIN` cookie (R1). `/private/` needs a forged cookie, as in F3.
- **Why it is a problem:** the owner name is inserted into the SQL text with `.format`, which is the same mistake as string joining.
- **Example input:** `GET /delete_user/x' OR '1'='1/` with an `ADMIN` session.
- **What the code does:** the query returns the image rows of every user. Lines 168 to 170 then loop over them and call `os.remove` on the matching file in `image_pool/` for each one. After the loop, `delete_user_from_db` raises `ProgrammingError` at `database.py:34` (R3), so the request ends in a 500 with the files already gone and the database rows still present. The loop stops early with `IndexError` if a row has no matching file. Because the route is a plain `GET`, a link that the administrator's browser follows appears to be enough to trigger it (R5).
- **Fix:**
  ```python
  _c.execute("SELECT uid, timestamp, name FROM images WHERE owner = ?", (owner,))
  ```

### F5. Saving a note checks neither the login nor the text (Medium)

- **Location:** `app.py:87`, in `FUN_write_note`
- **Code:**
  ```python
  write_note_into_db(session['current_user'], text_to_write)
  ```
- **Reached by:** `POST /write_note` (`app.py:84`).
- **Who can reach it:** anyone can send the request. Storing a note requires a session.
- **Why it is a problem:** the route assumes a logged-in user and a present, sensible `text_note_to_take` field, and checks neither.
- **Example input:** a POST with no cookie; or a logged-in POST with no `text_note_to_take` field.
- **What the code does:** with no session, `session['current_user']` raises `KeyError` (a 500 instead of a 401). With a session and no field, `request.form.get` returns `None` and the insert at `database.py:95` is given `None` as the note text, which SQLite stores as NULL unless the table forbids it. The table definition is not in the source, so that last step was not confirmed. No length limit is applied in the app's code.
- **Fix:**
  ```python
  user = session.get("current_user")
  if user is None:
      return abort(401)
  text = (request.form.get("text_note_to_take") or "").strip()
  if not text or len(text) > 2000:
      return abort(400)
  write_note_into_db(user, text)
  ```

### F6. Uploads are saved before the login is checked (Medium)

- **Location:** `app.py:123` (the save) and `app.py:125` (the first use of the session), in `FUN_upload_image`
- **Code:**
  ```python
  file.save(os.path.join(app.config['UPLOAD_FOLDER'], image_uid + "-" + filename))
  ```
- **Reached by:** `POST /upload_image` (`app.py:106`).
- **Who can reach it:** anyone.
- **Why it is a problem:** the file is written to disk two lines before the code first looks at who is uploading.
- **Example input:** a POST with no cookie and a file part named `file` with the file name `a.png`.
- **What the code does:** the file is saved in `image_pool/`. Line 125 then raises `KeyError` on `session['current_user']` (a 500). The file stays on disk with no database record, so nothing in the app can list or delete it. Each request can be up to 16 MB (`MAX_CONTENT_LENGTH` in `config.py`), so a visitor without an account can fill the disk.
- **Fix:** reject the request before touching the file.
  ```python
  def FUN_upload_image():
      if "current_user" not in session:
          return abort(401)
  ```

### F7. Login crashes when `id` is missing (Medium)

- **Location:** `app.py:149`, in `FUN_login`
- **Code:**
  ```python
  id_submitted = request.form.get("id").upper()
  ```
- **Reached by:** `POST /login` (`app.py:147`).
- **Who can reach it:** anyone.
- **Why it is a problem:** `request.form.get("id")` returns `None` when the field is absent, and `None` has no `.upper()`.
- **Example input:** `POST /login` with an empty body.
- **What the code does:** raises `AttributeError` (a 500). When the app is started as the README describes, the response is the debugger page (R2).
- **Fix:**
  ```python
  id_submitted = request.form.get("id", "").strip().upper()
  pw = request.form.get("pw", "")
  if not id_submitted or not pw:
      return abort(400)
  ```

### F8. Login crashes when `pw` is missing, revealing valid ids (Medium)

- **Location:** `app.py:150`, in `FUN_login`; the crash is at `database.py:25`, in `verify`
- **Code:**
  ```python
  if (id_submitted in list_users()) and verify(id_submitted, request.form.get("pw")):
  ```
- **Reached by:** `POST /login`.
- **Who can reach it:** anyone.
- **Why it is a problem:** `pw` is passed on without a check, and `verify` calls `pw.encode()`.
- **Example input:** `id=admin` with no `pw` field (the README says an `admin` account exists).
- **What the code does:** `verify` only runs when the id exists. For an existing id it raises `AttributeError` at `database.py:25` (a 500). For an unknown id the `and` stops early and the route redirects normally. The two different answers tell a visitor whether any given user id exists.
- **Fix:** the snippet under F7 covers this. Reject a missing or empty `pw` before calling `verify`.

### F9. Adding a user crashes when `id` is missing (Medium)

- **Location:** `app.py:181`, in `FUN_add_user`
- **Code:**
  ```python
  if request.form.get('id').upper() in list_users():
  ```
- **Reached by:** `POST /add_user` (`app.py:177`).
- **Who can reach it:** a session whose user is `ADMIN`.
- **Why it is a problem:** the same missing-field mistake as F7.
- **Example input:** an `ADMIN` POST containing only `pw=x`.
- **What the code does:** raises `AttributeError` (a 500).
- **Correction to the original report:** the report said `app.py:187` fails the same way. Line 187 also reads `request.form.get('id')` without a check, but a request with no `id` never gets there, because line 181 raises first.
- **Fix:** read the field once, with a default, and reject an empty value (see F10).

### F10. New user ids are barely checked and passwords are not checked (Medium)

- **Location:** `app.py:187` (the id check) and `app.py:194` (the call), in `FUN_add_user`
- **Code:**
  ```python
  if " " in request.form.get('id') or "'" in request.form.get('id'):
  ```
  ```python
  add_user(request.form.get('id'), request.form.get('pw'))
  ```
- **Reached by:** `POST /add_user`.
- **Who can reach it:** a session whose user is `ADMIN`.
- **Why it is a problem:** an id is refused only if it contains a space or a `'`. Anything else is accepted, including an empty id and characters that have a meaning in a URL. The password is passed on with no check at all.
- **Example input:** `id=a/b&pw=` ; or `id=bob` with no `pw` field.
- **What the code does:** with no `pw` field, `add_user` raises `AttributeError` at `database.py:58` on `pw.encode()` (a 500). With an empty `pw`, the account is created with the hash of the empty string, so it has a blank password. The id `a/b` is stored as `A/B`. The admin page builds its delete link as `/delete_user/A/B`, and the route `/delete_user/<id>/` accepts a single path segment, so that link does not appear to reach the delete function.
- **Correction to the original report:** the report said an id containing `/` can never be deleted. The cause is wider than that. `delete_user_from_db` raises for every id that is not exactly one character long (R3), so no ordinary account can be deleted through the app today, with or without a `/`.
- **Fix:**
  ```python
  new_id = request.form.get("id", "").strip()
  pw = request.form.get("pw", "")
  if not re.fullmatch(r"[A-Za-z0-9_]{1,32}", new_id) or len(pw) < 8:
      ...  # render admin.html with id_to_add_is_invalid=True
  ```

### F11. Injectable login query, currently shielded (Medium)

- **Location:** `database.py:24`, in `verify`
- **Code:**
  ```python
  _c.execute("SELECT pw FROM users WHERE id = '" + id + "';")
  ```
- **Reached by:** `POST /login`, function `FUN_login`, at `app.py:150`.
- **Who can reach it:** anyone can send the request, but the query only runs when the submitted id exactly equals an existing user id.
- **Why it is a problem:** the id is joined into the SQL text. It is safe today only because of two checks elsewhere: `id_submitted in list_users()` on `app.py:150`, and the rule on `app.py:187` that refuses a `'` in new ids. A change to either one makes this a login bypass.
- **Example input:** `id=x' OR '1'='1&pw=a`
- **What the code does:** the upper-cased id is not in the user list, so the `and` stops and `verify` is never called. The route redirects to the home page without logging in.
- **Fix:**
  ```python
  _c.execute("SELECT pw FROM users WHERE id = ?;", (id,))
  ```

### F12. Uploads are checked by file extension only (Low)

- **Location:** `app.py:118`, in `FUN_upload_image`; the check itself is `allowed_file` at `app.py:102`
- **Code:**
  ```python
  if file and allowed_file(file.filename):
  ```
- **Reached by:** `POST /upload_image`.
- **Why it is a problem:** `allowed_file` looks only at the extension of the file name, which the client chooses. The content is never inspected.
- **Example input:** a file named `evil.png` whose content is HTML.
- **What the code does:** the file is saved in `image_pool/` as `<sha1>-evil.png`. `secure_filename` on line 119 removes path separators, so the name cannot point outside the folder. No route in `app.py` serves files from `image_pool/`, so the app does not hand the content back to a browser, which is why this is rated low.
- **Correction to the original report:** the report said a login is effectively needed. Because of F6 the file is saved for anyone. A session is needed only for the database record that makes the file appear in a user's image list.
- **Fix:** verify the content, for example with Pillow, and fix F6 first.
  ```python
  from PIL import Image
  Image.open(file.stream).verify()   # raises if the content is not an image
  file.stream.seek(0)
  ```

## Related problems outside the review's scope

The review covered three categories: SQL injection, hardcoded secrets, and missing input validation, in `app.py` and `database.py` only. The problems below fall outside that scope. They are not counted as findings, but each was checked against the source in the same way, and several change how the findings above behave.

### R1. Hardcoded session signing key

- **Location:** `config.py:1`
- **Code:** `SECRET_KEY = "fdsafasd"`
- **Why it matters:** Flask signs the session cookie with this key. The key is short and stored in the repository, so anyone who has the source can create a valid cookie with any `current_user`. A cookie for `ADMIN` gives full access to the admin page with no password. **F3 and F4 depend on this**: F3, and the `/private/` path of F4, can only be exploited with a forged cookie, and the `/delete_user/` path of F4 becomes open to anyone who forges an `ADMIN` cookie.
- **Fix:** load the key from the environment, for example `SECRET_KEY = os.environ["SECRET_KEY"]`, and generate it with `python -c "import secrets; print(secrets.token_hex(32))"`.

### R2. Debug mode on all network interfaces

- **Location:** `app.py:204`
- **Code:** `app.run(debug=True, host="0.0.0.0")`
- **Why it matters:** this line runs when the app is started with `python app.py`, which is what the README tells you to do. The app then listens on every network interface, and every unhandled exception (F1, F2 and F5 to F10 all cause them) is answered with the Werkzeug debugger page, which shows source code and stack traces. That page also offers an interactive Python console, protected by a PIN.
- **Fix:** `app.run(debug=False, host="127.0.0.1")`, or take both values from the environment.

### R3. Delete statements pass a string where a tuple is required

- **Location:** `database.py:34`, `41`, `50`, `104` and `149`
- **Code (line 104):** `_c.execute("DELETE FROM notes WHERE note_id = ?;", (note_id))`
- **Why it matters:** `(note_id)` is just the string, not a one-element tuple; the tuple needs a trailing comma. `sqlite3` then treats each character as a separate value and raises `ProgrammingError` unless the string is exactly one character long. Note and image ids are 40-character hashes, so deleting a note or an image always fails after the ownership check has passed. Deleting a user fails for every id that is not one character long, and it fails after the user's image files have already been removed (`app.py:168-170`). This bug is the only reason F1 and F2 cannot be used to delete other users' data today. Fix F1, F2 and F4 before or together with this one.
- **Fix:** `(note_id,)`, `(image_uid,)` and `(id,)`.

### R4. Unsalted SHA-256 password hashes

- **Location:** `database.py:25` and `database.py:58`
- **Code:** `hashlib.sha256(pw.encode()).hexdigest()`
- **Why it matters:** a single fast hash with no salt means equal passwords have equal hashes, and a copied `users.db` can be attacked with precomputed tables or fast guessing.
- **Fix:** `werkzeug.security.generate_password_hash` and `check_password_hash`. Werkzeug is already a dependency.

### R5. Actions that change data use GET and have no CSRF protection

- **Location:** `app.py:91` (`/delete_note/`), `app.py:130` (`/delete_image/`), `app.py:160` (`/delete_user/`)
- **Why it matters:** CSRF (cross-site request forgery) means another website causes a logged-in user's browser to send a request to this app. These routes act on a plain `GET`, so following a link or loading a page that points at them appears to be enough. The app has no CSRF tokens on any route, including the three POST forms. Combined with F4, a single link followed by the administrator would remove every user's image files.
- **Fix:** make these routes `POST` only and add CSRF tokens, for example with Flask-WTF's `CSRFProtect`.

## What was not determined

- The table definitions are not in the source, and the real database files were not opened. Column order, constraints, and which accounts exist are therefore inferred from the queries and the README.
- Response status codes and the routing of unusual URLs (such as a user id containing `/`) are derived from how Flask handles unhandled exceptions and URL rules, not observed.
