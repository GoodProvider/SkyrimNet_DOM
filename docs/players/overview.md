# Player overview

(Alpha) SkyrimNet_DOM — basic SkyrimNet support for Diary of Mine.

Requirements: [requirements.md](requirements.md). Authoring: [../authors/actions.md](../authors/actions.md). Changelog: [../../CHANGELOG.md](../../CHANGELOG.md).

LLM actions and prompts ship as SkyrimNet plugin `goodprovider.dom` (External on the Plugins page). Requires SkyrimNet 0.25.0+. Tune Ext2 / notification ring / short-lived TTL in the SkyrimNet dashboard (`dom.events.*`), not an in-game MCM.

## In-game WebUI

Open the SkyrimNet SexLab overlay hotkey (`\` by default). There is no separate DOM mode.

- **Target** pulldown: nearby actors plus **All Slaves** (group orders; opens the Slaves roster).
- **Views:** SexLab’s views plus **DOM Info** (DOM superscript): the focused actor’s DOM profile in the same layout as the separate PrismaUI-for-DOM mod — status (or slaver School) and mood, recommended actions, the HEXACO+PRISM personality web, Training and Love bars (slaves and trainers), the Slaver Skills web (trainers and slavers), recent diary and live events, and notes (virginity, training difficulty, worth, trainees / trainer). Turn on **Show enjoyment** (dashboard, Info panel) to add an Enjoyment section for slaves and trainers: everything that feeds DOM's orgasm meter, the orgasm chance per roll, and the final enjoyment score from the SexLab HUD. The view follows the Target pulldown without re-selecting the view.
- **DOMSlaveDebug** (debug only): turn on **Debug mode** (dashboard, Debug) and reopen the overlay to add this view. For the focused slave it lists every value DOM tracks: training, love/loyal, slaver skills, personality, mood, timers, orders, arousal, dirt/wetness, experience counters, virginity, promise, and the punishment queue. Change any of them; changed rows turn gold. **Save** (top right) writes only the changed values to the slave and closes the overlay; **Reset** puts the shown values back. Personality changes also move the trait's base, so DOM keeps the new value. Needs the SkyrimNet_SexLab build that has the editable view.
- Left **TargetMenu:** SexLab rows plus DOM pulldowns that can be used on the focused actor (order / abuse / training / restrain / clothes, plus management / trainees for trainers, services for NPCs, sack when a burlap sack is under the crosshair). DOM options show a **DOM** badge above the label. Slave-only pulldowns are omitted for non-slaves. Child wheels open as button panels on the right (poses, gag/plug, blindfold, cuffing, live praise reasons). Furniture (chains / post / cage / cross / pillory / wheel) opens a Parameter Panel of named variants from `restrains/{kind}.json` plus random. **Order → Follow** shows **follow** or **follow: tight|close|short|long** from the slave’s current distance; picking a distance starts/sets follow (modes 0–3). **Walking** applies gait as soon as you pick a type (walking / follow on four / follow on hands and knees). **Wait** is a single button. Insult, flatter, threaten, promise, and non-sex comfort are spoken as transformed player dialogue. **Comfort → sex / rape** open SexLab Scene Parameter Panels (comforting transform + mind, then scene). **Punish** is a Parameter Panel (Start plus reason and method); reason always includes **custom** (text panel) and **no reason**. **Sack** shows put-in-bag or open/take from the focused slave’s bag state. Leash lives in SkyrimNet_Leashed. **Restrain** owns all bondage (tie poses, furniture, gag/plug, blindfold, cuffs, untie). **Training → Sex** and **Rape** open SexLab Scene Parameter Panels. Masturbate shows pose buttons when idle, Stop/Harder when already masturbating.
- **During a sex scene** the TargetMenu switches to Scene options (stop / stage / position / animation). DOM still offers **abuse** speech there: live praise, scold, insult, flatter, threaten, promise, and comfort (care / guilt / threat / insult). **Comfort → pain** opens slap face / slap ass / twist nipple / slap breasts / custom and narrates `*{player} comforts {slave} by {gesture}*` (asterisks mark narrative for the LLM). Punish, upkeeping, and comfort sex/rape stay Actor-only.
- TargetMenu execute closes the overlay so DOM packages can run. DOM Info and the live punish/praise choosers stay open. Each order is Direct Narrated as the player ordering the target (or “the slaves”).

Contract: [../../manifest/DOM.md](../../manifest/DOM.md). Requires SkyrimNet_SexLab’s overlay, which runs on Magelight UI 0.30.1+ (SkyrimNet_SexLab 0.37.2+).

## DOM wheel (hotkey)

Press **Shift + \** (the `|` key; dashboard **Wheel** to change or turn off). The wheel opens on the actor in the crosshair: your slave, trainer, slaver, any other NPC or a burlap sack. With nothing in the crosshair it opens on **all slaves**. The game pauses while it is open, and the SexLab overlay is not needed.

- **Click** a panel, or use the **arrow keys** and **Enter**. **Esc** or **right-click** goes back one ring; on the first ring it closes. The wheel key closes it too.
- A panel with **»** opens a ring. Every option shows its current state in its label (`Respectful: ON`, `Posing: dance`, `Punish (3 reasons)`).
- **Setter rings** (Punish, Praise, restrain variants, Sex) only set values; the centre **▶ Start** runs them.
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
  - Punish (+ refused / other → punishment reasons)
- Character bio prompts for DOM actors (slaves, slavers, and others — appearance, bondages, skills, aged notifications, and more)
- Punishment reason mapping (`SKSE/Plugins/SkyrimNet_DOM/punishment_reason.json`)
- Injury Engine torture of a slave is a DOM punishment. Dashboard setting **When player tortures let player choose** (on by default) lists "being a bad slave", "didnt obey" and the slave's other open reasons, plus random, custom (type your own; it trains like "being a bad slave") and no reason. Off: a random one.
- Healing Hands cast on a slave, or a SexLab Aid heal (spell or potion), praises them. A slave in shock is comforted with care instead (no hug animation). Setting "Ask player praise reason when healing" lets you pick the reason or type your own. Closing the list gives no praise.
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
| `punish_` | Spanking, whipping/oral, refused, other |

## Related

- [requirements.md](requirements.md)
- [../authors/actions.md](../authors/actions.md)
- Sibling bridge: [../SkyrimNet_SexLab/docs/players/overview.md](../../../SkyrimNet_SexLab/docs/players/overview.md) (if present)
