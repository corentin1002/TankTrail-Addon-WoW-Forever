-- TankTrail : page dans les options du jeu (Options > AddOns > TankTrail).
-- Mêmes réglages que les commandes /tt, en cases à cocher et boutons.
-- Tout passe par les fonctions de TankTrail.lua (ns.*), qui gèrent elles-mêmes
-- les restrictions de combat : cette page ne touche jamais au bouton sécurisé.

local ADDON_NAME, ns = ...
local L = ns.L      -- textes dans la langue du client (choisie par TankTrail.lua, chargé avant)

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local BINDING = "CLICK TankTrailButton:LeftButton"

local function Meta(field)
    if type(GetMeta) ~= "function" then return nil end
    local ok, value = pcall(GetMeta, ADDON_NAME, field)
    return ok and value or nil
end

---------------------------------------------------------------------------
-- Petits constructeurs
---------------------------------------------------------------------------

local function Text(parent, anchor, template, text, gap, x)
    local fs = parent:CreateFontString(nil, "ARTWORK", template)
    fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x or 0, -(gap or 8))
    fs:SetPoint("RIGHT", parent, "RIGHT", -16, 0)
    fs:SetJustifyH("LEFT")
    if fs.SetSpacing then fs:SetSpacing(3) end
    fs:SetText(text)
    return fs
end

local function Check(parent, anchor, label, help, onClick, gap)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -(gap or 0))     -- serré : la page est longue
    local fs = cb.Text or cb.text
    if not fs then
        fs = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        fs:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    end
    fs:SetFontObject("GameFontHighlight")
    fs:SetText(label)
    if help then
        local h = cb:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        h:SetPoint("LEFT", fs, "RIGHT", 8, 0)
        h:SetText(help)
    end
    cb:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
    return cb
end

