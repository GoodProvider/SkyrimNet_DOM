#include "Punish/PunishDecision.h"

#include "Obedience/DomObedience.h"

// SkyrimNet devkit CppAPI (MIT). Included once, here: it defines the PublicXxx function pointers.
#include "PublicAPI.h"

#include <nlohmann/json.hpp>

#include <atomic>
#include <chrono>
#include <string>
#include <unordered_map>

namespace SkyrimNetDOM::PunishDecision {
    namespace {
        constexpr const char* kTemplate = "dom/slave_misbehaved";
        constexpr auto kModEventName = "SkyrimNet_DOM_PunishReason"sv;
        constexpr const char* kFollowupTemplate = "dom/slave_punish_response";
        constexpr auto kFollowupEventName = "SkyrimNet_DOM_PunishResponse"sv;
        // After DOMOnPunished, the slave's next spoken line within this window is judged as its reply.
        constexpr double kFollowupWindowSeconds = 30.0;
        constexpr int kMinApiVersion = 12;
        constexpr int kMaxProbabilities = 3;
        // After an accepted reason the same slave is not asked again for this long, so its reaction lines
        // ("I'm sorry, Master") don't stack a second reason for the same act.
        constexpr double kCooldownSeconds = 10.0;
        // After `no_decisions_route` (no provider set up, or its credit ran out) nothing is asked for this long. It can
        // clear up mid-session, and SkyrimNet sends nothing while there is no route, so a retry is free.
        constexpr double kNoRouteBackoffSeconds = 120.0;
        // Spoken lines (originator = speaker); a *...* span inside is the slave's own action narration.
        constexpr const char* kDialogueEvents[] = { "dialogue", "dialogue_npc", "dialogue_background" };
        constexpr const char* kNarrationEvents[] = { "direct_narration" };

        std::atomic<bool> g_installed{ false };
        std::atomic<bool> g_enabled{ true };
        std::atomic<bool> g_followupEnabled{ true };
        std::atomic<RE::TESFaction*> g_faction{ nullptr };

        // Main thread only (task queue and SKSE messages).
        double g_noRouteUntil = 0.0;  // no decisions route: nothing is asked before this; 0 = route fine
        std::uint32_t g_generation = 0;  // bumped by Reset; late answers from an older game are dropped

        struct Pending {
            bool inFlight = false;
            bool dirty = false;  // a newer line arrived while in flight: ask once more with it
            std::string line;
            RE::FormID superior = 0;
        };
        std::unordered_map<RE::FormID, Pending> g_pending;
        std::unordered_map<RE::FormID, double> g_cooldownUntil;

        // Armed by PunishFollowupArm (Papyrus OnPunished); consumed by the slave's next spoken line.
        struct Followup {
            std::string reason;
            RE::FormID superior = 0;
            double expires = 0.0;
        };
        std::unordered_map<RE::FormID, Followup> g_followups;

        double Seconds() {
            using namespace std::chrono;
            static const auto start = steady_clock::now();
            return duration<double>(steady_clock::now() - start).count();
        }

        std::string Trim(const std::string& s) {
            const auto b = s.find_first_not_of(" \t\r\n");
            if (b == std::string::npos) {
                return "";
            }
            return s.substr(b, s.find_last_not_of(" \t\r\n") - b + 1);
        }

        // The event's text: `data` is a JSON object ({"dialogue": "..."}), a JSON string holding one, or raw text.
        std::string EventText(const nlohmann::json& j) {
            const auto it = j.find("data");
            if (it == j.end()) {
                return Trim(j.value("text", std::string{}));
            }
            nlohmann::json data = *it;
            if (data.is_string()) {
                const std::string raw = data.get<std::string>();
                data = nlohmann::json::parse(raw, nullptr, false);
                if (data.is_discarded() || !data.is_object()) {
                    return Trim(raw);
                }
            }
            if (data.is_object()) {
                for (const char* k : { "dialogue", "text", "narration", "content", "line", "message" }) {
                    if (const auto v = data.find(k); v != data.end() && v->is_string()) {
                        if (std::string s = Trim(v->get<std::string>()); !s.empty()) {
                            return s;
                        }
                    }
                }
            }
            return "";
        }

        const char* NameOf(RE::Actor* a) {
            const char* n = a ? a->GetDisplayFullName() : nullptr;
            return (n && n[0]) ? n : "Someone";
        }

        bool IsSlave(RE::Actor* a) {
            auto* faction = g_faction.load();
            return a && faction && a->GetFactionRank(faction, a->IsPlayerRef()) == 1;
        }

        std::uint64_t UuidOf(RE::Actor* a) {
            return (a && PublicFormIDToUUID) ? PublicFormIDToUUID(a->GetFormID()) : 0;
        }

        void Send(RE::FormID slaveId, RE::FormID superiorId, const std::string& line);

