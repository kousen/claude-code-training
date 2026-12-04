# Claude Code workshop: course review recommendations

December 4, 2026 · Review brief, not an implementation plan already approved

**Recommendation:** Finish and time one Lyrics Trainer lab before rewriting the deck. Learners should plan a small change, prove a test can catch the wrong behavior, make the change, and review the diff. Keep the other projects as a library rather than live setup requirements.

See the [five-hour pilot run sheet](five-hour-run-sheet.md) for the proposed agenda. The two narrow slide repairs are a separate commit (`7c3a82b`); they can ship independently of the redesign.

## Evidence checked

- **Pacing:** The [Codex revision](https://github.com/kousen/codex-training/compare/7513ccf...b8e8f8af) starts a lab immediately after launch, returns to it after teaching permissions, reuses the refactoring example for MCP, and makes large projects take-home. The Claude Code [agenda](slides.md#todays-agenda) has breaks already, but its [advanced lab](lab_handout.md#lab-6-advanced-workflows) assigns about 83 minutes of live work across eight parts while test generation is take-home. The separate [four-hour outline](half-day-outline.md) budgets 280 minutes.
- **Lyrics Trainer:** A clean install, `npm test`, and `npm run build` succeeded on macOS. Vitest reported 41 passed and one skipped across eight test files. In an isolated checkout, temporarily changing `processLyricsText` in [`src/script.ts`](exercises/javascript/lyrics-trainer/src/script.ts) to uppercase instead of trim still yielded the same 41 passes. The original file was restored. [`tests/utils.test.ts`](exercises/javascript/lyrics-trainer/tests/utils.test.ts) tests a local imitation of the parser, not the production function. This finding is about the tested behavior, not a claim that none of the suite is useful.
- **Docs and prerequisites:** The [exercise index](exercises/README.md) names `javascript/api-client` and `java/spring-boot-service`, neither present in the reviewed tree. The [handout](lab_handout.md#prerequisites) requests multiple language environments and osquery. The [public listing](https://www.oreilly.com/live-events/agentic-coding-with-claude-code/0642572184049/) still describes a multi-language hands-on path. Actual registrant instructions were not verified.
- **Builds:** The Slidev production build passed with the narrow slide fixes. An offline, targeted Certificate Service validator test run was blocked by a local socket restriction before tests started. The complete Java, Python, and Grails exercise paths and the timed pilot were not executed.

## Priorities

### 1. Finish the live pilot lab

- Teach a behavior-preserving parser refactor. Define one acceptance example with mixed-case text, extra whitespace, and blank lines. The test must call the implementation used by the app, preserve original case and order, trim boundaries, and omit blank lines.
- Prepare a starter, a test checkpoint, and a known-good result. During rehearsal, temporarily break one behavior in a disposable checkout: the new test must go red, then return to green after restoration. Run `npm test` and `npm run build`; keep a clean diff and short test transcript for learners blocked on setup.
- Give each live lab a specific starting folder, one observable result, a check command, and a cut point. Reuse the same diff for the review skill, and keep the hook and MCP exercises bounded. Time a first-time run; keep the breaks and protected Q&A even if an optional demo slips.

### 2. Align the slides and learner instructions

- Keep the Decision Ladder. Use one example to distinguish a Git branch (isolates version history), `CLAUDE.md` (instructs the model), and permissions/sandboxing (constrains actions). Start from an explicit, rehearsed permission mode rather than relying on a universal default. See [Anthropic’s permission documentation](https://code.claude.com/docs/en/permissions).
- Repair the [hook README](hooks-examples/README.md#hook-configuration) and matching handout examples as well as the slide. Use a single project-local, harmless example with a working matcher and fixture. See [Anthropic’s hook guide](https://code.claude.com/docs/en/hooks-guide). Leave advanced hooks, Agent Teams, dynamic workflows, SDK, Mods and remote surfaces in reference material.
- Synchronize the live agenda in the deck, handout, instructor run sheet, and event copy. Keep one prerequisite check for Git, Claude Code sign-in and verified Node/npm. Correct the exercise index and either re-time or clearly label the separate four-hour variant.

### 3. Keep alternate projects, but label their readiness

| Project | Recommended role | Before calling it runnable |
|---|---|---|
| Lyrics Trainer | Primary live project | Finish the tested pilot and verify setup from a clean checkout. |
| Certificate Service | Java take-home | Start with a narrow validator exercise on the documented JDK. Separate that command from tests requiring more infrastructure. |
| Weather App | Python take-home | Supply a recorded API response and an offline first exercise. Make live API access optional. |
| Flask API | Legacy code-reading/refactor | Reconcile the instructor guide’s old dependency-upgrade scenario with the newer checked-in pins. Don't reintroduce obsolete packages just to make the old script work. |
| Grails Shopping Service | Legacy code-reading | The project declares Grails 2.4.3. Offer a runnable variant only after a supported setup is verified. |

### 4. Catch drift before delivery

- Add a small pull-request check that runs the live starter’s test/build commands and the Slidev build from locked installs. Keep release publication separate. Test the live examples without API keys or paid model calls wherever possible.
- Before publishing a new live path, rehearse the five blocks with the actual setup, including the fallback when a learner cannot sign in or the MCP server is unavailable. Do not replace the working workshop deck until the pilot has been timed.

## Prompt for Claude Code

```text
Review course-review-recommendations.md and five-hour-run-sheet.md against this branch. Do not edit or commit anything yet. Check whether the proposed Lyrics Trainer test would exercise production code and find the smallest viable starter/checkpoint design. Call out anything the review missed, especially setup friction, timing, or source/docs drift. Return three prioritized recommendations with file references, and clearly distinguish checked findings from ideas that still need rehearsal.
```
