# Bot run of the 14 unplayed missions

**Result: all 14 missions can be finished. 13 finished in the first run. Mission 14, The Open Warning, was lost twice by the exposed course and finished on a third try by the sheltered course.**

## Provenance

- **Who asked:** the owner, 15 Dec 2026 12:02 PM ET: "Find a spot to use it and do it. Just don't break anything." The pick of this job was the assistant's, not the owner's.
- **Install approval:** the owner, 15 Dec 2026 12:08 PM ET: "Yes, install Godot" (the cloud machine only).
- **Logging rule:** the owner, 13 Dec 2026 12:03 AM ET: "When you're doing sims, there's no reason not to log everything." Every run is logged in full in `logs/`.
- **Game played:** main at commit `8429254`, default settings, every BALANCE TESTS switch off.
- **Run:** 15 Dec 2026, about 12:10 PM to 12:43 PM ET, on a cloud machine with no screen.
- **Third try at mission 14:** the owner, 15 Dec 2026 1:13 PM ET: "Yes", in answer to an offer of mission 14's sheltered course or another job. The main channel read that as both. Played about 1:16 PM ET, same game commit, same rules.
- **Branch:** `claude/bot-run-14-unplayed-20261215`. Commits `ee05771`, `eb2ef85`, `04eff15` (first report) and the commit that adds the third try (the branch tip). Nothing merged, no PR, no game file changed, no fixes built.
- **Which 14:** the missions the 13 Dec playthrough on `work/lilith-cloud-playthrough-20261213` never reached.

## What to know before reading the results

- **How the bot got into each mission.** Each mission was opened on a brand new profile using the game's own developer shortcuts to unlock it and set the story so far. The bot did not play the missions in between.
- **Starting gear.** Because the profile is new, the submarine had starting equipment only. A real player this late in the campaign would be better equipped, so the bot's runs are harder than a real one.
- **Not covered.** The screens between missions (shop, repairs, upgrades), the drones, the camera flash, the torpedo and the knock tool were never used.
- **A bot is not a person.** It reads the same words a player sees and presses the same buttons, but it cannot judge art, sound, or whether something is fun.

## Results