        void NoteFailure(RE::FormID slaveId, const std::string& json) {
            std::string code;
            std::string message;
            try {
                const auto j = nlohmann::json::parse(json);
                code = j.value("error", std::string{});
                message = j.value("message", std::string{});
            } catch (...) {
            }
            if (code == "no_decisions_route") {
                // Answers to asks already in flight don't extend the wait or log again.
                if (Seconds() >= g_noRouteUntil) {
                    g_noRouteUntil = Seconds() + kNoRouteBackoffSeconds;
                    SKSE::log::warn("PunishDecision: SkyrimNet has no decisions route ({}); slave lines are not checked "
                                    "for punishment reasons, trying again in {:.0f} s",
                        message.empty() ? json : message, kNoRouteBackoffSeconds);
                }
            } else {
                SKSE::log::warn("PunishDecision: {:08X} failed: {}", slaveId, json);
            }
        }

        // Main thread. A decision was answered: end a back-off.
        void NoteSuccess() {
            if (g_noRouteUntil > 0.0) {
                g_noRouteUntil = 0.0;
                SKSE::log::info("PunishDecision: SkyrimNet decisions are answering again");
            }
        }

        // Main thread. The answer for slaveId arrived (or failed).
        void OnAnswer(std::uint32_t generation, RE::FormID slaveId, RE::FormID superiorId, int success,
            const std::string& answer, const std::string& json) {
            if (generation != g_generation) {
                return;
            }
            Pending& p = g_pending[slaveId];
            p.inFlight = false;

            if (!success) {
                NoteFailure(slaveId, json);
                g_pending.erase(slaveId);
                return;
            }
            NoteSuccess();

            std::string key = answer;
            double confidence = -1.0;
            try {
                const auto& a = nlohmann::json::parse(json).at("answers").at("reason");
                key = a.value("choice", key);
                confidence = a.value("confidence", -1.0);
            } catch (...) {
            }

            auto* slave = RE::TESForm::LookupByID<RE::Actor>(slaveId);
            if (!key.empty() && key != "none" && slave && IsSlave(slave)) {
                std::string reason = key;
                for (auto& c : reason) {
                    if (c == '_') {
                        c = ' ';
                    }
                }
                g_cooldownUntil[slaveId] = Seconds() + kCooldownSeconds;
                p.dirty = false;  // the follow-up would be the slave's reaction to the same act
                SKSE::log::info("PunishDecision: {:08X} {} -> {} (p={:.2f})", slaveId, NameOf(slave), reason, confidence);
                const std::string str = reason + "|" + std::to_string(superiorId);
                SKSE::ModCallbackEvent modEvent{
                    RE::BSFixedString{kModEventName},
                    RE::BSFixedString{str.c_str()},
                    0.0f,
                    slave};
                SKSE::GetModCallbackEventSource()->SendEvent(&modEvent);
            } else {
                SKSE::log::info("PunishDecision: {:08X} {} -> {} (p={:.2f})", slaveId, NameOf(slave),
                    key.empty() ? "-" : key, confidence);
            }

            if (p.dirty) {
                p.dirty = false;
                const std::string next = std::move(p.line);
                const RE::FormID nextSuperior = p.superior;
                Send(slaveId, nextSuperior, next);
            } else {
                g_pending.erase(slaveId);
            }
        }

        // Main thread. One request in flight per slave; a newer line waits for one follow-up.
        void Send(RE::FormID slaveId, RE::FormID superiorId, const std::string& line) {
            auto* slave = RE::TESForm::LookupByID<RE::Actor>(slaveId);
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (!slave || !player || !IsSlave(slave)) {
                g_pending.erase(slaveId);
                return;
            }
            Pending& p = g_pending[slaveId];
            if (p.inFlight) {
                p.dirty = true;
                p.line = line;
                p.superior = superiorId;
                return;
            }

            auto* superior = superiorId ? RE::TESForm::LookupByID<RE::Actor>(superiorId) : nullptr;
            if (!superior || superior == slave || IsSlave(superior)) {
                superior = player;
            }
            const RE::FormID supId = superior->GetFormID();

            nlohmann::json ctx;
            ctx["slave_uuid"] = UuidOf(slave);
            ctx["slave_name"] = NameOf(slave);
            ctx["superior_uuid"] = UuidOf(superior);
            ctx["superior_name"] = NameOf(superior);
            ctx["superior_is_player"] = superior == player;
            ctx["line"] = line;
            const std::string body = ctx.dump(-1, ' ', false, nlohmann::json::error_handler_t::replace);

            p.inFlight = true;
            const std::uint32_t generation = g_generation;
            const bool queued = PublicSendCustomDecisionToLLM(kTemplate, body.c_str(), kMaxProbabilities,
                [generation, slaveId, supId](const char* answer, const char* resultJson, int success) {
                    std::string a = answer ? answer : "";
                    std::string j = resultJson ? resultJson : "";
                    SKSE::GetTaskInterface()->AddTask(
                        [generation, slaveId, supId, success, a = std::move(a), j = std::move(j)]() {
                            OnAnswer(generation, slaveId, supId, success, a, j);
                        });
                });
            if (!queued) {
                SKSE::log::warn("PunishDecision: {:08X} request not queued", slaveId);
                g_pending.erase(slaveId);
                return;
            }
            SKSE::log::info("PunishDecision: ask {:08X} {} (superior {}): {}", slaveId, NameOf(slave), NameOf(superior),
                line);
        }

