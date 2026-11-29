# SUNDOWN MOTEL: Story Draft v0.5

Status: DRAFT for author review. Written 2026-11-25, revised to v0.5 on 2026-11-26, mechanics rollout and background NPCs added the same day. Days 1 and 2 are implemented (2026-11-29); days 3, 4 and the morning are not.

Audience: the author, plus whoever builds NPC models, dialogue and mechanics from it.

v0.5 summary of what changed since v0.4: the game is now four shift days plus a morning ending, not five days. Old days 2 and 3 are merged into a new day 2, old day 4 is the new day 3, and old day 5 is the new day 4. Walt now dies on night 2, the smell and blackout run on day 3, and the escape, the body and the trap happen on day 4. Premise, cast, backstory, timeline, clue ledger, mechanics, satisfaction payoffs and the open questions were all updated to match. From v0.4: the cash cache and the cellar are gone, Walt lives elsewhere and works the night desk himself, he is never seen alive, nobody impersonates his voice, and the body is hidden in Room 06, which Walt closed for repairs. Where an older note and this file disagree, this file wins.

## 0. Scope note and conflicts

`CLAUDE.md` and `docs/GDD.md` currently say the simulator is story-independent and that story, horror, antagonists, endings and win/loss conditions must not be added. This draft is the revised scope the author asked for. Before any code, the docs need updating to approve: a story layer, a killer NPC, scripted scares, a multi-day structure, a stealth section and an ending.

Two more points need sign-off: story mode marks Room 06 as `RoomData.Status.OUT_OF_ORDER` and locks it for the whole game, although `CLAUDE.md` says all six rooms are usable in the simulator; and the shift flow changes because Walt takes the night desk (section 13, item 10).

The old MVP "Room 13 incident" stays retired. Nothing here reuses it. The game title is now "SUNDOWN MOTEL" (decided 2026-11-29).

Confirmed by the author (from the brief and rulings): everything in section 1 and section 2, and the four-day length. Everything else is provisional until the author rules on it.

## 1. Author's fixed points

- Player is a young woman, new hire at a highway-outskirts motel owned by her boss.
- Motel simulator plus horror. Horror is realistic. No supernatural elements.
- The game is **four shift days plus a morning ending**.
- Beats in order (compressed to four days; the original brief spread them over more days):
  1. Day 1: normal first day (tutorial). Call the boss, learn the story setup. Creepy encounter at the end of the day (jump scare).
  2. Guest satisfaction changes what guests say and changes the boss call.
  3. Day 2: a hint that something bad has happened, and unusual activity. Be careful. The player tells the boss. He laughs it off.
  4. Day 3: figures glimpsed in mirrors and corridors. Guests report a dead-rat smell.
  5. The boss is found dead in a room nobody goes to: Room 06, closed for repairs. Amy goes there only in an unusual situation (the day 4 escape).
  6. Day 4: the player tries to leave, hides and sneaks, meets the killer and is trapped.
  7. Next morning police arrest the criminal. Conversation with an officer. End.
- Walt lives elsewhere and comes to the motel at night. Nobody impersonates his voice. The player never sees him alive.
- Guests will hit on the player. Use it for uncomfortable, realistic scenes.
- Target length 45 to 60 minutes.

## 2. Story shape and references

One-line pitch: **a new clerk is told on day one that one room is closed, and every day the closed room tells her something she does not want to hear.**

The spine is the forbidden room. It is the oldest horror engine there is, and it fits a motel exactly, because a motel is a building made of numbered doors.

| Reference | What it gives this story | How it is used here |
|---|---|---|
| **Bluebeard / The Shining (Room 237)** | The one door you are told not to open. | Walt's rule: "06 is closed. Don't open it. Don't rent it." The player obeys because the game's own systems (Out of Service, no key) obey. The final act breaks the rule. |
| **Psycho (1960)** | A motel, a clerk, a corpse in plain sight, a tidy man who is too helpful. Hitchcock's rule that the audience should know what the heroine does not. | Gray is polite, helpful and mild. The player sees the closed room every day, long before Amy understands it. |
| **Hitchcock's "bomb under the table"** | Suspense is knowing, surprise is not. | The player watches 06 get worse each day (tape, flies, a buzzing, a smell) while Amy explains it away. |
| **Poe, "The Tell-Tale Heart"** | A body hidden under the floor that will not stay quiet. | The body "speaks" through smell, flies and a faint buzzing. The last night, Amy is locked in the room with it. |
| **Chekhov's gun** | Everything set up early pays off. | The rat talk, the tool chest, Clark's card, Walt's sticky notes and the closed-room rule all pay off on day 4 and the ending. |

Core irony: Amy's own report sets the killing in motion. On day 2 she tells Walt she saw something odd at Room 06. Walt, who laughs it off, goes to check his own closed room that night. That is how he dies. The ending turns that guilt around (section 7, Morning).

Rule for clues: every clue has an innocent reading. The player should be able to look back and say "I was told, and I did not see".

Compression note: four days leaves little room for slack, so every day carries exactly one escalation. Day 1 plants, day 2 reports and gets brushed off, day 3 the world goes wrong, day 4 it closes.

## 3. Premise in one paragraph

Amy, 22, takes a short trial job at the Sundowner Motel, six rooms on an empty stretch of highway, forty minutes from the nearest town. She does not live there: each morning she takes the bus to the bus station near the motel, walks in, works the day shift and walks back to catch the bus home. Her boss Walt is a gruff, humourless owner who lives across the county. He cannot afford night staff, so he works the night desk himself, arriving after Amy's shift and leaving before she arrives. They hand over by phone and sticky notes and never meet. Room 06 is closed for water damage and rats in the wall, and Walt tells her never to open it. On day one a polite, helpful guest called Mr. Gray checks into Room 05, next door to the closed room, and asks a few small questions about it. He is a fugitive looking for somewhere to wait out a manhunt. Over four days Amy does her job while the motel quietly stops being safe. Each morning something has changed overnight: tape on a door, a towel in a room nobody booked, the boss's note missing, then the boss gone, then a smell that everyone, including Amy, is happy to blame on the rats. The loud young trucker who keeps hitting on her turns out to be the less dangerous man.

