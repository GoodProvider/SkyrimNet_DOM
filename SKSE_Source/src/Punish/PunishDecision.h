#pragma once

#include "PCH.h"

// Punishment reasons from SkyrimNet's decision model (JEV). After each line a slave speaks (dialogue, its *action*
// narration, or a direct narration the slave originates) we ask prompts/decisions/dom/slave_misbehaved whether the
// line implies a punishable act. A reason key other than `none` sends ModEvent "SkyrimNet_DOM_PunishReason"
// (strArg = "<reason token>|<superior FormID, decimal>", sender = slave) from the main thread; Papyrus adds it
// through SkyrimNet_DOM_Actions.AddPunishmentReason. Replaces the old reason-only YAML actions.
namespace SkyrimNetDOM::PunishDecision {
    // kDataLoaded: load SkyrimNet's PublicAPI (v12+) and register the dialogue / narration callbacks.
    void Install();
    // kPreLoadGame / kNewGame: drop in-flight state and the no-provider latch.
    void Reset();

    void SetFaction(RE::TESFaction* a_faction);
    void SetEnabled(bool a_enabled);

    // Punishment follow-up: Papyrus OnPunished (DOMOnPunished) arms a 30 s window; the slave's next spoken line is
    // sent to prompts/decisions/dom/slave_punish_response instead of slave_misbehaved. `learned` / `defiant` send
    // ModEvent "SkyrimNet_DOM_PunishResponse" (strArg = "<verdict>|<punish reason>|<superior FormID>", sender = slave).
    void SetFollowupEnabled(bool a_enabled);
    void ArmFollowup(RE::Actor* a_slave, const std::string& a_reason, RE::Actor* a_superior);
}
