---
name: show-bug
description: Use when the user wants to see or understand a bug as a picture. Takes a real screenshot of the wrong result, puts a red box on the exact place, puts the correct result beside it with a green box, and explains the bug in a few simple words - what it is, why it happens, how bad it is and the fix. Fixes nothing and posts nothing. Use it when the user says "/show-bug", "show me the bug", "what is this bug", "what does it look like", "show it to me", "I need to see where it fails", or asks what a failed check or a finding means, even if they do not say "picture". To take a screenshot of a UI change that works, use `do-screenshots` instead.
---

# Show the bug

Give the user one picture and a few plain sentences. A person with no code knowledge must see the problem in five seconds.

This skill only shows. It does not fix the bug, post a comment or open an issue.

## Input

| Argument | What to show |
|---|---|
| Nothing | The bug that this conversation talks about. If there is more than one, show the one that the user's words point at |
| An issue, a PR or its QA comment | The failed result that it describes |
| A screenshot | The wrong place in that screenshot |

## Steps

### 1. Get the real wrong result

- Use a screenshot that this session already has. Do not take it again.
- If there is none, run the case and take one. Use `/do-screenshots` for a web page, and the tools of the session for a desktop or a mobile app. For a wrong text, number or log line, save the output as an HTML page in a `<pre>` tag and shoot that.
- Use test data and a test account. Never change live data to make a bug show.
- **If the bug does not show, say "not proven" and stop.** Never draw, edit or invent the wrong result.

### 2. Get the correct result

Take the first one that exists:

1. The same screen in a state that works, such as a larger window, another input or another platform.
2. The same screen from before the bug, or from a branch with the fix.
3. The approved design.

If none exists, make the picture with the wrong side only, and write the expected result in words. If the two sides have different data or a different page, say so in the answer.

### 3. Make the picture

Read each screenshot with the Read tool first, and find the pixel positions. The image that Read shows can be smaller than the file, so check the real size and scale the positions.

```bash
<python> <this skill folder>/scripts/show_bug.py \
  --bad bad.png --bad-crop 1500,620,2200,1456 --bad-box 1526,1416,2170,1453 \
  --bad-title "Now: the last line is cut" --bad-note "^ bottom edge of the window" \
  --good good.png --good-crop 776,192,1126,622 --good-box 785,574,1103,605 \
  --good-title "Correct: the last line shows" \
  --out <scratchpad>/show-bug.png
```

- All positions are `left,top,right,bottom` in pixels of the original file.
- **Crop to the area of the bug.** Keep enough around it that the user knows where it is. Show the same area on both sides.
- Use one red box. Add a second one only if the bug is in two places.
- Write what the user sees in the title, in less than 8 words. Do not write a code name.
- Cover each email, name, token and customer value with `--bad-hide` or `--good-hide`.
- The script needs Pillow. If `python3` has no Pillow, try the other Python versions on the computer. Ask before you install it.

Then read the output picture. Check that the box is on the right place, that it does not cover the words the user must read, and that no personal data shows. Correct it before you answer.

### 4. Answer

Put the picture near the top, with its full path. Use this order:

1. **What it is:** one or two sentences. Name the page and the button as the user sees them.
2. The picture.
3. **Left** and **right:** one line for each side.
4. **Why it happens:** one or two sentences, with no code name. If you do not know the cause, say so.
5. **How bad it is:** what still works, and who sees it. Do not make it sound larger or smaller than it is.
6. **The fix:** one or two sentences about what the user sees after it, and the normal practice for this kind of problem.
7. One question: does the user want the fix?

Keep the answer under about 180 words.

## Rules

- Use plain words and short sentences. Explain a technical word, or do not use it.
- Show the real screen. A box, a title and a grey cover are the only things that you add.
- Do not fix the bug, and do not post the picture, without a "yes".
- If your own change caused the bug, say so.
