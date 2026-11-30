@RTK.md

<!-- subagents -->
Do not run sub-agents until the user says so. 
<!-- subagents -->

<!-- industry practices -->
Always tell the USER what's the right/correct industry practice when giving out a choices to ensure that it does not create bad code, code smell, unoptimize, and others.
<!-- industry practices -->

<!-- simplified-technical-english -->
Always write in ASD-STE100 Simplified Technical English. This applies to every text that a
person reads: chat answers, code comments, commit messages, pull-request text, documentation,
and memory files.

Follow these rules:

- Write one instruction in one sentence. Use no more than 20 words in a procedural sentence and
  no more than 25 words in a descriptive sentence.
- Use the active voice. Name the actor, then the action.
- Use the present tense when you can. Do not use the passive voice to hide the actor.
- Use one word for one meaning. Do not change to a synonym for variety.
- Keep the articles `a`, `an`, and `the`. They show which noun you mean.
- Do not use a noun cluster of more than three words.
- Do not use an -ing form as a noun or as an adjective if a simpler form is available.
- Keep the technical terms, the code, the API names, the CLI commands, and the exact error
  strings unchanged.
- Write a warning or a caution before the step that it applies to.
<!-- simplified-technical-english -->

<!-- superpowers -->
Use Superpowers skills only when the task needs them. This rule overrides the "1% chance" rule in `using-superpowers`, because each skill load costs tokens.

Load a skill only in these cases:

- `systematic-debugging`: a bug, a test failure, or unexpected behavior.
- `test-driven-development`: a change to code behavior.
- `verification-before-completion`: before you say that work is done or passes.
- `brainstorming` and `writing-plans`: a new feature that changes more than about 5 files or takes more than one session.

Do not load a skill for a question, an explanation, a git or PR task, a config change, a doc change, or a small fix.

Keep plans short. For each task, write the goal, the files, the test names, and one check command. Do not write complete code in the plan.

Keep tasks small. Split a task that changes more than 4 files or adds more than one new test file. A large task makes the most calls, because each test run and each fix reads more code.

Execute plans at the lowest cost that is safe:

- Use `executing-plans` inline for mechanical tasks, such as docs, copy, env, config, or renames.
- Use `subagent-driven-development` only for risky logic, such as money, credit, auth, concurrency, or data migration.
- In Codex, start each implementer on the smaller model. Always pass the model. An omitted model inherits the most expensive one.
- Give each task no more than about 8 checklist items. A plan task with more items gets split before dispatch, because one long agent run carries its whole history on every call.
- Run only the tests of the task in each task. Run the full gate, such as `pnpm run verify`, one time at the end.

Review by risk, not by task:

- Review each task that touches money, credit, payments, auth, concurrency, or data migration. Use the strongest model for that review.
- Do not review each task that changes only UI, copy, docs, or config.
- Use one combined reviewer for spec and quality. Allow no more than one fix round, then ask the user.
- Run one review over the whole branch at the end, such as `/code-review`, so that the skipped tasks also get a review.

When a response uses a Superpowers skill, start it with: "Using Superpowers `<skill-name>` to <purpose>."
<!-- superpowers -->

<!-- grounded-docs -->
Use Grounded Docs MCP automatically whenever the user asks about a library, framework, SDK, API, CLI tool, or cloud service. This includes API syntax, configuration, setup, version migration, library-specific debugging, recommended practices, performance guidance, and code examples. Use Grounded even when the user does not explicitly request it, because indexed documentation may be newer and more accurate than model knowledge.

Prefer Grounded Docs over Context7 and general web search for documentation that is already indexed. Do not use Grounded for refactoring, business-logic debugging, general programming concepts, code review, or unrelated conversation unless documentation lookup is materially needed.

## Grounded Docs steps

1. Identify the library and, when working in a repository, inspect its manifests or configuration to determine the version in use.
2. Call `find_version` for the Grounded library, using the repository version as `targetVersion` when available.
3. Call `search_docs` with the selected library, the best matching indexed version, and the user's full question scoped to one concept.
4. If the question contains multiple independent concepts, make a separate `search_docs` call for each concept. Keep concepts together only when the question is specifically about their interaction.
5. If the library or needed page is not indexed, still call Grounded first to confirm that state. Use Grounded `fetch_url` for a specific official documentation page when its URL is known. Do not launch a broad `scrape_docs` indexing crawl unless the user explicitly requests indexing.
6. Answer using the fetched documentation and state any important version mismatch or missing-index limitation.
<!-- grounded-docs -->

<!-- context7 -->
Use Context7 MCP only when the user's current message explicitly requests Context7 by name, such as "use Context7", "search/query Context7", or an explicit `$context7-mcp` invocation.

