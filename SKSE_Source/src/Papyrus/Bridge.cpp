#include "Papyrus/Bridge.h"

#include "Gestures/GestureWatch.h"
#include "Obedience/DomObedience.h"
#include "Punish/PunishDecision.h"

namespace SkyrimNetDOM::Papyrus {
    namespace {
        constexpr std::string_view kScriptName = "SkyrimNet_DOM_Native";

        std::int32_t KindMode(RE::StaticFunctionTag*, RE::BSFixedString a_kind) {
            const auto spec = Obedience::Lookup(a_kind.c_str() ? a_kind.c_str() : "");
            return static_cast<std::int32_t>(spec.mode);
        }

        std::int32_t KindReason(RE::StaticFunctionTag*, RE::BSFixedString a_kind) {
            return Obedience::Lookup(a_kind.c_str() ? a_kind.c_str() : "").reason;
        }

        std::int32_t KindFacet(RE::StaticFunctionTag*, RE::BSFixedString a_kind) {
            return Obedience::Lookup(a_kind.c_str() ? a_kind.c_str() : "").facet;
        }

        std::int32_t KindTraining(RE::StaticFunctionTag*, RE::BSFixedString a_kind) {
            return Obedience::Lookup(a_kind.c_str() ? a_kind.c_str() : "").training;
        }

        void ArmSkip(RE::StaticFunctionTag*, RE::Actor* a_slave, std::int32_t a_ms) {
            const std::uint32_t ms = a_ms > 0 ? static_cast<std::uint32_t>(a_ms) : 4000u;
            Obedience::ArmSkip(a_slave, ms);
        }

        void ArmReacted(RE::StaticFunctionTag*, RE::Actor* a_slave, std::int32_t a_ms) {
            Obedience::ArmReacted(a_slave, a_ms > 0 ? static_cast<std::uint32_t>(a_ms) : 15000u);
        }

        bool JustReacted(RE::StaticFunctionTag*, RE::Actor* a_slave) {
            return Obedience::JustReacted(a_slave);
        }

        bool ShouldSkipEventNarration(RE::StaticFunctionTag*, RE::Actor* a_slave) {
            return Obedience::ShouldSkip(a_slave);
        }

        RE::BSFixedString MakeRefuseNarration(RE::StaticFunctionTag*, RE::BSFixedString a_superior, RE::BSFixedString a_slave, RE::BSFixedString a_action) {
            const char* superior = a_superior.c_str() ? a_superior.c_str() : "";
            const char* slave = a_slave.c_str() ? a_slave.c_str() : "";
            const char* action = a_action.c_str() ? a_action.c_str() : "";
            return RE::BSFixedString{Obedience::MakeRefuse(superior, slave, action).c_str()};
        }

        RE::BSFixedString MakeObeyNarration(RE::StaticFunctionTag*, RE::BSFixedString a_superior, RE::BSFixedString a_slave, RE::BSFixedString a_action) {
            const char* superior = a_superior.c_str() ? a_superior.c_str() : "";
            const char* slave = a_slave.c_str() ? a_slave.c_str() : "";
            const char* action = a_action.c_str() ? a_action.c_str() : "";
            return RE::BSFixedString{Obedience::MakeObey(superior, slave, action).c_str()};
        }

        RE::BSFixedString MakeSexOrderEvent(RE::StaticFunctionTag*, RE::BSFixedString a_superior, RE::BSFixedString a_slave, RE::BSFixedString a_action) {
            const char* superior = a_superior.c_str() ? a_superior.c_str() : "";
            const char* slave = a_slave.c_str() ? a_slave.c_str() : "";
            const char* action = a_action.c_str() ? a_action.c_str() : "";
            return RE::BSFixedString{Obedience::MakeSexOrder(superior, slave, action).c_str()};
        }

        void GestureRegisterEvent(RE::StaticFunctionTag*, RE::BSFixedString a_animEvent, RE::BSFixedString a_key) {
            Gestures::RegisterEvent(a_animEvent.c_str() ? a_animEvent.c_str() : "", a_key.c_str() ? a_key.c_str() : "");
        }

        void GestureRegisterIdle(RE::StaticFunctionTag*, RE::TESIdleForm* a_idle, RE::BSFixedString a_key) {
            Gestures::RegisterIdle(a_idle, a_key.c_str() ? a_key.c_str() : "");
        }

