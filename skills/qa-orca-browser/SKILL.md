---
name: qa-orca-browser
description: Use when the user wants a GitHub issue, or its merged fix PR, tested live on staging in the Orca built-in browser. Read the issue and the PR, confirm that staging runs the fix, plan one check for each checklist box of the issue (or each item of the scope when it has no checklist), drive the signed-in Orca browser tab through the `orca` CLI, read API answers inside the page with its own cookie, take a screenshot of each result, hide personal data in the shots, remove each record that the test added, post the verdict table with the shots on the issue, tick each checklist box that passed, and report it in chat. Use it when the user says "/qa-orca-browser", "test it in orca browser", "test this issue in the Orca browser", "check the PR on staging in orca", or "QA this in orca", even if they do not name the CLI. For the Chrome DevTools MCP, use `qa-issue-ui`. For a backend fix with no page at all, use `qa-issue-api`.
---

# QA an issue in the Orca browser

Prove on staging that a merged fix works, with the Orca built-in browser, and leave staging as you found it.

## Rules

- **Never type a password.** Open your tab in a browser profile that is signed in already. If the page shows no signed-in account, first run each check that needs no sign-in. Then ask the user one time to sign in with a test account. The one exception is a sign-in with no password that the site file gives for your own browser profile.
- **The checklist of the issue is the test plan.** When the issue has `- [ ]` or `- [x]` boxes, such as in "Done when", test those boxes and no other item. Add no rows of your own. Only an issue with no checklist gets a plan from its scope.
- **Test every row of the plan.** Each row gets a live check. A unit test that covers the item is no reason to skip it. A missing state is no reason to skip it either: make the state (see "Make the state that a check needs"). Mark a row **Not tested** only for a real blocker, and say what you tried.
- **You have full permission on staging.** The user gave it, because staging holds test data. Do not stop to ask before one of these steps:
  - Answer an approval card of the test: allow it, deny it, or leave it open.
  - Make, change or delete a record that the test makes, such as a project, a document, a workspace or a scheduled job.
  - Change the plan or the balance of a test workspace, in the payment test mode only.
  - Change a staging setting that a check needs. Write down the old value first. Put it back as soon as the check ends, and prove it with a read. Keep the time short, because the setting is for everyone on staging.
- **The permission stops at personal accounts and sensitive information.** Ask the user before each of these steps:
  - Delete an account, sign it out, or change its email, password or sign-in. This includes the account that the tab uses.
  - Open, copy, change or send sensitive information, such as a password, a key, a token, a payment card, a private message or a personal file.
  - Answer a card that acts through a connected personal app, such as mail, a calendar, a drive or a social account.
  - Use the personal account of the user, or of another person, for a test. Use a test account.
- **The permission is for staging only.** Never use it on production, and never for a real payment. If you cannot prove that the host is a test environment, ask the user before the first write.
- **Remove each record that the test adds to the account.** Save its run data first when the site file asks for it (step 9). Prove with a read that the record is gone. Do not delete a record that the test did not make.
- **Do not send a message to a real person.** An email, an invite or a chat message to a real address is a real write, even on staging.
- **Hide personal data in each shot.** Cover each email address and account name before the report.
- **Look before you report.** Read each screenshot with the Read tool before you put it in the report.
- **Keep each Bash call under 120 seconds.** A longer call moves to the background. Poll in short loops instead.
- **Isolate your test. Do not wait for another session, and do not ask it.** Other sessions can test on the same account at the same time. Work only in things that you made: your own records, workspace and tab (step 3). Never send a message to another session, and never stop because another session tests.
- **Do not touch what another session can use.** Do not open, clear, stop or change a record or a workspace that you did not make. The site file can name an exception.
- **Read the site file first.** See "The site file" below.

## The site file

This skill works for any web app. The values of one app are in `references/<site>.local.md`. Git ignores that file, so it can hold private values.

