#pragma once

#include "PCH.h"

#include <cstdint>
#include <string>
#include <string_view>

namespace SkyrimNetDOM::Obedience {
    enum class Mode : std::int32_t {
        Ungated = 0,
        OrderDn = 1,
        SexEvent = 2,
    };

    struct KindSpec {
        std::int32_t reason{18};
        std::int32_t facet{1};
        std::int32_t training{0};
        Mode mode{Mode::OrderDn};
    };

    [[nodiscard]] std::string NormalizeKind(std::string_view a_raw);
    [[nodiscard]] KindSpec Lookup(std::string_view a_kind);

    void ArmSkip(RE::Actor* a_slave, std::uint32_t a_ms = 4000);
    [[nodiscard]] bool ShouldSkip(RE::Actor* a_slave);

    // Echo window after a hotkey/overlay order DN: while armed, decorator dom_slave_just_reacted(actor) is "true", so
    // the DOM YAML actions (eligibility rule) can't repeat what the DN already reported. Separate from ArmSkip, which
    // suppresses DOM's own event narration and stays short.
    void ArmReacted(RE::Actor* a_slave, std::uint32_t a_ms = 15000);
    [[nodiscard]] bool JustReacted(RE::Actor* a_slave);
    // kDataLoaded: register dom_slave_just_reacted with SkyrimNet (PublicAPI v5+).
    void InstallDecorator();

    [[nodiscard]] std::string MakeRefuse(std::string_view a_superior, std::string_view a_slave, std::string_view a_action);
    [[nodiscard]] std::string MakeObey(std::string_view a_superior, std::string_view a_slave, std::string_view a_action);
    [[nodiscard]] std::string MakeSexOrder(std::string_view a_superior, std::string_view a_slave, std::string_view a_action);

    // Clears the skip and the reacted tables.
    void ClearSkipTable();
}
