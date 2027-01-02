---
name: test-steps
description: Use when the user wants to know how to test an issue, a PR or a fix by hand, in simple words. Reads the issue, its fix PR and its earlier QA comments, then writes short numbered steps that a person without code knowledge can follow, with the exact result that means pass and the result that means fail. Runs nothing live and posts nothing. Use it when the user says "/test-steps", "how can we test this", "how do I test this in simple terms", "give me the test steps", "explain how to QA this", or pastes an issue or PR link and asks how to check it, even if they do not say "steps". To run the test and post proof, use `qa-e2e` instead.
---

# Test steps in simple words

Write manual test steps for one issue or PR. A reader with no code knowledge must be able to follow them.

This skill only writes. It does not run a live test, post a comment or move a board card.

## Input

| Argument | Example | What to read |
|---|---|---|
| An issue | `#42`, `42`, an issue URL | The issue and its fix PR |
| A PR | `PR #57`, a PR URL | The PR and the issues that it closes |
| Nothing | `/test-steps` | The issue or PR of this conversation. If there is none, ask for one |

If `qa-e2e/team.local.md` exists, read the section of the current repository. It names the test environment, the surfaces and the free test-credit path. Do not copy its values into this skill.

## Steps

### 1. Read what changed

```bash
gh issue view <n> --repo <owner/repo> --json number,title,state,body,labels,projectItems
gh issue view <n> --repo <owner/repo> --json comments --jq '.comments[] | "\(.author.login) \(.createdAt) | \(.body | split("\n")[0])"'
git log origin/<base> --oneline -E --grep='#<n>([^0-9]|$)'
```

- Read the "Expected", "Actual" and "Done when" parts of the issue.
- Read the fix PR body. Its old and new table often gives the exact new text or number.
- Read only the part of the diff that you need for an exact value, such as a message string or a limit.
- Read the last QA comment in full, if there is one. Its open step and its "Fixture" line tell you what blocked the last run.

### 2. Find what a person can see

Find the place where a person sees the result: a chat command, a page, a button, a message, a number. Search the code for it with `grep`. Do not guess a command name.

If the result has no visible place, name the closest visible signal, such as a balance, a list or a status. If no signal exists, put the case in the "cannot be tested by hand" table.

### 3. Write the answer

Use this order. Leave out a section that has no content.

1. **What the fix does.** Write two or three sentences, and then one "Before the fix" line and one "After the fix" line with real numbers or text.
2. **What is still open.** Write this only if an earlier QA run exists. Name the step that blocked it and the reason.
3. **Steps.** Number them, and give each step one action. Group them under these headings:
   - **Setup:** the account, the credit and the data that the test needs. Write down each start value, such as "Write the number down as **A**".
   - **Main test:** the actions, with each message in quotes.
   - **Expected result:** the pass result and the fail result, each with an exact number or exact text. Name the values that are correct only for a short time, such as a hold during a run.
   - **Control check:** one nearby feature that must still work as before.
4. **What I can check for you after your run:** the read-only check that you can do when the user sends the result back.
5. **Cases that cannot be tested by hand:** a table with the columns `Case` and `Why you cannot test it in chat`. Name the tests that cover each case.
6. **Board status:** write one line only if the board status does not agree with the last QA verdict.

End with one line that says that you ran nothing live and posted nothing. Add one line for each known risk that the steps do not cover.

## Rules

- **Write a warning before the step that it applies to.** Write each warning on a line of its own that starts with **Caution:**. A step that costs real money, sends a real message, or changes shared data gets a warning.
- **Write each test message as a normal user.** Use plain words that say what the person wants. Never name an internal tool, service, provider, route or model. Example: write "Make me a short video of a cat surfing a big wave.", not "Run the video tool."
- **Give exact values.** A pass or a fail is a number, a text or a visible state. Do not write "it works" or "it looks right".
- **Keep it short.** One action in each step. Write no code, no SQL and no file paths in the steps. The "What I can check" section may name a row or a status in plain words.
- **Use the words that the screen uses.** Copy each button label, command and message exactly.
- **Do not run the test.** If the user asks you to run it, use `qa-e2e`.

## When the user sends back a result

Read each screenshot or number. Then give a verdict table:

| Step | Expected | Seen | Result |
|---|---|---|---|

Use ✅ for a pass, ❌ for a fail and ⏭️ for a step that did not run. Then give one line: PASS, FAIL or BLOCKED, with the reason.