        void GestureClear(RE::StaticFunctionTag*) {
            Gestures::ClearEvents();
        }

        void GestureSetFaction(RE::StaticFunctionTag*, RE::TESFaction* a_faction) {
            Gestures::SetFaction(a_faction);
        }

        void GestureSetEnabled(RE::StaticFunctionTag*, bool a_enabled, std::int32_t a_cooldownMs) {
            Gestures::SetEnabled(a_enabled, a_cooldownMs > 0 ? static_cast<std::uint32_t>(a_cooldownMs) : 0u);
        }

        void GestureSetDebug(RE::StaticFunctionTag*, bool a_debug) {
            Gestures::SetDebug(a_debug);
        }

        void PunishDecisionSetFaction(RE::StaticFunctionTag*, RE::TESFaction* a_faction) {
            PunishDecision::SetFaction(a_faction);
        }

        void PunishDecisionSetEnabled(RE::StaticFunctionTag*, bool a_enabled) {
            PunishDecision::SetEnabled(a_enabled);
        }

        void PunishFollowupSetEnabled(RE::StaticFunctionTag*, bool a_enabled) {
            PunishDecision::SetFollowupEnabled(a_enabled);
        }

        void PunishFollowupArm(RE::StaticFunctionTag*, RE::Actor* a_slave, RE::BSFixedString a_reason,
            RE::Actor* a_superior) {
            PunishDecision::ArmFollowup(a_slave, a_reason.c_str() ? a_reason.c_str() : "", a_superior);
        }

        // Event names an actor's animation graphs accept. Two sources per graph:
        //  - the root behavior's hkbBehaviorGraphStringData::eventNames: only the root file's events (2026-11-27 it said
        //    DoMIdleSeat2 = 0, yet the engine accepted it at 08:13:13);
        //  - BShkbAnimationGraph::projectDBData: unkA0 is the name -> id map the engine reads when it handles an anim
        //    event (so it decides "accepted" vs GestureWatch "REJECTED"), unkD0 lists every event (~2000).
        // An idle FNIS/Nemesis never generated is in neither. CollectGraphs returns false when no graph is loaded.
        struct GraphNames {
            const RE::hkbBehaviorGraphStringData*            root = nullptr;
            const RE::BShkbAnimationGraph::ProjectDBData*    db   = nullptr;
        };

        bool CollectGraphs(RE::Actor* a_actor, std::vector<GraphNames>& a_out) {
            a_out.clear();
            if (!a_actor) {
                return false;
            }
            RE::BSTSmartPointer<RE::BSAnimationGraphManager> manager;
            if (!a_actor->GetAnimationGraphManager(manager) || !manager) {
                return false;
            }
            for (auto& graph : manager->graphs) {
                if (!graph) {
                    continue;
                }
                GraphNames g;
                if (graph->behaviorGraph) {
                    const auto* data = graph->behaviorGraph->data.get();
                    g.root = data ? data->stringData.get() : nullptr;
                }
                g.db = graph->projectDBData;
                if (g.root || g.db) {
                    a_out.push_back(g);
                }
            }
            return !a_out.empty();
        }

        bool Same(const char* a, const char* b) { return a && b && _stricmp(a, b) == 0; }

        bool GraphsHave(const std::vector<GraphNames>& a_graphs, const char* a_name) {
            if (!a_name || !*a_name) {
                return false;
            }
            for (const auto& g : a_graphs) {
                if (g.db) {
                    for (const auto& entry : g.db->unkA0) {
                        if (Same(entry.first, a_name)) {
                            return true;
                        }
                    }
                    for (const char* n : g.db->unkD0) {
                        if (Same(n, a_name)) {
                            return true;
                        }
                    }
                }
                if (g.root) {
                    const auto& names = g.root->eventNames;
                    for (std::int32_t i = 0; i < names.size(); ++i) {
                        if (Same(names[i].c_str(), a_name)) {
                            return true;
                        }
                    }
                }
            }
            return false;
        }

