# Claude Code Training Labs

This document contains hands-on exercises for learning to use Claude Code for professional development workflows.

Eight labs run in class, in the order below, right after the slides they go with. Together they are about two hours of hands-on time. Each lab names its starting folder, says what "done" looks like, and tells you what to do if you fall behind. The take-home labs at the end go deeper or use other languages.

## Table of Contents

**In class**

| Lab | Topic | Project | Time |
|---|---|---|---|
| [Lab 1](#lab-1-plan-and-explore) | Plan and explore | `lyrics-trainer` | 15 min |
| [Lab 2](#lab-2-test-refactor-review) | Test, refactor, review | `lyrics-trainer` | 30 min |
| [Lab 3](#lab-3-write-a-skill) | Write a skill | `lyrics-trainer` | 15 min |
| [Lab 4](#lab-4-guard-with-a-hook) | Guard with a hook | `lyrics-trainer` | 10 min |
| [Lab 5](#lab-5-build-a-custom-subagent) | Build a custom subagent | `flask-api` | 15 min |
| [Lab 6](#lab-6-workflows-and-agent-teams) | Workflows and agent teams | `flask-api` | 15 min |
| [Lab 7](#lab-7-mcp-servers) | MCP servers | `flask-api` | 10 min |
| [Lab 8](#lab-8-headless-claude-in-scripts-and-ci) | Headless Claude in scripts and CI | `flask-api` | 10 min |

**[Take-home labs](#take-home-labs)**: build a project from scratch, test generation, documentation, legacy refactoring, skill to plugin, more hooks, output styles, CLAUDE.md and AGENTS.md, agent teams on a Java project, surfaces, and mods.

## Prerequisites

- Claude Code installed and signed in (`curl -fsSL https://claude.ai/install.sh | bash`, or Homebrew / WinGet — see slides)
- An active subscription (Pro / Max / Team / Enterprise) **or** API credits via the Claude Console
- Git, and a clone of this repository
- Node.js 22.12 or later, with npm (Labs 1–4)
- `jq` (Lab 8 only)

The in-class labs need nothing else. You read and review the Python project in Labs 5–8 but never run it, so Python is not required. Java, Python, and osquery are used only in the take-home labs.

**Check your setup before class:**

```bash
cd exercises/javascript/lyrics-trainer
npm ci
npm test        # every test should pass
```

### Permission modes (background)

You'll meet a few permission modes during the labs:

- **Manual** — Claude prompts before risky actions. Good for learning. **Since 2.1.284 a fresh install starts in Auto, not Manual.** For these labs, start with `claude --permission-mode manual` (or set `permissions.defaultMode: "manual"` in `~/.claude/settings.json`) so you see the prompts the labs describe.
- **Auto-Accept** (`Shift+Tab`) — blanket approval of write actions. Use when you trust the next few steps.
- **Auto Mode** (the default since 2.1.284) — a background safety classifier decides per action. Modern recommended escape hatch (replaces `--dangerously-skip-permissions`, which still works but is now legacy).
- **`/sandbox`** — sandboxed shell for risky commands. **Note:** `/sandbox` requires WSL 2 — not available on native Windows or WSL 1.

When restricting tools in headless or CI workflows, prefer `--disallowedTools` over `--allowedTools`: with `--permission-mode bypassPermissions`, the allow-list does not constrain tools (re-verified on 2.1.278 — a Write ran despite `--allowedTools "Read"`). For unattended runs, newer flags are a better fit than bypass: `--permission-prompts none` auto-denies anything that would prompt (the permission mode still decides the rest), and `--restricted` removes the command-running tools and `WebFetch` outright and refuses `bypassPermissions`.

## Lab 1: Plan and Explore

**Duration**: 15 minutes
**Project**: `exercises/javascript/lyrics-trainer`
**Goal**: Get oriented in an unfamiliar codebase, then use Plan Mode to agree on one small change before any file is touched

### Setup

Create a new branch for this exercise, then start Claude Code in Manual mode so you see each permission prompt:

```bash
cd exercises/javascript/lyrics-trainer
npm ci
git switch -c parser-refactor
claude --permission-mode manual
```

### Exercises

1. **Get oriented**:
   ```
   Give me an overview of this project: what it does, how it is built, and how it is tested.
   ```

2. **Trace one path through the code**:
   ```
   Trace what happens from the moment a user picks a lyrics file to the first line appearing on screen. Name the functions involved.
   ```

3. **Switch to Plan Mode** with `Shift+Tab` (or type `/plan`), then ask for a plan:
   ```
   Read src/script.ts. Find how imported lyrics are split, trimmed, and filtered. Propose the smallest way to share the parsing logic between text and file imports. Name the behavior a test must preserve. Do not edit files yet.
   ```
   - Plan Mode is read-only: Claude can read and search, but cannot edit
   - Read the plan before you answer it. You are the reviewer

4. **Push back on the plan once**:
   ```
   Which existing tests already cover this parser? Check whether they call the code in src/ or their own copy of it.
   ```
   - This is the finding the next lab is built on. Ask Claude to add it to the plan
   - Don't approve the plan yet. Lab 2 starts from it

5. **Two controls worth knowing now**:
   - `/effort low|medium|high|xhigh|max` sets how hard Claude thinks
   - `/model` (or `Alt+P`) switches models in the middle of a conversation

### Done when

- You are on the `parser-refactor` branch and `git status` shows no changes
- The plan names one change and says how you will verify it

**If you're behind**: read the instructor's plan on screen and move on to Lab 2.

[← Back to Table of Contents](#table-of-contents)

## Lab 2: Test, Refactor, Review

**Duration**: 30 minutes
**Project**: `exercises/javascript/lyrics-trainer` (same session and branch as Lab 1)
**Goal**: Protect behavior with a test that calls the real code, prove the test can fail, make the change, and review the diff

### Exercises

1. **Make the parser testable, and test it**. Approve the plan (or leave Plan Mode with `Shift+Tab`), then:
   ```
   Before changing any behavior, make the parser testable. Move processLyricsText into its own module that src/script.ts imports, and write one Vitest test in tests/ that imports that module directly, not a copy of the logic. The test must show that lines are trimmed, blank lines are dropped, and case and order are preserved. Run npm test and npm run build.
   ```
   - The build may fail the first time. Once `src/script.ts` has an `import`, TypeScript treats it as a module, and its `interface Window` declaration stops being global. Let Claude read the error and fix it
   - Check the new import in `src/script.ts` ends in `.js`. This project has no bundler, so the browser loads the compiled files as they are

2. **Prove the test can fail**:
   ```
   Temporarily change the parser so it upper-cases each line instead of trimming it. Run npm test and tell me which tests fail. Then restore the parser and run the tests again.
   ```
   - Only your new test should fail. The older parser tests in `tests/utils.test.ts` and `tests/file-handling.test.ts` stay green. Why? Open one of them and find out before you go on
   - A test that cannot fail is not protecting anything

3. **Refactor under the test**:
   ```
   processLyricsFile repeats the same split, trim, and filter. Make it call the shared parser. Run npm test and npm run build, then show me the smallest diff that achieves this.
   ```

4. **Review before you commit**:
   ```
   /code-review
   ```
   - Then read `git diff` yourself. You should be able to explain every hunk
   - The build now writes `public/lyrics.js`. Is it ignored by git, like `public/script.js`?

5. **Commit**:
   ```
   Commit this work with a message that says what changed and why.
   ```

6. **Optional**: run `npm run serve` and load the app in a browser to see it still works.

### Done when

- A test in `tests/` imports the parser from `src/`
- `npm test` and `npm run build` both pass
- The work is committed on `parser-refactor`

**If you're behind**: apply the checkpoint your instructor shares, then do steps 2 and 4 on it. Breaking the parser and reading the review are the two steps to keep.

[← Back to Table of Contents](#table-of-contents)

## Lab 3: Write a Skill

**Duration**: 15 minutes
**Project**: `exercises/javascript/lyrics-trainer` (same branch)
**Goal**: Turn the review you just did by hand into a reusable skill

> **Note**: As of Claude Code 2.1, **custom slash commands have been merged into skills**. `.claude/skills/<name>/SKILL.md` is the recommended form; `.claude/commands/<name>.md` still works but is the legacy form. If a command and a skill share a name, the skill wins. Skills support frontmatter for `paths`, `allowed-tools`, `context: fork`, `disable-model-invocation`, `user-invocable`, `model`, and `effort`. Hot-reload — edits take effect immediately. Precedence: `Enterprise > Personal > Project`; plugin skills are namespaced separately.

> **The decision ladder.** Before you build anything, name what you're building:
> - **Prompt** — work happens once.
> - **Skill** — work happens repeatedly, the same way each time. A reusable operating procedure, not a saved prompt. Most installable capabilities you'll use are single skills.
> - **Plugin** — *packaging* for one or more skills. In practice, most plugins bundle a **coherent suite** from one author (Anthropic's `document-skills` plugin contains 16 skills: xlsx, pdf, docx, pptx, canvas-design, brand-guidelines, …). A single-skill plugin is also valid — usually because the distribution channel (an official marketplace) requires the plugin wrapper.
> - **MCP / hook** — orthogonal layers for live access (MCP) or deterministic checks (hooks).
>
> This lab climbs to the second rung. Wrapping a skill as a plugin is a [take-home lab](#from-skill-to-plugin-with-osquery).

### Exercises

1. **Ask Claude to write the skill**:
   ```
   Create a project skill at .claude/skills/review-lyrics-change/SKILL.md. It reviews the current branch's diff against main for this project. It should check that every changed function in src/ has a test that imports it from src/ instead of re-implementing it, check that relative imports in src/ end in .js, and report findings as a short list with file and line. It must never edit files. In the frontmatter, write a description that triggers when I ask to review a lyrics change, and pre-approve Read, Grep, Glob, and Bash(git diff *) in allowed-tools.
   ```
   - Open the file. The frontmatter says when the skill loads and which tools run without a prompt; the body is the procedure
   - `allowed-tools` pre-approves the listed tools for the turn that runs the skill. It does not remove the others, so "never edit" is an instruction here. Lab 4 enforces a rule with a hook, and Lab 5 restricts a subagent's tools

2. **Run it by name** on the diff from Lab 2:
   ```
   /review-lyrics-change
   ```
   - It should report findings and change nothing. Check with `git status`

3. **Let the description trigger it**. Don't name the skill:
   ```
   Review my lyrics change before I push it.
   ```

4. **Improve it**. Skills hot-reload, so edit and run again:
   ```
   Add a check to the review-lyrics-change skill: compiled files under public/ must be ignored by git, not committed.
   ```

   *Reference implementation* (to compare, or if you got stuck): `skills/review-lyrics-change/SKILL.md` at the root of this repo.

> **Sharing**: this exercise project's `.gitignore` excludes `.claude/`, so your skill stays local. In your own repository, commit `.claude/skills/` and the whole team gets the skill.

### Done when

- `/review-lyrics-change` reports on the Lab 2 diff without editing anything

**If you're behind**: copy the reference skill and run it once.

```bash
mkdir -p .claude/skills
cp -r ../../../skills/review-lyrics-change .claude/skills/
```

[← Back to Table of Contents](#table-of-contents)

## Lab 4: Guard with a Hook

**Duration**: 10 minutes
**Project**: `exercises/javascript/lyrics-trainer` (same branch)
**Goal**: See a hook enforce a rule that an instruction can only request

A rule in `CLAUDE.md` asks Claude to behave a certain way. A hook is a command that Claude Code itself runs, so it applies every time. Here the rule is: never hand-edit `package-lock.json`.

### Exercises

1. **Ask Claude to add the hook** to this project (not your global settings):
   ```
   Add a PreToolUse hook to this project's .claude/settings.json that blocks any Edit or Write to package-lock.json. It should exit with code 2 and say to change package.json and run npm install instead. Use a matcher group for Edit|Write that contains a hooks array.
   ```

   Compare the result with this working version:
   ```json
   {
     "hooks": {
       "PreToolUse": [
         {
           "matcher": "Edit|Write",
           "hooks": [
             {
               "type": "command",
               "if": "Edit(package-lock.json)",
               "command": "echo 'package-lock.json is generated. Change package.json and run npm install instead.' >&2; exit 2"
             },
             {
               "type": "command",
               "if": "Write(package-lock.json)",
               "command": "echo 'package-lock.json is generated. Change package.json and run npm install instead.' >&2; exit 2"
             }
           ]
         }
       ]
     }
   }
   ```
   - `matcher` picks the tools. `if` narrows each hook further, using permission-rule syntax
   - Exit code 2 blocks the tool call, and the message on stderr goes back to Claude

2. **See it block**:
   ```
   Using the Edit tool, add a top-level key "touched": true to package-lock.json.
   ```
   - Claude reports that the hook refused the edit. Run `git status`: the file is unchanged

3. **See it allow**:
   ```
   Add a blank line to the end of TESTING.md.
   ```
   - This edit goes through. Undo it with `git restore TESTING.md`

4. **Discuss**:
   - The hook guards `Edit` and `Write`, not `Bash`, so `npm install` can still update the lockfile. Is that what you want?
   - When would a line in `CLAUDE.md` be enough, and when do you need a hook?

### Done when

- An edit to `package-lock.json` is refused with your message, and an edit to another file goes through

**If you're behind**: paste the JSON above into `.claude/settings.json` and run steps 2 and 3.

More hook events and scripts are in `hooks-examples/` and in the [take-home lab](#more-hooks).

[← Back to Table of Contents](#table-of-contents)

## Lab 5: Build a Custom Subagent

**Duration**: 15 minutes
**Project**: `exercises/python/flask-api`
**Goal**: Build a subagent with scoped tools, model, and effort, and delegate to it

### Setup

Labs 5–8 use `flask-api`, a deliberately insecure Flask application. You review it; you never run it. Create a new branch for this exercise:

```bash
cd exercises/python/flask-api
git switch -c agents-lab
claude --permission-mode manual
```

### Exercises

> **Note**: A subagent is a markdown file with YAML frontmatter and a system prompt, in `.claude/agents/` (project) or `~/.claude/agents/` (personal). Each one runs in its own context window and hands back only its result, so your main context stays clean. The frontmatter scopes what it can do: `tools`, `model`, `effort`, `permissionMode`, `hooks`, and `isolation`.

1. **Read a working example** from the weather-app project next door (approve the read when prompted):
   ```
   Read ../weather-app/.claude/agents/dependency-compliance-auditor.md. Explain what each frontmatter field does, and how its description decides when you delegate to it.
   ```

2. **Build a read-only security reviewer**:
   ```
   Create a project subagent at .claude/agents/security-reviewer.md. It may only use Read, Grep, and Glob, should run on Sonnet at high effort, and reviews Python web code for SQL injection, hardcoded secrets, and missing input validation. It returns findings ranked by severity, each with file and line. Write the description so that you delegate to it whenever I ask for a security review.
   ```
   - Open the file and check the `tools`, `model`, and `effort` lines
   - Run `/agents` to see it listed beside the built-in agents

3. **Delegate to it**:
   ```
   Do a security review of app.py and database.py
   ```
   - Watch Claude hand the task to `security-reviewer` instead of doing it inline
   - Notice that only the findings come back into your main context
   - Ask the reviewer to fix its top finding. It can't: it has no Edit or Write tool, which is the point of scoping tools

4. **Stretch: a fixer that works in isolation**:
   ```
   Create a second subagent, security-fixer, with Read, Edit, and Bash, and isolation set to worktree. Have it fix the reviewer's top finding and show me the diff.
   ```
   - The fix lands in a separate worktree and branch, not in your working tree

### Done when

- `/agents` lists `security-reviewer`
- A security review is delegated to it, and it cannot edit files

**If you're behind**: skip step 4.

[← Back to Table of Contents](#table-of-contents)

## Lab 6: Workflows and Agent Teams

**Duration**: 15 minutes
**Project**: `exercises/python/flask-api` (same branch)
**Goal**: Run several agents on one job, and know when to script the structure and when to let a lead agent decide it

### Exercises

> **Note**: A dynamic workflow is a script that runs background agents: fan-out, loops, and verification steps are decided by code, not improvised by a lead agent. They spend tokens fast. The default size is **medium** (fewer than 10 agents), or **small** (fewer than 5) on a Pro plan with Claude Code 2.1.271 or later. Change it in `/config` → **Dynamic workflow size**; it's advice to Claude, not a hard cap. Opt in with `/effort ultracode on`, the keyword `ultracode` in a prompt, or by asking Claude to "use a workflow."

1. **Run a multi-angle review as a workflow**:
   ```
   Use a workflow to review this project from three separate angles: security, error handling, and test coverage. Give each angle its own agent, then have a separate agent verify each finding before you report. Report only the confirmed findings, ranked by severity.
   ```
   - If Claude Code asks you to approve the workflow, read its description first
   - Run `/workflows` to watch the agents start, finish, and hand off to the verify step
   - Keep working at the main prompt while it runs; you're notified when it finishes
   - On a Pro plan, ask for two angles instead of three to stay inside the small size

2. **Agent team** (instructor demo; try it yourself if you have time and plan credits):

   > Agent Teams is a research preview feature. Enable it before starting Claude Code:
   > ```bash
   > export CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1
   > ```

   ```
   Create a team of three agents for this project. One reviews app.py and database.py for security issues. One designs the tests that would catch each issue the security reviewer finds, and waits for those findings before starting. One documents the confirmed issues in SECURITY_NOTES.md. Coordinate the work and give me a summary when done.
   ```
   - The lead agent creates a task list and assigns teammates
   - Watch for messages between teammates: the test designer needs the security reviewer's findings
   - Use a team when the teammates have something useful to say to one another. If they only report back to you, subagents are enough

3. **Compare**:
   - In the workflow, you described the structure and a script enforced it. In the team, the lead agent decided how to split the work
   - Which would you pick for a migration across 200 files? For an exploratory refactor?
   - Take the top finding from your Lab 5 reviewer. Did the workflow confirm it, drop it, or rank it differently? That is what the verify step bought you
   - Compare the cost of the runs (`/cost`, or the usage shown when each finishes)

### Done when

- `/workflows` shows your run finishing with verified findings
- You can say when you would pick a team over a workflow

**If you're behind**: watch the instructor's run and do step 3 as a discussion.

Agent teams on a larger Java project, and worktree isolation, are in the [take-home lab](#agent-teams-and-worktrees-on-certificate-service).

[← Back to Table of Contents](#table-of-contents)

## Lab 7: MCP Servers

**Duration**: 10 minutes
**Project**: `exercises/python/flask-api` (same branch)
**Goal**: Connect Claude Code to live documentation through an MCP server, and judge what the answer does and doesn't establish

### Exercises

> **Note**: MCP Tool Search (lazy loading) is now enabled by default. Instead of loading all tool definitions upfront, Claude discovers tools on demand — reducing context usage by ~95% with many MCP tools.

1. **List and Explore MCP Servers**:
   ```bash
   # List currently configured MCP servers
   claude mcp list
   ```

   Then in Claude Code:
   ```
   What MCP servers are available and what tools do they provide?
   ```

2. **Add Context7 MCP Server** (for up-to-date documentation):
   ```bash
   # Add Context7 for fetching latest library docs
   claude mcp add --transport http context7 https://mcp.context7.com/mcp
   ```

   Test it:
   ```
   Using Context7, look up the latest Flask documentation for error handling
   ```

3. **Import from Claude Desktop** (if you have Claude Desktop installed):
   ```bash
   # Import any MCP servers configured in Claude Desktop
   claude mcp add-from-claude-desktop
   ```

4. **Explore MCP Tools**:
   ```
   Show me what tools are available from the MCP servers and demonstrate one
   ```
   - Observe how MCP extends Claude's capabilities
   - Note the `mcp__` prefix on tool names

5. **Check the answer against the project**:
   ```
   Which Flask version does requirements.txt pin? Does the documentation you just fetched apply to that version?
   ```
   - Current docs are only useful if they match what you have installed

### Done when

- Claude answers a Flask question with a Context7 tool call, and you can name the source and the version it describes

**If you're behind**: if the server won't connect after one try, follow the instructor's screen for the rest.

[← Back to Table of Contents](#table-of-contents)

## Lab 8: Headless Claude in Scripts and CI

**Duration**: 10 minutes
**Project**: `exercises/python/flask-api` (same branch; run these in a regular terminal, not inside Claude Code)
**Goal**: Run Claude without a conversation: one prompt with JSON out, and a pre-commit check that fails fast

### Exercises

1. **One prompt, JSON out** (in `exercises/python/flask-api`):
   ```bash
   claude -p "List the three riskiest functions in app.py and why" --output-format json | jq -r '.result'
   ```
   - `-p` runs one prompt and exits; nothing waits for you to approve
   - The JSON carries more than the answer. Run it again with `jq '.total_cost_usd, .num_turns'`

2. **A pre-commit check that fails fast**. Write the hook into a temporary folder, so nothing is installed in this repo:
   ```bash
   hooks=$(mktemp -d)
   cat > "$hooks/pre-commit" <<'HOOK'
   #!/bin/sh
   verdict=$(git diff --cached | claude -p "Reply with PASS or FAIL on the first line, then one line of reason. FAIL if this diff adds a hardcoded secret or builds an SQL query by string concatenation." --allowedTools "Read,Grep" --permission-prompts none --max-turns 3)
   echo "$verdict"
   echo "$verdict" | head -1 | grep -q '^PASS' || exit 1
   HOOK
   chmod +x "$hooks/pre-commit"
   ```
   Test it: add `API_KEY = 'sk_live_1234567890abcdef'` on a new line in `config.py`, then point git at that folder for this one commit:
   ```bash
   git add config.py
   git -c core.hooksPath="$hooks" commit -m "test"
   ```
   The commit should be refused with the reason. Then put `config.py` back:
   ```bash
   git restore --staged --worktree config.py
   ```
   - `--permission-prompts none` auto-denies anything that would prompt, so the hook can never hang waiting for you. It matters more since 2.1.302: `claude -p` starts in Manual (not Auto) on a fresh install, on third-party providers, or with telemetry off
   - `-c core.hooksPath` applies to one command. In your own project the script would live in `.git/hooks/pre-commit` or in your hook manager. Writing to this repo's hooks folder would replace any pre-commit hook you already have, and with a global `core.hooksPath` it would replace the one for every repository

3. **Optional: the same call from Python**:
   ```bash
   pip install claude-agent-sdk
   ```
   ```python
   import anyio
   from claude_agent_sdk import query, ClaudeAgentOptions, ResultMessage

   async def main():
       options = ClaudeAgentOptions(allowed_tools=["Read", "Grep"], max_turns=5)
       async for msg in query(prompt="Summarize what app.py does", options=options):
           if isinstance(msg, ResultMessage):
               print(msg.result)

   anyio.run(main)
   ```

### Done when

- The commit that adds a hardcoded key is refused, with a reason
- `config.py` is restored and `git status` shows no staged changes

**If you're behind**: do step 1 only.

[← Back to Table of Contents](#table-of-contents)

## Take-Home Labs

These don't run in the live class. Do them afterwards, in any order. Each one says which project it uses.

### Build a Project from Scratch

**Duration**: 20 minutes  
**Goal**: Create a lyrics display application from scratch (this is how the `lyrics-trainer` project from Labs 1–4 began)

#### Setup

1. Create a new empty directory: `mkdir lyrics-display && cd lyrics-display`
2. Initialize git: `git init`
3. Start Claude Code: `claude`
4. Create your first branch: `git checkout -b basic-lyrics-app`
5. Choose source text: prefer public-domain content for demos so copyright filters don't degrade Claude's responses. The repo ships `sonnet_18.txt` (Shakespeare) at the root — copy it as your starting point:
   ```bash
   cp ../sonnet_18.txt lyrics.txt
   ```
   You can also use any other public-domain text — Project Gutenberg has thousands of options. Avoid copyrighted song lyrics; they tend to trip content filters and make demos unreliable.

#### Exercises

6. **Project foundation**:
   ```
   I have song lyrics saved in lyrics.txt. Create a web application that displays these lyrics one line at a time with three buttons: Next, Previous, and Play. The Play button should automatically advance through lines with a 2-second delay.
   ```

7. **Enhanced functionality**:
   ```
   Add line numbering, show progress (e.g., 'Line 5 of 32'), and make the Play button toggle to Pause when active. Style it to look modern and clean.
   ```

8. **Visual improvements**:
   ```
   Add smooth transitions between lines, better typography, and responsive design. Make it visually appealing with a music-themed color scheme.
   ```

9. **Advanced features**:
   ```
   Add keyboard shortcuts: spacebar for play/pause, arrow keys for next/previous. Also add a progress bar showing position in the song.
   ```

10. **Documentation and structure**:
   ```
   Create a README.md explaining the project, and organize the code into separate CSS and JavaScript files for better maintainability.
   ```

11. **Version control and experimentation**:
   ```
   Help me commit this work, then create a new branch called 'speed-control' and add a slider to control the playback speed.
   ```

#### Expected Outcomes

- Build a real, useful application from nothing
- See how Claude Code handles file interactions and user interface logic
- Experience the full development cycle: concept → working app → enhancements
- Understand that this is exactly how the `lyrics-trainer` project started
- Practice iterative development with AI assistance

**Note**: This exercise recreates the origin story of the `lyrics-trainer` project in the exercises folder - you're experiencing the same process that created one of our example applications!

### Test Generation

**Duration**: 15 minutes  
**Goal**: Generate comprehensive test suites with Claude Code

#### Setup

Choose one of the exercise projects, focusing on service classes or core business logic:
- `exercises/java/certificate-service` (Spring Boot PDF generation)
- `exercises/java/shopping-service` (Legacy Grails/Groovy application)
- `exercises/python/weather-app` (Flask application)

#### Exercises

1. **Unit test generation**:
   ```
   Create unit tests for the [ServiceName] class with comprehensive coverage
   ```

2. **Edge case identification**:
   ```
   What edge cases should I test for the [methodName] method? Generate tests for them
   ```

3. **Integration test creation**:
   ```
   Create integration tests for the [ControllerName] that test the full request/response cycle
   ```

4. **Mock setup**:
   ```
   Generate tests with proper mocking for external dependencies
   ```

5. **Test data generation**:
   ```
   Create realistic test data and fixtures for these test cases
   ```

#### Expected Outcomes

- Understand automated test generation
- Learn about edge case identification
- Practice test-driven development with AI assistance

### Documentation Creation

**Duration**: 15 minutes  
**Goal**: Generate professional documentation with Claude Code

#### Setup

Use any of the exercise projects, focusing on undocumented areas.

#### Exercises

1. **README generation**:
   ```
   Create a comprehensive README file for this project including setup, usage, and examples
   ```

2. **API documentation**:
   ```
   Generate API documentation for all the REST endpoints in this application
   ```

3. **Code comments**:
   ```
   Add meaningful JavaDoc/docstring comments to the main service classes
   ```

4. **Architecture documentation**:
   ```
   Create an architectural overview document explaining the system design
   ```

5. **Troubleshooting guide**:
   ```
   Generate a troubleshooting guide for common issues with this application
   ```

#### Expected Outcomes

- Create professional-quality documentation
- Learn different documentation formats
- Understand how to maintain documentation

### Legacy Code Refactoring

**Duration**: 15 minutes  
**Goal**: Modernize legacy code using Claude Code assistance, with a first taste of skills

#### Setup

Use the `exercises/java/shopping-service` (Grails/Groovy) project or any legacy code you have available. Optionally install two skills from this repo so the modernization and security work are one slash command away:

```bash
# From the project root
mkdir -p ~/.claude/skills
cp -r skills/modernize-java skills/security-review ~/.claude/skills/
```

#### Exercises

1. **Code modernization** (try the skill, then a freeform prompt):
   ```
   /modernize-java
   ```
   Then, on a different file:
   ```
   Refactor this class to use modern Java features like records, switch expressions, and Optional
   ```

2. **Spring Boot updates**:
   ```
   Update this Spring configuration to use modern Spring Boot patterns and annotations
   ```

3. **Exception handling improvement**:
   ```
   Improve the error handling in this service class with proper exception types and messages
   ```

4. **Performance optimization**:
   ```
   Review this code for performance issues and suggest optimizations
   ```

5. **Security review** (try the skill — its `allowed-tools` pre-approve reads, so it runs without prompts):
   ```
   /security-review
   ```
   Compare with a freeform request:
   ```
   Review this controller for security vulnerabilities and suggest fixes
   ```

#### Expected Outcomes

- Learn systematic refactoring approaches
- Understand modern development patterns
- Practice security-focused code review
- Experience how a skill's frontmatter (e.g., `allowed-tools: Read, Grep, Glob`) pre-approves the tools it needs

### From Skill to Plugin with osquery

**Duration**: 20 minutes
**Project**: any (start in `exercises/python/weather-app`)
**Goal**: Wrap a CLI tool as a skill, then package the skill as a plugin

Install osquery first. It's free and cross-platform:

```bash
# macOS
brew install --cask osquery

# Linux (Debian/Ubuntu — see https://osquery.io/downloads for others)
curl -L https://pkg.osquery.io/deb/pubkey.gpg | sudo apt-key add -
sudo add-apt-repository 'deb [arch=amd64] https://pkg.osquery.io/deb deb main'
sudo apt-get update && sudo apt-get install osquery

# Windows
# Download the MSI from https://osquery.io/downloads
```

Verify with:
```bash
osqueryi --json "SELECT version FROM osquery_info;"
```

1. **Explore Built-in Skills**:
   ```
   Create a quarterly weather report as an Excel spreadsheet with charts showing temperature trends
   ```
   - The xlsx skill will activate automatically
   - Observe how skills load progressively

2. **Build a skill that wraps a CLI tool — osquery** (~7 minutes):

   *Why osquery?* It's a system-diagnostics tool whose native interface is SQL against system tables (`processes`, `memory_info`, `interface_addresses`, etc.). Almost nobody memorizes the schema. A skill turns "why is my fan running?" into the right query and a plain-English answer. The same pattern works for any CLI tool with non-obvious syntax — `kubectl`, `aws`, `gh api`, `jq`, `ffmpeg`, `psql`.

   In your project, ask Claude to scaffold the skill:
   ```
   Help me build a skill at .claude/skills/osquery/SKILL.md that wraps osqueryi.

   Frontmatter:
   - allowed-tools: Bash
   - description should trigger on questions like "why is my computer slow",
     "what's using my CPU", "what's using memory", "fan is running hot",
     "what processes are running"

   Body should:
   - Tell Claude to run `osqueryi --json "<SQL>"` for structured output
   - Include 4-5 example natural-language → SQL mappings against real tables
     (processes, memory_info, interface_addresses, system_info)
   - Tell Claude to interpret the JSON result in plain English
   ```

   Test it from a fresh question (don't mention osquery in the prompt — let the skill description trigger):
   ```
   What's hammering my CPU right now?
   ```
   - The skill should activate automatically based on its description
   - Claude runs an osquery query and explains the result

   *Reference implementation* (in case you want to compare or got stuck): `skills-and-plugins/osquery-plugin/skills/osquery/SKILL.md` in this repo.

3. **Wrap your skill as a plugin** (~8 minutes):

   *Why?* You're learning the mechanics here — manifest layout, namespacing, the `--plugin-dir` test loop — so that when you build a *suite* of related skills (the dominant real-world case), you already know how to package them. A single-skill plugin is also useful when you want versioning or a marketplace listing for one capability.

   Create the plugin scaffold (outside any one project — plugins are portable):
   ```bash
   mkdir -p ~/osquery-plugin/.claude-plugin
   mkdir -p ~/osquery-plugin/skills/osquery
   cp .claude/skills/osquery/SKILL.md ~/osquery-plugin/skills/osquery/SKILL.md
   ```

   Create `~/osquery-plugin/.claude-plugin/plugin.json`:
   ```json
   {
     "name": "osquery-tools",
     "description": "Natural-language system diagnostics via osquery",
     "version": "0.1.0",
     "author": { "name": "Your Name" }
   }
   ```

   > **Manifest rules** (the boring part that makes the good part work):
   > - The manifest **must** live at `.claude-plugin/plugin.json` — *not* at the plugin root.
   > - Skills go at `<plugin-root>/skills/<name>/SKILL.md` — *not* inside `.claude-plugin/`.
   > - Only `name` is required. `description`, `version`, and `author` are recommended.

   Test it without installing — start a fresh Claude Code session pointed at the plugin directory:
   ```bash
   claude --plugin-dir ~/osquery-plugin
   ```

   In the new session, run `/help` and look for your skill. **It will be namespaced**: `/osquery-tools:osquery`, not bare `/osquery`. Plugin skills are *always* namespaced as `<plugin-name>:<skill-name>` to prevent collisions. That namespace is the `name` field in `plugin.json`.

   Now ask the same diagnostic question in natural language:
   ```
   What's hammering my CPU right now?
   ```
   The skill auto-loads from its description, exactly like the standalone version. The behavior is identical; **what changed is the packaging**.

   *Iteration tip*: edit `SKILL.md` and run `/reload-skills` — no restart needed.

4. **Where the plugin grows from here** (~2 minute discussion):
   - **The dominant pattern is multi-skill bundling.** The plugin you just built has one skill, which is the *minor* mode. Look at `/help` in any session that has plugins installed: you'll typically see plugin-namespaced groups like `document-skills:xlsx`, `document-skills:pdf`, `document-skills:docx`, … (16 skills in that one plugin); `autoresearch:plan`, `autoresearch:debug`, `autoresearch:fix`, … (10 skills). When you have two or three related osquery-style wrappers — say one for `osqueryi`, one for `kubectl`, one for `aws` — that's the natural moment to bundle them under one plugin (`cli-wrappers`, maybe).
   - When **other people** need it → push the plugin folder to a git repo, then register it in a [plugin marketplace](https://code.claude.com/docs/en/plugin-marketplaces).
   - When a skill needs **live external context** (e.g., reading from a monitoring system or ticketing tool) → add an MCP server config inside the plugin (`.mcp.json` at the plugin root).
   - When a step has to be **deterministic** (e.g., always block a query that touches sensitive tables) → add a hook (`hooks/hooks.json` at the plugin root).
   - Before you hand skills or a `CLAUDE.md` to a team → run **`/doctor prompt-audit`** (2.1.283). It flags prompting patterns written for older models across the CLAUDE.md files, skills, agents, and commands that load into your sessions, in this project and under `~/.claude/`. Try it now — it reports findings with a proposed diff and applies nothing on its own.

   Reference for the multi-layer case: `skills-and-plugins/plugin-examples/team-standards-plugin.md`.

**Takeaway exercise** (do after class):
> Pick a CLI tool whose syntax you don't enjoy memorizing — `kubectl`, `aws`, `gh api`, `jq`, `ffmpeg`, `psql`. Wrap it as a skill following the osquery pattern. If your team would use it, wrap that skill as a plugin.

### More Hooks

**Duration**: 10 minutes
**Project**: any. These hooks go in your personal `~/.claude/settings.json`, so they apply to every project. Run the `cp` commands from the root of this repo.

1. **Configure a SessionEnd Hook**:
   ```bash
   # Copy example hook (run from project root)
   mkdir -p ~/.claude/hooks
   cp hooks-examples/session-end-summary.sh ~/.claude/hooks/
   chmod +x ~/.claude/hooks/session-end-summary.sh
   ```

   Then configure it:
   ```
   Add a SessionEnd hook to my ~/.claude/settings.json that runs ~/.claude/hooks/session-end-summary.sh using the current hook array format
   ```

2. **Test PreToolUse Hook** - Security Validator:
   ```bash
   # Copy security hook (run from project root)
   cp hooks-examples/security-validator.sh ~/.claude/hooks/
   chmod +x ~/.claude/hooks/security-validator.sh
   ```

   Configure it:
   ```
   Add a PreToolUse hook for Write operations that runs ~/.claude/hooks/security-validator.sh to check for hardcoded secrets. Use a matcher group for Write|Edit that contains a hooks array.
   ```

   Test it:
   ```
   Create a config file with: API_KEY = 'sk_live_1234567890abcdef'
   ```
   - The hook should block this, and Claude should tell you why: the script exits with code 2 and its message on stderr goes back to Claude. It needs `jq`
   - Try again with environment variable approach

3. **Create Your Own Hook**:
   ```
   Create a PostToolUse hook that runs black on a Python file after any Edit or Write to it. Save the script to ~/.claude/hooks/format-python.sh
   ```

### Output Styles

**Project**: `exercises/python/weather-app`

> **Note**: As of recent versions, output styles are switched via `/config` → **Output style**, or with `/output-style <name>` (bare `/output-style` lists the available styles). `/output-style <name>` **applies immediately** — no restart (verified on 2.1.278). Editing `outputStyle` in a settings file by hand is picked up on the next session.

1. **Test Built-in Output Styles** (Default / Proactive / Concise / Explanatory / Learning):

   In your current session, run:
   ```
   /output-style Explanatory
   ```
   Then, in the same session, ask:
   ```
   Explain how the weather API integration works
   ```
   Notice the inline "Insights" Claude weaves between coding steps.

   Now switch again with `/output-style Learning` and repeat — no restart needed:
   ```
   Explain how the weather API integration works
   ```
   Same prompt, more collaborative answer — Claude may insert `TODO(human)` markers asking you to implement small pieces yourself.

2. **Create Custom Output Style**:
   ```
   Help me create a custom output style called 'production' that:
   - Is concise and action-focused
   - Skips explanations unless asked
   - Assumes expert-level knowledge
   - Shows code without preambles
   Save it to ~/.claude/output-styles/production.md
   ```

   Then run `/output-style production` and verify the new register. (If the new style isn't listed yet, restart once so the file is picked up.) Finish with `/output-style default`.

### CLAUDE.md, AGENTS.md, and Skills vs Commands

**Project**: `exercises/python/weather-app`

1. **CLAUDE.md creation**:
   ```
   Create a CLAUDE.md file for this weather app with Python coding standards, dependencies, and project context
   ```

   Note that the built-in slash command `/init` creates the `CLAUDE.md` file, but you can simply ask Claude to create it.

2. **The AGENTS.md fallback rule (and the bridge pattern)**:
   ```
   This repo also has an AGENTS.md (the cross-tool convention). Claude Code only reads AGENTS.md when there is no CLAUDE.md, so with both files present it is ignored. Update CLAUDE.md to reference @AGENTS.md so the cross-tool conventions are picked up. Explain what changed and why.
   ```

   Observe how `@filepath` import keeps a single source of truth. (Since 2.1.277, a project with *only* an `AGENTS.md` is read natively — the bridge matters when both files exist.)

3. **Skill vs. legacy command** (compare side-by-side):
   ```
   Help me create a skill called 'update-deps' under .claude/skills/update-deps/SKILL.md for updating Python dependencies safely. Use frontmatter to scope tools (Bash, Read, Edit) and trigger on requirements.txt and pyproject.toml. Then create the same workflow as a legacy .claude/commands/update-deps.md file and explain which capabilities the skill has that the command doesn't.
   ```

   This contrast — same automation, two forms — is the heart of the merge.

### Feature Enhancement with All Tools

**Project**: `exercises/python/weather-app`, after you have done the hooks and skills labs

1. **Comprehensive Enhancement**:

   Now use Plan Mode with all your new tools:
   ```
   Using Plan Mode, add comprehensive error handling and structured logging to this application. The security hook should verify no secrets are added, and generate API documentation using the skill when done.
   ```

   - Observe how multiple advanced features work together
   - Note subagent selection, skill activation, and hook execution

### Agent Teams and Worktrees on certificate-service

**Duration**: 15 minutes
**Project**: `exercises/java/certificate-service` (needs Java 21)

> **Note**: Agent Teams is a research preview feature. Enable it with:
> ```bash
> export CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1
> ```

1. **Launch an Agent Team**:

   Navigate to the `exercises/java/certificate-service` directory:
   ```
   Create a team of agents to improve this project. One agent should review
   the test suite and identify coverage gaps, another should review the code
   for security issues, and a third should update the documentation.
   Coordinate the work and give me a summary when done.
   ```

   Observe:
   - The lead agent creates a task list and assigns teammates
   - Each teammate works independently in its own context
   - Teammates report back as they complete tasks
   - The lead agent synthesizes results

2. **Monitor Team Progress**:

   While the team works, observe:
   - Task status updates in the output
   - Inter-agent messages (DMs between teammates)
   - How idle teammates wake up when assigned new work
   - The shared task list with dependencies

3. **Simpler Team Exercise** (alternative if time is short):
   ```
   Create a team with two agents: one to add input validation to the
   certificate controller, and another to write tests for that validation.
   The test agent should wait until the validation agent finishes.
   ```

   This demonstrates task dependencies (`blocks`/`blockedBy`).

4. **Background Agents and Worktree Isolation**:
   ```bash
   # Start Claude in an isolated worktree
   claude -w
   ```
   ```
   Refactor the PdfService to use the builder pattern, then run all tests
   ```
   - Notice you're on a separate branch in an isolated directory
   - Changes don't affect your main working tree
   - On exit, you'll be asked to keep or remove the worktree

### Surfaces and Remote Workflows

**Project**: any

1. **Explore `/powerup`** (Self-learning):
   ```
   /powerup
   ```
   - Browse interactive lessons on Claude Code features
   - Try a lesson on a feature you haven't used before

2. **Try Remote Session** (if claude.ai/code access available):
   ```bash
   # Start a cloud session from your terminal
   claude --cloud "Analyze the weather-app for potential performance improvements"
   ```
   - Observe the session running on Anthropic cloud
   - Visit claude.ai/code to see the session in browser
   - Try `/teleport` to pull it back to your terminal

3. **Discussion: Surfaces & Dispatch**:
   - Review the 5 surfaces: CLI, VS Code, JetBrains, Desktop app, Web
   - Discuss Dispatch: sending tasks from phone to desktop
   - When would you use each surface?
   - How do scheduled tasks differ across surfaces?

### Mods: Code Inside Claude Code

**Project**: any

> **Note**: Mods need Claude Code 2.1.287 or later (`claude --version`). A mod is a plugin whose JavaScript/TypeScript hooks run *inside* Claude Code, so it can draw a pane, add a `/command`, or guard a tool call — things a settings hook (a shell command) can't do. Docs: https://code.claude.com/docs/en/plugins/mods/overview

1. **Ask Claude for a mod** (you don't write the code):
   ```
   Make a mod that opens a pane listing the tools Claude has called this session, newest last
   ```
   - Claude loads its built-in `plugin-authoring` skill and writes three files under `~/.claude/dev-mods/<session-id>/<mod-name>/`: `.claude-plugin/plugin.json`, `hooks/hooks.json`, and `hooks/register.tsx`
   - In Manual or Accept Edits mode, approve each file (the mods folder is a protected path)
   - In Auto mode (the default) the mod turns on by itself since 2.1.321. If Claude Code asks **"Turn on the mods Claude writes in this session?"**, choose **Turn them on**. Either way, the mod loads when the turn ends
   - Run `/plugin` and Tab to the **Installed** tab: the mod is listed, with a dim `1 mod active` line

2. **Use it, then change it**:
   - Ask Claude to do something with a few tool calls (`list the files here and read the README`) and watch the pane fill
   - Now ask for a change. The mod reloads at the end of the turn:
   ```
   Add a /tool-calls-clear command to the mod that empties the list
   ```
   - Open `hooks/register.tsx` and find the three ideas every mod is built from: `on(event, matcher, hook)`, the `$` API (`$.ui.open`, `$.command.register`), and `next(e)` passing the event on

3. **Keep it** (optional): a session's mods folder is cleaned up after `cleanupPeriodDays`. Copy the mod directory somewhere permanent and load it in any session:
   ```bash
   cp -r ~/.claude/dev-mods/<session-id>/tool-calls ~/mods/tool-calls
   claude plugin validate ~/mods/tool-calls   # lists its hooks: and calls: lines
   claude --plugin-dir ~/mods/tool-calls
   ```
   - `claude plugin validate` is also how you vet a mod *before* installing one: mods run with your permissions, unsandboxed

[← Back to Table of Contents](#table-of-contents)

## Troubleshooting

**Skills not activating?**
- Check that SKILL.md has proper YAML frontmatter
- Verify the skill directory is in `.claude/skills/` (project) or `~/.claude/skills/` (personal)
- Ask Claude if the skill loaded: `/skills list` (if available)

**Hooks not running?**
- Verify hook script has execute permissions: `chmod +x hook.sh`
- Check settings.json syntax is valid JSON
- Review hook output - errors appear as user messages
- A hook entry needs a matcher group that contains a `hooks` array; a bare `{"type": "command"}` under the event name is ignored

**Output style not changing?**
- Verify file is in `~/.claude/output-styles/` (or `.claude/output-styles/` for project scope)
- Check YAML frontmatter format
- Run bare `/output-style` to confirm which style is current and that yours is listed
- **Restart Claude Code** if a newly created style file isn't listed, or if you set `outputStyle` by editing a settings file

**MCP servers not working?**
- Run `claude mcp list` to verify server is configured
- Check that remote servers are accessible (network/firewall)
- For local servers, verify the command exists and is executable
- Restart Claude Code after adding new MCP servers
- Note: MCP Tool Search (lazy loading) means tools aren't visible until used

**Agent Teams not starting?**
- Verify the environment variable: `echo $CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`
- Must be set to `1` before starting Claude Code
- Teams require sufficient plan credits (each teammate uses tokens independently)
- If teammates seem stuck, the lead agent will typically retry or reassign
- Teammate panes open but sit at a shell prompt with a cut-off `claude ...` command? Split-pane display on macOS can truncate the launch command. Restart with `claude --teammate-mode in-process` (the default unless `teammateMode` is set in your settings)

**Worktree issues?**
- Must be in a git repository to use `claude -w`
- Worktree is created under `.claude/worktrees/` in the repo
- If a worktree wasn't cleaned up, use `git worktree list` and `git worktree remove`

[← Back to Table of Contents](#table-of-contents)

## Tips for Success

### Effective Prompting
- Be specific about what you want to achieve
- Provide context about your goals and constraints
- Use iterative refinement for complex tasks
- Include examples when possible

### Best Practices
- Start with clean git state before major changes
- Commit checkpoints regularly during development
- Review all AI-generated code before accepting
- Test generated code thoroughly

### Common Issues and Solutions

**Issue**: Claude Code doesn't understand the project  
**Solution**: Ask it to explore the project first: "Analyze this project structure"

**Issue**: Generated code doesn't follow project conventions  
**Solution**: Create a CLAUDE.md file with your coding standards

**Issue**: Tests fail after code generation  
**Solution**: Ask Claude to fix: "These tests are failing, please analyze and fix them"

**Issue**: Code is too verbose or not optimized  
**Solution**: Request refinement: "Make this code more concise and efficient"

## Next Steps

After completing these labs:

1. **Practice regularly**: Use Claude Code for daily development tasks
2. **Share with team**: Introduce colleagues to effective workflows
3. **Customize**: Create project-specific CLAUDE.md files (with `@AGENTS.md` bridge if applicable) and skills
4. **Iterate**: Refine your prompting techniques based on results
5. **Stay updated**: Follow Claude Code updates and new features

## Additional Resources

- [Claude Code Documentation](https://code.claude.com/docs/en/overview)
- [Best Practices Guide](https://www.anthropic.com/engineering/claude-code-best-practices)
- [MCP Server Directory](https://github.com/modelcontextprotocol/servers)