- Find the file that names the repository or the staging host of the issue. Use only that file. A rule of one site is not a rule of another site.
- The file can give: the repositories and the staging URL, the deploy workflow, the test account, how to make your own test space, how to sign in with no password, the useful API reads, how to save the run data and remove a record, and the evidence place.
- **If no file matches, go on without one:**
  - Find the staging URL and the deploy workflow in the repository: the README, the docs, `.github/workflows` and the deployments of `gh`. If you cannot find the URL, ask the user one time.
  - Find the API routes in the code or in the network requests of the page.
  - Keep the shots in `/tmp/qa-<issue>/`, post the comment with the table only, and give the paths in chat. Do not make an evidence branch without a "yes".
  - Do not offer a site file. When you learn a step that works for any app, add it to this skill in general words. Write a site file only when the user asks, and never put a password, a key or a token in it.

## Steps

1. **Read the issue and the fix.**
   - Run `gh issue view <n> --repo <owner/repo> --json title,body,state,comments`.
   - Find the fix PR: `gh pr list --repo <owner/repo> --search "<n>" --state merged`.
   - Read the PR body and the diff of the files that the issue names.
   - Look for the checklist: each `- [ ]` and `- [x]` line in the issue body, then in the issue comments. Skip a list that tracks work and not results, such as "open the PR".
   - **With a checklist:** copy each box word for word, in its order. Each box becomes one row. Test a ticked box too, because a tick is not proof on staging.
   - **With no checklist:** write one line for each "Done when" line and each item of the scope. Each line becomes one row.
   - Use the PR and its diff to learn how to test a row, not to add rows.
2. **Confirm that staging runs the fix.**
   - Find the deploy workflow of the staging branch. Run `gh run list --workflow <file> --limit 3 --json headSha,conclusion`.
   - Run `git merge-base --is-ancestor <merge sha> <deployed sha>`. If it fails, or the last deploy failed, stop and report **Blocked**.
   - **If the deploy still runs, save the "before" state now.** Read each public list or page that the fix changes, and save the answers in `/tmp/qa-<issue>/before/`. Read them again after the deploy and compare the two. The compare shows what is new, what is gone, and what no person expected.
   - Watch the deploy with one background command. Do not wait for it in the foreground.
3. **Plan each check.** For each row, name the page, the control, the API read that proves the result, and the text or field that means pass.
   - **With a checklist:** the rows are the boxes, and the plan is complete. If one box names two cases, test both in its row. If you see a bug outside the boxes, report it apart from the table.
   - **With no checklist:** add a row for each rule in "Scope" that a person can see, such as a role that must not see a control. Also add the edge cases: the same action two times, a rename or an edit after the first action, a delete, and a control case that must not change.
   - For each row that needs a state that does not exist, write how you make it. Use "Make the state that a check needs" below.
   - List the approval cards, the settings and the outside needs (a second account, a secret key) of the plan. Do not ask for the cards and the settings, because the user gave permission. Ask the user one question, before you start, only for an outside need or a step that the permission does not cover. Run the other checks while you wait.
   - **Make your own test space.** Pick the first row that covers the check:

     | The check needs | Use |
     | --- | --- |
     | A record, such as a project, a document or a chat | A new record named `QA <issue>`, in your own new tab |
     | A whole workspace, its members, its plan or its balance | A new workspace named `QA <issue>`, in your own browser profile |
     | An account delete, a sign-out or a sign-in change | Another test account, never the shared one. Ask the user for it in the one question above |

   - The site file says what a record and a workspace are in this app. If the app has no workspaces, use your own record.
   - Put the issue number in the name of each record. If the name exists, add a letter, such as `QA <issue> b`.
   - Name your own record in each API read and write, when the route takes it. A cookie can hold the choice of another tab.
   - A tab shares its cookies with each tab of the same profile. So a workspace switch needs your own profile when the app keeps the open workspace in a cookie: `ORCA tab profile create --label "QA <issue>" --json`, then `ORCA tab create --profile <id> --url <staging url> --json`.
   - If the user told you to merge, merge with no question to another session. If a deploy restarts staging in the middle of a check, wait for the deploy to end. Then run that check one more time before you call it a fail.
4. **Load the Orca browser guide.**
   - Use `$ORCA_CLI_COMMAND`, else `orca`. Below, `ORCA` means that executable.
   - Run `ORCA skills get orca-cli --reference references/browser.md` and read it one time.
