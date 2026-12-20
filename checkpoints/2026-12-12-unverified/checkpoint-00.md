# Checkpoint 00: every unverified test, gathered in one place

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `94b62fd` · 2026-12-12 · no code changes this session
Sibling `c:\Skyrim\dev\mods\SkyrimNet_SexLab` · branch `main` · one YAML uncommitted (wheel checkpoint-21)

Logs: none. Inventory only.

## Goal

Collect the open "Not yet tested" items from the **latest** checkpoint in every `checkpoints/` folder. For each one, say how to verify it and what to fix if it fails. Items marked verified in a later checkpoint are left out.

## Method

- Read the "Not yet tested" / "Still open" section of the last `checkpoint-*.md` / `NN-checkpoint.md` in each folder.
- For the wheel, followed the carry chain checkpoint-21 → 20 → 19 → 13.
- **Assumption:** items older than release 0.3.0 (`09de906`, 2026-11-08) were probably exercised in normal play since then. They are listed under tier C as "confirm or close", not as proven open.

## Tier A: active, uncommitted work (test first)

### A1. Wheel: provisional torture reason (`2026-11-19-wheel/checkpoint-21.md`)
The build is already deployed. Checkpoints 08–21 are uncommitted.

| # | Test | Pass | If it fails |
|---|------|------|-------------|
| 1 | Whip two slaves fast so the second Reason ring queues. The second slave has an open "refusing to masturbate" / "didnt pose" reason. | Papyrus: `ProvisionalTortureReason: skipping correcting reason ...`; `OnInjuryTorture ... reason:` not 20/15/22; no `Forcing ... to touch herself` / `Wait->Masturbate` before the pick | Check that `StartTortureReason` calls `ProvisionalTortureReason`, not `RandomOpenReason`, on the ring path; check the correcting-reason list |
| 2 | Pick "refusing to masturbate" on purpose | DOM orders masturbation (by design) | `ApplyTortureReason` must still run DOM's correction for an explicit pick |
| 3 | Slave in DOM masturbate (`DOMActionMasturbating`); say something sexual; then "you may stop" | `SexLab_Sexual_Activities_One` is not in SkyrimNet's eligible list; stop → `DOMSLAVE_Stop_Masturbating` | Check the faction condition in SexLab's `SexLab_Sexual_Activities_One.yaml`, and that SexLab's ActionCatalog resolves `DOMActionMasturbating` by editor ID (unchecked gap) |

Then commit separately. SexLab gets only `SexLab_Sexual_Activities_One.yaml`.

### A2. Wheel: heal ring waits for chat (carried from checkpoint-20)
| # | Test | Pass | If it fails |
|---|------|------|-------------|
| 1 | Open the SkyrimNet chat box, then heal a slave (or heal, then open chat at once) | No old list; the praise ring opens after chat closes; DOM.log `UI mode taken by view 4, waiting` / `waited=N`, then `ok=TRUE` | Check the UI-mode claim retry in the wheel open path (60 s cap); log what view holds the mode |
| 2 | A normal heal | Ring opens at once: `waited=0 attempts=1 ok=TRUE` | Regression in the claim path |
| 3 | Rape and torture reason rings | Still open | The same shared path; diff against checkpoint-19 |

### A3. Wheel: stripping (carried from checkpoint-19 test 4)
- Test: gag + tie + Remove, and note **when** clothes come off. Compare `body=` on the `picked=` / `removed=` / `late` lines with the `[Zad-NG]` / `VRTE_DDZaZ` lines.
- If the stripping follows a DD event: it is Devious Devices, so prove it in the logs and document it (root cause, no workaround). If it follows DOM's `EquipItemTight` / `late` step: fix the restraint removal order in `SkyrimNet_DOM_Wheel.psc`. Also check whether the late `Utility.Wait(8.0)` delays anything after the narration.

### A4. Wheel: checkpoint-13 tests 5 and 7
- **5:** Type custom text in the hub, then pick (or B `▶ text`). The text must be used as the reason. If not, check how the hub passes the custom string into `Apply*Reason`.
- **7:** Turn the wheel off in the dashboard. Rape, torture and heal must show the old lists. If not, check the `dom.wheel` setting gate before `WheelOpenReason`.

## Tier B: committed, recent, still not tested

