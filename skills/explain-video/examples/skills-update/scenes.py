"""Scenes of the skills-update explainer: an example of scenes.py for /explain-video."""
# Display fixes: whisper spells names its own way.
NAMES = {"Archify": "archify", "CE-Explain": "ce-explain", "Skills.sh": "skills.sh"}
# (scene, words whisper wrote, the one word to show): merged into one timed word
JOIN = [(4, ["Create", "issue"], "create-issue"), (4, ["do", "tests."], "do-tests."), (6, ["RunPod", "CTL."], "runpodctl.")]

# ---------- s1: what an explainer skill is ----------
s1 = scene(1, """
#s1-title { left: 120px; top: 90px; font-size: 76px; }
#s1-ask { position: absolute; left: 120px; top: 300px; width: 640px; padding: 30px 36px; background: #1B1F1A; color: #fff; border-radius: 28px 28px 28px 6px; }
#s1-code { left: 120px; top: 520px; width: 560px; padding: 24px 30px; font-size: 28px; line-height: 1.5; }
#s1-arrow { position: absolute; left: 790px; top: 440px; width: 180px; height: 8px; background: #D4450C; transform-origin: left center; }
#s1-arrow:after { content: ''; position: absolute; right: -6px; top: -14px; border-left: 30px solid #D4450C; border-top: 18px solid transparent; border-bottom: 18px solid transparent; }
#s1-page { left: 1010px; top: 110px; width: 760px; height: 720px; padding: 40px; }
#s1-page .hd { height: 34px; width: 420px; background: #1B1F1A; }
#s1-dia { position: relative; height: 330px; margin-top: 40px; }
#s1-dia b { position: absolute; width: 170px; height: 86px; border: 5px solid #1B1F1A; background: #fff; }
#s1-dia u { position: absolute; height: 6px; background: #D4450C; }
.ln { height: 22px; background: #C9CEC4; margin-top: 26px; }
""", """
    <div id="s1-title" class="h">Explainer skills</div>
    <div id="s1-ask" class="b">"How does this part of my app work?"</div>
    <div id="s1-code" class="sheet mono">function checkout(cart) {<br>&nbsp;&nbsp;if (cart.empty) return;<br>&nbsp;&nbsp;charge(cart.total);<br>}</div>
    <div id="s1-arrow"></div>
    <div id="s1-page" class="sheet">
      <div class="hd"></div>
      <div id="s1-dia">
        <b style="left:0;top:40px"></b><u id="s1-u1" style="left:170px;top:80px;width:110px"></u>
        <b style="left:280px;top:40px;border-color:#D4450C"></b><u id="s1-u2" style="left:450px;top:80px;width:110px"></u>
        <b style="left:520px;top:40px;width:160px"></b>
        <b style="left:280px;top:220px"></b><u id="s1-u3" style="left:362px;top:126px;width:6px;height:94px"></u>
      </div>
      <div class="ln" style="width:640px"></div><div class="ln" style="width:560px"></div><div class="ln" style="width:600px"></div>
    </div>
""", f"""
    appear("#s1-ask", {at(1, "question")});
    appear("#s1-code", {at(1, "code")});
    tl.fromTo("#s1-arrow", {{ scaleX: 0 }}, {{ scaleX: 1, duration: 0.5, ease: "power2.inOut" }}, {at(1, "makes")});
    tl.fromTo("#s1-page", {{ opacity: 0, x: 60 }}, {{ opacity: 1, x: 0, duration: 0.5, ease: "power3.out" }}, {at(1, "page")});
    tl.fromTo("#s1-dia", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.4 }}, {at(1, "picture")});
    tl.fromTo("#s1-page .ln", {{ scaleX: 0, transformOrigin: "left center" }}, {{ scaleX: 1, duration: 0.4, stagger: 0.15, ease: "power3.out" }}, {at(1, "short")});
""")