5. **Open your tab.**
   - Always open your own tab. Do not drive a tab that is open already, because another session or the user can use it.
   - Run `ORCA tab create --url <staging url> --json` from the repository folder. Add `--profile <id>` when step 3 needs your own profile. Keep the `browserPageId`, and pass `--page <id>` on each later command.
   - Run `ORCA exec --page <id> --command "read" --json`, and check that the page shows a signed-in account.
6. **Read the state before the test.** Read each API route of the plan inside the page, so the request carries the page cookie:

   ```bash
   ORCA eval --page <id> --expression "fetch('/api/<route>').then(r=>r.json()).then(d=>JSON.stringify(d))" --json
   ```

   - When the API has another origin than the page, the cookie does not reach it. Take the session token inside the `eval`, such as `await Clerk.session.getToken()`, and send it as a `Bearer` header there. Never print the token.
   - Mask the emails in the answer before you print it: `.replace(/[\w.+-]+@[\w.-]+/g, '<email>')`.

7. **Run each check.**
   - Run `ORCA snapshot --page <id> --interactive`, and take the ref of the control.
   - Use `ORCA fill --element @eN --value <text>` for a field, and `ORCA click --element @eN` for a button.
   - A click returns `result.effects.page`. Read it before you snapshot again. A delete often shows an inline "Yes" and "No".
   - Wait with a short loop, because `ORCA wait` takes no timeout flag:

     ```bash
     for i in $(seq 1 18); do r=$(ORCA eval --page <id> --expression "<read>" --json | python3 -c "import sys,json; print(json.load(sys.stdin)['result']['result'])"); echo "$r" | grep -q "<pass text>" && break; sleep 5; done; echo "$r"
     ```

   - Take a shot with `ORCA screenshot --page <id>`. It prints a temp path. Copy the file to `/tmp/qa-<issue>/<n>-<check>.png` at once.
   - Record the API answer of the check as text proof.
8. **Shoot an API answer.** Open the route in a second tab, shoot it, and close that tab. Add the same `--profile <id>` when your test uses its own profile:

   ```bash
   Q=$(ORCA tab create --url <staging url>/api/<route> --json | python3 -c "import sys,json; print(json.load(sys.stdin)['result']['browserPageId'])")
   ORCA screenshot --page $Q
   ORCA tab close --page $Q --json
   ```

9. **Remove what you added to the account.** Always do this step, also when a check fails or the test stops early.
   - Write down each record at the moment that you make it, with its id, in `/tmp/qa-<issue>/made.txt`. Remove only the records on this list.
   - **Save the run data first, when the site file gives a way.** A delete of a record can erase its logs and costs. If the save fails, do not delete. Name the record in the report.
   - Then remove your top-level records, such as your workspace. Do not delete the small records inside them one by one.
   - Delete a scheduled job that you made in a record that stays, because it keeps running and can cost money.
   - Put back each setting that you changed.
   - Never use "Sign out" to clean up. It can end the session of each other test on the account.
   - Read the API again, and confirm that each record on the list is gone and that the rest is unchanged. Step 11 then deletes your tab and profile.
   - If a delete fails two times, name the record and its id under **Cleanup** in the report.
10. **Hide personal data.** Cover each email and account name with a grey box. Find the boxes in the shot first, because each app puts them in a different place:

    ```bash
    python3 - <<'EOF'
    from PIL import Image, ImageDraw
    for f in ["/tmp/qa-<issue>/1-<check>.png"]:
        im = Image.open(f).convert("RGB"); d = ImageDraw.Draw(im)
        for box in [(50, 12, 185, 50)]:  # x1, y1, x2, y2 in CSS pixels
            d.rectangle(box, fill=(200, 200, 200))
        im.save(f)
    EOF
    ```