| Source | Test | Pass | If it fails |
|--------|------|------|-------------|
| `2026-12-07-skyrimnet/checkpoint-01.md` | Run out of credit, add credit mid-session | SkyrimNet answers again without a restart | Upstream (SkyrimNet) issue: instrument it and report on issue #2; no DOM workaround |
| same | Load a save after the judge stopped | DOM's judge comes back (code L418) | Trace the judge re-init on `kPostLoadGame` |
| `2026-12-06-owner-title/checkpoint-01.md` | Render a slave prompt | `lower()` on `obedience.mood` / `owner_address.level` and the concatenated hint render; no inja error in `SkyrimNet.log` | Replace `lower()` with a pre-lowered decorator value, or split the concat |
| `2026-11-13-debug-panel/03-checkpoint.md` (punish follow-up `c919e8f`) | Get "being disrespectful", punish | `SkyrimNet_DOM.log`: `punish_response armed` → `ask` on the slave's next line → `-> learned/defiant/unclear`; learned → `OnPunishResponse ... praise reason 13`; defiant → `AddPunishmentReason Index:13` | Female reason names: compare `DOMOnPunished`'s `punish_reason` with `punish_praise_map.json` keys. Arming order: add a trace in `PunishFollowupArm` vs the narration event. Poor `unclear` judgements: tune `dom/slave_punish_response` |
| same | Praise from the menu after a `learned` | `DefaultPraiseReason` uses the queued reason | Wire `SetNextPraiseReasonSilent` into the menu praise path |
| same | Put a slave `inlove`, watch mood | Note how long it holds (`DOM_Mind.psc:6254`) | Design decision, not a bug |
| `2026-11-19-self-action/01-checkpoint.md` | Let a slave self-pick `DOMSlave_DoCute`; click TargetMenu Kneel | Self: `{slave} strikes a cute pose.` with no "orders" and no repeat; menu: `{player} orders {slave} to kneel.` | If `selfDesc` (7th arg) is empty: SkyrimNet is not mapping static `parameterMapping` by name, so pass it positionally |
| `2026-11-26-never-orgasmed/05-checkpoint.md` | Non-DOM primary SexLab scene; a cuddle; NPC-only DOM primary scene | `dom=false` plain N−1 bands; cuddle runs on its timer; NPC-only: fallback gain 2, no 60 s cap | Check the `dom` branch in the stage driver (SexLab DLL) |
| `2026-11-28-cuddle-comfort/02-checkpoint.md` | NPC slaver cuddles a slave | `ComfortCareNoHug` `casterMind` branch runs | Trace `casterMind` resolution for non-player casters |
| `2026-11-23-sex-eligibility/02-checkpoint.md` | Give a wheel order, capture the log | DOM actions hidden for ~15 s (echo guard), then back | Check `ReactedDecorator.cpp` window |
| `2026-11-14-masturbation-stop-bug/checkpoint-01.md` | Two-actor non-consensual scene | Victim is not offered `SEXLAB_STOP` | Gate in SexLab's stop YAML |
| `2026-11-13-new-prompts/checkpoint-01.md` | Watch tier transitions | Profile lines change with the tiers and the LLM follows them | Prompt tuning only |

## Tier B2: design, not built

- `2026-11-14-clone/checkpoint-01.md` (70% confidence, **not built**). Before building, prove these in game: (a) `TESDeathEvent` fires for the original in `DOMTonyMarker`; (b) the PublicAPI resolves the dead original's FormID; (c) the bio file rule `<slug>_<HEX3 of base>` and that the save folder = `PublicGetSaveUniqueID()`; (d) the copied bio is picked up without a reload; (e) whether the same-base clone already shares the UUID (then skip).

## Tier C: older (before 0.3.0), probably superseded, confirm or close