# ---------- s2: four options by stars ----------
BARS = [("archify", 110, "s2-b1"), ("ce-explain", 26, "s2-b2"), ("plannotator", 17, "s2-b3"), ("visual-explainer", 12, "s2-b4")]
rows = ""
for i, (name, k, bid) in enumerate(BARS):
    y = 250 + i * 160
    w = round(k / 110 * 1000)
    rows += f"""    <div class="b s2-name" id="{bid}-n" style="position:absolute;left:120px;top:{y + 24}px;width:380px;font-size:46px">{name}</div>
    <div class="s2-bar" id="{bid}" style="top:{y}px;width:{w}px;{'background:#D4450C;' if i == 0 else ''}"></div>
    <div class="b s2-k" id="{bid}-k" style="position:absolute;left:{520 + w + 24}px;top:{y + 24}px;font-size:46px">{k}k</div>
"""
s2 = scene(2, """
#s2-title { left: 120px; top: 90px; }
.s2-bar { position: absolute; left: 520px; height: 104px; background: #1B1F1A; transform-origin: left center; }
#s2-t1 { left: 1680px; top: 278px; } #s2-t2 { left: 1000px; top: 438px; }
#s2-stamp { left: 1000px; top: 600px; font-size: 64px; color: #D4450C; border-color: #D4450C; background: rgba(238,241,234,.92); }
""", f"""
    <div id="s2-title" class="h">4 skills, by GitHub stars</div>
{rows}    <div id="s2-t1" class="tag">installed</div>
    <div id="s2-t2" class="tag">best for learning</div>
    <div id="s2-stamp" class="stamp">STARS ARE NOT SAFETY</div>
""", f"""
    tl.fromTo(".s2-name", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.4, stagger: 0.12 }}, {at(2, "four") + 0.4});
    tl.fromTo(".s2-bar", {{ scaleX: 0 }}, {{ scaleX: 1, duration: 0.7, stagger: 0.15, ease: "power3.out" }}, {at(2, "github")});
    tl.fromTo(".s2-k", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.3, stagger: 0.15 }}, {at(2, "github") + 0.5});
    appear("#s2-t1", {at(2, "have")}, 12);
    appear("#s2-t2", {at(2, "best")}, 12);
    stamp("#s2-stamp", {at(2, "prove")});
""")

# ---------- s3: the update ----------
s3 = scene(3, """
#s3-title { left: 120px; top: 90px; }
#s3-term { left: 120px; top: 240px; width: 1060px; height: 600px; }
.s3-l { white-space: nowrap; }
#s3-ver { position: absolute; left: 1290px; top: 330px; width: 520px; }
#s3-ver .lab { font-size: 40px; font-weight: 700; }
#s3-old, #s3-new { position: absolute; top: 70px; font-family: 'Archivo Black'; font-size: 220px; letter-spacing: -0.03em; }
#s3-new { color: #D4450C; }
""", f"""
    <div id="s3-title" class="h">One command updates all</div>
    <div id="s3-term" class="term">{TERM_BAR}
      <div class="body">
        <div id="s3-cmd" class="s3-l">$ npx skills update -g</div>
        <div id="s3-o1" class="s3-l">Comparing each skill with GitHub…</div>
        <div id="s3-o2" class="s3-l"><span class="ok">✓</span> Updated archify</div>
        <div id="s3-o3" class="s3-l"><span class="ok">✓</span> All global skills are up to date</div>
      </div>
    </div>
    <div id="s3-ver"><div class="lab">archify</div><div id="s3-old">3.2</div><div id="s3-new">3.3</div></div>
""", f"""
    type("#s3-cmd", {at(3, "npx")}, 22);
    appear("#s3-o1", {at(3, "compared")}, 0);
    appear("#s3-o2", {at(3, "archify")}, 0);
    appear("#s3-ver", {at(3, "archify")}, 16);
    tl.fromTo("#s3-old", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.2 }}, {at(3, "archify") + 0.3});
    tl.to("#s3-old", {{ y: -120, opacity: 0, duration: 0.35, ease: "power2.in" }}, {at(3, "3.3")});
    tl.fromTo("#s3-new", {{ y: 120, opacity: 0 }}, {{ y: 0, opacity: 1, duration: 0.35, ease: "power3.out" }}, {at(3, "3.3")});
    appear("#s3-o3", {at(3, "all")}, 0);
""")