11. **Close your own tabs.** Close each tab that you opened, then delete your own profile with `ORCA tab profile delete --profile <id>`. Do this also when the test fails or stops. Leave the other tabs and profiles open.
12. **Post the result on the issue, with the screenshots.** The issue must hold the proof, not only the chat.
    - If the PR has no issue, post the same comment on the PR with `gh pr comment <pr> --repo <owner/repo> --body-file <file>`. Use the PR number in the file names.
    - Upload only the shots that step 10 covered. Read each one again before the upload. A comment is public to each person with access to the repository.
    - Put each shot in the evidence place that the site file names, such as a branch and a folder. Convert it to JPG first, so the upload stays small. Upload each file with the GitHub contents API, so you do not need a clone:

      ```bash
      base64 -i <file>.jpg | tr -d '\n' > /tmp/qa-<issue>/b64.txt
      python3 -c "import json;print(json.dumps({'message':'qa: evidence for <repo>#<issue>','branch':'<evidence branch>','content':open('/tmp/qa-<issue>/b64.txt').read()}))" > /tmp/qa-<issue>/body.json
      gh api -X PUT "repos/<owner>/<repo>/contents/<evidence folder>/<file>.jpg" --input /tmp/qa-<issue>/body.json --jq .content.path
      ```

    - Write the comment to a file, and post it with `gh issue comment <n> --repo <owner/repo> --body-file <file>`. Use the "Issue comment format" below. Link each shot with the link form that the site file names.
    - Do not name an AI tool in the comment. Do not put an email, a token or a customer name in it.
    - Delete the temporary files of the upload and the comment.
13. **Tick each box that passed.** Do this after the comment is on the issue, so that each tick has its proof.
    - Tick only the **Pass** rows. Leave the box of a **Fail**, **Blocked** or **Not tested** row as it is.
    - If a box was ticked before the test and its row fails, do not clear it. Name it in the report.
    - Write the text of each passed box to a file, one box per line, without the `- [ ]`. Then run the script of this skill. It reads the live text, changes only those boxes, and prints the list after the change:

      ```bash
      python3 <this skill folder>/scripts/tick_boxes.py repos/<owner>/<repo>/issues/<n> /tmp/qa-<issue>/passed.txt
      ```

    - For a checklist in a comment, use `repos/<owner>/<repo>/issues/comments/<comment id>` as the path.
    - If the script says that a box does not match, a person changed the issue. Read the issue again, and compare the new box with your test.
14. **Report in chat.** Use the format below. Add the link of the issue comment and the count of ticked boxes.

## Report format

Write the report in the chat, not in a code block, so that the table renders. Keep each cell short.

```
| Check | Expected | Actual | Result |
| --- | --- | --- | --- |
| **<item>** | <pass text> | <what the API or page showed> | **Pass** |

**1. <check>.** <one sentence on what the shot shows>

![<check>](/tmp/qa-<issue>/1-<check>.png)

**Cleanup:** <each record removed, the read that proves it, and the path of the saved run data if there is one>

**Not tested:** <each skipped check and the reason>
```

## Issue comment format

````
## QA on staging: <PASS / FAIL / BLOCKED>

Tested on <date> on <staging url> with <the deployed builds and the PRs>.

| Check | Expected | Seen | Result |
| --- | --- | --- | --- |
| <item> | <pass text> | <what the API or page showed> | ✅ |

<details><summary>Screenshots (name and email hidden)</summary>

**<check>**
![<check>](<link of the shot>)

</details>

**Not tested by hand:** <each skipped check, the reason, and the test that covers it>
````

- Use ✅ for a pass, ❌ for a fail and ⏭️ for a check that did not run.
- Put one shot for each main result. Do not post a shot that shows no result.

## Report rules

- Use **Pass**, **Fail**, **Blocked** or **Not tested** for each row.
- With a checklist, the table has one row for each box, in the order of the issue. Start the report with the count, such as "6 of 7 boxes pass".
- Use **Not tested** only for a real blocker: a second account, a secret key that staging does not have, a real payment, a real person, or a step on a personal account. An approval card, a setting or a test credit is not a blocker. Name the blocker, what you tried, and what the user must give to unblock it.
- Never write "the browser cannot do X" before you try the command. Run `ORCA exec --page <id> --command "set --help"` for the emulation list.

## Make the state that a check needs