        // Main thread. The verdict on the slave's reply to a punishment arrived (or failed).
        void OnFollowupAnswer(std::uint32_t generation, RE::FormID slaveId, const std::string& reason,
            RE::FormID superiorId, int success, const std::string& answer, const std::string& json) {
            if (generation != g_generation) {
                return;
            }
            if (!success) {
                NoteFailure(slaveId, json);
                return;
            }
            NoteSuccess();
            std::string key = answer;
            double confidence = -1.0;
            try {
                const auto& a = nlohmann::json::parse(json).at("answers").at("verdict");
                key = a.value("choice", key);
                confidence = a.value("confidence", -1.0);
            } catch (...) {
            }
            auto* slave = RE::TESForm::LookupByID<RE::Actor>(slaveId);
            SKSE::log::info("PunishDecision: {:08X} {} punish_response ({}) -> {} (p={:.2f})", slaveId, NameOf(slave),
                reason, key.empty() ? "-" : key, confidence);
            if ((key != "learned" && key != "defiant") || !slave || !IsSlave(slave)) {
                return;
            }
            // The slave's next reaction lines belong to this verdict, not to a new reason.
            g_cooldownUntil[slaveId] = Seconds() + kCooldownSeconds;
            const std::string str = key + "|" + reason + "|" + std::to_string(superiorId);
            SKSE::ModCallbackEvent modEvent{
                RE::BSFixedString{kFollowupEventName},
                RE::BSFixedString{str.c_str()},
                0.0f,
                slave};
            SKSE::GetModCallbackEventSource()->SendEvent(&modEvent);
        }

        // Main thread. Ask whether `line` (the slave's reply to being punished for `f.reason`) shows it learned.
        void SendFollowup(RE::FormID slaveId, const Followup& f, const std::string& line) {
            auto* slave = RE::TESForm::LookupByID<RE::Actor>(slaveId);
            auto* player = RE::PlayerCharacter::GetSingleton();
            if (!slave || !player) {
                return;
            }
            auto* superior = f.superior ? RE::TESForm::LookupByID<RE::Actor>(f.superior) : nullptr;
            if (!superior || superior == slave) {
                superior = player;
            }
            const RE::FormID supId = superior->GetFormID();

            nlohmann::json ctx;
            ctx["slave_uuid"] = UuidOf(slave);
            ctx["slave_name"] = NameOf(slave);
            ctx["superior_uuid"] = UuidOf(superior);
            ctx["superior_name"] = NameOf(superior);
            ctx["superior_is_player"] = superior == player;
            ctx["reason"] = f.reason;
            ctx["line"] = line;
            const std::string body = ctx.dump(-1, ' ', false, nlohmann::json::error_handler_t::replace);

            const std::uint32_t generation = g_generation;
            const std::string reason = f.reason;
            const bool queued = PublicSendCustomDecisionToLLM(kFollowupTemplate, body.c_str(), kMaxProbabilities,
                [generation, slaveId, supId, reason](const char* answer, const char* resultJson, int success) {
                    std::string a = answer ? answer : "";
                    std::string j = resultJson ? resultJson : "";
                    SKSE::GetTaskInterface()->AddTask(
                        [generation, slaveId, supId, reason, success, a = std::move(a), j = std::move(j)]() {
                            OnFollowupAnswer(generation, slaveId, reason, supId, success, a, j);
                        });
                });
            if (!queued) {
                SKSE::log::warn("PunishDecision: {:08X} punish_response request not queued", slaveId);
                return;
            }
            SKSE::log::info("PunishDecision: punish_response ask {:08X} {} ({}): {}", slaveId, NameOf(slave), f.reason,
                line);
        }

