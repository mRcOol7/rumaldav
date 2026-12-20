# Rumal Daav · રૂમાલ દાવ
## Game design, software development lifecycle and release roadmap

**Planning draft 1.2 · 18 December 2026 · Android first · Solo developer**

Build one enjoyable duel. Two runners approach a rumal on a school playground. Taking it first makes you the target. Can you tempt the opponent into reaching too early, then get home untouched?

**Group multiplayer** — See section 13 for team sizes, live turns, points and host behaviour. This future milestone is outside the 120-hour solo estimate.

**First decision** — spend eight hours testing the chase with two circles and a cloth. Approve artwork and production work only after testers can win both by escaping and by tagging.

## 1. Product brief

| Decision | Proposed starting point |
|---|---|
| Audience | Friends and families familiar with playground games, plus newcomers who can learn by playing |
| First release | One human against one computer opponent, offline, landscape Android |
| Match | First to 3 points, at most 7 rounds, each with 15 seconds of active play |
| Visual direction | Top-down school ground, chalk lines, red patterned cloth, distinct player silhouettes |
| Controls | Left thumb steers, right thumb taps Grab. Tag and carry are automatic |
| Technology | Godot 4, GDScript, 2D sprites and local JSON |
| Languages | English and Gujarati, with Hindi after validation |
| Delivery estimate | 100 planned hours including art and engine setup plus 20 hours of contingency, approximately 10 weeks at 12 hours/week |
| Excluded from v1 | Accounts, cloud saves, chat, ads, purchases, other games, real-time networking and team queues |

All estimates, thresholds and gameplay constants are planning assumptions. No build, playtest or market validation has been completed. App-store review and any required external testing time are outside the engineering estimate.

## 2. Discovery and traditional rules

The playground reference is the numbered-team handkerchief game. Two equal teams stand behind opposite lines. Each side numbers its players. The caller announces a number and the matching pair competes for the object in the middle. The carrier scores by returning behind their own line. The opponent scores by tagging the carrier before that crossing. A fresh call starts the next contest.