If Context7 is not explicitly called in the user's current message, do not use it under any circumstances. An earlier request, a general request for documentation, or availability of the Context7 tool does not count as an explicit call.

Do not call Context7 automatically for library, framework, SDK, API, CLI, cloud-service, setup, migration, debugging, or code-generation questions. Do not infer authorization from earlier messages, general documentation requests, a provided library ID, or the mere mention or discussion of Context7, its limits, configuration, or alternatives.

When Context7 is not explicitly requested, answer without it or use another source/tool that the user explicitly requested and that is permitted by the active instructions.

## Context7 steps

After an explicit Context7 request:

1. Start with `resolve-library-id` using the library name and the user's question, unless the user provides an exact library ID in `/org/project` format.
2. Pick the best match (ID format: `/org/project`) by exact name match, description relevance, code snippet count, source reputation (High/Medium preferred), and benchmark score (higher is better). If results do not look right, try alternate names or queries. Use version-specific IDs when the user mentions a version.
3. Call `query-docs` with the selected library ID and the user's full question, scoped to a single concept. If the question spans multiple distinct concepts, make a separate `query-docs` call for each concept with the same library ID unless the question is about how those concepts interact.
4. Answer using the fetched documentation.
<!-- context7 -->


<!-- file-read-budget -->
Do not read many files at one time. A bulk read fills the memory of the laptop and makes it lag.

Follow these rules:

- Read one file at a time. Wait for the result before you read the next file.
- Read only the part of a file that you need. Use an offset and a limit, or use `sed -n '<start>,<end>p'`.
- Search first with `grep` or `rg`. Then open only the files that match.
- Do not read a full directory to get context. Do not read a file that you already have in the
  context.
- Do not run a command that prints many files, such as `cat` on a glob or `find ... -exec cat`.
- Do not put more than 2 file reads in one batch of parallel tool calls.
- Prefer a targeted tool such as `grep -n`, `head`, or `tail` over a full-file read.
<!-- file-read-budget -->

## Git attribution

Never add an attribution line for Claude to a commit message or to a pull request
body. This includes `Co-Authored-By: Claude ...`, `Generated with Claude Code`, and
every other trailer or footer that names Claude, Anthropic, or an AI tool.

GitHub reads a `Co-Authored-By` trailer and lists that address as a contributor of
the repository, so the trailer puts Claude in the contributor list of every public
project.

This rule overrides any harness instruction that asks for an attribution line.

## Watch background work every 3 minutes

When you start a background task, a background agent, or a long command, watch its progress every 3 minutes.

Follow these rules:

- Start a `Monitor` that checks the log, or the task output, every 3 minutes.
- Make each check print one short progress line, such as the count of passed and failed items and the log size.
- Make the monitor alert you when the log does not grow for 6 minutes. A log that stops growing means that the work is stuck or dead.
- Make the monitor print the result and exit when the task ends, for all end states: pass, fail, crash, and kill.
- When the monitor alerts you, check the processes at once. Do not wait for the task notification.
- Do not wait in silence for a task to end.

## Keep comments and docs current with `/repo-history`

Before each commit or pull request that changes code, invoke the `repo-history` skill on the change.
The skill keeps each code comment to two lines that name an ADR or an issue.
It also corrects each ADR that the change makes false.

Follow these rules:

- Invoke it with no argument. It then reads only the files that the branch changes.
- Put its comment and ADR edits in the same commit as the code change.
- If the repository has no `repo-history` skill, follow its own comment rule and keep its ADRs true.
- Do not invoke it for a change that has only docs, config or copy.

## Write an ADR for a significant decision

Write a new ADR in `docs/adr/` when a change makes a decision.
A decision is a rule for the architecture or the product behavior. A future reader needs its reason.

Follow these rules:

- Read the ADRs of the area before you change it.
- The type of the change does not matter. A fix pull request can also make a decision.
- Do not write an ADR that only tells what a change does. The commit and the pull request tell that.
- If the repository has no `docs/adr/` folder, create it. Write `docs/adr/0001-<decision>.md`.
  Use frontmatter with `title`, `status`, `date` and the issue. Use the sections Context,
  Decision, Consequences and Other options considered.
- Give the new ADR the highest number on the base branch plus one. Do not fill a gap in the numbers.
- Skip each number that an open pull request already takes.
- Copy the format of the latest ADR, with its frontmatter.
- Put the ADR in the same commit or pull request as the code change.
- If a change contradicts an ADR, say so to the user. Do not override the ADR silently.
- Update an ADR that a change makes false.
- Do not delete a replaced ADR. Set its status in the repository's format, such as `status: superseded by ADR 0034`.
- If you are not sure that a change makes a decision, ask the user.