| Source | Open item | Close it by |
|--------|-----------|-------------|
| `2026-11-08-obedience-level/04-checkpoint.md` | Fleeing slave given a sex order, and after recapture | Papyrus `GateSlave ... is running away, ignoring kind=sex`; no SexLab thread. If it starts: gate `TryOrder` on the flee flag |
| `2026-11-08-update/checkpoint-06.md` | `DOMSlave_Wash` (`who` as plain string; long `Drive` from an action) and the `4dae3c9` obedience checks | Say "wash yourself" / "wash me"; not offered during a bath. If `who` arrives quoted, strip it in Papyrus |
| `2026-11-09-respectful/checkpoint-01.md` | `ActRespectful` / `ActSilent` / `BeMyMaid` absent during scenes; LLM order fires once with no "orders" narration | Grep `ActionSurface` in `SkyrimNet.log` during a scene |
| `2016-11-07-errors/checkpoint-01.md` (folder misdated, really 2026-11-07) | `StandHere` / follow / display register on 0.30.0 | No `Failed to register action` in `SkyrimNet.log`; say each order once |
| `2026-11-08-no-dll/checkpoint-01.md` | Release DLL on SE 1.5.97 | A 1.5.97 player's `skse64.log`; ask on Nexus |
| `common/checkpoint-01.md` | DLL loads on 1.6.1170 / 1.7; natives bind; GestureWatch fires; Debug preset builds | `skse64.log`, no "does not match existing signature"; agent: run `cmake --preset debug` |
| `no-space/checkpoint-02.md` | MO2 install of the next `make release` zip | Folder `SkyrimNet DOM` holds `fomod/`, `SKSE/`, `Scripts/`, the `.esp` |
| `not-found/checkpoint-01.md` | Manifest reload | Probably closed: DOM settings load, verified 2026-11-23 |
| `start-sex-failed/checkpoint-00.md` | LLM sex starts a scene; menu order arity; other mods calling changed DOM signatures | Probably closed by later sex-scene work. Still: grep SexLab sources for DOM function calls vs current signatures |
| `sexlab/checkpoint-01.md` | Masturbate in `threads.json`; punish YAML locked during scenes; DOM orgasm narration | One masturbate + one scene + grep logs |
| `review/checkpoint-02.md` | gesture_debug hook; defiant refusals; comfort sex; trainer whip name; slaver status pill; enjoyment bar; `WebUI_` tag rewrite; `PlayIdle` → `NotifyAnimationGraph` | Session with `dom.events.gesture_debug` on |
| `skyrimnet/checkpoint-03.md` | Installed Plugins badge, skipped files, `config/items/`, 37 decorator calls | Grep `SkyrimNet.log` for `goodprovider.dom` warnings |
| `injury-engine/checkpoint-06.md` | Torture-reason picks: custom, no reason, cancel, random, Esc, weapon whip, ESL slave praise | **Superseded by the wheel.** Re-test only through the ring (A1/A4) |
| `no-box/checkpoint-01.md`, `no-punishsment-dialogue/checkpoint-01.md` | `EndWhipping` from the bridge; idle timeout (20 s vs 60 s: which is live?); list reopens | Grep the live timeout in `SkyrimNet_DOM_Events.psc`, then whip, pause, whip |
| `healing-rewards/checkpoint-03.md` | ESL caster FormID round trip; potion accept/refuse; channel praise once; follower `SexLab_Aid`; shocked slave care; stamina-only Aid; Healing Hands once | ESL: heal from an ESL-added NPC; if `GetFormEx` fails, pass the Form, not `as Int` |
| `info-panel/checkpoint-03.md`, `magelight/checkpoint-03.md` | DOM Info all text; target-change refresh; All Slaves; trainer/slaver/free-NPC sections; tooltips; `memory_abuse_*` bounds; DOM UI under Magelight without PrismaUI | Magelight checkpoint-03's table still applies, **but** its `0810/0830/0880` rows are stale: TargetMenu is now one `0800_dom_options.json` → wheel. Then update the KB entry "DOM UI under Magelight" |

## VR (all untested in a headset)

- KB "DOM on Skyrim VR": `GestureWatch` vtable slot (`Install` logs `(VR: unverified)`); `ProjectDBData` layout (wheel checkpoint-07); Magelight grid pulldown and offset; wheel gamepad/VR input (`wheels.md`). SE ≠ VR: needs a VR tester; the fix comes from their logs only.

## Next

1. User: run Tier A (A1 → A4) in game. The build is in place.
2. Agent: snapshot `SkyrimNet_DOM.log`, `SkyrimNet_SexLab.log`, `Papyrus.0.log` and `SkyrimNet.log` into `checkpoints/2026-12-12-unverified/logs/<timestamp>/`, read them, then commit the wheel work (checkpoints 08–21) and the SexLab YAML separately.
3. Tier B in later sessions. Close Tier C rows on the next normal play session or mark them superseded.
4. Optional cleanup: rename `checkpoints/2016-11-07-errors` → `2026-11-07-errors`.