        // Diagnostics: how many names each source holds (proves which table the answers came from).
        void LogGraphSizes(RE::Actor* a_actor, const std::vector<GraphNames>& a_graphs) {
            for (std::size_t i = 0; i < a_graphs.size(); ++i) {
                const auto& g = a_graphs[i];
                SKSE::log::info("HasAnimEvents {:08X} graph {} root={} dbMap={} dbList={}", a_actor->GetFormID(), i,
                    g.root ? g.root->eventNames.size() : -1, g.db ? static_cast<std::int64_t>(g.db->unkA0.size()) : -1,
                    g.db ? static_cast<std::int64_t>(g.db->unkD0.size()) : -1);
            }
        }

        // 1 = known event, 0 = not in the graph, -1 = no graph loaded.
        std::int32_t HasAnimEvent(RE::StaticFunctionTag*, RE::Actor* a_actor, RE::BSFixedString a_name) {
            std::vector<GraphNames> graphs;
            if (!CollectGraphs(a_actor, graphs)) {
                return -1;
            }
            return GraphsHave(graphs, a_name.c_str()) ? 1 : 0;
        }

        std::vector<std::int32_t> HasAnimEvents(RE::StaticFunctionTag*, RE::Actor* a_actor,
            std::vector<RE::BSFixedString> a_names) {
            std::vector<std::int32_t> out(a_names.size(), -1);
            std::vector<GraphNames> graphs;
            if (!CollectGraphs(a_actor, graphs)) {
                return out;
            }
            LogGraphSizes(a_actor, graphs);
            for (std::size_t i = 0; i < a_names.size(); ++i) {
                out[i] = GraphsHave(graphs, a_names[i].c_str()) ? 1 : 0;
            }
            return out;
        }

        // Papyrus line into SkyrimNet_DOM.log (flushed per line; Papyrus.0.log loses its tail when the game is killed).
        void Log(RE::StaticFunctionTag*, RE::BSFixedString a_msg) {
            SKSE::log::info("[papyrus] {}", a_msg.c_str() ? a_msg.c_str() : "");
        }
    }

    bool Register(RE::BSScript::IVirtualMachine* a_vm) {
        if (!a_vm) {
            return false;
        }
        a_vm->RegisterFunction("KindMode", kScriptName, KindMode);
        a_vm->RegisterFunction("KindReason", kScriptName, KindReason);
        a_vm->RegisterFunction("KindFacet", kScriptName, KindFacet);
        a_vm->RegisterFunction("KindTraining", kScriptName, KindTraining);
        a_vm->RegisterFunction("ArmSkip", kScriptName, ArmSkip);
        a_vm->RegisterFunction("ShouldSkipEventNarration", kScriptName, ShouldSkipEventNarration);
        a_vm->RegisterFunction("ArmReacted", kScriptName, ArmReacted);
        a_vm->RegisterFunction("JustReacted", kScriptName, JustReacted);
        a_vm->RegisterFunction("MakeRefuseNarration", kScriptName, MakeRefuseNarration);
        a_vm->RegisterFunction("MakeObeyNarration", kScriptName, MakeObeyNarration);
        a_vm->RegisterFunction("MakeSexOrderEvent", kScriptName, MakeSexOrderEvent);
        a_vm->RegisterFunction("GestureRegisterEvent", kScriptName, GestureRegisterEvent);
        a_vm->RegisterFunction("GestureRegisterIdle", kScriptName, GestureRegisterIdle);
        a_vm->RegisterFunction("GestureClear", kScriptName, GestureClear);
        a_vm->RegisterFunction("GestureSetFaction", kScriptName, GestureSetFaction);
        a_vm->RegisterFunction("GestureSetEnabled", kScriptName, GestureSetEnabled);
        a_vm->RegisterFunction("GestureSetDebug", kScriptName, GestureSetDebug);
        a_vm->RegisterFunction("PunishDecisionSetFaction", kScriptName, PunishDecisionSetFaction);
        a_vm->RegisterFunction("PunishDecisionSetEnabled", kScriptName, PunishDecisionSetEnabled);
        a_vm->RegisterFunction("PunishFollowupSetEnabled", kScriptName, PunishFollowupSetEnabled);
        a_vm->RegisterFunction("PunishFollowupArm", kScriptName, PunishFollowupArm);
        a_vm->RegisterFunction("HasAnimEvent", kScriptName, HasAnimEvent);
        a_vm->RegisterFunction("HasAnimEvents", kScriptName, HasAnimEvents);
        a_vm->RegisterFunction("Log", kScriptName, Log);
        SKSE::log::info("Registered {} Papyrus functions", kScriptName);
        return true;
    }
}
