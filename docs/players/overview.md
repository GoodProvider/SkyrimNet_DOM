# Player overview

(Alpha) SkyrimNet_DOM — basic SkyrimNet support for Diary of Mine.

Requirements: [requirements.md](requirements.md). Authoring: [../authors/actions.md](../authors/actions.md). Changelog: [../../CHANGELOG.md](../../CHANGELOG.md).

LLM actions and prompts ship as SkyrimNet plugin `goodprovider.dom` (External on the Plugins page). Requires SkyrimNet 0.25.0+. Tune Ext2 / notification ring / short-lived TTL in the SkyrimNet dashboard (`dom.events.*`), not an in-game MCM.

## In-game WebUI

Open the SkyrimNet SexLab overlay hotkey (`\` by default). There is no separate DOM mode.

- **Target** pulldown: nearby actors plus **All Slaves** (group orders; opens the Slaves roster).
- **Views:** SexLab’s views plus **DOM Info** (DOM superscript): the focused actor’s DOM profile in the same layout as the separate PrismaUI-for-DOM mod — status (or slaver School) and mood, recommended actions, the HEXACO+PRISM personality web, Training and Love bars (slaves and trainers), the Slaver Skills web (trainers and slavers), recent diary and live events, and notes (virginity, training difficulty, worth, trainees / trainer). Turn on **Show enjoyment** (dashboard, Info panel) to add an Enjoyment section for slaves and trainers: everything that feeds DOM's orgasm meter, the orgasm chance per roll, and the final enjoyment score from the SexLab HUD. The view follows the Target pulldown without re-selecting the view.
- **DOMSlaveDebug** (debug only): turn on **Debug mode** (dashboard, Debug) and reopen the overlay to add this view. For the focused slave it lists every value DOM tracks: training, love/loyal, slaver skills, personality, mood, timers, orders, arousal, dirt/wetness, experience counters, virginity, promise, and the punishment queue. Change any of them; changed rows turn gold. **Save** (top right) writes only the changed values to the slave and closes the overlay; **Reset** puts the shown values back. Personality changes also move the trait's base, so DOM keeps the new value. Needs the SkyrimNet_SexLab build that has the editable view.
- Left **TargetMenu:** SexLab rows plus one **DOM options** button (DOM badge). It closes the overlay and opens the DOM wheel on the focused actor, or the all-slaves ring when the Target is **All Slaves**. That is the same wheel the DOM hotkey opens on your crosshair target, with every DOM order, abuse, training, restrain, clothes, management, trainee, services and sack option. In the wheel, **Escape** goes back one ring and closes it from the first ring; there is no Back button. The centre button only appears as **▶ Start** on rings that need one (punish, praise, restrain, sex). Leash lives in SkyrimNet_Leashed.
- **During a sex scene** the TargetMenu switches to Scene options (stop / stage / position / animation). DOM still offers **abuse** speech there: live praise, scold, insult, flatter, threaten, promise, and comfort (care / guilt / threat / insult). **Comfort → pain** opens slap face / slap ass / twist nipple / slap breasts / custom and narrates `*{player} comforts {slave} by {gesture}*` (asterisks mark narrative for the LLM). Punish, upkeeping, and comfort sex/rape stay Actor-only.
- TargetMenu execute closes the overlay so DOM packages can run. DOM Info and the live punish/praise choosers stay open. Each order is Direct Narrated as the player ordering the target (or “the slaves”).

Contract: [../../manifest/DOM.md](../../manifest/DOM.md). Requires SkyrimNet_SexLab’s overlay, which runs on Magelight UI (1.6.0+ for the DOM wheel; SkyrimNet_SexLab 0.37.11+).

## DOM wheel (hotkey)

Press **Shift + \** (the `|` key; dashboard **Wheel** to change or turn off). The wheel opens on the actor in the crosshair, or on a burlap sack. With nothing in the crosshair it opens on **All Slaves**. The game pauses while it is open, and the SexLab overlay is not needed.

- The **title** at the top is a pulldown that picks who the wheel acts on. It follows DOM's own model, with two columns:
  - The first row is **All Slaves** and **All Trainers**.
  - Then one row per nearby actor: **Slave Mary** on the left and **Trainer Mary** on the right. A slave who is also a trainer has both cells, and a hired slaver has only the Trainer cell. Anyone else shows their name across both columns.
  - Rows are sorted slave + trainer, slave, trainer, then everyone else, nearest first.
  - The actor in the crosshair is preselected (a slave who is also a trainer opens as Slave).
- Each choice has its own ring with only the activities for it: All Slaves, All Trainers, Slave, Trainer or Other. All Slaves orders reach slaves only. All Trainers orders reach hired slavers and slave trainers.
- **Make a slave a trainer:** Slave → Status → **Trainer: OFF** turns it on (the same as DOM's promote dialogue). The slave then gets a **Trainer** cell in the pulldown, and the Trainer ring's **Add trainee** / **Remove trainee** pick which slaves they train. For a slave trainer, the Trainer ring shows only trainer options (Management, Trainees, Add / Remove trainee, Demote). Everything else stays on their Slave ring. **Trainer: ON**, or **Demote trainer** on the Trainer ring, turns it off and unloads their trainees.
- **Click** a panel, or use the **arrow keys** and **Enter**. **Up** from the top panel reaches the title, and **Enter** opens the pulldown. **Esc** or **right-click** closes the pulldown, goes back one ring, and on the first ring closes the wheel. The wheel key closes it too.
- A panel with **»** opens a ring. Every option shows its current state in its label (`Respectful: ON`, `Posing: dance`, `Punish (3 reasons)`).
- **Setter rings** (restrain variants, Sex) only set values; the centre **▶ Start** runs them.
- **Scold, Punish and Praise** open a **reason ring** first. Picking a reason scolds; for Punish and Praise a **method ring** follows (its top `reason: …` goes back), and picking the method runs it. No Start button.
  - The centre **custom message** button opens a text box (Accept / Reject). DOM still records the reason you pick; the LLM hears your words instead: `You scold Lydia: "i told you not to cry"` (cropped to 150 characters with `..`).
- **Sex** uses SkyrimNet_SexLab's intent (intent, with, victim, method, direction, style, setting, tags). Casts over 2 actors, Devious Devices bondage and DOM Info / Debug open the SkyrimNet_SexLab overlay.
- Each pick tells the AI what happened in one line, order and outcome together (`Bob orders Mary to kneel. Mary obeys.`; for all slaves: `Bob orders his slaves to kneel. Mary obeys. Sue refuses.`). For about 15 seconds after that, the AI can't make the slave repeat the same action.
- Gamepad (Magelight UI 1.6+: A picks, B goes back, stick or d-pad moves) and VR are built in but not tested yet. Leash stays in SkyrimNet_Leashed.

## What it does

- Converts most DOM activity into Direct Narration or SkyrimNet events
  - DOM does not expose everything as events; Ext2 is off unless you enable it — see [../authors/events.md](../authors/events.md)
- SkyrimNet YAML actions for common slave orders (`SKSE/Plugins/SkyrimNet/external/goodprovider.dom/actions/`)
  - Social (`Be_`): flatter, insult, praise-tell, promises, scold, refuse
  - `Act*` (silent / respectful / maid), Poses, FightForMe, chores/entertain, movement/posture, drink
  - Dress / Undress
  - Sex (2P penis / no_penis, 3P) / masturbate / stop-masturbate / refuse (via SkyrimNet_SexLab scene helpers)
  - Punish
- Character bio prompts for DOM actors (slaves, slavers, and others — appearance, bondages, skills, aged notifications, and more)
- Punishment reason mapping (`SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json`)
- **Punishment judge:** after each line a slave speaks, SkyrimNet's decision model checks whether it earns a DOM punishment reason (refusing an order, crying, leaving out your title). After a punishment it also judges the slave's reply (not tested in game yet). Needs SkyrimNet Beta 26+ and a decisions provider. Settings **Slave misbehaviour decisions** and **Judge slave replies to punishment** (dashboard, Events).
- Injury Engine torture of a slave is a DOM punishment. Dashboard setting **When player tortures let player choose** (on by default) lists "being a bad slave", "didnt obey" and the slave's other open reasons, plus random, custom (type your own; it trains like "being a bad slave") and no reason. Off: a random one.
- Healing Hands cast on a slave, or a SexLab Aid heal (spell or potion), praises them. A slave in shock is comforted with care instead (no hug animation). Setting "Ask player praise reason when healing" lets you pick the reason or type your own. Closing the list gives no praise.
- These reason choices (torture, heal, and raping a slave outside a DOM scene) open the **DOM wheel's reason ring**. On SkyrimNet_SexLab's Punish panel, the reason list stays; for a DOM slave its **custom** entry opens the ring, and your pick goes back into the panel. Type your own reason with the centre button. Esc or right-click works like closing the old list, and the Punish panel comes back as it was. Clicking beside the ring does nothing. With the wheel off or Magelight UI missing, the old list opens instead. When several slaves need a reason at once (one whip swing hits two), their rings open one after the other.
- **Untie** takes off the gag, blindfold, cuffs and plugs too. One item: **Remove <item>**. More: a ring of toggles (all on) with **Remove** in the centre.
- A SkyrimNet_SexLab cuddle, comfort, affection or hug scene (including "Cuddle after sex") comforts each slave in it with care, once per scene. The comforter is you, or else the first partner who is not a slave. The slave may reject it. Setting "Cuddles comfort slaves".
- Item descriptions for DOM ropes (`external/goodprovider.dom/items/`)

## Notes / FAQ

### Actions or prompts missing after updating SkyrimNet

Confirm SkyrimNet is 0.25.0 or later, then check **Plugins > Installed Plugins** for `goodprovider.dom` with an **External** badge. Files left in the old `prompts/` or `config/actions/` folders are ignored. **Plugins > Import Old Content** is for personal tweaks, not this mod — an imported copy hides later updates.

### DOM arousal

DOM has its own arousal system. Arousal-changing mods (including SLSO) are ignored for DOM arousal.

### Chat feels quiet or spammy

DOM emits far more events than we send to the LLM. Much lands in history or aged notifications. Use Direct Narration or dialogue to frame context when needed.

### Ordered slaves may refuse

Hotkey orders and DOM YAML commands roll Diary of Mine `DOM_Mind.WillObey` through `SkyrimNet_DOM.dll` **before** the command runs. Refuse is narrated (`{slave} refuses {superior}'s command to {action}.`). Obey is `{superior} orders {slave} to {action}.`; DOM Ext2 / HUD order text is suppressed for that command. DOM sex orders register an Order event with the same sentence (e.g. `Bob orders Nina to have vaginal sex with …`), then SexLab StageStart narrates the scene. SexLab overlay sex/rape is not gated.

### Occasional Direct Narration

Helps frame events to match the story you want.

## Shipped action families

| Family | What |
|--------|------|
| `Be_` / `Act*` / `Pose_` | Social and posture orders |
| FightForMe / chores / drink | Follow, kneel, flowers, alcohol, etc. |
| Dress / Undress | Clothing via bridge |
| `sex_` / masturbate | 2P fucking / giving, 3P, masturbate / stop |
| `punish_` | Spanking, whipping/oral |

## Related

- [requirements.md](requirements.md)
- [../authors/actions.md](../authors/actions.md)
- Sibling bridge: [../SkyrimNet_SexLab/docs/players/overview.md](../../../SkyrimNet_SexLab/docs/players/overview.md) (if present)
