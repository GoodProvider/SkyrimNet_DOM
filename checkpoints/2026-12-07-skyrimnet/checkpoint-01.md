# Checkpoint 01: SkyrimNet showed an error, then stopped answering

Repo `c:\Skyrim\dev\mods\SkyrimNet_DOM`, branch `dom-slave-state`, baseline `94b62fd` (the uncommitted wheel work is also in the tree).
Logs: [logs/2026-12-07-09-21/](logs/2026-12-07-09-21/) ([MANIFEST.txt](logs/2026-12-07-09-21/MANIFEST.txt)): `SkyrimNet.log`, `SkyrimNet_DOM.log`, `SkyrimNet_SexLab.log`. Session 08:36:15 to 09:21:02.
Issue: https://github.com/GoodProvider/SkyrimNet_DOM/issues/2

**Status: diagnosed. No code change.**

## Goal

Report: SkyrimNet showed an error, and after that it seemed to stop processing LLM requests. Find the error.

## Findings

**Root cause: the Fateless account ran out of credit.** Not a crash (there is no crash log, and the game was closed normally) and not a mod bug.

| Time | Line | What |
|------|------|------|
| 08:37:14 | [SkyrimNet.log:5727](logs/2026-12-07-09-21/SkyrimNet.log#L5727) | banner `fateless-usage-low` (info) |
| 09:00:47 | [SkyrimNet.log:98630](logs/2026-12-07-09-21/SkyrimNet.log#L98630) | banner `fateless-usage-very_low` (warning) |
| 09:18:01 | [SkyrimNet.log:177938](logs/2026-12-07-09-21/SkyrimNet.log#L177938) | `allowance used up; Fateless slots are out of rotation` |
| 09:18:01 | [SkyrimNet.log:177948-177978](logs/2026-12-07-09-21/SkyrimNet.log#L177948) | in-flight decision, mood and memory-search calls fail with `HTTP 402, allowance_exhausted`. L177978 is the session's only `[error]` |
| 09:18:01 | [SkyrimNet.log:178082](logs/2026-12-07-09-21/SkyrimNet.log#L178082) | banner `fateless-usage-out` (critical), **the error shown in game** |
| 09:18:37 → end | e.g. [SkyrimNet.log:180399](logs/2026-12-07-09-21/SkyrimNet.log#L180399) | `no other model in this rotation; nothing was sent`, `NPC … failed to generate a response`. TTS `synthesis 309–312 failed` |

There is no fallback model in the rotation, so every LLM and TTS call stopped.

**DOM side (issue #2):**
- [SkyrimNet_DOM.log:5131](logs/2026-12-07-09-21/SkyrimNet_DOM.log#L5131): the PunishDecision 402 is handled cleanly (it logs a warning).
- [SkyrimNet_DOM.log:6703](logs/2026-12-07-09-21/SkyrimNet_DOM.log#L6703): `no decisions provider set up in SkyrimNet`. That is wrong: SkyrimNet gives the real reason at [SkyrimNet.log:179087](logs/2026-12-07-09-21/SkyrimNet.log#L179087) (`provider 'Fateless': the Fateless allowance is used up`).
- `SKSE_Source/src/Punish/PunishDecision.cpp:122` sets `g_noRoute` on the first `no_decisions_route` answer. Only the load reset (L418) clears it, so the slave judge stays off for the rest of the session even after credit comes back.
- Credit share: about 480 requests in 42 minutes. `dom/slave_misbehaved` made 80, `mood_evaluation` 83, `sexlab/minigame_strategy` 66, dialogue 97, meta 84.

## Changes

- None to code, prompts or `.pex`.
- `KNOWLEDGEBASE.md`: new section "SkyrimNet provider out of credit (2026-12-07)".
- GitHub issue #2 filed. It suggests a back-off instead of the latch, and logging SkyrimNet's error message.

## Not yet tested

- That adding credit mid-session brings SkyrimNet back without a restart. The log does not show whether the slots come back on their own.
- That DOM's judge comes back after a save is loaded. The code says yes (L418).

## Next

1. User: add Fateless credit, or set up a second model in SkyrimNet's rotation as a fallback. Then load a save, which is needed for DOM's punishment judge (issue #2).
2. Optional: fix issue #2 in `PunishDecision.cpp`, then rebuild (`--preset release`) and deploy the DLL.
