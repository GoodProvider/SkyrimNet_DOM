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
        constexpr int kMinApiVersion = 12;
        constexpr int kMaxProbabilities = 3;
        // After an accepted reason the same slave is not asked again for this long, so its reaction lines
        // ("I'm sorry, Master") don't stack a second reason for the same act.
        constexpr double kCooldownSeconds = 10.0;
        // Spoken lines (originator = speaker); a *...* span inside is the slave's own action narration.
        constexpr const char* kDialogueEvents[] = { "dialogue", "dialogue_npc", "dialogue_background" };
        constexpr const char* kNarrationEvents[] = { "direct_narration" };

        std::atomic<bool> g_installed{ false };
        std::atomic<bool> g_enabled{ true };
        std::atomic<RE::TESFaction*> g_faction{ nullptr };

        // Main thread only (task queue and SKSE messages).
        bool g_noRoute = false;  // no decisions provider: stop asking until the next load
        bool g_noRouteWarned = false;
        std::uint32_t g_generation = 0;  // bumped by Reset; late answers from an older game are dropped

        struct Pending {
            bool inFlight = false;
            bool dirty = false;  // a newer line arrived while in flight: ask once more with it
            std::string line;
            RE::FormID superior = 0;
        };
        std::unordered_map<RE::FormID, Pending> g_pending;
        std::unordered_map<RE::FormID, double> g_cooldownUntil;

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
            try {
                code = nlohmann::json::parse(json).value("error", std::string{});
            } catch (...) {
            }
            if (code == "no_decisions_route") {
                g_noRoute = true;
                if (!g_noRouteWarned) {
                    g_noRouteWarned = true;
                    SKSE::log::warn("PunishDecision: no decisions provider set up in SkyrimNet; slave lines are not "
                                    "checked for punishment reasons");
                }
            } else {
                SKSE::log::warn("PunishDecision: {:08X} failed: {}", slaveId, json);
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

        // Main thread. A line from `slaveId` (dialogue or narration).
        void OnLine(RE::FormID slaveId, RE::FormID targetId, const std::string& line) {
            if (!g_enabled.load() || g_noRoute || line.empty()) {
                return;
            }
            auto* slave = RE::TESForm::LookupByID<RE::Actor>(slaveId);
            if (!slave || slave->IsPlayerRef() || !IsSlave(slave)) {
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
            if (!json || !g_enabled.load(std::memory_order_relaxed)) {
                return;
            }
            RE::FormID id = 0;
            RE::FormID target = 0;
            std::string line;
            try {
                const auto j = nlohmann::json::parse(json);
                id = j.value("originatingActorFormId", static_cast<RE::FormID>(0));
                target = j.value("targetActorFormId", static_cast<RE::FormID>(0));
                line = EventText(j);
            } catch (...) {
                return;
            }
            if (id == 0 || line.empty()) {
                return;
            }
            SKSE::GetTaskInterface()->AddTask([id, target, line = std::move(line)]() { OnLine(id, target, line); });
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
        g_noRoute = false;
        g_noRouteWarned = false;
    }

    void SetFaction(RE::TESFaction* a_faction) {
        g_faction.store(a_faction);
    }

    void SetEnabled(bool a_enabled) {
        g_enabled.store(a_enabled);
        SKSE::log::info("PunishDecision: {}", a_enabled ? "enabled" : "disabled");
    }
}
