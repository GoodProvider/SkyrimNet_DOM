#include "PCH.h"

#include "Gestures/GestureWatch.h"
#include "Obedience/DomObedience.h"
#include "Papyrus/Bridge.h"
#include "Punish/PunishDecision.h"

namespace {
    void OnSKSEMessage(SKSE::MessagingInterface::Message* a_msg) {
        if (!a_msg) {
            return;
        }
        switch (a_msg->type) {
            case SKSE::MessagingInterface::kDataLoaded:
                SkyrimNetDOM::Obedience::InstallDecorator();
                SkyrimNetDOM::PunishDecision::Install();
                break;
            case SKSE::MessagingInterface::kPreLoadGame:
            case SKSE::MessagingInterface::kNewGame:
                SkyrimNetDOM::Obedience::ClearSkipTable();
                SkyrimNetDOM::Gestures::ClearCooldowns();
                SkyrimNetDOM::PunishDecision::Reset();
                break;
            default:
                break;
        }
    }
}

SKSEPluginLoad(const SKSE::LoadInterface* a_skse) {
    SKSE::Init(a_skse);
    spdlog::set_level(spdlog::level::info);
    spdlog::flush_on(spdlog::level::info);  // keep every line when the game is killed (wheel stuck-open repro)

    SKSE::log::info("{} loading", SKSE::PluginDeclaration::GetSingleton()->GetName());

    if (const auto* messaging = SKSE::GetMessagingInterface(); !messaging || !messaging->RegisterListener(OnSKSEMessage)) {
        SKSE::log::error("Failed to register SKSE messaging listener");
        return false;
    }

    if (const auto* papyrus = SKSE::GetPapyrusInterface(); !papyrus || !papyrus->Register(SkyrimNetDOM::Papyrus::Register)) {
        SKSE::log::error("Failed to register Papyrus functions");
        return false;
    }

    SkyrimNetDOM::Gestures::Install();

    SKSE::log::info("{} loaded", SKSE::PluginDeclaration::GetSingleton()->GetName());
    return true;
}