## 4. Cast

All names provisional. Mr. Gray is the only name the killer has in the game.

| Character | Role | Notes for model/dialogue |
|---|---|---|
| **Amy** (player) | New hire, 22. Takes the job because it is cash. Owns no car. Takes the bus to the station near the motel. The ride is shown once, as a seated intro before day 1 (author decision, 2026-11-29; rides on later days are planned but not written). Walks in through the gate each morning and goes home the same way every evening. | Never speaks long. Dialogue choices are short, tired, wry. Player body already exists. |
| **Walt** | Owner, 58. Gruff, tired, humourless. Lives across the county. Works the night desk himself to save wages: Amy has the days, he has the nights. Dies on night 2. | Never seen alive. Phone voice (days 1 and 2), sticky notes, one framed photo, one body prop on day 4. |
| **Mr. Gray** | The killer. Arrives day 1 claiming to sell pest-control supplies. Calm, courteous, tidy, helpful. Never flirts. | Needs a full NPC model, work jacket, clipboard. Mid-40s, forgettable face. Subtle tell: always stands slightly too close to doors. |
| **Tom** | Long-haul trucker, about 28, close to Amy's age. Loud, entitled, hits on Amy on days 1 to 3. Red herring. | NPC model. Young, cocky and good-looking enough to think he is charming. Harmless in the end, but a real nuisance. Because he is near her age, the hit-ons read as a plausible, pushy come-on rather than an older man's creepiness. |
| **Jim and Bob** | Two drunk men, day 2. Pushy, grabby with words, not hands. | Two reskins of one model. |
| **Mrs. Lee** | Travelling nurse, 50s. Arrives day 2, stays through day 4. Kind to Amy if treated well. | NPC model. The satisfaction payoff (section 10). |
| **Sheriff Clark** | County sheriff, 30s. Plain, patient. Appears twice: the day 2 warning and the ending. | One NPC model, one patrol car. Same face and voice both times. |
| **Generic guests** | Existing guest spawner fill. | Reuse `guest.tscn` variants. |

### 4a. Background NPCs (simulator only)

Besides the named cast, ordinary guests come and go to keep the motel working as a simulator. They have no story role, no flags and no suspicious behaviour. They do get small talk and lore that fits the day (author decision, 2026-11-28): on day 1 they notice Amy is new and young, grumble about Walt, mention the empty highway, the town forty minutes away (left unnamed) and where they are headed, and some are regulars. Amy can answer that she took the job for the cash. Their lines never mention Room 06, Gray, the sheriff or anything from a later day. On day 1 a few of them are scripted (fixed arrival, held room, set stay) and random guests only fill quiet moments. They must never be dressed or scripted to look like Gray, so the player's suspicion stays fair. They reuse `guest.tscn` variants and `GuestSpawner`.

| Type | What they do | Mechanic they exercise | Days |
|---|---|---|---|
| **Walk-in guest** | Arrives at the desk, asks for a room, checks in, stays, checks out | Register, key rack, check-in and check-out | 1 to 3 |
| **Phone booker** | Voice only on the phone: books a room, asks about price or availability | Phone, reservations | 1 to 3 |
| **Reserved arrival** | Arrives for a booking made earlier | Reservations | 2, 3 |
| **Requester** | A staying guest who phones for towels, pillows, ice or coffee | Service requests, supply carrying | 2 to 3 |
| **Early riser** | Asks for a wake-up call | Mandatory timed task | 3 |
| **Complainer** | Grumbles about a bulb, a noise or the smell and may leave early | Urgent requests, satisfaction | 3 |
| **Quiet guest** | Stays in their room, causes nothing, gives the room occupancy | Room occupancy | 1 to 3 |

Target active physical guests: 3 to 4 on day 1, up to 5 on day 2 (including story guests), 3 to 4 on day 3 (some leave early because of the smell), and none besides Mrs. Lee on day 4. The generic guests reset every morning; named guests persist.

Optional later additions (not needed for V1): delivery driver at the gate and a passing trucker. Do not add them unless the author approves.

Why Mr. Gray is not flirty on purpose: the player spends days 1 to 3 watching Tom, a young, brash man who fits the "threat" role on the surface. The real threat is the guest who is nice to her.

## 5. Backstory (the truth, never shown in order)

- "Mr. Gray" (not his name) is wanted in two counties for armed robbery and assault. A job went wrong, he has no safe car and no money, and he needs a place to lie low until the roadblocks and flyers go stale. His ride out is arranged for day 4 evening (provisional, section 13).
- Walt lives in his own house across the county. He is in debt and cannot afford night staff, so he works the night desk himself and pays a day clerk (Amy). He arrives after her shift ends and leaves before she arrives, so they never overlap. Each night he reads the ledger, checks the till and the generator, and leaves a sticky-note verdict on the desk for the morning. After about 2 AM he dozes on the cot in his office off reception.
- Room 06 has been closed for six weeks. A pipe burst in the rear wall, the bathroom wall is open to the studs, and plastic sheeting and plywood cover the rear opening. Walt cannot afford the repair, so he padlocked the door, took the key off the rack, and told himself he would get to it. The rest of the motel assumes rats got into the damp wall. That is what the smell will be blamed on.
- Day 1: Gray arrives as a guest in Room 05, posing as a pest-control salesman. He asks about Room 06 ("what's wrong with it?"), tests the plywood at dusk, and decides it is where he will hide.
- Night 1: he gets into 06 through the rear sheeting and searches the generator tool chest for tools. Day 2 morning he "checks out" (truck leaves) but parks on a side road and returns on foot. After that he lives in 06 and slips through vacant rooms at night. The padlock on the front door is untouched; he never uses the front.
- Day 2: Amy tells Walt that the tape on 06 looks disturbed and that a vacant room was used. Walt laughs it off, but it irks him, because 06 is his shame. That night, on his rounds, he opens 06 himself with the key from his ring.
- Night 2: Walt finds the man from Sheriff Clark's flyer (pinned to the office corkboard that afternoon) living in his closed room. Gray kills him, never shown. He leaves Walt's body in the open bathroom wall behind the sheeting, relocks the padlock with Walt's ring, and parks Walt's truck behind the shed. The smell will be blamed on rats. Nobody needs to open a room that is closed by order.
- Gray never imitates Walt. On day 3 he calls the desk from Walt's phone and says nothing, to find out if Amy suspects.
- Day 3 evening he drains the generator tank and watches Amy's walk past 06. Night 3 he cuts the fuel line and every phone line to blind the motel until his ride arrives.
- Day 4 Amy hides in the one place he does not think she would go, and finds Walt.