| # | Mission | Tries | Result | Dive time | Hull at end |
|---|---|---|---|---|---|
| 08 | Deep Rendezvous | 1 | Finished | 2:18 | 100% |
| 10 | Wake Crossing | 2 | Try 1 abandoned, try 2 finished | 1:09 | 100% |
| 14 | The Open Warning | 3 | **Lost twice**, try 3 finished | 2:20 | 73% |
| 21 | Prism Grave | 1 | Finished | 3:14 | 45% |
| 22 | Range Locker | 1 | Finished | 6:31 | 100% |
| 27 | The Cold Hammer | 2 | Try 1 lost, try 2 finished | 2:52 | 52% |
| 28 | Counterweight Grave | 1 | Finished | 2:41 | 98% |
| 29 | Names in the Bell | 1 | Finished | 4:36 | 70% |
| 30 | Spare Lung | 1 | Finished | 1:29 | 100% |
| 36 | Deep Keel | 1 | Finished | 6:27 | 12% |
| 37 | The Guard Window | 2 | Try 1 lost (bot's fault), try 2 finished | 3:15 | 87% |
| 39 | Deep Thread | 1 | Finished | 2:18 | 100% |
| 40 | Shelf Thread | 2 | Finished both times | 1:24 | 100% |
| 41 | Confluence Survey | 1 | Finished | 2:24 | 65% |

No crash, no frozen screen and no error in the game's own output in any of the 20 runs.

## What broke, stalled or dragged

### 1. The recovery point is where you learn there is more to do

This happened in six missions. The screen says the record is secured, the bot sails to the recovery point, and only there does the game name another required step.

- **08 Deep Rendezvous.** At 0:53 the game says "Record secured. Return Quietus to extraction." Twelve seconds later a second required record appears (the berthing carrier) and the count becomes 1 / 2. The recovery point says "not open yet". The mission has 2:24 of air. The bot finished with 3 seconds of air left.
- **10 Wake Crossing.** The chart shows no required target at the start. The recovery point says "locate RETURN RECEIVER first".
- **14 The Open Warning.** Three visits to the recovery point, three different new steps (see section 2).
- **21 Prism Grave, 22 Range Locker, 36 Deep Keel.** After the record is filed the screen says "RECORDS 1 / 1" and "Record secured. Continue the survey." Only at the recovery point does it say to find the material and winch it, "(not on the chart yet)".

### 2. Mission 14, The Open Warning: lost twice, finished on the third try

**Try 1, lost at 4:49.**
- The bot sent the warning and recorded the pickup account. The counter read "RECORDS 2 / 2". The recovery point stayed shut: "locate LOCAL WARNING ACKNOWLEDGEMENT first".
- It found and recorded the acknowledgement. The counter read "RECORDS 3 / 3". The recovery point stayed shut again: "tap the WARNING RECIPIENT and choose EXPOSED or SHELTERED (within 240 m of it)".
- A guard Siren sits beside that recovery point. It locked on four times and rammed the submarine twice (16% and 21% of the hull).
- On the last lock the bot had no decoys or EMPs left. The lock card had no buttons and said "Rock 145m to the WEST · put it between you." Sending the submarine to that spot was refused: "That point is rock or too close to rock." The beam destroyed the submarine.

**Try 2, lost at 4:06.**
- The bot did the steps in the order it had learned and chose the EXPOSED course, the only one of the two that was lit.
- 56 seconds later: "Warning recipient destroyed · the passage failed · retry the operation". The mission ended there.

**Try 3, finished at 2:20, hull 73%.** Added 15 Dec 2026 about 1:20 PM ET.
- The bot sent the warning, recorded the reply, opened the service gate, chose the SHELTERED course, recorded the pickup account and recovered. The recipient arrived: "Recipient arrival received at pickup · recover Quietus".
- **The gate has no chart mark.** Its button only appears once the submarine is near the reply's source, and says "Reach service release within 60m / 124m away". The bot found it from two of those distances. It sits about 60 m north of the reply's source.
- **The submarine was hit three times by another hull at low speed** (5%, 6% and 3% of the hull): once on the way to the gate, once a second after the course was chosen, and once near the pickup. No Siren had locked on at any of those moments.
- **The hull dropped from 86% to 73% in the last 8 seconds** with nothing in the message feed. This mission's end screen is a story screen and shows no damage list.
- The guard beside the recovery point did not lock on in this try. The bot spent about 10 seconds there, against three visits in try 1.
- The first press of the transmit button was refused again for aiming at the far-off optional target, the same as in try 2.

### 3. Hull damage the game does not explain

- **Rams with no warning.** A Siren hit the submarine at about 200 m/s for 35% of the hull in missions 21 (20 seconds into the dive), 27 and 36. No lock card and no message came first. In mission 41 the same thing happened 4 seconds after the bot used an EMP on that Siren.
- **"A cause the game does not record."** The debrief's damage list uses those exact words for a further 20% loss right after the ram in missions 21, 27 and 36 (twice in 36), and for 12% in mission 27 try 2.
- **Warden pressure field.** In mission 27 it took 45% (try 1, which ended the run) and 36% (try 2). Nothing appeared in the message feed either time. The debrief is the only place that names it.

### 4. Work sites and material that are not on the chart

- **27 to 30 (the Iron Choir missions).** The chart shows no targets at all and the counter reads "RECORDS 0 / 0". The only clue to where a work site is: the greyed-out work button says "458m away". The bot found each site by reading that distance from three different places.
- **21, 22, 36.** The material to winch has no chart mark either. Same method. This is why 22 took 6:31 and 36 used 6:27 of its 7:12 of air.

### 5. Towing (28 and 29)

- **Attaching costs hull.** The attach button lights within 60 m of the load, and the load is solid. Sailing up to it gave "Hull strike against another hull" on three attaches, for 2%, 4% and 12% of the hull.
- **The tow came loose with no message (29).** The load's status line changed from TOWED to FREE somewhere on the way to the first stop. The bot found out only at the stop: "Bring the real load to this station". It then had to search for the bell, which cost about 70 seconds. The second tow, done slowly, held.

### 6. Smaller things

- **40 Shelf Thread.** 84 seconds, one straight line, no Siren met, both tries. Nothing the long briefing describes came into play.
- **10 Wake Crossing.** The Survey tool (two uses) found nothing either time the bot used it. The receiver was found by following the direction the signal came from.
- **30 Spare Lung.** The briefing offers two ways to do the job. The bot took the short one (DISMANTLE) and was out in 1:29. The other way is untested.
- **37 The Guard Window.** "Depth unavailable · adjacent band and local clearance required" refused a rise 7 m from where the submarine had just dived.
- **08 Deep Rendezvous.** The decode was refused with "settle below 12m/s" while the submarine was already coasting to a stop after ALL STOP.
- **14.** The first press of the job button was refused because it aimed at a far-off optional target: "WEST CABLE SERVICE ACCOUNT · Search the dashed area first". The same press 2 seconds later worked.
- **Retry after damage.** After a loss, RETRY says "Quietus starts at hull 60%". After a win at 65% hull it says "starts at hull 65%".
- **First warning is often the lock card.** In 10, 14, 28, 39 and 41 the first sign of a Siren was the 4-second lock card.
- **Tips repeat.** First-time tips showed in every mission, because each ran on a new profile. A real player would not see this.

## The bot's own mistakes (not the game's)

- **37 try 1:** the bot dove at the start and sailed blind into rock eight times. Fixed in the bot before try 2.
- **10 try 1:** the bot sailed straight to the recovery point, used both EMPs, and was left with 53 seconds of air and a second Siren locking on. The assistant ended that run there. The game did not end it.
- **14 try 2:** the bot pressed transmit once, was refused, and sailed on without noticing. It had to go back.
- **29:** the bot overshot the loose bell and hit it a second time.
- **08, 27, 36:** between 5 and 24 seconds lost to waiting after a refused button.

## What is left

- The second way through mission 30.
- Everything listed under "Not covered" above.

## What is in this folder

- `logs/`: one file per run. Every order the bot sent and everything the game answered, with the time.
- `tools/`: the bot. It drives the game through the game's own play interface and changes no game file.