# ---------- s4: two own skills skipped ----------
s4 = scene(4, """
#s4-title { left: 120px; top: 90px; }
.s4-sheet { top: 250px; width: 440px; height: 340px; padding: 34px; }
.s4-sheet .nm { font-family: 'JetBrains Mono'; font-size: 36px; font-weight: 700; }
.s4-note { position: absolute; left: 34px; top: 150px; background: #FFE27A; padding: 12px 20px; font-weight: 700; font-size: 32px; transform: rotate(-3deg); }
#s4-yaml { left: 1090px; top: 280px; width: 700px; padding: 34px; font-size: 30px; line-height: 1.6; }
#s4-ring { position: absolute; left: 1505px; top: 340px; width: 64px; height: 64px; border: 6px solid #D4450C; border-radius: 50%; }
#s4-ok { position: absolute; left: 120px; top: 680px; font-size: 56px; }
""", """
    <div id="s4-title" class="h">2 of your own skills: skipped</div>
    <div id="s4-a" class="sheet s4-sheet" style="left:120px"><div class="nm">create-issue</div><div class="s4-note">skipped</div></div>
    <div id="s4-b" class="sheet s4-sheet" style="left:600px"><div class="nm">do-tests</div><div class="s4-note">skipped</div></div>
    <div id="s4-yaml" class="sheet mono">---<br>description: Use when the user: …<br>---</div>
    <div id="s4-ring"></div>
    <div id="s4-ok" class="b"><span style="color:#3BB273">✓</span> Claude still uses them. Nothing is broken.</div>
""", f"""
    appear("#s4-a", {at(4, "create")});
    appear("#s4-b", {at(4, "do")});
    appear("#s4-yaml", {at(4, "small")});
    tl.fromTo("#s4-ring", {{ opacity: 0, scale: 1.8 }}, {{ opacity: 1, scale: 1, duration: 0.3, ease: "back.out(2)" }}, {at(4, "error")});
    appear("#s4-ok", {at(4, "still")});
""")

# ---------- s5: the safety check ----------
s5 = scene(5, """
#s5-title { left: 120px; top: 90px; }
.s5-sh { top: 250px; width: 400px; height: 540px; }
#s5-scan { position: absolute; left: 100px; top: 240px; width: 720px; height: 8px; background: #D4450C; }
#s5-fail { left: 920px; top: 270px; font-size: 128px; color: #D7263D; border-color: #D7263D; }
#s5-warn { left: 920px; top: 540px; font-size: 128px; color: #A87200; border-color: #A87200; }
#s5-fl { position: absolute; left: 1500px; top: 330px; font-size: 48px; } #s5-wl { position: absolute; left: 1500px; top: 570px; width: 320px; font-size: 48px; }
""", """
    <div id="s5-title" class="h">The skills.sh safety check</div>
    <div class="sheet s5-sh" style="left:120px;transform:rotate(-4deg)"></div>
    <div class="sheet s5-sh" style="left:200px;transform:rotate(2deg)"></div>
    <div class="sheet s5-sh" style="left:300px"></div>
    <div id="s5-scan"></div>
    <div id="s5-fail" class="stamp">FAIL</div><div id="s5-fl" class="b">serious</div>
    <div id="s5-warn" class="stamp">WARN</div><div id="s5-wl" class="b">look, but often fine</div>
""", f"""
    tl.fromTo("#s5-scan", {{ y: 0, opacity: 0 }}, {{ y: 540, opacity: 1, duration: 1.4, ease: "power2.inOut" }}, {at(5, "scans")});
    stamp("#s5-fail", {at(5, "fail")});
    appear("#s5-fl", {at(5, "serious")}, 10);
    stamp("#s5-warn", {at(5, "warn")}, 6);
    appear("#s5-wl", {at(5, "look")}, 10);
""")