local function Button(parent, text, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

---------------------------------------------------------------------------
-- Page
---------------------------------------------------------------------------

local function BuildPanel()
    local p = CreateFrame("Frame")
    p.name = "TankTrail"
    local ui = {}

    local title = p:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(Meta("Title") or "TankTrail")

    local last = Text(p, title, "GameFontHighlight", L.optVersion:format("|cffffffff" .. (Meta("Version") or "?") .. "|r"))
    local author = Meta("Author")
    if author then last = Text(p, last, "GameFontHighlightSmall", L.optAuthor:format(author), 4) end
    last = Text(p, last, "GameFontHighlight", L.notes, 12)

    -- Cadre
    last = Text(p, last, "GameFontNormal", L.optFrame, 18)
    ui.locked = Check(p, last, L.optLock, L.optLockHelp,
        function(on) ns.SetLocked(on) end)
    ui.test = Check(p, ui.locked, L.optTest, L.optTestHelp,
        function(on) ns.SetTest(on) end)
    ui.portrait = Check(p, ui.test, L.optPortrait, nil,
        function(on) ns.SetPortrait(on) end)
    ui.raid = Check(p, ui.portrait, L.optRaid, L.optRaidHelp,
        function(on) ns.SetRaid(on) end)
    ui.world = Check(p, ui.raid, L.optWorld, L.optWorldHelp,
        function(on) ns.SetWorld(on) end)
    ui.minimap = Check(p, ui.world, L.optMinimap, nil,
        function(on) if ns.SetMinimapShown then ns.SetMinimapShown(on) end end)
    ui.sound = Check(p, ui.minimap, L.optSound, L.optSoundHelp,
        function(on) ns.SetSound(on) end)

    -- Taille du cadre : boutons - / + (pas de 10 %)
    local scaleLabel = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    scaleLabel:SetPoint("TOPLEFT", ui.sound, "BOTTOMLEFT", 4, -10)
    scaleLabel:SetText(L.optScale)
    local function StepScale(step)
        local db = ns.GetDB and ns.GetDB()
        if db then ns.SetScale((db.scale or 1) + step) end
        p.Sync()
    end
    local minus = Button(p, "-", 26, function() StepScale(-0.1) end)
    minus:SetPoint("LEFT", scaleLabel, "RIGHT", 10, 0)
    ui.scale = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    ui.scale:SetPoint("LEFT", minus, "RIGHT", 6, 0)
    ui.scale:SetWidth(50)
    local plus = Button(p, "+", 26, function() StepScale(0.1) end)
    plus:SetPoint("LEFT", ui.scale, "RIGHT", 6, 0)

    local reset = Button(p, L.optReset, 200, function() ns.ResetPosition() end)
    reset:SetPoint("TOPLEFT", scaleLabel, "BOTTOMLEFT", 0, -12)

    -- Tank
    last = Text(p, reset, "GameFontNormal", L.optTank, 18, -4)
    ui.status = Text(p, last, "GameFontHighlightSmall", "", 6)

    local label = p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", ui.status, "BOTTOMLEFT", 0, -12)
    label:SetText(L.optForcedTank)

    local edit = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    edit:SetSize(150, 20)
    edit:SetPoint("LEFT", label, "RIGHT", 12, 0)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(48)
    ui.edit = edit

    local function ApplyEdit()
        ns.SetManualTank(edit:GetText())
        edit:ClearFocus()
        p.Sync()
    end
    edit:SetScript("OnEnterPressed", ApplyEdit)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); p.Sync() end)

    local setBtn = Button(p, L.optForce, 90, ApplyEdit)
    setBtn:SetPoint("LEFT", edit, "RIGHT", 8, 0)
    local targetBtn = Button(p, L.optMyTarget, 100, function() ns.SetManualTank("target"); p.Sync() end)
    targetBtn:SetPoint("LEFT", setBtn, "RIGHT", 6, 0)
    local autoBtn = Button(p, L.optAuto, 110, function() ns.SetManualTank(nil); p.Sync() end)
    autoBtn:SetPoint("LEFT", targetBtn, "RIGHT", 6, 0)

    last = Text(p, label, "GameFontDisableSmall", L.optAutoHelp, 12)

    -- Raccourci
    last = Text(p, last, "GameFontNormal", L.optKeybind, 18)
    ui.binding = Text(p, last, "GameFontHighlightSmall", "", 6)

    -- Commandes
    Text(p, ui.binding, "GameFontHighlightSmall", table.concat({
        "|cffffd100" .. L.optCommands .. "|r",
        "  /tt lock | unlock   /tt tank <" .. L.nameWord .. "> | auto   /tt reset",
        "  /tt raid on | off   /tt portrait on | off   /tt minimap on | off",
        "  /tt world on | off   /tt sound on | off   /tt scale 0.5 - 2",
        "  /tt test   /tt diag   /tt options",
    }, "\n"), 18)

    -- Remet les contrôles en accord avec les réglages (ils changent aussi par /tt).
    function p.Sync()
        local db = ns.GetDB and ns.GetDB()
        if not db then return end
        ui.locked:SetChecked(db.locked)
        ui.test:SetChecked(ns.IsTest())
        ui.portrait:SetChecked(db.portrait)
        ui.raid:SetChecked(db.raid)
        ui.world:SetChecked(db.world)
        ui.minimap:SetChecked(not (ns.IsMinimapShown and not ns.IsMinimapShown()))
        ui.sound:SetChecked(db.sound)
        ui.scale:SetText(ns.ScaleText())
        if not edit:HasFocus() then edit:SetText(db.manualTank or "") end
        ui.status:SetText(L.optCurrentTank:format("|cffffffff" .. ns.TankStatus() .. "|r"))
        local key = GetBindingKey and GetBindingKey(BINDING)
        ui.binding:SetText(key
            and L.optBindingSet:format(L.bindingName, "|cffffffff" .. key .. "|r")
            or  L.optBindingNone:format(L.bindingName))
    end

    p:SetScript("OnShow", p.Sync)
    -- Le tank et le combat changent pendant que la page est ouverte : resynchro légère.
    local t = 0
    p:SetScript("OnUpdate", function(_, dt)
        t = t + dt
        if t >= 0.5 then t = 0; p.Sync() end
    end)

    return p
end

local function Register()
    local panel = BuildPanel()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        -- interface d'options moderne
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        ns.OpenOptions = function()
            if not (Settings.OpenToCategory and category.GetID) then return false end
            return pcall(Settings.OpenToCategory, category:GetID())
        end
    elseif InterfaceOptions_AddCategory then
        -- ancienne interface d'options
        InterfaceOptions_AddCategory(panel)
        ns.OpenOptions = function()
            if not InterfaceOptionsFrame_OpenToCategory then return false end
            InterfaceOptionsFrame_OpenToCategory(panel)
            InterfaceOptionsFrame_OpenToCategory(panel)   -- 2 appels : contournement connu
            return true
        end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    local ok, err = pcall(Register)
    if not ok and ns.Print then ns.Print(L.optionsError:format(tostring(err))) end
end)
