---
name: review-lyrics-change
description: Review the current branch's changes to the lyrics-trainer project before committing. Use when asked to review a lyrics change, check a parser refactor, or confirm that tests exercise production code. Reports findings and never edits files.
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git diff *)
  - Bash(git status *)
---

# Review a lyrics-trainer change

Review the changes on the current branch against `main`. Report what you find. Do not edit, create, or delete files.

## Steps

1. Run `git diff main --stat` and `git diff main` to see what changed. If the diff is empty, run `git status --short` and review the uncommitted changes instead.
2. For each function added or changed under `src/`, find the test that covers it in `tests/`.
3. Apply the checks below.
4. Report the findings.

## Checks

- **Tests call production code.** A test must import the function from `src/`. A test that defines its own copy of the logic proves nothing about the app, so flag it and name the copy.
- **Browser imports resolve.** This project compiles with `tsc` and has no bundler. Every relative import in `src/` must end in `.js`, or the browser cannot load the compiled file.
- **Behavior is preserved.** The lyrics parser trims each line, drops blank lines, and keeps case and line order. Flag any change to that.
- **No duplicated parsing.** Text imports and file imports should share one parser.
- **Generated files stay out of git.** Compiled output under `public/` (such as `public/script.js`) should be ignored, not committed.

## Report format

List findings from most to least serious. For each one give the file and line, what is wrong, and the smallest fix. If a check passes, say so in one line. End with a one-line verdict: ready to commit, or not yet.