| The check needs | Make it like this |
| --- | --- |
| A date or a time, such as a holiday | Replace `Date` in the page with a class that adds an offset, then move with an in-app link, not a reload. A reload removes the fake clock |
| The member's own time zone | Pick a UTC instant where the UTC date and the local date differ, with the fake clock. The page must follow the local date |
| Reduced motion | `ORCA exec --page <id> --command "set media reduced-motion"`. Set it back with `"set media no-preference"` |
| Proof that a scene moves or stays still | Take two shots 3 s apart and count the changed pixels with PIL. A WebGL canvas reads as blank from `getImageData` |
| A large count, such as 99+ | Wrap `window.fetch` in the page and change the count field of the answer. Say in the report that the count came from a stub |
| One request for a double click | Wrap `window.fetch` and record each method that is not GET. Click two times in one `eval` |
| A record that waits for an approval | Start an action that needs an approval, and leave its card open. The site file can name a prompt or an action that makes one |
| A feature that an ADR removed | Test the rule of the ADR, such as an old link that must open another page |
| A feature that a setting or a flag hides | Read the setting first. In one `eval`, set it to the smallest audience, such as admins only, do the check, and put the old value back in a `finally` block. Then read the setting again. Ask the user first if the change reaches real customers |
| A tool or an API with no page in its own app | Use the staging of an app that calls it. Make your own test agent or record there, ask in plain words, and prove the call in the call log of the API |
| A changed library behind an API | Find the smallest read route that calls the library for real, and run it. A test with a mock does not prove the live call |
| A paid call | Read the balance before and after. If the balance is too low, use a cheaper call that takes the same path, or add test credit in the payment test mode |
| A role that the test account does not have | Ask the user for a second test account in the step 3 question. Do not stub a role that the server renders |
- Name each approval card that you answered, and each setting that you changed and put back.
- Keep a gap that is not part of the issue apart from the results. Offer to open an issue for it. Do not open one without a "yes".

## Common problems

| Problem | Cause | Fix |
| --- | --- | --- |
| `Unknown flag --timeout-ms for command: wait` | `ORCA wait` has no timeout flag | Poll with a short loop of `eval` or `exec read`, with `sleep 5` |
| The Bash call moves to the background | The call ran longer than 120 seconds | Keep each loop under about 100 seconds, then start the next loop |
| `browser_stale_ref` | The page changed after the snapshot | Run `ORCA snapshot --page <id> --interactive` again and use the new ref |
| `Browser not launched` from `exec "read"` | The `exec` helper has no browser for this tab | Read the page with `ORCA eval --expression "document.body.innerText"` |
| A tool call in the log failed, but the answer is good | The model sent a wrong argument and then used another tool | Read the error in the log. It is not a bug of the fix when the tool names the wrong argument |
| An API read returns 401 | The fetch ran outside the page, or the session ended | Run the fetch with `ORCA eval` inside the signed-in tab. If the page is signed out, stop and ask the user |
| The API answer is empty for the record | The route reads one scope, such as the record or the workspace from the cookie | Run the test in the scope that the route reads. The site file names it |
| A command acts on the wrong tab | No `--page` was passed | Pass `--page <browserPageId>` on each command |
| The tab signs out in the middle of the test | Another session signed out, or asked for an account delete, on the same account | Open your own profile and sign in as the site file says. Run the check again there. With no such sign-in, stop and ask the user |
| `ORCA type` into a chat composer does nothing | The composer does not take the typed keys | In `eval`, set the value with the `HTMLTextAreaElement` value setter, send an `input` event, then click the Send ref |
| A click on a list row opens nothing | The click hit a child of the row | Click the row's own button ref from `snapshot --interactive` |
| A delete answers 404 for a record that exists | The route reads the owner of the record from the cookie | Name the owner in the request, or open it first, then delete |
| A note goes into the wrong field of a settings page | The last textbox of the snapshot was a page field, not the dialog field | Fill the textbox whose name is "Reason" in the dialog. Read the page for "changes to apply" after each write |
| A result that the test waits for never comes | The server skipped it on purpose, for example for a blocked account or a pending delete | Read the server log and the row in the database before you call it a bug. The site file names how |
