# Checkpoint 01: community prompt edits reviewed and merged

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM` · branch `dom-slave-state` · baseline `75b7f7d` (uncommitted; the punish-decision work from `2026-11-10-disobey` is also still uncommitted in the same tree)

## Goal
Review the contributor's 4 edited prompts in [prompts/](prompts/): `0031`, `0305`, `0515`, `0551`. Take the good ideas, fix the bugs, and don't regress existing features.

## Review: what we learned

**Adopted**
- A gradual SLAVE PROFILE ladder (identity, how they comply, how they feel pleasure), moved to character_bio `0305`.
- A line for every `training_mind` stat starting at 0. Before, an untrained slave got no "loathes obeying" line.
- Love/loyal headers per stat and stronger top-end wording (`0031`).
- Gag wording: "phonetic sounds (mphs, mmms), gestures, narration".
- No tier is called "devoted", because other plugins use that word.

**Rejected or fixed**
- `Humiliation` / `Anger` / `Respect` capitalised, and `training_mind.anger` was never exported. Inja throws `Variable not found`, so `0305` would not render.
- All six stats had to be `== 100`. They are floats cast to Int, so the top tier could never fire. Now `>= 95`.
- The `is_in_love` / `is_devoted` priority chain. In DOM these are moods: IsInLove includes `charmed`, and both flip on every mood swing (see KNOWLEDGEBASE). The top tier is now chosen by mood.
- Their `0551` was based on an older copy and dropped `owner_address` and `punishment.method`. It was merged into ours, not copied.
- "ALWAYS CHOOSE DOMSLAVE_Sexual_Activities_Refused / ..._Refused_Sex" was dropped, because both actions are `enabled: false`. Our own "choose a Refused action" line was stale too and is reworded.
- Their `0031` `> 0` guard sent a stat at exactly 0 to the second band ("Simmering…"). There is now an explicit "None." band.

## Decisions (user)
- Top tier = trained (all stats ≥ 95, anger counts if present) + mood:
  - `inlove` → CONSECRATED VESSEL
  - `loyal` → STEADFAST SENTINEL
  - `jealous` / `depressed` / `insecure` → ADORING RELIC (reworded to show the crack in the devotion)
  - `charmed` never reaches a top tier
- The full profile lives in `0305`. `0551` has one line, "SLAVE PROFILE: <name>", recomputed with the same logic (the files share no variables). Comments in both files say to keep them in sync.
- `0515` is a rewrite of ours, keeping "learning to both give and get pleasure". It uses `{{dom_actor.owner}}`.

## Changes
- `Scripts/Source/SkyrimNet_DOM_Decorators.psc`: `training_mind.anger` = `mind.anger_training`. Compiled with Pyro: 1 succeeded, 0 failed. `Scripts/SkyrimNet_DOM_Decorators.pex` updated 09:15.
- `prompts/submodules/character_bio/0305_dom_personality.prompt`: rebuilt from the contributor's version with the fixes above, typos fixed, and the orgasm line in one place.
- `prompts/submodules/character_bio/0031_dom_love_loyal.prompt`: the contributor's version, plus spacing, the "None." band, and absolution wording that means *needing* it ("Begins to crave", "Seeks").
- `prompts/submodules/character_bio/0515_dom_skills.prompt`: rewritten; Oral has its header back.
- `prompts/submodules/user_final_instructions/0551_dom_instructions.prompt`: gag wording, profile line, refusal wording, the no-`obedience` fallback tidied, "hypersensitive" typo fixed.
- Docs:
  - `docs/authors/prompts.md`: tier table and rationale, with contributor credit
  - `docs/reference/json-keys.md`: `training_mind.*`, including `anger`
  - `CHANGELOG-developer.md`
  - `KNOWLEDGEBASE.md`: two new entries (inja keys; DOM moods)

## Verified
- A Jinja2 approximation of inja with StrictUndefined (`%TEMP%/render_test.py`; not exactly inja) rendered all four files with no missing keys. The profile from `0305` matched the one from `0551` in all 7 cases:
  - 10/angry/no-anger → REBEL
  - 50/sad → COWED
  - 100 + inlove / loyal / jealous → VESSEL / SENTINEL / RELIC
  - 100 + charmed → PROFESSIONAL
  - 100/loyal with no anger key → SENTINEL
- Every edited prompt has as many `if` tags as `endif` tags. No prompt contains `Refused action` or `_Refused`.

## Not yet tested
- The real inja render in game, including `{# #}` comments, `{% set tm = obj %}` and the parenthesised `or` inside `else if`.
- The in-game tier transitions and how the LLM's behaviour changes with the new profile text.

## Next
1. Deploy, load a save with a DOM slave, and open a thoughts/bio render. Check that the profile lines appear and that `SkyrimNet.log` has no `Variable not found` or render errors for `0305` or `0551`.
2. Raise the training stats to 100 from the console and cycle the mood through loyal / inlove / jealous / charmed. Expect SENTINEL / VESSEL / RELIC / PROFESSIONAL, and check that the 0551 line agrees.
3. With a slave that has `owner_address`, check that the title instruction is still in `0551`.
4. Reply to the contributor: thanks, what we took, and the bugs found (capitalised keys, missing anger, `== 100`, the 0 band, the mood-based top tier).
5. Commit (with the punish-decision work or separately) once the in-game check passes.