        // Main thread. A line from `slaveId` (dialogue or narration).
        void OnLine(RE::FormID slaveId, RE::FormID targetId, const std::string& line, bool narration) {
            if (line.empty() || Seconds() < g_noRouteUntil) {
                return;
            }
            auto* slave = RE::TESForm::LookupByID<RE::Actor>(slaveId);
            if (!slave || slave->IsPlayerRef() || !IsSlave(slave)) {
                return;
            }
            if (const auto it = g_followups.find(slaveId); it != g_followups.end()) {
                if (!g_followupEnabled.load() || Seconds() >= it->second.expires) {
                    g_followups.erase(it);
                } else if (narration) {
                    // The punishment narration itself (OnPunished originates it from the slave): not a reply.
                    return;
                } else {
                    Followup f = std::move(it->second);
                    g_followups.erase(it);
                    SendFollowup(slaveId, f, line);
                    return;
                }
            }
            if (!g_enabled.load()) {
                return;
            }
            // DOM's own refuse / obey narration already carries its reason.
            if (Obedience::ShouldSkip(slave)) {
                return;
            }
            if (const auto it = g_cooldownUntil.find(slaveId); it != g_cooldownUntil.end()) {
                if (Seconds() < it->second) {
                    return;
                }
                g_cooldownUntil.erase(it);
            }
            Send(slaveId, targetId, line);
        }

        // SkyrimNet ThreadPool: copy what we need, then hop to the main thread. No RE:: calls here.
        void OnEvent(const char* json) {
            if (!json || !(g_enabled.load(std::memory_order_relaxed) ||
                             g_followupEnabled.load(std::memory_order_relaxed))) {
                return;
            }
            RE::FormID id = 0;
            RE::FormID target = 0;
            std::string line;
            bool narration = false;
            try {
                const auto j = nlohmann::json::parse(json);
                narration = j.value("type", std::string{}) == "direct_narration";
                id = j.value("originatingActorFormId", static_cast<RE::FormID>(0));
                target = j.value("targetActorFormId", static_cast<RE::FormID>(0));
                line = EventText(j);
            } catch (...) {
                return;
            }
            if (id == 0 || line.empty()) {
                return;
            }
            SKSE::GetTaskInterface()->AddTask(
                [id, target, narration, line = std::move(line)]() { OnLine(id, target, line, narration); });
        }
    }

    void Install() {
        if (g_installed) {
            return;
        }
        if (!FindFunctions()) {
            SKSE::log::warn("PunishDecision: SkyrimNet PublicAPI not found; slave lines are not checked for "
                            "punishment reasons");
            return;
        }
        const int version = PublicGetVersion ? PublicGetVersion() : 0;
        if (version < kMinApiVersion || !PublicRegisterEventCallback || !PublicSendCustomDecisionToLLM) {
            SKSE::log::warn("PunishDecision: SkyrimNet PublicAPI v{}+ with decisions needed (found v{})",
                kMinApiVersion, version);
            return;
        }
        int registered = 0;
        for (const char* type : kDialogueEvents) {
            registered += PublicRegisterEventCallback(type, OnEvent) != 0 ? 1 : 0;
        }
        for (const char* type : kNarrationEvents) {
            registered += PublicRegisterEventCallback(type, OnEvent) != 0 ? 1 : 0;
        }
        if (registered == 0) {
            SKSE::log::warn("PunishDecision: no SkyrimNet event callbacks registered");
            return;
        }
        g_installed = true;
        SKSE::log::info("PunishDecision: installed (SkyrimNet PublicAPI v{}, {} event types)", version, registered);
    }

    void Reset() {
        ++g_generation;
        g_pending.clear();
        g_cooldownUntil.clear();
        g_followups.clear();
        g_noRouteUntil = 0.0;
    }

    void SetFaction(RE::TESFaction* a_faction) {
        g_faction.store(a_faction);
    }

    void SetEnabled(bool a_enabled) {
        g_enabled.store(a_enabled);
        SKSE::log::info("PunishDecision: {}", a_enabled ? "enabled" : "disabled");
    }

    void SetFollowupEnabled(bool a_enabled) {
        g_followupEnabled.store(a_enabled);
        SKSE::log::info("PunishDecision: punishment follow-up {}", a_enabled ? "enabled" : "disabled");
    }

    // Papyrus VM thread: hop to the main thread, which owns g_followups.
    void ArmFollowup(RE::Actor* a_slave, const std::string& a_reason, RE::Actor* a_superior) {
        if (!a_slave || a_reason.empty() || !g_followupEnabled.load()) {
            return;
        }
        const RE::FormID slaveId = a_slave->GetFormID();
        const RE::FormID superiorId = a_superior ? a_superior->GetFormID() : 0;
        SKSE::GetTaskInterface()->AddTask([slaveId, superiorId, reason = a_reason]() {
            Followup f;
            f.reason = reason;
            f.superior = superiorId;
            f.expires = Seconds() + kFollowupWindowSeconds;
            g_followups[slaveId] = std::move(f);
            auto* slave = RE::TESForm::LookupByID<RE::Actor>(slaveId);
            SKSE::log::info("PunishDecision: punish_response armed {:08X} {} ({})", slaveId, NameOf(slave), reason);
        });
    }
}