[Playworks — Steal the Bacon, traditional rules](https://www.playworks.org/game-library/steal-the-bacon-traditional/) documents this related game. [Rumal Jhapatta demonstration](https://www.youtube.com/watch?v=lIc41pFxJ4U) provides an Indian visual reference. Local names and rules vary. The digital rules below are original design choices for this implementation.

### Discovery checklist

- [ ] Ask five people how they played, including when tagging was allowed and how draws were settled.
- [ ] Search the Indian Android and iOS stores for Rumal Daav, Rumal Dav, Rumal Jhapatta, Handkerchief Game and Steal the Bacon. Record links, dates, controls and player complaints. Treat uniqueness as unverified.
- [ ] Show a silent 15-second prototype. Ask “What would you do after taking the cloth?” before explaining.
- [ ] Record first-match completion, accidental grabs, confusing outcomes and voluntary rematches. Use anonymous notes.
- [ ] Continue if four of five can explain both scoring paths and three request another match. Otherwise fix the most common misunderstanding and repeat.

## 3. Lifecycle and responsibilities

Use an iterative SDLC with a short prototype first, then one playable build each week. One developer owns engineering, design, QA and release. Invite outside testers for usability and language checks. Keep a board with Backlog, Ready, Doing, Verify and Done. Limit Doing to one feature.

| Phase | Work | Evidence needed to exit |
|---|---|---|
| Planning | Confirm weekly hours, scope, test phones and budget | Approved one-page brief and exclusions |
| Analysis | Observe play, list rules and user stories | Every scoring and interruption case has an expected outcome |
| Design | Sketch flows, implement grey-box duel, compare controls | Prototype gate in section 2 passes |
| Implementation | Build rules, input, AI, presentation and saves incrementally | Weekly build meets its acceptance tests |
| Verification | Unit, replay, device and usability checks | Release gates in section 10 pass |
| Deployment | Sign, distribute to testers, review feedback, stage rollout | Installed release works offline and updates without losing saves |
| Maintenance | Triage defects, tune difficulty and evaluate demand | Review after 7 and 30 days, then prioritise the next milestone |

**Change control** — for each new feature record the problem, estimated hours, test impact and what would move out of the release. Reserve contingency for defects. Defer new modes until the basic duel passes.

## 4. Solo and 1v1 rules

### One round

1. Spawn at opposite home lines. Show a three-second countdown. Ignore held Grab inputs until released after GO.
2. Move freely in two dimensions. A short approach and retreat is a feint. No separate fake button is needed.
3. Tap Grab near the rumal. A miss briefly delays another attempt. Only the carrier can be tagged.
4. Show a cloth icon and a home arrow above the carrier. Highlight the pursuer's target. The carrier must steer home.
5. End on escape, tag or timeout. Freeze the decisive positions for a moment and display the reason and updated score.
6. Reset both players and the cloth. Alternate starting sides each round. Stop when someone reaches three points or seven rounds have ended. At the cap, higher score wins and equal scores produce a draw.

### Prototype tuning values

| Parameter | Initial value | Purpose |
|---|---:|---|
| Field | 100 × 56 world units | Same physics on different screens |
| Home lines | x = 10 and x = 90 | Left player returns to x ≤ 10, right to x ≥ 90 |
| Start positions | (10, 28), (90, 28) | Equal distance from cloth at (50, 28) |
| Free speed / carrier speed | 22 / 19 units per second | A close pursuer can catch up |
| Grab radius | 4 units | Centre-to-cloth distance, inclusive |
| Tag radius | 3 units | Centre-to-centre distance, inclusive |
| Pickup grace | 0.30 seconds | Prevent an instant tag at pickup |
| Miss cooldown | 0.35 seconds | Discourage repeated tapping |
| Simulation | 60 ticks per second | One round lasts 900 active ticks |

Normalise diagonal movement. Clamp player centres to the field and let players pass through one another. Use an aspect-preserving viewport and keep controls clear of the return lines. Returning 40 units at speed 19 takes about 2.1 seconds. A pursuer moving at 22 closes about 6.3 units over that time. Test that lead distance before changing speed or adding boosts.

### Deterministic decisions

| Situation | Resolution |
|---|---|
| Both attempt a valid grab on the same tick | Closer player wins. Equal distance leaves the cloth in place and gives both the miss cooldown |
| Contact before pickup or during grace | No tag. If contact continues when grace ends, score a tag |
| Tag and home crossing on the same tick | Carrier wins the tie |
| Valid tag or home on the final tick | Resolve that event before timeout |
| Timer expires with or without a carrier | Draw, no point, round counts toward the cap |
| Repeated taps or duplicate result events | Ignore after the first award for that round |
| Pause or incoming call | Stop simulation and audio, clear input, resume behind a countdown |
| App process killed | Discard unfinished match, preserve completed results |
| Quit | Confirm exit, record no win or loss |
| Rematch | Reset scores, cooldowns, timer and ownership, retain settings |

**Example** — Blue grabs near the centre and turns left. Gold touches Blue after grace at x = 12. Gold earns one point. If Blue reaches x = 10 on that same simulation tick, Blue earns the point instead.

## 5. Screens and user stories

| ID | Screen or need | Acceptance condition |
|---|---|---|
| F01 | Home | Cold launch in airplane mode reaches Play, How to Play, Stats and Settings |
| F02 | Tutorial | Practise a pickup, escape and tag with prompts. Skip and replay are available |
| F03 | Match setup | Choose Easy or Medium. Remember the last difficulty |
| F04 | Arena | Show countdown, score, timer, rumal, home markers and visible grab range |
| F05 | Pause | Resume, restart or exit. Confirm destructive actions |
| F06 | Result | Show who scored and why, final score, rematch and home |
| F07 | Stats | Show matches, wins, losses, draws, successful returns and tags. Confirm reset |
| F08 | Settings | Language, sound, vibration and reduced motion survive restart |

**First-time flow** — Home → Play → short practice → difficulty → duel → result → rematch. Returning players skip practice.

Use both shape and colour for players. Label the home line and show a direction arrow. Pair audio cues with visible text. Keep essential controls at least 48 dp across. Test Gujarati text for clipping, especially on small displays. Example prompts include “Grab the rumal” / “રૂમાલ ઉપાડો” and “Run home” / “પાછા દોડો”. Have a fluent tester review all translations.

### Visual design and character production

[View the landscape gameplay concept — Rumal_Daav_Arena.png](https://chatgpt.com/library?file_id=libfile_fde3_f-af899696fe948191b9611d6e905670b2_a72ca484f86c81919d7f8320f4d88dc2&account_id=personal)

Use a fixed, slightly elevated view. The painted school building, shaded veranda, neem trees, backpacks and benches create depth around a flat 2D playfield. Keep shadows light near chalk markings. Reserve the saturated red for the rumal. The reference is concept art. Export the background, player sprites, cloth and controls separately so each can move or scale independently.

| Layer | Design and behaviour |
|---|---|
| Ground | Sandy court, white perimeter, centre circle, blue and gold home lines. Draw markings from the same coordinates as scoring checks |
| Players | Aarav wears blue and a white headband. Kavya wears gold and a ponytail. Keep identity and team colour stable when sides swap |
| Rumal | Scarlet square with a white printed border, folded corner, small ground shadow and subtle flutter. Pulse the grab ring only in reach |
| Feedback | Dust on footfalls, a whistle at GO, a brief vibration on pickup, a home arrow for the carrier and a target marker for the pursuer |
| Interface | Centre the score and countdown at the top, pause at top right, translucent joystick at bottom left and Grab at bottom right. Inset controls so thumbs never cover a home crossing |

**Character production** — draw an original model sheet for each runner. Use a common ground pivot between the feet. Export transparent PNG sequences on equal canvases, assemble SpriteFrames in AnimatedSprite2D and mirror horizontal movement. Test vertical and diagonal readability before drawing additional angles. Keep the collision centre at the feet regardless of arm or cloth animation.

| Clip | Frames per direction | Trigger |
|---|---:|---|
| Idle | 4 | Standing still |
| Run | 8 | Steering without the rumal |
| Grab | 6 | Valid pickup |
| Feint | 5 | Approach and retreat, optional polish |
| Carry | 8 | Running with cloth |
| Tag | 5 | Eligible contact |
| Victory / defeat | 8 / 6 | Match outcome |

The full set is 50 frames per runner per authored direction. Begin with placeholders and reuse the run cycle for carrying if time is tight. Keep the rumal as a separate sprite. On pickup hide the ground copy and show it at a Marker2D hand anchor, mirrored with the runner. Reset it at centre on every new round. Use the simulation tick to decide possession even if the animation is still playing.

Future cosmetics include Rohan in green, Meera in purple, alternate jerseys and village, society, beach, rain and night backgrounds. Add character and arena selection when there are choices to offer. Keep speeds and collision ranges identical across cosmetics.

## 6. Architecture and implementation

Godot 4 provides one scene workflow for touch input, animation, collision and Android export. Use a 2D game with illustrated depth (often called 2.5D). No 3D modelling or simulated cloth is required. Keep the rules independent of the visual nodes.

Match.tscn owns a Node2D arena, two CharacterBody2D runners, a rumal Area2D and a CanvasLayer for controls. Each runner has an AnimatedSprite2D, a hand marker and an interaction area. Disable physical blocking between runners. Use areas for hints and tick-based distances for final scoring. One roadmap unit equals ten Godot canvas units, so the field is 1000 × 560, speeds are 220 and 190, and grab and tag radii are 40 and 30.

| Module | Responsibility |
|---|---|
| app | Navigation, lifecycle, settings, language and match orchestration |
| game/core | GDScript movement, timer, possession, scoring and state transitions |
| game/input | Convert touch gestures to a normalised direction and one-shot grab event |
| game/bot | Convert delayed observations into the same input format as a human |
| game/render | Draw the field and sprites from snapshots. Never award points |
| data | Versioned local settings, completed-match summaries and migrations |
| tests | Rule fixtures, replay logs, input tests and end-to-end scenarios |

### Core contracts

| GDScript data | Fields |
|---|---|
| Intent | Normalised Vector2 direction and a one-tick grab_pressed flag |
| RoundResult | Round number, winning side or draw, reason (escape, tag, timeout), simulation tick |
| MatchSummary | Unique ID, rules version, difficulty, both scores, starting side and ordered round results |

Track the joystick and Grab touch IDs separately. Release the appropriate input on lift or cancellation. Clear both on pause.

Keep participant IDs stable when sides swap. Map the winning side back to the participant before scoring. In a replay, derive the player's side from the starting side and round parity.

### State and timing

Ready → Countdown → Contest → Carry → Round result → Countdown or Match result. Contest may also time out directly. Pause retains the prior state.

Run the rules in _physics_process at 60 physics ticks per second. For each active tick, consume both inputs, move players, resolve pickup, check home, check eligible tag, then evaluate timeout. Store the result exactly once. Render the latest snapshot separately. Clear elapsed time on resume so background time never advances the game. Update HUD labels only when their values change.

### Computer opponent

- Easy reacts after roughly 500 ms and sometimes hesitates. Medium waits 300 ms and predicts a short distance ahead. Add Hard at 150 ms after balancing the first two.
- With a free cloth, approach, retreat or grab based on distance and opponent position. With possession, head home. When chasing, aim for an interception point. All decisions use delayed observations and the normal movement and grab rules.
- No external AI service or paid model is required.

- Record the random seed and input sequence in development builds. Replay a frustrating loss to distinguish a bug from a difficult opponent.

### Local data and privacy

Use Godot FileAccess under user://. Keep active positions, joystick state and the running timer in RAM. Package art, sounds and translations with the app. Save completed matches only.

| File | Contents | Write trigger |
|---|---|---|
| settings.json | Language, difficulty, sound, vibration, reduced motion | Setting changes |
| progress.json | Schema version, lifetime counters, most recent 50 summaries, optional cosmetic unlocks | Completed match or confirmed reset |
| progress.bak | Previous validated progress | Before replacing the current save |

Example of a new profile before its first match

```json
{"schemaVersion":1,"matches":0,"wins":0,"losses":0,"draws":0,"tags":0,"escapes":0,"history":[]}
```

Reject a repeated match ID before updating totals. Write a temporary file, close and validate it, rotate the previous valid save to backup and then rename the temporary file. Recover from backup if validation fails. Offer reset only after recovery fails. Test migrations and low storage. Explain that clearing app data or uninstalling can lose progress. Keep playtest notes separate. No login, camera, contacts or location access is needed.

### API and network decisions

| Capability | First release | Possible later implementation |
|---|---|---|
| Movement, bot, scoring, history | Local GDScript and JSON | Keep offline mode available |
| Two players nearby | Deferred | Same-screen touch or host-authoritative LAN sockets |
| Cloud saves and rankings | Deferred | Optional authenticated HTTPS service with revision checks and validated results |
| Online duel | Deferred | Authoritative real-time server, input sequence numbers and snapshots |
| Purchases and ads | Deferred | Store billing and verified entitlements, optional rewarded ad integration |

No remote API, API key, hosted database or internet connection is required for the first release. Local JSON is editable. Never accept it as proof of a purchase or competitive ranking.

## 7. Ten-week roadmap

Each week reserves ten hours for planned tasks and two for debugging or retesting. Work estimates assume basic programming experience and access to Android test devices.

| Week | Planned tasks and hours | Deliverable and exit check |
|---|---|---|
| 1 | Rules and sketches 2h, grey-box prototype 6h, interviews 2h | Playable chase. Demonstrate escape and tag. Decide whether to continue |
| 2 | Simulation 4h, scoring and clocks 3h, automated tests 3h | Repeatable rounds with all tie cases passing |
| 3 | Touch controls 4h, rendering 4h, device profiling 2h | Simultaneous steering and grabbing on two screen sizes |
| 4 | Easy bot 3h, Medium bot 3h, match loop 2h, balance tests 2h | Complete an offline match against either bot |
| 5 | Tutorial 3h, menus and result 3h, settings and saves 4h | First-time and returning flows work after restart |
| 6 | Android rendering and asset import checks 4h, court and cloth artwork 6h | Playable court on a physical device |
| 7 | Runner artwork 6h, sprite animation and hand anchors 4h | Both runners can grab and carry without visual jumps |
| 8 | Art polish 4h, audio and feedback 2h, Gujarati and accessibility 4h | Readable, playable build with sound disabled |
| 9 | Device and regression tests 4h, external playtest 3h, fixes 3h | Release candidate with no known blockers |
| 10 | Signing and store materials 3h, upgrade and smoke tests 3h, distribution and fixes 4h | Verified signed build ready for submission or further testing |

**Total** — 100 planned hours + 20 reserve hours = 120 hours. At 8 hours/week allow 15 weeks. At 16 hours/week allow about 8 weeks. Re-estimate after the first animation cycle. If behind schedule, cut extra art, the second difficulty and detailed stats first. Keep rule correctness, onboarding and device testing.

## 8. First implementation backlog

| Order | Ticket | Depends on | Done when |
|---|---|---|---|
| 1 | RD-01 Define field and rule constants | — | Distances and time limits are configurable in one place |
| 2 | RD-02 Build a two-circle arena | 01 | Both sides reach the centre in equal time |
| 3 | RD-03 Add possession and pursuit | 02 | A scripted opponent can tag or lose |
| 4 | RD-04 Validate the prototype | 03 | Tester notes support continuing or specify a change |
| 5 | RD-05 Implement match state and replay tests | 04 | Fixed inputs reproduce score and outcome |
| 6 | RD-06 Add multitouch and lifecycle handling | 05 | No stuck movement after switching apps |
| 7 | RD-07 Add bot decisions | 05 | A bot completes 100 seeded matches without illegal actions |
| 8 | RD-08 Build tutorial, results and saves | 06, 07 | Finished match persists once across restarts |
| 9 | RD-09 Polish and localise | 08 | Both languages pass device checks |
| 10 | RD-10 Test, sign and distribute | 09 | Release checklist passes on the signed build |

For every ticket, capture expected behaviour, add a regression check, run type checks and tests, inspect the device build and update the change log. Keep signing keys and passwords outside version control.

## 9. Test plan

| Test | Action | Expected outcome |
|---|---|---|
| T01 | Grab exactly 4 units away, then just outside | First succeeds, second misses |
| T02 | Both grab at equal range on the same tick | Neither gains possession, both cool down |
| T03 | Touch carrier 17 and 18 ticks after pickup | No tag at 17, eligible at 18 |
| T04 | Cross home while in tag range | Exactly one escape point |
| T05 | Tag on tick 900 | Tag wins over timeout |
| T06 | Complete seven draws | Match ends 0–0 with rematch available |
| T07 | Same participant scores on alternating sides | Score stays with that participant and ends at 3 |
| T08 | Steer while tapping Grab, then interrupt with a call | No lost steering before pause or stuck touches after resume |
| T09 | Run identical recorded inputs at 30, 60 and 120 render frames per second | Same simulation outcome and tick |
| T10 | Finish, trigger completion twice and reopen | One result and one increment |
| T11 | Upgrade a build with saved stats and Gujarati selected | Settings and counts retained |
| T12 | Launch offline, disable sound and finish a match | All core actions remain understandable |
| T13 | Play 20 matches, pause repeatedly and restart | No crashes, runaway memory growth or accidental scoring |
| T14 | Interrupt a save or supply malformed data | App remains playable and offers recovery |

Run core tests with headless GDScript test scenes, UI checks with simulated touch inputs and signed-build smoke checks on real phones. Include a lower-end Android phone and a high-refresh phone, a small screen and a cutout display. Use an emulator for additional layouts.

## 10. Release and operations

### Release gates

- [ ] All scoring, input, storage and offline tests pass on the release candidate.
- [ ] No unresolved crash, corrupted save, incorrect score or unplayable control issue.
- [ ] Target 60 fps on the reference phone. Investigate sustained drops below 30 fps on the lower-end phone during a ten-minute session.
- [ ] At least 8 of 10 new testers can finish a match unaided and 6 voluntarily replay. These are pilot targets, not adoption forecasts.
- [ ] Record build number, device, operating system, reproduction steps and expected versus actual results for every defect.

### Distribution checklist

1. Choose an available app name and permanent application ID. Record ownership and licences for every font, sound and image.
2. Generate and back up signing credentials securely. Build a signed Android App Bundle and test installation through an internal distribution track.
3. Prepare the icon, phone screenshots, short gameplay clip, store description, support contact and privacy information based on shipped dependencies.
4. Verify current audience, content rating, data declarations, testing eligibility and target API requirements in [Google Play Console Help](https://support.google.com/googleplay/android-developer/) before submission.
5. Test a clean installation and an update over the previous candidate. Start with a limited rollout where available. Monitor crashes and player feedback before expanding.
6. If a blocking issue appears, halt expansion, reproduce it against the tagged source, patch, increment the build number and retest. Keep the prior working source and migration fixtures.

### Cost and risk register

| Risk or cost | Response |
|---|---|
| Chase always favours one side | Log escape versus tag rates. Change one of grace, speed or radius at a time |
| Both players wait indefinitely | Use the round cap and test a more assertive bot before adding complex rules |
| Slow frames or unreliable touches | Profile release builds, simplify effects and isolate simulation from UI work |
| Scope grows beyond available hours | Freeze v1 features after week 4 and move requests to the next review |
| Budget | Plan for 120 hours, existing hardware, original assets and no gameplay server. Price store registration, paid assets and extra devices separately |
| Weak demand | Test voluntary replays before paying for artwork or networking |

**After launch** — review crash reports and support messages on day 1. Review control complaints, rematch counts from voluntary sessions and bot balance on day 7. On day 30, choose one next feature based on observed demand. Avoid adding analytics by default. For a retired release, archive the source, build instructions, licences and signing recovery notes, and provide an update path for local saves.

### Financial plan

| Item | Planning allowance |
|---|---|
| Godot, existing laptop and test phone, self-created assets | ₹0 additional cash if already equipped |
| Gameplay hosting, cloud database and AI requests | ₹0 per month for the offline design |
| New Google Play developer account | [US$25 one-time registration](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en). Reserve approximately ₹2,300 and confirm the actual charge |
| Optional licensed art or audio | ₹0–₹3,000. Retain invoices and licences |
| Developer time | 120 hours × your chosen hourly rate, tracked separately from cash |

**Cash scenarios** — existing account and self-made art ₹0. New account with self-made art about ₹2,300. New account with the full asset allowance about ₹5,300. Excludes new hardware, marketing, taxes and currency differences. Reprice online hosting before approving network play.

Record date, item, estimated amount, amount paid, currency, receipt and recurring renewal date in a ledger. Review spend each week and approve any increase before purchase. Track store payouts separately from gross sales. Monthly net cash flow equals actual payouts received less cash expenses. Break-even occurs when cumulative net cash flow covers upfront spending.

### Optional economy after validation

Launch free of ads and purchases. If players request progression, test 10 coins per completed match, 20 extra for winning and 5 per tag or escape. A win with two tags and one escape awards 45 coins. Award once per completed match. Trial prices are 200 for a headband, 500 for a jersey, 1,000 for a character and 1,500 for an arena. All rewards are cosmetic.

If appropriate for the audience, evaluate optional rewarded ads between matches and cosmetic purchases. Examples for testing include a ₹19 jersey or ₹49 cosmetic bundle. Review audience, privacy, billing and advertising requirements before adding an SDK. Restore verified purchases after reinstall. Keep every match playable offline.

**Illustrative revenue only** — 1,000 daily players × 2 delivered impressions each × 30 days ÷ 1,000 × ₹40 assumed eCPM = ₹2,400 monthly ad revenue before expenses. Actual impressions and rates may be much lower. Budget the offline launch at zero revenue.

## 11. Future roadmap

| Milestone | Scope | Decision gate |
|---|---|---|
| v1.1 | Two people on one phone, mirrored controls and short rematches | Test four simultaneous touches and hand occlusion before committing |
| v1.2 | Two phones on the same Wi-Fi or hotspot, host runs simulation | Demonstrate fair outcomes under delay, disconnect and reconnect |
| v2.0 | Internet 1v1 private rooms with invite codes | Validate demand and budget for hosting, support and monitoring |
| v2.1 | Local numbered teams from 2v2 through 5v5 (section 13) | Verify waiting players stay engaged during other duels |

For network modes, send timestamped input intents and sequence numbers. The host or server validates movement and resolves possession and scoring. Clients interpolate snapshots and reconcile predictions. Test slow links, simultaneous grabs, stale inputs and interrupted matches before adding rankings. For teams, call numbers from a shuffled queue so everyone plays once before repeats. Agree on substitution and disconnect rules before opening public rooms.

## 12. First eight hours

- **Hours 1–2** — draw the field, write the two scoring examples and confirm the local rules.
- **Hours 3–4** — render two circles, home lines and a cloth. Add thumb steering.
- **Hours 5–6** — implement grab, grace, tag and home crossing.
- **Hours 7–8** — add a scripted pursuer, reset and result text. Record one successful return and one successful tag.

The first milestone is a duel a tester wants to replay. If the chase feels predetermined, adjust the starting distance, speed and pickup timing before investing in menus or additional modes.

## 13. Group multiplayer specification

**First group release** — Support 4–10 player slots across two equal teams. Start with 3v3 over shared Wi-Fi or a phone hotspot. Everyone sees the live match. Only the two called players can move and score. The separate 1v1 mode still uses first to three points or a seven-round limit. Classic teams play all scheduled turns.

### Room setup and participation

1. One phone hosts the room and also fills a player slot. Friends connect to the same local network and join via discovery or a QR code containing the local address and room token. Provide manual address entry if discovery fails. Internet access is optional.
2. Show each participant's name, connection state, ready status, team and number. Assign numbers from 1 to the team size on both sides. Keep assignments fixed for the match.
3. For an odd group, offer to wait, fill one slot with a labelled bot or rotate a volunteer spectator into the next match. Seven friends can play 4v4 with one bot or 3v3 with one spectator. Count spectator connections toward the ten-device limit.
4. Lock the roster when everyone is ready. Show the team colour, jersey number and home line on each device. Keep team sides fixed throughout the group match.

### Live turns and waiting time

A cycle is one turn for every numbered pair. Shuffle all numbers once per cycle. If the first number repeats the previous cycle's last number, swap it with another entry. Call the number aloud and display it for three seconds before enabling controls. Use that window to show the previous result. Each contest lasts up to 15 seconds.

| Teams | Slots | Active | Waiting teammates across both teams | Cycles | Regulation rounds | Maximum scheduled play including calls |
|---|---:|---:|---:|---:|---:|---:|
| 2v2 | 4 | 2 | 2 | 3 | 6 | 1 min 48 sec |
| 3v3 | 6 | 2 | 4 | 3 | 9 | 2 min 42 sec |
| 4v4 | 8 | 2 | 6 | 3 | 12 | 3 min 36 sec |
| 5v5 | 10 | 2 | 8 | 3 | 15 | 4 min 30 sec |

These durations exclude pauses and tie-breaks. A full 5v5 cycle lasts up to 90 seconds. Four other turns take up to 72 seconds, and reshuffling can make a particular wait longer. Show the next pair and a countdown. Measure how many players leave before their second turn before expanding the room size.

**Example** — In a 5v5 room, the host calls 3. Blue 3 (Dev) and Gold 3 (Vishal) see the joystick and Grab button. The other eight players see the same moving characters, timer, possession and scoreboard. Their characters cheer behind the lines. They can send rate-limited emoji reactions. Their movement, grab and collision inputs are disabled and rejected by the host.

### Points and winning

| Outcome | Team score | Individual record |
|---|---|---|
| Carrier crosses their home line safely | Carrier's team +1 | One successful escape |
| Pursuer tags the carrier after the 0.30-second grace period and before home | Pursuer's team +1 | One successful tag |
| Timeout, even if someone holds the rumal | Neither team scores | Draw for both players |
| Contact before possession or during grace | No point, continue | No event |
| Equal-distance simultaneous grab | No point, both wait 0.35 seconds before retrying | No event |
| Tag and home crossing on the same tick | Carrier's team +1 | One escape only |

Picking up the rumal alone earns nothing. Apply section 4 for all other collision and timing rules. Finish every scheduled cycle even if one side has already secured a lead. Higher total wins.

**Proposed tie-break** — Call one extra pair from a fresh shuffled queue. The first scoring team wins. After a timeout call the next pair, reshuffling if needed. Cap sudden death at three attempts and declare a draw if all three time out. Display tie-break results separately from regulation.

### Worked 5v5 example

| Cycle | Blue points | Gold points | Running score |
|---|---:|---:|---|
| 1 | 3 | 2 | 3–2 |
| 2 | 2 | 3 | 5–5 |
| 3 | 4 | 1 | 9–6 |

Blue wins 9–6. Everyone played three regulation turns. If Dev escaped twice and made one tag, he contributed three of Blue's nine points. Individual totals explain the team score and never add extra points.

Record appearances, escapes, tags, losses, draws, fastest successful return and longest winning streak. Award MVP by total scoring plays, sharing tied awards. Show best escaper, best catcher and fastest return separately. Keep bot contributions visible and exclude bots from human awards.

### Host, data and recovery

- The host runs the simulation, timer, queue and scoring. Broadcast the roster, active pair, positions, carrier, time remaining and score. Send reliable results with a unique match ID and round ID. Clients ignore duplicate results.
- On a player disconnect, pause for up to 15 seconds. Restore the same seat and state on reconnection. Otherwise offer a bot for that seat or end the match without a ranked result. Resume behind a countdown. A disconnected spectator never pauses play.
- If the hosting phone leaves, end the session as interrupted. Do not award a winner. Host migration is deferred.
- Add a team summary to local history with mode, team size, regulation totals, tie-break outcome, participant IDs, slot numbers and scoring events. Record bot substitutions separately. Save local personal statistics only for turns the person actually played. Keep solo and team records separate.
- The LAN version needs no paid gameplay server. Test hotspot isolation and latency on real devices. Budget internet room hosting separately if online teams are added.

### Later experiments

| Mode | Total slots | Active players | Rule to test |
|---|---:|---:|---|
| Larger Classic | 12, 16 or 20 | 2 | Two cycles, giving 12, 16 or 20 rounds respectively. Evaluate waiting time first |
| Double Trouble | 4–20, even | 4 | Call two numbers. Either opposing runner can tag the carrier for one team point |
| Full-team rush | 4–10, even | Everyone | One rumal, first team to five escapes or tags combined wins |
| Multiple Rumal | 6–12, even | Everyone | Three cloths, one per carrier. A tag drops the cloth. Most returns in 90 seconds wins |

These are design targets. Validate performance and fairness before raising the ten-slot limit.

### Group release acceptance tests

| ID | Test | Expected result |
|---|---|---|
| G01 | Run 3v3 for three cycles | Nine rounds, three turns per player, one call per number per cycle |
| G02 | Send movement from an uncalled phone | No movement, collision or score change |
| G03 | Join with seven friends | Wait, 4v4 with bot or 3v3 with spectator all work |
| G04 | Replay the same result after reconnecting | Team and individual totals increase exactly once |
| G05 | Finish tied, then play three extra timeouts | Shared draw, no indefinite loop |
| G06 | Disconnect the active runner, then the host in a separate match | Restore or substitute the runner. Host loss closes the match without a winner |
| G07 | Run 5v5 on a hotspot with mobile data off | Ten devices agree on all 15 regulation results and both totals |
| G08 | Compare individual and team scoring | Human and bot escapes plus tags equal their team's awarded points |


## Phase 7.0 update

Offline 1v1 is implemented. Local Multiplayer now opens Wi-Fi and hotspot rooms with optional PIN, QR, ready lobby, host scoring, reconnection and separate match records. Group and online play remain out of scope. See [setup](MULTIPLAYER_DEVICE_SETUP.md), [architecture](MULTIPLAYER_ARCHITECTURE.md), [protocol](MULTIPLAYER_NETWORK_PROTOCOL.md), [test scope](MULTIPLAYER_TEST_REPORT.md) and [known issues](MULTIPLAYER_KNOWN_ISSUES.md).