# ---------- s6: runpodctl failed ----------
s6 = scene(6, """
#s6-sheet { left: 120px; top: 110px; width: 680px; height: 700px; padding: 50px; }
#s6-sheet .nm { font-family: 'JetBrains Mono'; font-size: 56px; font-weight: 700; }
.s6-ln { height: 22px; background: #D6DAD2; margin-top: 30px; }
#s6-fail { left: 250px; top: 420px; font-size: 140px; color: #D7263D; border-color: #D7263D; }
.s6-step { position: absolute; left: 920px; width: 880px; }
.s6-step .n { font-family: 'Archivo Black'; font-size: 64px; color: #D4450C; margin-right: 20px; }
.s6-step .t { font-family: 'Archivo Black'; font-size: 56px; }
#s6-cmd { position: absolute; left: 920px; top: 600px; padding: 20px 28px; background: #16181A; color: #E8EAE6; font-size: 34px; border-radius: 10px; }
""", """
    <div id="s6-sheet" class="sheet"><div class="nm">runpodctl</div>
      <div class="s6-ln" style="width:520px"></div><div class="s6-ln" style="width:440px"></div><div class="s6-ln" style="width:500px"></div></div>
    <div id="s6-fail" class="stamp">FAIL</div>
    <div id="s6-1" class="s6-step" style="top:180px"><span class="n">1</span><span class="t">Read its report</span></div>
    <div id="s6-2" class="s6-step" style="top:380px"><span class="n">2</span><span class="t">Not using RunPod? Remove it</span></div>
    <div id="s6-cmd" class="mono">npx skills remove runpodctl</div>
""", f"""
    stamp("#s6-fail", {at(6, "failed")});
    appear("#s6-1", {at(6, "read")});
    appear("#s6-2", {at(6, "if")});
    appear("#s6-cmd", {at(6, "remove")}, 12);
""")

# ---------- s7: the other warnings are normal ----------
WARN = ["runpod", "runpod-mcp", "runpod-migrate", "runpod-templates", "runpod-usage", "wayfinder",
        "setup-matt-pocock-skills", "find-skills", "stack-diagram", "computer-use", "archify"]
tags = ""
for i, n in enumerate(WARN):
    col, row = i % 3, i // 3
    tags += f'    <div class="tag s7-t" style="border-left:14px solid #A87200;left:{120 + col * 580}px;top:{240 + row * 100}px">{n}</div>\n'
s7 = scene(7, """
#s7-title { left: 120px; top: 90px; }
#s7-why { position: absolute; left: 120px; top: 680px; font-size: 48px; }
#s7-end { left: 120px; top: 660px; font-size: 104px; opacity: 0; }
""", f"""
    <div id="s7-title" class="h">The other <span style="color:#A87200">WARN</span>ings are normal</div>
{tags}    <div id="s7-why" class="b">They <span class="accent">run commands</span> or <span class="accent">use the web</span>. That is their job.</div>
    <div id="s7-end" class="h">Your skills are up to date.</div>
""", f"""
    tl.fromTo(".s7-t", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.3, stagger: 0.06 }}, {at(7, "warnings")});
    appear("#s7-why", {at(7, "commands")}, 12);
    tl.to("#s7-why", {{ opacity: 0, duration: 0.3 }}, {at(7, "that's") - 0.1});
    tl.to(".s7-t", {{ opacity: 0.25, duration: 0.4 }}, {at(7, "that's")});
    tl.fromTo("#s7-end", {{ opacity: 0, y: 24 }}, {{ opacity: 1, y: 0, duration: 0.5, ease: "power3.out" }}, {at(7, "your")});
""")

SCENE_BODIES = [s1, s2, s3, s4, s5, s6, s7]