## 6. Timeline and runtime budget

The game runs a 12-minute day shift (8 AM to 8 PM, 60 s per game hour) with a `DAY n` caption. The story needs shorter later shifts, a short closing beat at the end of each shift and an arrival beat each morning. All lengths are tunable.

| Segment | Shift | Closing beat | Running total |
|---|---|---|---|
| Day 1 (bus intro, tutorial, boss call, jump scare) | 12 min (+1.5 min bus intro) | 2 min | 15.5 |
| Day 2 (report, sheriff, Jim and Bob) | 12 min (same as day 1, author ruling 2026-11-29) | 2 min | 29.5 |
| Day 3 (smell, Walt missing, blackout) | 8 min | 3 min | 40.5 |
| Day 4 (discovery, escape, trapped) | 3 min work, then set piece | about 10 min | 53.5 |
| Morning after (police) | | 3 min | about 56.5 |

Levers if it runs long: shorten shifts further (end shift on `shift_end_minute`), drop the day 3 closing beat, trim Jim and Bob. Levers if short: lengthen day 4 stealth, add a second Tom scene, restore the extra beats in the day 3 arrival.

"Closing beat" is a short scripted, low-sim segment at the end of the shift: Amy hands over to Walt (see section 13, item 10), walks through the courtyard at dusk (use the existing `sunset` lighting preset) out through the gate toward the bus station, and story events or scares happen on the way. "Arrival beat" is the first minute of each morning, when Amy walks in from the gate and sees what changed overnight. The first day has no arrival beat.

## 6a. Mechanics rollout (what the player learns each day)

The player should never meet a new system without a quiet moment to learn it. Each day adds one group of mechanics, all of which already exist in the simulator unless marked new. Prices and stock values are the current tuning from `docs/SIMULATOR_STATUS.md` and stay tunable.

