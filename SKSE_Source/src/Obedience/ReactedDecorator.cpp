#include "Obedience/DomObedience.h"

// SkyrimNet devkit CppAPI (MIT). Its function pointers are inline variables, so a second include is fine.
#include "PublicAPI.h"

namespace SkyrimNetDOM::Obedience {
    void InstallDecorator() {
        static bool installed = false;
        if (installed) {
            return;
        }
        if (!FindFunctions() || !PublicRegisterDecorator) {
            SKSE::log::warn("dom_slave_just_reacted: SkyrimNet PublicAPI v5+ not found; DOM YAML actions that check "
                            "it will not be eligible");
            return;
        }
        if (PublicHasDecorator && PublicHasDecorator("dom_slave_just_reacted")) {
            installed = true;
            return;
        }
        // Thread-safe: JustReacted locks the table. "" for no actor, as the API asks.
        // "1"/"0", not "true"/"false": SkyrimNet compares the returned string against the YAML expectedValue, and a
        // string "false" never equals a YAML bool false (every DOM action went ineligible). YAML uses "< 1".
        const bool ok = PublicRegisterDecorator("dom_slave_just_reacted",
            "1 for a few seconds after a DOM hotkey or overlay order already told the LLM what this slave did, else 0",
            [](RE::Actor* a_actor) -> std::string {
                if (!a_actor) {
                    return "";
                }
                return JustReacted(a_actor) ? "1" : "0";
            });
        installed = ok;
        SKSE::log::info("dom_slave_just_reacted decorator {}", ok ? "registered" : "registration failed");
    }
}
