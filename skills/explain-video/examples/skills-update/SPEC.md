GOAL:    The viewer knows what explainer skills are, that their skills are up to date, and the one action to take (check runpodctl).
OUTPUT:  HyperFrames, 1920 x 1080, 30 fps
TIME:    83.12 s x 30 = 2494 frames. No music. Voice: Fish Audio s3-pro-free, one MP3 per scene (assets/voice/s1..s7.mp3).
LOOK:    ground #EEF1EA with a 48 px grid of 1 px lines at 5% ink; ink #1B1F1A; accent #FF5A1F, one focus per frame;
         FAIL red #D7263D and WARN amber #C98A00 only in scenes 5-7; terminal green #3BB273 only inside the terminal.
         Display Archivo Black 88 px, tracking -2%; body Inter 700/400 40 px; commands JetBrains Mono 36 px.
         Medium: an engineer's desk: paper sheets (white, 0 14px 32px rgba(0,0,0,.14)), a terminal window, rubber stamps.
OBJECTS: chat bubble (the question); code card; paper page with a small diagram and 3 text lines; horizontal star bars;
         terminal window with title bar and 3 dots; version number 3.2 -> 3.3; skill sheets; FAIL and WARN rubber stamps
         (8 px border, rotated -8 deg); checklist.
MOTION:  enter power3.out 0.5 s; move power2.inOut 0.6 s; stamp scale 1.6 -> 1 back.out(2) 0.25 s; typing steps(n) 0.04 s a character.
         Each part appears when the voice names it (per-scene whisper times + 0.4 s lead).
SHOTS:   s1 0.00-13.40   question bubble -> code card -> the page assembles (diagram at "picture", text at "short text").
         s2 13.40-28.24  four star bars grow at "GitHub stars"; tags at "have it" and "learning"; stamp "Stars are not safety" at "prove".
         s3 28.24-43.23  terminal types the command; output lines; big 3.2 flips to 3.3; "all up to date".
         s4 43.23-53.94  two own skill sheets with "skipped" notes; the YAML line with the extra colon circled; "Claude still uses them".
         s5 53.94-65.59  skills.sh scans a stack of sheets; FAIL stamp at "Fail", WARN stamp at "Warn".
         s6 65.59-74.03  runpodctl sheet stamped FAIL; checklist: read the report, remove it if unused.
         s7 74.03-83.12  11 skills with WARN, labels "runs commands" and "uses the web"; final line "Your skills are up to date."
         Captions: one group of 4-6 words at a time, Inter 700 52 px, 100 px from the bottom.
BANNED:  dark void ground; glow, neon, particles; purple or blue gradients; glass cards; everything centred;
         everything fading and sliding up; corner labels and HUD decoration; three cards in a row; pill chips; numbered 01/02 labels.
QA:      frames at the middle of each scene: the named part is on screen, no text in the caption band except captions,
         nothing outside the 90% action-safe box.