| Day | Theme | New mechanics introduced | Already known |
|---|---|---|---|
| 1 | Basics | Desk note, door unlock, answering the phone, guest register and check-in, key rack, check-out, cleaning one room (1 cleaning, 1 soap, 1 towel), refuelling the generator with a fuel can, one look inside the tool chest (new, story only) | none |
| 2 | Guest service | Towel and pillow requests (take from storage, carry, drop on the room's tray), hot coffee (coffee maker, $3, needs power), buying supplies on the computer, phone reservations, generator repair with the tool chest (new, story only) | Day 1 set |
| 3 | Upkeep and timing | Ice (ice machine, $2, needs power), room faults and bulb repair (bulbs from storage), urgent maintenance request, wake-up call as a mandatory timed task, watching the generator level and surviving a blackout | Days 1 and 2 sets |
| 4 | Nothing new | The stealth escape (new, story only); sim skills reused as tools | All |

Why this order against the story: towels and coffee are warm, low-risk errands that put Amy in the corridors and by Room 06 on day 2 (reason to walk the wing), ice and repairs on day 3 put her in empty rooms with the used-room evidence and the missing key, and the wake-up call gives Mrs. Lee a day-3 reason to trust or distrust Amy. Ice and coffee going dead in the blackout is the one place a sim rule becomes a story beat.

Rules for each day's tutorial: show a one-line prompt the first time a new object is interacted with, give the first request of the new type a long deadline, and never combine two brand-new mechanics in the same request.

## 7. Day-by-day script

### Day 1: "First shift" (tutorial plus the call)

Sim: **basics only** (see section 6a for the full rollout). One new system at a time, low pressure, three or four guests, no urgent requests. Taught today: the desk note, unlocking the door, answering the phone (enquiries and walk-in bookings), the guest register and check-in, the key rack, check-out, cleaning one room that needs it, and refuelling the generator with a fuel can. The tool chest is shown once: Walt's note asks Amy to open it, look at the tools laid out in their slots and close it, so she knows what "in order" looks like. No service requests, ice, coffee, repairs or purchases yet. The computer shows Room 06 as Out of Service from the first minute, and the key rack has an empty hook.

Story beats:

0. **Bus ride** (author decision, 2026-11-29; lines provisional). Amy sits on an empty bus before dawn, the last passenger, at a right-hand window seat. The player can look only out of the window and down at Amy's own lap. Outside, the motel's two-lane highway runs through dense forest in thick grey fog. Her thoughts play through the dialogue box (typed text, the player clicks to go on). They set up the premise and nothing later: no Walt by name, no Room 06, no Gray.
   > AMY: Last one on the bus. Again.
   > AMY: Rent was due on the first. The landlord stopped saying please on the fifth.
   > AMY: The agency called it a trial. Cash, every day, no questions.
   > AMY: "Sundowner Motel. Six rooms. Owner works the nights." That was the whole briefing.
   > AMY: Forty minutes from town. Nobody stays forty minutes from town on purpose.
   > AMY: One bar of signal. Then none.
   > AMY: Check them in. Hand them a key. Smile. I can do that.
   > AMY: Just get through the week.
   > DRIVER (unseen, as the bus brakes): Sundowner. Last stop.

   The ride fades in from black with no caption. At the stop it fades to black, the `DAY 1` caption shows, and Amy is at the gate. The player can skip the ride by holding Space. It plays only from Start, not after Restart or Continue.
1. **Arrival.** Amy unlocks the front door (existing flow). On the desk is Walt's note (existing `manager_note`), now in his voice: short, rude, useful. Rules: Check IDs. Don't leave the desk dark. Keep the generator fed. The tool chest stays shut and the tools go back where they came from. Room 06 is closed. Don't rent it, don't clean it, don't open it. I take the desk at night, we never overlap, leave notes and I'll leave mine.
2. **Boss call, about 10 minutes in** (caller label `WALT`). Walt calls from his own house, forty minutes away, and is never seen. The call teaches the phone and sets up the world.
3. **Gray checks in** around midday as a walk-in. He is the best customer of the day: tips, jokes about rats ("Bit of a pest problem on the highway motels, if you ever need a number"), says he needs Room 05 for the week. He asks for 05 by number, then asks what is wrong with 06 next door. Amy repeats Walt's line: water damage, rats in the wall.
4. **Tom** appears in the afternoon: first hit-on scene, mild.
5. **Close.** Shift ends. Amy closes up: she shuts any open doors in the reception building, locks the service door, locks the front door from outside, and leaves through the gate (author decision, 2026-11-28, replaces the ledger, till and door-left-for-Walt handover). Then the closing beat begins.
6. **Closing beat and jump scare.** Dusk. Amy walks toward the gate and the bus home and hears a thud from the end of the wing, from behind Room 06's plywood, like a loose board. She can detour to check (prompt "Check noise") or go on toward the gate; the scare fires either way (at the noise spot, or at the gate approach). A hand lands on her shoulder: Gray, close, calm. "Easy. I heard it too. Wind in the plywood, probably, or rats. Walt should get that wall fixed." He walks her to the gate. She heads down the road to the bus station (not shown). Looking back along the road, she sees him standing at the end of the wing, watching, until the road bends.

Sample boss call (day 1, plain voice, no jokes):

> WALT: You the girl from the agency.
> AMY: Amy. I'm at the desk.
> WALT: Don't tell me where you are, I can see it on the phone. Listen. Six rooms, one desk. Money goes in the drawer and the ledger, both, every time.
> WALT: Days I'm asleep across the county. Nights I'm on the desk. We don't overlap and that suits me. Anybody asks for me, I'm not here yet. If it's on fire, call this number.
> WALT: And the generator. Power out here is a rumour. Fuel it before it's low, not after. If it won't run, the chest by the shed has what you need. Tools go back in when you're done. Every one. You got that?
> WALT: Room 06 is closed. Burst pipe, rats in the wall, I'll get to it. You don't clean it, you don't rent it, you don't open it. It stays closed.
> *(satisfaction branch, see section 10)*
> WALT: That's all. Don't make me regret the hire.

### Day 2: "Brushed off" (the report)

Sim: busiest day. **New today: guest service requests.** Towels and pillows (taken from storage and carried to the room tray), hot coffee (coffee maker, paid), and buying supplies on the reception computer. Phone reservations also start. The generator repair routine with the tool chest is introduced here (story mechanic 11). The drunk pair arrive. Walt's one remaining call happens here. Keep requests few and slow so the story beats are not drowned out.

1. **Arrival beat.** Walt's sticky note is on the desk, short as ever. Small wrongness only. The tape on Room 06's door has been smoothed back over, a boot print leads along the wing toward the rear, and the sheeting at the back of the wing is re-taped, though no one ordered a repair.
2. **Generator repair request.** Amy uses the tool chest: open it, take the tools, repair, put every tool back, close it. She saw the tools laid out in their slots on day 1. This time the tools are not in the slots she left them in and one wrench is missing (found later on the shed floor). Small, easy-to-miss wrongness: Gray searched the chest for tools on night 1.
3. **Gray checks out** early in the morning (his truck leaves). The register shows him gone. Before he goes he asks small questions: where the key ring is kept, whether Room 06 is ever opened, whether the owner lives on site. He booked the week on day 1, so Amy says "I thought you had the week." Gray: "Change of route." He offers Amy a business card: "Rats in a wall behave like a smell. If you ever want it looked at." The card is a pick-up prop. Amy is glad he is gone.
4. **Overnight evidence.** Amy cleans vacant Room 03 and finds a used towel and a cigarette butt in a room nobody booked. She tells the desk computer: Room 03 shows Available.
5. **Mrs. Lee** books by phone in the morning and arrives in the afternoon for her reservation. She stays through day 4. **Jim and Bob** check in and harass Amy. Sharp scene (section 11). **Tom** walks in again, checks in and escalates (asks Amy to have a drink in his room, uses her name before she gave it). He stays into day 3.
6. **Amy calls Walt** about the used room, the tape and the re-taped sheeting. Walt laughs it off, a short dry laugh. He says her name for the first time. He says he will look at 06 himself tonight. This is the last time he speaks in the game, and the player does not know it. The sting is how reasonable he sounds, and how much of it is Amy's doing.
7. **Sheriff Clark's warning** (about 1 minute, early afternoon). Soon after the laughing call, a patrol car pulls into the lot. Sheriff Clark walks in wearing his sheriff's hat, polite. He says a man wanted in two counties for armed robbery and assault was last seen on this highway three days ago. Average build, forties, could be anyone. He may be sleeping in empty buildings or posing as a guest or a tradesman. He asks: "Anybody seem off to you? Guest, delivery, anyone hanging around who shouldn't be?"
   - Amy's thoughts, shown as a short line: Walt just laughed it off. A used towel is not evidence. She does not want to be the new girl who cries wolf.
   - The player picks a response, but every option ends the same way: she says no. Options differ in tone only: "No, nothing." / "It's been quiet." / "Just the usual guests." The refusal is the player's decision and the game never punishes it.
   - Clark does not push, but he warns anyway: lock up at night, do not open doors for strangers, do not go investigating alone. He leaves a card with his direct number on the counter ("Day or night. I mean it."). The card is a small pick-up prop and appears in the day 4 ending. He also pins a printed wanted flyer to the office corkboard. The photo is old and grainy; an attentive player may notice a likeness to Gray. (Walt sees this flyer that night.)
   - Optional detail: Mrs. Lee or Tom is in earshot at the desk. Tom jokes, "Plenty of weirdos on this road, sheriff", which keeps suspicion on the loud man.
8. **Closing beat.** Amy does the usual lock-up, as on day 1 (no ledger step). First mirror moment: in the staff corridor mirror (added to the build for this beat) she sees someone behind her in the doorway. Turn: nothing. Door shut. Light flickers. Realistic reading: she is tired and spooked. Down the highway, Gray's truck sits on the verge of a side road, nose into the trees, though the register says he left this morning.

Sample day 2 call:

> AMY: Walt, it's Amy. Someone used Room 03 and nobody checked in. The tape on 06 is smoothed over. I think someone's been round the back.
> WALT: (short dry laugh) Old building. Kids, raccoons, a guest who skipped a second night. Don't call me for that.
> AMY: I could stay till you get in.
> WALT: No. You go home. I don't need an audience.
> WALT: I'll look at 06 myself tonight. Happy?
> AMY: Thanks.
> WALT: Amy. (pause) The chest. Tools back in the slots, every night. I mean it.

Walt says "Amy" for the first time here. On day 1 he only says "girl". It is a small human moment, not a clue, and it pays off in the ending note.

### Day 3: "The smell"

Sim: still working, but the world is wrong in small checkable ways. Walt is gone. **New today: upkeep and timed duties.** Ice (ice machine, paid), room faults and repairs (a burnt-out bulb in a vacant room, bulbs taken from storage), an urgent maintenance request, a wake-up call as a mandatory timed task (Mrs. Lee asks for one), and watching the generator level. When the generator dies at dusk the ice machine and coffee maker go dead with it, which is the existing power rule, so the blackout also removes the player's tools.

1. **Arrival beat and rooms.** The front door is already unlocked, or a window is open. Rooms that should be empty show signs of use. A key is missing from the rack for a vacant room. The computer says Available and nobody checked in. The ledger lies exactly where Amy left it and there is no sticky note from Walt, who never skips one. The till has not been checked. The office cot where Walt naps is made and cold, and nobody has used the night desk. Walt's truck is not in the lot (it is behind the shed, which she has no reason to look at yet).
2. **Figure sightings.** In the corridor window, in Room 02's mirror, in the reception mirror. A figure stands behind the player and is gone when she turns. It is Mr. Gray, physical and present (see section 12 for how to present it).
3. **Smell complaints.** From a room's guest and from Mrs. Lee. Dead rats, "something behind the wall". The smell is faint at first and strongest on the walkway outside Room 06 by afternoon; flies appear under the door by evening. Amy and the guests all reach the same easy conclusion: Walt's rats in his damp wall. The player is invited to reach another one.
4. **Gray at the desk.** Mid-morning, Gray walks in, calm, a day's stubble, claiming he left his clipboard in Room 05. He remarks, with real sympathy, on the smell. "That's a rat in the wall. Dead one. I can take a look at 06 for you, no charge, professional courtesy." Amy declines because Walt's rule is to leave it closed. Gray nods. "Smart. Walt's rules." He leaves. The player may connect him to the flyer. Amy does not.
5. **Phone.** No call from Walt. When Amy rings him it rings out and goes to his recorded message ("Leave it."). Later the desk phone rings with Walt's number on the display: silence, breathing, a click. It is Gray on Walt's phone. He never speaks as Walt.
6. **Tom's last scene.** He tries to get into her room while she cleans. A pivotal "hit on" scene: she needs to get out. Tom is rude, then backs off if the player has been firm. After this scene he checks out.
7. **Closing beat.** Amy waits past the end of her shift for Walt to take the desk. He does not come. At dusk the generator coughs and dies (the tank was drained) and the motel goes dark. Amy carries a fuel can to the generator and refuels it, then walks the wing with a torch to check on the guests. Outside Room 06 the smell is thick, flies crawl in the gap under the door, and from inside there is a faint, rhythmic buzzing, like a phone vibrating on a hard surface. She rings Walt again from her mobile. The buzzing stops when the call goes to his message. She tells herself it is an old transformer, or the pipes. A figure stands at the far end of the walkway. Guests are still in their rooms and the night desk is empty, so she leaves a note on the door with her own number and walks to the bus stop shaking. She decides to quit, but needs the money and tells herself Walt will sort it out.

### Day 4: "Down" (the closed room)

Sim: no new mechanics. The simulator is nearly switched off: three minutes of work at most (no new guest requests), then the stealth set piece. Existing skills are reused as tools: the fuel can, the tool chest, doors and keys.

1. **Arrival beat.** The gate is open. Walt's truck is parked crooked behind the shed, doors locked, where it has no reason to be. Nobody staffed the desk overnight and her note is still on the door. The generator is off and the smell is overwhelming. The desk phone gives only a dial tone.
2. **The generator.** Amy opens the tool chest as on days 1 to 3. The fuel line is cut clean with a blade. Someone did this on purpose and is still here.
3. **Phone dead.** The desk phone's cord is cut. Her mobile has no signal here (established day 1, one bar only out on the highway).
4. **Escape attempt.** The gate is chained from outside and Gray's truck is parked across the drive, so she cannot reach the road and the bus stop beyond it. Amy must cross the property to the highway fence line while Gray searches, through the afternoon into a dark evening with the generator off. Hide, listen, move (section 9 and 12). Gray knows the property and sweeps the rooms in order, so hiding spots rotate and Amy cannot sit still. There are no guests but Mrs. Lee, and her door is locked and silent.
5. **The closed room.** Cornered at the end of the wing, with Gray's footsteps on the walkway behind her, Amy has one place left: Room 06. The padlocked front door is no use, but she has watched the rear wall for three days: the plywood is loose, the plastic sheeting flaps in the wind, and a gap is there for anyone small and desperate enough to crawl through. It is the one room she has been told never to enter, and the one he will never think she would. She goes in through the sheeting. Dark, damp, the smell like a wall. Under her torch: the open bathroom wall, a blanket, a hand, a work boot, the collar of a coat. Walt, folded behind the studs, as if put away. His phone is not on him (Gray took it). On the floor, his sticky-note pad, the top note unfinished: "Amy -". This is the only time Walt is seen. She understands the smell, the flies, the buzzing, the tape, the towel she waved off. And her own call.
6. **Trapped with Walt.** Gray does not come in. He stops outside the plastic and talks to her, calm and polite. "Amy. I'm not going to hurt you. Come out and we'll talk about Walt." She does not answer. He does not push. A hammer and nails from the tool chest, a sheet of plywood over the gap, and the padlock clicks on from outside. She is sealed in the room with the body. She waits through the night, hearing him pace and the shed door, her torch dying, Clark's card in her pocket and no phone. Near dawn, a car.

### Morning: "Statement"

A patrol car arrives. Sheriff Clark breaks the padlock. They sit on the motel steps. Conversation tree (section 10). End screen.

Sample ending beats:

> CLARK: Amy? Sheriff Clark. We met a couple of days back. You're safe. He's in the back of my car.
> CLARK: "Mr. Gray" is the name he gave you. It isn't his. He's wanted in two counties, and he borrowed that truck.
> AMY: Walt?
> CLARK: We found him. I'm sorry.
> *(choice: ask about the call / tell what you noticed)*
> CLARK: Walt's phone log shows your call on day two. Last one he took. You told him something was wrong with that room, and he went to look. That's how we have a time and a place, and it's why we found him in days, not weeks.
> CLARK: I left you my number. Day or night, I said. (beat) I know. You didn't have a signal, and he'd cut the line. That's on him, not you.
> CLARK: Last thing. Why did you stay? Most people would have walked out the gate on day two.
> *(choice: "I needed the money." / "I thought it was my fault." / silence)*

The "I thought it was my fault" branch is the emotional core of the story. Clark's line about the call changes what the fault means.

## 8. Clue ledger (fair play)

| Clue | When | How the player can notice it |
|---|---|---|
| Walt takes the night desk and leaves a note every morning | Day 1, 2 | Dialogue, desk note |
| Room 06 is closed, "rats in the wall" | Day 1 | Walt's call, computer, key rack |
| Gray asks about 06, tests the plywood | Day 1 | Dialogue, closing beat |
| Tape smoothed on 06, boot print, re-taped sheeting | Day 2 | Arrival beat |
| Tools out of order in the chest, wrench missing | Day 2 | Repair routine |
| Gray asks about the key ring and whether 06 is ever opened | Day 2 | Dialogue |
| Used towel and cigarette butt in vacant room | Day 2 | Cleaning interaction |
| Walt laughs off the report, says he will look at 06 tonight | Day 2 | Dialogue |
| Sheriff warns of a wanted man and pins a grainy flyer, Amy says nothing | Day 2 | Scripted scene. The player can see she is the only one with partial clues |
| Gray "checked out" but his truck sits on the side road | Day 2 | Window glimpse |
| Ledger untouched, no sticky note, cold cot, Walt never arrives for handover, phone rings out | Day 3 | Desk, office, phone |
| Silent call from Walt's number | Day 3 | Phone |
| Gray volunteers to "look at 06" and knows the rat is dead | Day 3 | Dialogue |
| Missing key, room shows Available | Day 3 | Key rack and computer mismatch |
| Smell strongest at 06, flies under the door, rhythmic buzzing that stops when she calls | Day 3 | Complaints, closing beat |
| Walt's truck parked behind the shed | Day 4 | Arrival beat |

## 9. Extra mechanics needed

Rules for all: reuse existing systems first (`EventManager` flags, `TaskManager`, `GuestManager`, `PhoneDispatcher`, `FlickerLight`, `Mirror`, `Door`, `DialogueManager`). No new autoloads unless noted. No change to player controls without approval.

| # | Mechanic | Builds on | Notes |
|---|---|---|---|
| 1 | **Multi-day campaign loop** | `main.gd` `day_number`, `ShiftManager`, `EventManager` flags | Four days. Persist day number, flags and selected guest data across days. Per-day shift length and start/end. Reload motel each morning with that day's overnight set dressing (arrival beat) and closing beat. Money carries over, generic guests reset. |
| 2 | **Boss call system** | `Telephone`, `PhoneDispatcher`, `DialogueData` | Scripted calls on days 1 and 2. Caller label on the phone display (WALT). Day 3 shows the WALT label with a silent line. Calls pick a variant by satisfaction and by flags. |
| 3 | **Conditional dialogue variants** | `DialogueData`, `DialogueManager` | Add optional condition fields (satisfaction band, flag) so one dialogue resource can hold multiple variants. Keep it data-driven. |
| 4 | **Story guests** | `GuestManager`, `GuestRecord` | Named, scripted, persistent guests (Gray, Tom, Jim, Bob, Lee). Fixed arrival and departure per day. Satisfaction still tracked individually. |
| 5 | **Harassment interactions** | `DialogueManager` choices, `GuestRecord.satisfaction` | Choice scenes with three flavours (polite deflect, firm, escalate to boss). Each shifts satisfaction and some change later scenes. No explicit content. |
| 6 | **Horror director** | `FlickerLight`, `AudioManager`, `EventManager` | Scheduler that fires scripted scares from data: light flicker, sound sting, door movement, figure spawn. One place to tune. Scares are physical and explainable. |
| 7 | **Mirror and corridor figure** | `Mirror` (mirror-only render layer), `MysteriousGuest` model | Spawn Mr. Gray in a doorway or in the mirror reflection for 2 to 4 seconds, then remove. Treat it as a presentation shortcut: he was there and stepped away. First use day 2 closing beat, main use day 3. |
| 8 | **Room evidence** | `CleaningPoint`, `RoomManager` | Cleaning a room can reveal an evidence prop (towel, cigarette, boot print). Evidence is an interactable that sets a flag. |
| 9 | **Key and computer mismatch** | `KeyRack`, `RoomManager` | Key rack and computer disagree on day 3. Needs a missing key hook state without an issued key. |
| 10 | **Smell and rat system** | `GuestManager` service requests | Complaint request type "smell". Hotspots with flies, stain decals and a fading audio buzz that peak on the walkway outside Room 06. Faint on day 3 morning, strong by evening and overwhelming on day 4. |
| 11 | **Generator tool chest** | `GeneratorPoint`, `MaintenanceSystem`, existing carry inventory | Large chest beside the generator. Opened during repair tasks: take the tools, repair, return every tool, close. Day 1 look only (tools in their slots), day 2 first repair with tools out of order, day 4 the repair shows a cut fuel line. Also the source of the hammer and nails Gray uses on day 4. Inspect `GeneratorPoint` first and do not duplicate maintenance logic. |
| 11a | **Closed Room 06** | `RoomData.Status.OUT_OF_ORDER` (exists), `Door` locking, `RoomManager`, Room 06 interior | In story mode Room 06 is `OUT_OF_ORDER` from day 1: the door shows its existing "Out of Service" prompt, a padlock and tape prop is added, the room never appears in cleaning or maintenance tasks, and `GuestManager` never assigns it. Interior: the rear bathroom wall opened to the studs, plastic sheeting flapping over a rear opening, plywood, damp stain, a blanket, the Walt body prop (day 4 only). Day 4 adds the rear entrance as a crawl-through interactable. Free Roam keeps Room 06 as is. |
| 12 | **Generator blackout** | `GeneratorPoint`, `MaintenanceSystem`, `DayNight` | Deliberate generator failure on day 3 (drained tank, refuel fixes it) and day 4 (cut fuel line, repair is scripted). Real fuel mechanic stays. |
| 13 | **Stealth escape** | New small scripts | Mr. Gray patrol on waypoints, vision cone, noise radius (running, doors, dropping items). Hiding spots (laundry cart, storage cage, under bed, the Room 06 rear gap) entered with E. No crouch. Caught means a checkpoint restart, not a game over. |
| 14 | **Trapped set piece** | Existing `Door` locking | Scripted lockup in Room 06: plywood over the gap, padlock from outside, Gray outside, torch battery, timed night wait, rescue trigger. |
| 15a | **Sheriff visit scene** | `DialogueManager`, `EventManager` flags | Day 2 scripted NPC arrival and departure, a patrol car in the lot, a response choice that always resolves to "no", a card prop and a flyer prop. Sets flag `sheriff_warned`. |
| 15 | **Ending conversation** | `DialogueManager`, `EndScreen` | Sheriff dialogue with branches fed by flags (section 10). Then the end screen. |
| 16 | **Checkpoint** | `main.gd`, `SaveGame` | Day-start autosave on every completed day (Continue on the title screen starts the next day fresh at the gate, with money and flags carried over; author decision, 2026-11-28). Day 4 also saves on escape start and on entering Room 06. |
| 17 | **Notes and clues UI (optional)** | `NotePanel` | A page of clues Amy has seen. Skip if time is short. |
| 18 | **Cut phone and 911** | `Telephone` | A call attempt that reaches only dead air after day 4 starts. |

Audio needed (the project currently only has day and night ambience): highway distance, wind in plywood, plastic sheeting, insects, generator hum, generator cough/stop, loose board thud, fly buzz, phone-vibrating-on-hard-surface buzz, phone click, distant truck, door padlock, hammer and nails, heartbeat-free low drone for stealth, sheriff car arrival, ending sting.

Art and model needs: Mr. Gray, Tom, Jim and Bob (one model, two reskins), Mrs. Lee, Sheriff Clark, Sheriff's card prop, Gray's pest-control card, wanted flyer, Walt body prop (behind the open bathroom wall, under a blanket and his coat), Walt photo, Walt's sticky-note pad, Room 06 padlock and tape, rear-opening plastic sheeting and plywood, generator tool chest with tool set, evidence props (towel, cigarette), patrol car.

## 10. Satisfaction and its effects

Satisfaction already exists (0 to 100 per guest). Proposed use:

- **Guest lines.** Each story guest has low (under 40), mid and high (over 70) variants at check-out and at service requests. Tom, Jim and Bob remain rude whatever Amy does, but their threat level changes (high satisfaction means they back off faster).
- **Boss calls.** The boss call reads a short feedback line built from the average of current guests: "Guests say you're doing fine" (high), "Mixed" (mid), "You're losing me customers" (low). Walt speaks it gruffly on days 1 and 2. After day 2 he is gone.
- **Gray.** His satisfaction is forced high, whatever the player does.
- **Mrs. Lee payoff.** If Amy kept Mrs. Lee above 70, Lee is the one who calls the sheriff on night 4 after the lights go out and nobody answers the desk. The epilogue is warm and quick. If Lee is low, she leaves early and nobody calls. Police arrive because a delivery driver finds the gate chained. The epilogue is shorter, colder.
- **Epilogue variants.** Two (kind-guests and unkind-guests). Dialogue only. No new scenes.

## 11. Handling the hit-on scenes

Intent: realistic discomfort and a sense of the player having to manage it at work, not titillation. No sexualised camera, no sexualised descriptions.

- Scenes: Tom (days 1, 2, 3), Jim and Bob (day 2).
- Pattern: a customer asks for something small, then asks for something personal, then pushes. Each scene offers three responses: deflect politely, state a firm boundary, or threaten to call the boss. The threat is a line only: Amy never phones Walt about it, so the day 2 report call stays the last time he speaks.
- Consequences are small and legible: satisfaction change, a later dialogue variant, whether Tom follows her on day 3.
- Tom's last scene (day 3): if the player was firm earlier he backs off with an insult. If she deflected, he follows her into Room 03. The scene ends with the player able to walk away.
- Keep Tom a red herring only. After day 3 he checks out and is not a killer.
- Gray must never do this. His niceness is the contrast.

Open question for the author: should any harasser touch her, or stay verbal and spatial only? Recommendation: verbal and spatial only (blocking a doorway, leaning in, a hand on the counter).

## 12. Horror grammar (realistic only)

- Scares come from a person: a hand on a shoulder, a voice behind a door, a shape in a window, a chain on a door.
- The "figures in mirrors and corridors" are Mr. Gray stepping in and out of view. Explain this once in the epilogue ("he used a back stair and the rear of 06").
- Light and sound: the existing `FlickerLight` and the night preset do most of the work. A lamp that blinks off, a generator that coughs, a door that was open and is closed.
- Safe space: reception during the shift. Each day the safe space gets smaller, then fails on day 4.
- No gore. Show shadow, silhouettes, a boot, a hand. The body is seen once, briefly, in a torch beam.
- Dread comes from the closed door, not from what is behind it. Show Room 06 often, and open it only once.

Presentation note on mirrors: `Mirror` has a mirror-only render layer. Use it, but only for a figure at a spot where a real person could stand (a doorway behind the player). Do not use it for impossible things, such as a face in the glass with nobody behind.

## 13. Open decisions for the author

1. **Title.** Decided 2026-11-29: the game is named "SUNDOWN MOTEL". (Earlier note: "ROOM 13" had no meaning in the story.) Options: (a) rename to match the story (ideas: "OUT OF SERVICE", "VACANCY", "ROOM 06", "THE SUNDOWNER"), (b) keep "ROOM 13" as a hook with no payoff, (c) turn it into payoff: a sign painter's mistake or a joke that Walt refuses to number a room 13, so the closed room is "06" but Walt's old ledger calls it "13". Recommendation: (a). The MVP incident stays retired.
2. **Why does Amy keep coming back?** She commutes (decided by the author), so she could quit on day 3. Draft answer: she needs the money, Walt has stopped answering, and she tells herself it is not her business. Does the author want a stronger reason, such as rent due or an unpaid first paycheck? **Partly decided 2026-11-29: her rent is overdue (said in the day 1 bus ride).** What keeps her coming back after day 3 is still open. With only four days, the single night between day 3 and day 4 is the only moment the player has to ask this.
3. **Walt's body.** Shown once, in a torch beam, behind the bathroom wall (recommended), or only implied by the smell, the boot and the coat.
4. **Fail state on day 4.** Caught by Mr. Gray: restart from checkpoint (recommended) or story death ending.
5. **Number of days.** Settled by the author: four shift days plus a morning ending. Old days 2 and 3 are merged. Open follow-up: day 2 is now the heaviest day (report, Jim and Bob, Tom, sheriff, mirror). If it feels crowded in playtest, move the sheriff visit to the start of day 3.
6. **Gray's cover.** Pest control salesman (recommended, ties to rats and gives him a reason to talk about the smell). Alternatives: insurance adjuster, county inspector.
7. **Is Walt a sympathetic man?** The draft makes him flawed but not a villain. The unfinished "Amy -" note leans sympathetic. Cut it if the author wants him colder.
8. **Why Gray stays until day 4.** Draft answer: his ride out arrives day 4 evening and the highway is watched until then. Provisional.
9. **Room 06 access before day 4.** The door is padlocked and the rear gap is unreachable until day 4, so the player cannot find the body early. Does the author want a curious player able to force the door on day 3 (extra branch), or never?
10. **Night handover vs the existing front-door lock.** The shift flow has Amy lock the front door at the end. With Walt on the night desk, that step becomes a handover (count the till, leave the ledger on the desk, leave the door for Walt). It changes existing shift flow and needs sign-off. On day 3 the draft has Amy wait, then leave a note. Alternative: she stays late.
11. **Room 06 lock-out.** Story mode removes Room 06 from the simulator for four days (no guests, no cleaning). Does the author accept losing a sixth room, or want a different closed room (for example the end unit of the L)?
12. **Gray at the desk on day 3.** A brave, tense scene in daylight. If it feels implausible for a wanted man, replace it with a note from Gray left on the desk.
13. **Smell timing.** Walt dies night 2, so the smell is faint on day 3 morning, noticeable by afternoon and overwhelming on day 4. Faint after about a day is plausible in warm weather in a closed, damp room, and flies arrive earlier than smell. Check the dead-rat complaint wording on day 3 (hints only).
14. **Sheriff warns before Walt dies.** The day 2 warning now lands the same afternoon as Walt's call. This is intentional: Walt reads the flyer that night and recognises the man. Confirm the author wants Walt to know who he is facing.

## 14. Suggested build order

1. Update `CLAUDE.md` and `docs/GDD.md` to approve the story scope and record this draft as the source.
2. Multi-day loop plus boss calls and the tool chest routine (mechanics 1 to 3, 11). This alone gives days 1 and 2 without horror.
3. Story guests and harassment scenes (4, 5).
4. Closed Room 06, horror director, mirror figure, evidence and key mismatch (11a, 6 to 9).
5. Smell system and day 3 blackout (10, 12).
6. Day 4 stealth, the Room 06 reveal and the trapped set piece (13, 14, 16).
7. Ending conversation and end screen (15).
8. Audio, models and polish.

Added 2026-11-29: the day 1 bus ride intro (`scenes/story/bus_ride.tscn`, data in `data/story/day1_bus_ride.tres` via `StoryDayData.intro_ride`). It is built so later days can have their own rides.

Each step keeps the project runnable and Free Roam untouched.
