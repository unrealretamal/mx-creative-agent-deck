-- MXCreativeDeck: Zero-conflict hardware keypad bindings for Logitech MX Creative Keypad.
-- Uses Blizzard's SecureActionButtonTemplate + SetOverrideBindingClick on CTRL-ALT-SHIFT keys
-- (WoW on Windows drops F13-F24 natively, so CTRL-ALT-SHIFT provides 100% native, conflict-free keys).

local ADDON_NAME = ...
local owner = CreateFrame("Frame", "MXCreativeDeckOwner")

local ACTIONS = {
    -- Page 1: Personaje & UI (WoW requires alphabetical modifier order: ALT-CTRL-SHIFT-)
    { key = "ALT-CTRL-SHIFT-1",   name = "MXDeckMount",      label = "Montura",        macro = "/dismount [mounted]\n/run if not IsMounted() and not InCombatLockdown() and C_MountJournal and C_MountJournal.SummonByID then C_MountJournal.SummonByID(0) end" },
    { key = "ALT-CTRL-SHIFT-2",   name = "MXDeckHearth",     label = "Piedra Hogar",   macro = "/use item:6948" },

    -- Page 2: Raid & M+
    { key = "ALT-CTRL-SHIFT-3",   name = "MXDeckReady",      label = "Ready Check",    macro = "/readycheck" },
    { key = "ALT-CTRL-SHIFT-4",   name = "MXDeckPull",       label = "Pull 10s",       macro = "/countdown 10" },
    { key = "ALT-CTRL-SHIFT-5",   name = "MXDeckReload",     label = "Reload UI",      macro = "/reload" },
    { key = "ALT-CTRL-SHIFT-6",   name = "MXDeckSkull",      label = "Obj Calavera",   macro = "/tm 8" },
    { key = "ALT-CTRL-SHIFT-7",   name = "MXDeckCross",      label = "Obj Cruz",       macro = "/tm 7" },
    { key = "ALT-CTRL-SHIFT-8",   name = "MXDeckMoon",       label = "Obj Luna",       macro = "/tm 5" },
    { key = "ALT-CTRL-SHIFT-9",   name = "MXDeckClearTM",    label = "Sin Marca",      macro = "/tm 0" },
    { key = "ALT-CTRL-SHIFT-0",   name = "MXDeckLust",       label = "Hero / BL",      macro = "/cast Bloodlust\n/cast Heroism\n/cast Time Warp\n/cast Fury of the Aspects\n/cast Primal Rage\n/use Thunderous Drums\n/use Timeless Drums" },
    { key = "ALT-CTRL-SHIFT-F11", name = "MXDeckPotion",     label = "Pocion / HS",    macro = "/use item:224464\n/use item:5512\n/use item:211880\n/use item:211879\n/use item:211878\n/use item:13446" },

    -- Page 3: Suelo (World Markers 1-8 + Clear)
    { key = "ALT-CTRL-SHIFT-F1",  name = "MXDeckWM1",        label = "WM1 Azul",       macro = "/wm 1" },
    { key = "ALT-CTRL-SHIFT-F2",  name = "MXDeckWM2",        label = "WM2 Verde",      macro = "/wm 2" },
    { key = "ALT-CTRL-SHIFT-F3",  name = "MXDeckWM3",        label = "WM3 Morado",     macro = "/wm 3" },
    { key = "ALT-CTRL-SHIFT-F5",  name = "MXDeckWM4",        label = "WM4 Rojo",       macro = "/wm 4" },
    { key = "ALT-CTRL-SHIFT-F6",  name = "MXDeckWM5",        label = "WM5 Amarillo",   macro = "/wm 5" },
    { key = "ALT-CTRL-SHIFT-F7",  name = "MXDeckWM6",        label = "WM6 Naranja",    macro = "/wm 6" },
    { key = "ALT-CTRL-SHIFT-F8",  name = "MXDeckWM7",        label = "WM7 Luna",       macro = "/wm 7" },
    { key = "ALT-CTRL-SHIFT-F9",  name = "MXDeckWM8",        label = "WM8 Calavera",   macro = "/wm 8" },
    { key = "ALT-CTRL-SHIFT-F10", name = "MXDeckWMClear",    label = "Limpiar Suelo",  macro = "/cwm all" },
}

local initialized = false
local pendingApply = false

local function ApplyBindings()
    if InCombatLockdown() then
        pendingApply = true
        return
    end

    pendingApply = false
    ClearOverrideBindings(owner)

    for _, act in ipairs(ACTIONS) do
        local btn = _G[act.name]
        if not btn then
            btn = CreateFrame("Button", act.name, UIParent, "SecureActionButtonTemplate")
            btn:RegisterForClicks("AnyDown")
            btn:SetAttribute("type", "macro")
            btn:SetAttribute("macrotext", act.macro)
        end
        SetOverrideBindingClick(owner, false, act.key, act.name, "LeftButton")
    end

    initialized = true
end

owner:RegisterEvent("PLAYER_LOGIN")
owner:RegisterEvent("PLAYER_REGEN_ENABLED")
owner:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        ApplyBindings()
    elseif event == "PLAYER_REGEN_ENABLED" and (pendingApply or not initialized) then
        ApplyBindings()
    end
end)

SLASH_MXCREATIVEDECK1 = "/mxdeck"
SlashCmdList["MXCREATIVEDECK"] = function()
    print("|cffF387A1[MX Creative Deck]|r " .. (initialized and "Activo" or "Pendiente") .. " (" .. #ACTIONS .. " teclas vinculadas):")
    for _, act in ipairs(ACTIONS) do
        print("  |cffF5B74F" .. act.key .. "|r -> " .. act.label)
    end
end
