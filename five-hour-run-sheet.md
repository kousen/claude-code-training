# Claude Code: five-hour instructor run sheet

**Pilot draft.** This is a separate teaching path, not a replacement for the current deck or event handout. Rehearse it before using it live. The through-line is one small Lyrics Trainer change: plan it, protect behavior with a real test, make the change, and review the diff.

## Before class

- Ask learners to install Claude Code and confirm sign-in in advance. Use Git and the Node/npm version verified during rehearsal. No global hooks, osquery, Docker, Java, or Python for the live track.
- In `exercises/javascript/lyrics-trainer`, run `npm ci`, `npm test`, and `npm run build` in a clean checkout. The live labs do not require running the app server. Keep a clean instructor branch and a checkpoint after the core lab.
- Prepare a baseline, a test-and-refactor diff, and test output. Keep a sample review, a transcript showing both outcomes of the hook, and a short Context7 transcript. If sign-in or setup stalls, learners can follow those artifacts without stopping the room.
- Rehearse the hook in a disposable checkout and the MCP call with the account and network used for class. Note Windows-compatible instructions or use the demo fallback.

## Clock

| Elapsed | Block | Learner work | Done when | If behind |
|---|---|---:|---|---|
| 0:00–0:30 | 1. Open Claude and plan | 20 min | A local branch exists and the plan names one intended change and how to verify it. No app edits yet. | Share the instructor plan and move on. |
| 0:30–1:20 | 2. Test, refactor, review | 35 min | A test exercises the production parser, the checks pass, and learners can explain the diff. | Provide the prepared test or checkpoint. Keep the diff review live. |
| 1:20–1:30 | Break | | | |
| 1:30–2:20 | 3. Package a review as a skill | 25 min | One project skill reviews the same diff without editing. | Provide the skill file; learners invoke it once. |
| 2:20–2:30 | Break | | | |
| 2:30–3:15 | 4. See a hook enforce a rule | 20 min | A project-local hook allows one scratch edit and blocks an edit to a designated fixture. | Use the prepared transcript for both outcomes. |
| 3:15–3:25 | Break | | | |
| 3:25–4:10 | 5. Ask a focused MCP question | 20 min | Learners can identify the tool result, the source, and what it does or doesn’t establish. | Switch to the transcript after one failed connection attempt. |
| 4:10–4:35 | Protected catch-up | | No new lab. | If on time, one short read-only subagent review is optional. |
| 4:35–5:00 | Q&A and close | | Return to plan, test, change, review. | Finish on time. |

120 minutes of learner work and 30 minutes of breaks. Each block includes explanation, demo, and debrief outside its learner-work budget.

## Lab cues

**1. Plan a bounded change.** Tell the two-minute Lyrics Trainer origin story, then start the class task. Use a scratch branch. Introduce Plan Mode and review permissions at the point of use.

```text
Read src/script.ts. Find how imported lyrics are split, trimmed, and filtered. Propose the smallest way to share the parsing logic between text and file imports. Name the behavior a test must preserve. Do not edit files yet.
```

**2. Verify the code that ships.** `tests/utils.test.ts` currently tests a local stand-in for the parser. Use this as the teaching moment: the new test must call the production parser. A narrow extraction into an importable module is fine; don't reorganize the app. In rehearsal, prepare a checkpoint with the extraction and a test, then temporarily break trimming locally to prove the test catches it. Restore behavior, delegate file imports to the shared parser, and rerun `npm test` and `npm run build`.

```text
Preserve trimming, blank-line removal, and line order. Write one test against the production parser, not a copy in the test. Then reuse that parser for file imports. Run npm test and npm run build, and show the smallest diff that achieves it.
```

**3. Make the checklist reusable.** Create `.claude/skills/review-lyrics-change/SKILL.md` in the exercise project. Ask it to inspect the diff, check whether tests call production code, and report findings without editing. Run `/review-lyrics-change` once on Lab 2’s diff. Skip plugin packaging.

**4. Show a deterministic check.** Use an instructor-prepared project-local `PreToolUse` hook in a disposable checkout. Match `Edit|Write` and restrict the demonstration to two scratch files: one allowed and one designated as protected. Observe the blocked attempt and verify the fixture is unchanged. The format-after-edit slide is an optional contrast for `PostToolUse`, not a second lab.

**5. Use MCP when current docs matter.** Use Context7 for one question: how Vitest's `test.each` would express a second lyrics-input case. Name the docs source and confirm applicability to the installed Vitest version before using it. No code edit is required. Keep auth, server imports, and additional tools out of the live track.

## Keep outside the timed path

- Take-home: from-scratch build, standalone documentation, Flask/Grails modernization, and converting a skill into a plugin.
- Reference or Q&A: status line, Agent Teams, Dynamic Workflows, worktrees, Mods, remote surfaces, and headless/SDK.
- Before adopting this as the default workshop, rehearse all five blocks, prepare the checkpoints and fallbacks listed above, and synchronize the live slide agenda, learner handout, and published event prerequisites.
