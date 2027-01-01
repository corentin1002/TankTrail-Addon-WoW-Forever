-- TankTrail : affiche la cible du tank en donjon et la cible en un clic.
--
-- Principe :
--   * TankTrailButton est un bouton sécurisé (SecureUnitButtonTemplate) INVISIBLE
--     qui couvre tout le cadre : type1 = "target", unit = "<tank>target".
--     Un clic gauche (ou le raccourci CLICK TankTrailButton:LeftButton) fait
--     cibler la cible du tank, en combat comme hors combat.
--   * Tout le visuel (fond, bordure, textes, barre) vit dans un cadre enfant NON
--     protégé (`content`) dont la souris est désactivée : on peut le modifier
--     librement en combat (couleurs, textes, alpha) sans toucher au bouton.
--   * Toute action protégée sur le bouton (SetAttribute, Show/Hide, SetPoint,
--     SetSize, RegisterForDrag, StartMoving) passe par ApplySecure() /
--     RestorePosition() / les gestionnaires de glisser, qui vérifient tous
--     InCombatLockdown(). En combat, le changement est mis en attente et
--     appliqué à PLAYER_REGEN_ENABLED.
--
-- WoW Forever (client 1.60, moteur 12.x) : certaines infos sur les ennemis
-- (vie, nom, marqueurs) peuvent être des « valeurs secrètes ». Comparer ou
-- concaténer une valeur secrète provoque une erreur Lua : toute lecture passe
-- donc par Safe(), qui renvoie nil pour une valeur secrète ou une API absente.

local ADDON_NAME, ns = ...      -- ns : table partagée avec Options.lua

-- Langue du client : textes affichés dans ns.L (fichiers Locales\*.lua, chargés avant ce fichier)
ns.SelectLocale()
local L = ns.L

---------------------------------------------------------------------------
-- Constantes et état
---------------------------------------------------------------------------

local WIDTH, HEIGHT = 180, 50
local THROTTLE      = 0.2          -- filet de sécurité OnUpdate (secondes)

local DEFAULT_POS   = { "CENTER", "CENTER", 0, 200 }   -- au-dessus du centre de l'écran

local DEFAULTS = {
    locked     = true,     -- verrouillé par défaut : le clic gauche sert au ciblage
    raid       = false,    -- actif aussi en instance de raid
    world      = false,    -- actif aussi hors instance, quand je suis en groupe
    portrait   = true,     -- portrait du mob (désactivable)
    scale      = 1,        -- taille du cadre (0,5 à 2)
    sound      = false,    -- son quand je tape autre chose que le tank (en combat)
    manualTank = nil,      -- nom du tank forcé par /tt tank <Nom>
    pos        = nil,      -- { point, relPoint, x, y }
}

local SCALE_MIN, SCALE_MAX = 0.5, 2
local SOUND_GAP = 1.5      -- secondes minimum entre deux sons d'alerte
local PREVIEW_TIME = 3     -- mode test : secondes de rouge, puis de vert (aperçu)

local db                       -- TankTrailDB (après ADDON_LOADED)

local S = {
    test      = false,     -- /tt test : cadre affiché hors instance avec ma cible
    active    = false,     -- dans une instance autorisée (party, ou raid si option)
    tank      = nil,       -- jeton d'unité du tank voulu ("party2", "raid5", "player" en test)
    tankSrc   = nil,       -- "role", "mt", "manual", "test"
    selfTank  = false,     -- je suis le tank
    wantShown = false,     -- le cadre doit-il être visible ?
    pending   = false,     -- changement sécurisé en attente de la fin du combat
    applied   = nil,       -- valeur de l'attribut "unit" réellement posée sur le bouton
    appliedUnlocked = nil, -- état « déverrouillé » réellement posé sur le bouton
    appliedShown    = nil, -- visibilité réellement posée sur le bouton
    needPos   = true,      -- position/taille à (ré)appliquer hors combat
    alertOn   = false,     -- alerte rouge affichée (valeur lisible) : pour le son
    lastSound = nil,       -- moment du dernier son d'alerte
    testStart = 0,         -- début du mode test (pour alterner rouge et vert)
    testSound = false,     -- mode test : le son reste à faire entendre une fois
    portraitKey = nil,     -- mob dont le portrait est dessiné (GUID, false si illisible)
    portraitOk  = nil,     -- le dernier dessin du portrait a réussi
    portraitTime = 0,      -- moment du dernier dessin du portrait
    barMode   = "-",       -- état de la barre de vie (pour /tt diag)
}

---------------------------------------------------------------------------
-- Lectures protégées contre les API absentes et les valeurs secrètes
---------------------------------------------------------------------------

local issecret = _G.issecretvalue or function() return false end

local function clean(v)
    if v ~= nil and issecret(v) then return nil end
    return v
end

-- Appelle fn(...) sous pcall ; renvoie jusqu'à 4 valeurs, les secrètes remplacées par nil.
local function Safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then return nil end
    return clean(a), clean(b), clean(c), clean(d)
end

-- Affiche le résultat de fn(unit) dans une FontString. Une valeur secrète peut
-- être passée telle quelle à SetText (le client sait l'afficher) : on essaie,
-- et on se replie sur `fallback` si le client refuse.
local function SetUnitText(fs, fn, unit, fallback)
    if type(fn) == "function" then
        local ok, v = pcall(fn, unit)
        if ok and v ~= nil then
            if not issecret(v) then
                fs:SetText(v)
                return true
            elseif pcall(fs.SetText, fs, v) then
                return true
            end
        end
    end
    fs:SetText(fallback or "")
    return false
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffTankTrail|r : " .. tostring(msg))
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

-- Nom court (sans royaume), en minuscules, ou nil si illisible.
local function ShortName(unit)
    local n = Safe(UnitName, unit)
    if type(n) ~= "string" or n == "" then return nil end
    n = n:match("^[^-]+") or n
    return n:lower()
end

local function ClassColor(unit)
    local _, class = Safe(UnitClass, unit)
    if type(class) ~= "string" then return 1, 0.82, 0 end
    local c = (C_ClassColor and C_ClassColor.GetClassColor and Safe(C_ClassColor.GetClassColor, class))
           or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    if c and c.r then return c.r, c.g, c.b end
    return 1, 0.82, 0
end

local CLASSIF = {
    worldboss = L.classBoss,
    rareelite = L.classRareElite,
    elite     = L.classElite,
    rare      = L.classRare,
}

---------------------------------------------------------------------------
-- Cadre : bouton sécurisé (zone de clic) + visuel non protégé
---------------------------------------------------------------------------

local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil

local BACKDROP = {
    bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

-- Le bouton sécurisé. Il n'a aucun visuel propre : tout est dans `content`.
local btn = CreateFrame("Button", "TankTrailButton", UIParent, "SecureUnitButtonTemplate")
btn:Hide()                                  -- chargement : jamais en verrouillage de combat ici
btn:SetFrameStrata("MEDIUM")
btn:SetClampedToScreen(true)
btn:SetMovable(true)
btn:EnableMouse(true)
-- Haut + bas : selon le CVar ActionButtonUseKeyDown, le modèle sécurisé agit sur
-- l'un ou l'autre ; enregistrer les deux garantit que le clic et le raccourci
-- fonctionnent. (Au pire la cible est posée deux fois : sans effet.)
btn:RegisterForClicks("AnyUp", "AnyDown")

-- Visuel : enfant non protégé, souris désactivée pour ne jamais capter le clic.
local content = CreateFrame("Frame", nil, btn, BACKDROP_TEMPLATE)
content:SetAllPoints(btn)
content:EnableMouse(false)
if content.SetBackdrop then
    content:SetBackdrop(BACKDROP)
    content:SetBackdropColor(0, 0, 0, 0.85)
    content:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
end

-- Surbrillance : deux « portes » (gates) dont l'alpha vaut 0 ou 1.
-- Sur Forever, « ma cible == cible du tank » peut être un booléen SECRET :
-- impossible de le lire dans un if, mais le client sait le convertir en alpha
-- (EvaluateColorValueFromBoolean). L'alpha d'un parent multiplie celui de ses
-- enfants : la porte décide si la bordure est visible, l'animation de l'enfant
-- la fait pulser, sans jamais lire la valeur secrète.
local function Gate(level)
    local g = CreateFrame("Frame", nil, content)
    g:SetAllPoints(content)
    g:SetFrameLevel(content:GetFrameLevel() + level)
    g:EnableMouse(false)
    g:SetAlpha(0)
    return g
end
local redGate, greenGate = Gate(3), Gate(2)

-- Bordure verte (même cible que le tank)
local okBorder = CreateFrame("Frame", nil, greenGate, BACKDROP_TEMPLATE)
okBorder:SetAllPoints(content)
okBorder:EnableMouse(false)
if okBorder.SetBackdrop then
    okBorder:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16 })
    okBorder:SetBackdropBorderColor(0.2, 0.9, 0.2, 1)
end

-- Bordure rouge pulsante (alpha animé), un peu plus large que le cadre.
local alert = CreateFrame("Frame", nil, redGate, BACKDROP_TEMPLATE)
alert:SetPoint("TOPLEFT", -3, 3)
alert:SetPoint("BOTTOMRIGHT", 3, -3)
alert:EnableMouse(false)
if alert.SetBackdrop then
    alert:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16 })
    alert:SetBackdropBorderColor(1, 0.1, 0.1, 1)
end
-- voile rouge léger à l'intérieur, pour que l'alerte se voie même d'un coup d'œil
local alertTint = alert:CreateTexture(nil, "BACKGROUND")
alertTint:SetPoint("TOPLEFT", 6, -6)
alertTint:SetPoint("BOTTOMRIGHT", -6, 6)
alertTint:SetColorTexture(1, 0, 0, 0.18)

local pulse = alert:CreateAnimationGroup()
pulse:SetLooping("BOUNCE")
local fade = pulse:CreateAnimation("Alpha")
fade:SetFromAlpha(1)
fade:SetToAlpha(0.25)
fade:SetDuration(0.6)
if fade.SetSmoothing then fade:SetSmoothing("IN_OUT") end

-- Signe « ≠ » sur le coin du cadre, en plus de la couleur (daltoniens). Il est dans la
-- porte rouge : il apparaît avec l'alerte, même quand la comparaison est secrète.
-- Dessiné avec des traits : le caractère « ≠ » peut manquer dans les polices du jeu.
local sign = CreateFrame("Frame", nil, redGate)
sign:SetSize(18, 18)
sign:SetPoint("CENTER", content, "TOPRIGHT", 1, 1)
sign:SetFrameLevel(redGate:GetFrameLevel() + 3)
sign:EnableMouse(false)
do
    local edge = sign:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(0, 0, 0, 1)
    local fill = sign:CreateTexture(nil, "BORDER")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    fill:SetColorTexture(0.75, 0.05, 0.05, 1)
    for _, y in ipairs({ 2.5, -2.5 }) do
        local dash = sign:CreateTexture(nil, "ARTWORK")
        dash:SetSize(10, 2)
        dash:SetPoint("CENTER", 0, y)
        dash:SetColorTexture(1, 1, 1, 1)
    end
    local slash = sign:CreateLine(nil, "ARTWORK")
    slash:SetColorTexture(1, 1, 1, 1)
    slash:SetThickness(2)
    slash:SetStartPoint("CENTER", sign, -3, -6)
    slash:SetEndPoint("CENTER", sign, 3, 6)
end

-- Portrait (option)
local portrait = content:CreateTexture(nil, "ARTWORK")
portrait:SetSize(36, 36)
portrait:SetPoint("LEFT", 7, 0)
portrait:Hide()

-- Textes
local title = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetJustifyH("LEFT")
title:SetWordWrap(false)

local raidIcon = content:CreateTexture(nil, "OVERLAY")
raidIcon:SetSize(14, 14)
raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
raidIcon:Hide()

local mobName = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
mobName:SetJustifyH("LEFT")
mobName:SetWordWrap(false)

local mobInfo = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
mobInfo:SetJustifyH("RIGHT")

-- Barre de vie (affichée seulement si la vie est lisible)
local bar = CreateFrame("StatusBar", nil, content)
bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
bar:SetStatusBarColor(0.1, 0.8, 0.1)
bar:SetHeight(6)
bar:EnableMouse(false)
bar:SetMinMaxValues(0, 1)
bar:SetValue(1)
bar:Hide()
local barBg = bar:CreateTexture(nil, "BACKGROUND")
barBg:SetAllPoints()
barBg:SetColorTexture(0, 0, 0, 0.6)

-- Note « clic mis à jour après le combat », sous le cadre
local hint = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hint:SetPoint("TOP", content, "BOTTOM", 0, -1)
hint:SetTextColor(1, 0.6, 0.1)
hint:SetText(L.hintNewTank)
hint:Hide()

-- Surcouche jaune du mode déverrouillé
local overlay = CreateFrame("Frame", nil, content)
overlay:SetAllPoints(content)
overlay:SetFrameLevel(content:GetFrameLevel() + 5)
overlay:EnableMouse(false)
local overlayTex = overlay:CreateTexture(nil, "OVERLAY")
overlayTex:SetPoint("TOPLEFT", 4, -4)
overlayTex:SetPoint("BOTTOMRIGHT", -4, 4)
overlayTex:SetColorTexture(1, 0.82, 0, 0.30)
local overlayText = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormal")
overlayText:SetPoint("CENTER")
overlayText:SetText(L.unlockedOverlay)
overlayText:SetTextColor(1, 1, 0.3)
overlay:Hide()

-- Place les textes selon que le portrait est affiché ou non (purement visuel).
local function Layout(withPortrait)
    local left = withPortrait and 48 or 9
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT", left, -7)
    title:SetPoint("RIGHT", -9, 0)
    raidIcon:ClearAllPoints()
    raidIcon:SetPoint("TOPLEFT", left, -21)
    mobInfo:ClearAllPoints()
    mobInfo:SetPoint("TOPRIGHT", -9, -22)
    bar:ClearAllPoints()
    bar:SetPoint("BOTTOMLEFT", left, 7)
    bar:SetPoint("BOTTOMRIGHT", -9, 7)
end
Layout(false)

local function PlaceMobName(withIcon, withPortrait)
    local left = (withPortrait and 48 or 9) + (withIcon and 16 or 0)
    mobName:ClearAllPoints()
    mobName:SetPoint("TOPLEFT", left, -22)
    mobName:SetPoint("RIGHT", mobInfo, "LEFT", -4, 0)
end

---------------------------------------------------------------------------
-- Détection du tank
---------------------------------------------------------------------------

local function GroupUnits()
    local list = {}
    if IsInRaid and IsInRaid() then
        local n = Safe(GetNumGroupMembers) or Safe(GetNumRaidMembers) or 0
        for i = 1, math.min(n, 40) do list[#list + 1] = "raid" .. i end
    else
        list[1] = "player"
        for i = 1, 4 do list[#list + 1] = "party" .. i end
    end
    return list
end

local function IsMe(unit)
    return unit == "player" or Safe(UnitIsUnit, unit, "player") == true
end

-- Renvoie le jeton du tank et la source de détection, ou nil.
-- Ordre : tank forcé (/tt tank <Nom>) > rôle TANK > assignation Main Tank.
-- Le tank forcé passe en premier : sinon /tt tank serait sans effet dans un
-- groupe où le jeu a déjà attribué un rôle (recherche de donjon).
local function DetectTank()
    local units = GroupUnits()

    if db.manualTank then
        local want = db.manualTank:lower()
        for _, u in ipairs(units) do
            if Safe(UnitExists, u) and ShortName(u) == want then
                return (IsMe(u) and "player" or u), "manual"
            end
        end
        -- tank forcé absent du groupe : on continue en automatique
    end

    if UnitGroupRolesAssigned then
        for _, u in ipairs(units) do
            if Safe(UnitExists, u) and Safe(UnitGroupRolesAssigned, u) == "TANK" then
                return (IsMe(u) and "player" or u), "role"
            end
        end
    end

    if GetPartyAssignment then
        for _, u in ipairs(units) do
            if Safe(UnitExists, u) and Safe(GetPartyAssignment, "MAINTANK", u) then
                return (IsMe(u) and "player" or u), "mt"
            end
        end
    end

    return nil
end

-- Mon rôle ("TANK", "HEALER", "DAMAGER") et la fonction du jeu qui l'a donné.
-- Rôle attribué dans le groupe d'abord ; sinon (groupe fait à la main) celui de ma
-- spécialisation, si le client la connaît. nil si aucun des deux n'est lisible.
local function MyRole()
    local role = Safe(UnitGroupRolesAssigned, "player")
    if role == "TANK" or role == "HEALER" or role == "DAMAGER" then
        return role, "UnitGroupRolesAssigned"
    end
    local spec = C_SpecializationInfo
    local getIndex = spec and spec.GetSpecialization or GetSpecialization
    local getInfo  = spec and spec.GetSpecializationInfo or GetSpecializationInfo
    local index = Safe(getIndex)
    if type(index) == "number" and type(getInfo) == "function" then
        local ok, _, _, _, _, specRole = pcall(getInfo, index)      -- le rôle est la 5e valeur
        specRole = ok and clean(specRole) or nil
        if type(specRole) == "string" then return specRole, "GetSpecializationInfo" end
    end
    return nil, "-"
end

-- Jeton de la cible du tank (en test : ma propre cible).
local function TankTargetToken()
    if not S.tank then return nil end
    if S.tank == "player" then return "target" end
    return S.tank .. "target"
end

---------------------------------------------------------------------------
-- Partie PROTÉGÉE : n'est jamais exécutée en combat
---------------------------------------------------------------------------

local function SavePosition()
    local p, _, rp, x, y = btn:GetPoint(1)
    if p then db.pos = { p, rp or p, x or 0, y or 0 } end
end

local function RestorePosition()
    if InCombat() then S.needPos = true; return end        -- [protégé] SetSize/SetPoint
    S.needPos = false
    local pos = (type(db.pos) == "table" and type(db.pos[1]) == "string") and db.pos or DEFAULT_POS
    btn:SetScale(db.scale or 1)                                              -- [protégé]
    btn:SetSize(WIDTH, HEIGHT)
    btn:ClearAllPoints()
    if not pcall(btn.SetPoint, btn, pos[1], UIParent, pos[2], tonumber(pos[3]) or 0, tonumber(pos[4]) or 0) then
        btn:SetPoint(DEFAULT_POS[1], UIParent, DEFAULT_POS[2], DEFAULT_POS[3], DEFAULT_POS[4])
    end
end

-- Pose les attributs sécurisés, l'état du glisser et la visibilité du bouton.
-- En combat : ne fait RIEN de protégé, note seulement s'il reste un changement à
-- appliquer (S.pending), pour n'annoncer « après le combat » que si c'est vrai.
local function ApplySecure()
    local unitAttr = TankTargetToken()
    local unlocked = not db.locked

    if InCombat() then
        S.pending = S.needPos or unitAttr ~= S.applied
            or unlocked ~= S.appliedUnlocked or S.wantShown ~= S.appliedShown
        return
    end
    S.pending = false
    if S.needPos then RestorePosition() end

    btn:SetAttribute("unit", unitAttr)                                       -- [protégé]
    btn:SetAttribute("type1", (unitAttr and not unlocked) and "target" or nil) -- [protégé]
    S.applied = unitAttr
    S.appliedUnlocked = unlocked
    S.appliedShown = S.wantShown

    if unlocked then
        btn:RegisterForDrag("LeftButton")                                     -- [protégé]
    else
        pcall(btn.RegisterForDrag, btn)                                       -- [protégé] aucun bouton
    end

    if S.wantShown then btn:Show() else btn:Hide() end                        -- [protégé]
end

---------------------------------------------------------------------------
-- Partie VISUELLE : autorisée en combat
---------------------------------------------------------------------------

local function SetBorder(r, g, b)
    if content.SetBackdropBorderColor then content:SetBackdropBorderColor(r, g, b, 1) end
end

S.highlight = "?"     -- mode de la dernière surbrillance (pour /tt diag)

-- Son d'alerte (option), au plus un toutes les SOUND_GAP secondes.
local function PlayAlertSound()
    local now = GetTime and GetTime() or 0
    if S.lastSound and now - S.lastSound < SOUND_GAP then return end
    S.lastSound = now
    local kit = SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959
    if PlaySound then pcall(PlaySound, kit, "Master") end
end

-- Valeurs lisibles : on ouvre ou ferme les portes directement.
-- Le son ne joue qu'au passage au rouge, en combat (jamais avec une valeur secrète :
-- on ne sait pas alors si l'alerte est allumée). En mode test, il joue une seule fois.
local function SetAlert(on, green)
    on = on and true or false
    if on and not S.alertOn and db and db.sound then
        if S.test then
            if S.testSound then S.testSound = false; PlayAlertSound() end
        elseif InCombat() then
            PlayAlertSound()
        end
    end
    S.alertOn = on
    redGate:SetAlpha(on and 1 or 0)
    greenGate:SetAlpha(green and 1 or 0)
    if on then
        if not pulse:IsPlaying() then pulse:Play() end
    elseif pulse:IsPlaying() then
        pulse:Stop()
    end
end

-- Ouvre une porte selon un booléen secret, sans le lire. Renvoie true si le client l'accepte.
local EvalBool = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean
local function GateFromSecret(gate, bool, whenTrue, whenFalse)
    if gate.SetAlphaFromBoolean and pcall(gate.SetAlphaFromBoolean, gate, bool, whenTrue, whenFalse) then
        return true
    end
    if type(EvalBool) == "function" then
        local ok, a = pcall(EvalBool, bool, whenTrue, whenFalse)
        if ok and pcall(gate.SetAlpha, gate, a) then return true end
    end
    return false
end

-- Oublie le portrait dessiné : il sera redessiné au prochain affichage.
local function ResetPortrait()
    S.portraitKey, S.portraitOk = nil, nil
end

-- Dessine le portrait de `unit` seulement si le mob a changé (GUID lisible),
-- sinon au plus une fois par seconde. Renvoie true si le portrait est affichable.
local function DrawPortrait(unit)
    local guid = Safe(UnitGUID, unit)
    local key = (type(guid) == "string") and guid or false
    local now = GetTime and GetTime() or 0
    if S.portraitOk ~= nil and key == S.portraitKey
       and (key or now - S.portraitTime < 1) then
        return S.portraitOk
    end
    S.portraitOk = pcall(SetPortraitTexture, portrait, unit) and true or false
    S.portraitKey, S.portraitTime = key, now
    return S.portraitOk
end

-- Barre de vie. La vie peut être secrète : on la donne alors telle quelle à la
-- barre (comme le nom à SetText) ; le client sait souvent l'afficher.
local function UpdateBar(unit)
    local okH, hp = pcall(UnitHealth, unit)
    local okM, mx = pcall(UnitHealthMax, unit)
    local shown = false
    if okH and okM and hp ~= nil and mx ~= nil then
        if not issecret(hp) and not issecret(mx) then
            if type(hp) == "number" and type(mx) == "number" and mx > 0 then
                bar:SetMinMaxValues(0, mx)
                bar:SetValue(hp)
                shown = true
            end
            S.barMode = shown and L.hlReadable or L.barHidden
        else
            shown = pcall(bar.SetMinMaxValues, bar, 0, mx) and pcall(bar.SetValue, bar, hp) and true or false
            S.barMode = shown and L.hlSecretOk or L.hlSecretKo
        end
    else
        S.barMode = L.barHidden
    end
    bar:SetShown(shown)
end

local function ClearMob()
    raidIcon:Hide()
    portrait:Hide()
    ResetPortrait()
    bar:Hide()
    S.barMode = "-"
    mobInfo:SetText("")
    Layout(false)
    PlaceMobName(false, false)
end

local function Refresh()
    if not db then return end

    -- En combat on ne peut pas cacher/montrer le bouton : on joue sur l'alpha du visuel.
    if not S.wantShown then
        SetAlert(false)
        content:SetAlpha(0)
        return
    end
    content:SetAlpha(1)

    overlay:SetShown(not db.locked)
    hint:SetShown(S.applied ~= TankTargetToken())

    -- Pas de tank (ou hors instance en mode déverrouillé)
    if not S.tank then
        ClearMob()
        SetAlert(false)
        SetBorder(0.5, 0.5, 0.5)
        title:SetTextColor(0.6, 0.6, 0.6)
        if S.active then
            title:SetText(L.noTank)
            mobName:SetText(L.noTankHelp)
        else
            title:SetText("TankTrail")
            mobName:SetText(L.outOfDungeon)
        end
        mobName:SetTextColor(0.6, 0.6, 0.6)
        content:SetAlpha(0.7)
        return
    end

    -- Titre : nom du tank coloré par classe
    if S.test then
        title:SetText(L.testTitle)
        title:SetTextColor(1, 0.82, 0)
    else
        SetUnitText(title, UnitName, S.tank, L.tankFallback)
        title:SetTextColor(ClassColor(S.tank))
    end

    local tt = TankTargetToken()
    -- Existence secrète : on suppose que la cible existe (le nom affichera « ? » sinon).
    local okEx, exists = pcall(UnitExists, tt)
    if not (okEx and (issecret(exists) or exists)) then
        -- Le tank n'a pas de cible : cadre grisé
        ClearMob()
        SetAlert(false)
        SetBorder(0.5, 0.5, 0.5)
        mobName:SetText(L.noTarget)
        mobName:SetTextColor(0.6, 0.6, 0.6)
        content:SetAlpha(0.6)
        return
    end

    -- Portrait (option)
    local showPortrait = false
    if db.portrait and SetPortraitTexture then
        showPortrait = DrawPortrait(tt)
    end
    portrait:SetShown(showPortrait)
    Layout(showPortrait)

    -- Marqueur de raid (caché si illisible)
    local idx = Safe(GetRaidTargetIndex, tt)
    local showIcon = false
    if type(idx) == "number" and idx >= 1 and idx <= 8 then
        if SetRaidTargetIconTexture then
            showIcon = pcall(SetRaidTargetIconTexture, raidIcon, idx) and true or false
        else
            local col, row = (idx - 1) % 4, math.floor((idx - 1) / 4)
            raidIcon:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4)
            showIcon = true
        end
    end
    raidIcon:SetShown(showIcon)

    -- Niveau et classification
    local lvl = Safe(UnitLevel, tt)
    local cls = CLASSIF[Safe(UnitClassification, tt) or ""]
    local lvlText = (type(lvl) == "number") and ((lvl < 0) and "??" or tostring(lvl)) or ""
    if cls then lvlText = (lvlText ~= "" and (lvlText .. " ") or "") .. cls end
    mobInfo:SetText(lvlText)
    PlaceMobName(showIcon, showPortrait)

    -- Nom du mob (peut être secret : affiché tel quel si le client l'autorise)
    SetUnitText(mobName, UnitName, tt, "?")
    if Safe(UnitIsDead, tt) then
        mobName:SetTextColor(0.6, 0.6, 0.6)
    else
        mobName:SetTextColor(1, 1, 1)
    end

    -- Vie
    UpdateBar(tt)

    -- Surbrillance : ma cible == cible du tank ?
    SetBorder(0.6, 0.6, 0.6)            -- bordure de base ; rouge/vert viennent des portes

    -- Mode test : la cible du tank est la mienne, toujours identique. On alterne donc
    -- rouge et vert, pour voir à quoi ressemble l'alerte.
    if S.test then
        S.highlight = L.hlTest
        local red = math.floor((GetTime() - S.testStart) / PREVIEW_TIME) % 2 == 0
        SetAlert(red, not red)
        return
    end

    -- Pas d'alerte (cadre neutre), seulement quand c'est lisible avec certitude, si :
    --   * je n'ai aucune cible (je ne tape rien) ;
    --   * le tank vise un allié, ou un mob déjà mort (rien à attaquer) ;
    --   * je suis soigneur et je cible un allié (je soigne). Un autre rôle garde l'alerte.
    local okMine, mine = pcall(UnitExists, "target")
    local neutral
    if okMine and not issecret(mine) and not mine then
        neutral = L.hlNoTarget
    elseif Safe(UnitCanAttack, "player", tt) == false then
        neutral = L.hlFriendly
    elseif Safe(UnitIsDead, tt) then
        neutral = L.hlDead
    elseif Safe(UnitCanAttack, "player", "target") == false and MyRole() == "HEALER" then
        neutral = L.hlHealer
    end
    if neutral then
        S.highlight = neutral
        SetAlert(false, false)
        return
    end

    local okSame, same = pcall(UnitIsUnit, "target", tt)
    if not okSame then
        S.highlight = L.hlError
        SetAlert(false, false)
    elseif not issecret(same) then
        S.highlight = L.hlReadable
        SetAlert(not same, same and true or false)
    else
        -- Booléen secret : true = même cible -> vert ; false -> rouge pulsant.
        S.alertOn = false                -- état inconnu : pas de son possible
        local okR = GateFromSecret(redGate, same, 0, 1)
        local okG = GateFromSecret(greenGate, same, 1, 0)
        if okR then
            S.highlight = L.hlSecretOk
            if not pulse:IsPlaying() then pulse:Play() end   -- invisible si la porte est fermée
        else
            S.highlight = L.hlSecretKo
            SetAlert(false, false)
        end
        if not okG then greenGate:SetAlpha(0) end
    end
end

---------------------------------------------------------------------------
-- Évaluation globale (instance, tank, visibilité)
---------------------------------------------------------------------------

-- L'addon doit-il fonctionner ici ? Donjon : toujours. Raid : option `raid`.
-- Hors instance : option `world`, en groupe (groupe de raid : il faut aussi `raid`).
local function IsActiveHere()
    local inInst, itype = Safe(IsInInstance)
    if inInst then
        return itype == "party" or (db.raid and itype == "raid") or false
    end
    if not (db.world and Safe(IsInGroup)) then return false end
    return db.raid or not Safe(IsInRaid)
end

local function Evaluate()
    if not db then return end

    S.active = IsActiveHere()

    local unit, src
    if S.test then
        unit, src = "player", "test"
    elseif S.active then
        unit, src = DetectTank()
    end

    S.selfTank = (not S.test) and unit == "player"
    S.tank     = (not S.selfTank) and unit or nil
    S.tankSrc  = src

    S.wantShown = S.test
        or (S.active and not S.selfTank)
        or (not db.locked)                 -- déverrouillé : visible pour être placé
        or false

    ApplySecure()   -- ne fait rien de protégé en combat (mise en attente)
    Refresh()
end

---------------------------------------------------------------------------
-- Verrouillage / glisser
---------------------------------------------------------------------------

local function SetLocked(locked, silent)
    if not locked and InCombat() then
        Print(L.cantUnlockCombat)
        return
    end
    if locked and not InCombat() then
        btn:StopMovingOrSizing()                                   -- [protégé] hors combat seulement
        if not db.locked then SavePosition() end
    end
    db.locked = locked and true or false
    Evaluate()
    if not silent then
        Print(db.locked and L.locked or L.unlocked)
    end
end

btn:SetScript("OnDragStart", function(self)
    if db and not db.locked and not InCombat() then self:StartMoving() end   -- [protégé] hors combat
end)

btn:SetScript("OnDragStop", function(self)
    if InCombat() then return end
    self:StopMovingOrSizing()                                                 -- [protégé] hors combat
    if self.SetUserPlaced then pcall(self.SetUserPlaced, self, false) end    -- notre sauvegarde fait foi
    SavePosition()
end)

local function ResetPosition()
    db.pos = nil
    S.needPos = true
    if InCombat() then
        Print(L.resetAfterCombat)
    else
        RestorePosition()
        Print(L.resetDone)
    end
end

---------------------------------------------------------------------------
-- Menu clic droit (hors combat)
---------------------------------------------------------------------------

local menuFrame
local function OpenMenu(owner)
    if InCombat() then return end
    local items = {
        { text = L.menuLock,     func = function() SetLocked(true) end },
        { text = L.menuUnlock,   func = function() SetLocked(false) end },
        { text = L.menuReset,    func = ResetPosition },
    }

    if MenuUtil and MenuUtil.CreateContextMenu then
        local ok = pcall(MenuUtil.CreateContextMenu, owner, function(_, root)
            root:CreateTitle("TankTrail")
            for _, it in ipairs(items) do root:CreateButton(it.text, it.func) end
        end)
        if ok then return end
    end

    if UIDropDownMenu_Initialize and ToggleDropDownMenu and UIDropDownMenu_AddButton then
        menuFrame = menuFrame or CreateFrame("Frame", "TankTrailMenu", UIParent, "UIDropDownMenuTemplate")
        local ok = pcall(function()
            UIDropDownMenu_Initialize(menuFrame, function()
                local info = { text = "TankTrail", isTitle = true, notCheckable = true }
                UIDropDownMenu_AddButton(info)
                for _, it in ipairs(items) do
                    UIDropDownMenu_AddButton({ text = it.text, func = it.func, notCheckable = true })
                end
            end, "MENU")
            ToggleDropDownMenu(1, nil, menuFrame, "cursor", 0, 0)
        end)
        if ok then return end
    end

    Print(L.menuUnavailable)
end

-- Exécuté APRÈS le gestionnaire sécurisé. Pas d'attribut type2 : le clic droit
-- ne fait rien de sécurisé, on ouvre seulement le menu (au relâchement).
btn:HookScript("OnClick", function(self, button, down)
    if button == "RightButton" and not down then OpenMenu(self) end
end)

---------------------------------------------------------------------------
-- Diagnostic : ce que le client Forever renvoie réellement
---------------------------------------------------------------------------

local function Describe(fn, ...)
    if type(fn) ~= "function" then return "|cffff6666" .. L.apiMissing .. "|r" end
    local ok, v = pcall(fn, ...)
    if not ok then return "|cffff6666" .. L.errorWord .. "|r " .. tostring(v) end
    if v ~= nil and issecret(v) then return "|cffffaa00" .. L.secret .. "|r" end
    return tostring(v)
end

local function Has(x) return x and L.present or L.absent end

-- Les noms de fonctions du jeu restent en anglais : ce sont des noms techniques.
local function Diag()
    local tt = TankTargetToken() or "target"
    Print(L.diagHeader:format(tostring(S.tank), tostring(S.tankSrc), tt, tostring(InCombat()), tostring(S.pending)))
    Print("issecretvalue : " .. Has(_G.issecretvalue))
    Print("UnitGroupRolesAssigned(player) : " .. Describe(UnitGroupRolesAssigned, "player"))
    Print("GetPartyAssignment : " .. Has(GetPartyAssignment))
    Print("MenuUtil.CreateContextMenu : " .. Has(MenuUtil and MenuUtil.CreateContextMenu))
    Print("UnitName : " .. Describe(UnitName, tt))
    Print("UnitHealth : " .. Describe(UnitHealth, tt))
    Print("UnitHealthMax : " .. Describe(UnitHealthMax, tt))
    Print("GetRaidTargetIndex : " .. Describe(GetRaidTargetIndex, tt))
    Print("UnitIsUnit(target, " .. tt .. ") : " .. Describe(UnitIsUnit, "target", tt))
    Print("UnitExists(" .. tt .. ") : " .. Describe(UnitExists, tt))
    Print("C_CurveUtil.EvaluateColorValueFromBoolean : " .. Has(type(EvalBool) == "function") ..
          ", SetAlphaFromBoolean : " .. Has(redGate.SetAlphaFromBoolean))
    Print(L.diagHighlight:format(tostring(S.highlight)))
    local role, roleSrc = MyRole()
    Print(L.diagRole:format(tostring(role), roleSrc))
    Print(L.diagBar:format(tostring(S.barMode)))
    Print(L.diagButton:format(tostring(btn:GetAttribute("unit")), tostring(btn:GetAttribute("type1"))))
end

---------------------------------------------------------------------------
-- Commandes
---------------------------------------------------------------------------

local function Help()
    Print(L.helpTitle)
    -- lignes 4, 5, 9, 10, 11 et 12 : état actuel du raid, du portrait, du bouton de la
    -- minimap, de la taille, du son et du hors donjon (mots des commandes : on / off)
    local minimapOn = not (ns.IsMinimapShown and not ns.IsMinimapShown())
    local state = { [4] = db.raid and "on" or "off", [5] = db.portrait and "on" or "off",
                    [9] = minimapOn and "on" or "off", [10] = ns.ScaleText(),
                    [11] = db.sound and "on" or "off", [12] = db.world and "on" or "off" }
    for i, line in ipairs(L.help) do
        Print(state[i] and line:format(state[i]) or line)
    end
end

-- Réglages partagés entre les commandes et la page d'options (Options.lua).

-- name : nom d'un joueur, "target" pour ma cible actuelle, nil pour l'automatique.
-- Renvoie true si le réglage a été pris en compte.
function ns.SetManualTank(name)
    if name == nil then
        db.manualTank = nil
        Print(L.autoTank)
    elseif name == "target" then
        local n = Safe(UnitIsPlayer, "target") and ShortName("target")
        if not n then
            Print(L.targetFirst)
            return false
        end
        db.manualTank = Safe(UnitName, "target")
        Print(L.forcedTank:format(tostring(db.manualTank)))
    else
        name = name:match("^%s*(.-)%s*$")
        if name == "" then return ns.SetManualTank(nil) end
        db.manualTank = name:match("^[^-]+") or name
        Print(L.forcedTank:format(db.manualTank))
    end
    Evaluate()
    if S.pending then Print(L.clickAfterCombat) end
    return true
end

---------------------------------------------------------------------------
-- Clic droit sur le portrait d'un joueur du groupe (cadres de groupe, de
-- raid, de cible, de focalisation) : entrée « TankTrail : définir comme tank ».
-- Méthode officielle Menu.ModifyMenu (celle qu'utilise aussi RaiderIO sur Forever).
---------------------------------------------------------------------------

local UNIT_MENUS = { "PARTY", "RAID_PLAYER", "RAID", "PLAYER", "TARGET", "FOCUS" }

-- Nom du joueur visé par le menu, seulement si c'est un autre membre du groupe.
local function MenuUnitName(contextData)
    local unit = type(contextData) == "table" and clean(contextData.unit)
    if type(unit) ~= "string" or IsMe(unit) then return nil end
    if not Safe(UnitIsPlayer, unit) then return nil end
    if not (Safe(UnitInParty, unit) or Safe(UnitInRaid, unit)) then return nil end
    local n = Safe(UnitName, unit)
    if type(n) ~= "string" or n == "" then return nil end
    return n
end

local function OnUnitMenu(_, root, contextData)
    if not db or not root then return end
    local name = MenuUnitName(contextData)
    if not name then return end
    root:CreateDivider()
    if db.manualTank and db.manualTank:lower() == name:lower() then
        root:CreateButton(L.menuUnforce, function() ns.SetManualTank(nil) end)
    else
        root:CreateButton(L.menuForce, function() ns.SetManualTank(name) end)
    end
end

local unitMenusHooked = false
local function HookUnitMenus()
    if unitMenusHooked then return end
    unitMenusHooked = true
    for _, which in ipairs(UNIT_MENUS) do
        pcall(Menu.ModifyMenu, "MENU_UNIT_" .. which, function(...) pcall(OnUnitMenu, ...) end)
    end
end

if Menu and Menu.ModifyMenu then
    -- Comme RaiderIO : on attend que le jeu ait ouvert un premier menu lui-même
    -- avant de modifier les menus, pour ne pas souiller (taint) leur initialisation.
    local mgr = Menu.GetManager and Menu.GetManager()
    if mgr and mgr.OpenMenu then
        hooksecurefunc(mgr, "OpenMenu", HookUnitMenus)
        if mgr.OpenContextMenu then hooksecurefunc(mgr, "OpenContextMenu", HookUnitMenus) end
    else
        HookUnitMenus()
    end
end

function ns.SetRaid(on)
    db.raid = on and true or false
    Print(L.raidState:format(db.raid and L.enabled or L.disabled))
    Evaluate()
end

function ns.SetWorld(on)
    db.world = on and true or false
    Print(L.worldState:format(db.world and L.enabled or L.disabled))
    Evaluate()
end

function ns.SetPortrait(on)
    db.portrait = on and true or false
    ResetPortrait()
    Print(L.portraitState:format(db.portrait and L.enabled or L.disabled))
    Refresh()
end

function ns.SetSound(on)
    db.sound = on and true or false
    Print(L.soundState:format(db.sound and L.enabled or L.disabled))
    if db.sound then              -- on le fait entendre tout de suite
        S.testSound = false
        PlayAlertSound()
    end
end

-- Taille du cadre en pourcentage, pour l'affichage (« 100 % »).
function ns.ScaleText()
    return ("%d %%"):format(math.floor((db and db.scale or 1) * 100 + 0.5))
end

-- v : 0,5 à 2 (ou 50 à 200, en pourcentage). Le centre du cadre ne bouge pas :
-- la position enregistrée est exprimée à l'échelle du cadre, on la convertit.
function ns.SetScale(v)
    v = tonumber(v)
    if not v then Print(L.scaleUsage); return false end
    if v > 3 then v = v / 100 end
    v = math.floor(v * 20 + 0.5) / 20                     -- pas de 5 %
    v = math.max(SCALE_MIN, math.min(SCALE_MAX, v))
    local old = db.scale or 1
    if v ~= old then
        local pos = (type(db.pos) == "table" and type(db.pos[1]) == "string") and db.pos or DEFAULT_POS
        db.pos = { pos[1], pos[2], (tonumber(pos[3]) or 0) * old / v, (tonumber(pos[4]) or 0) * old / v }
        db.scale = v
        S.needPos = true
        ApplySecure()          -- en combat : appliqué à la fin du combat
    end
    Print(L.scaleState:format(ns.ScaleText()))
    if S.pending then Print(L.appliedAfterCombat) end
    return true
end

function ns.SetTest(on)
    S.test = on and true or false
    S.testStart = GetTime()       -- l'aperçu commence par le rouge
    S.testSound = S.test
    S.alertOn = false
    Print(S.test and L.testOn or L.testOff)
    Evaluate()
    if S.pending then Print(L.appliedAfterCombat) end
end

ns.SetLocked     = SetLocked
ns.ResetPosition = ResetPosition
ns.Print         = Print
ns.IsTest        = function() return S.test end
ns.GetDB         = function() return db end
ns.TankStatus    = function()
    -- texte d'état lisible pour la page d'options
    if S.test then return L.statusTest end
    if not S.active then return L.statusInactive end
    if S.selfTank then return L.statusSelf end
    if not S.tank then return L.statusNone end
    local n = Safe(UnitName, S.tank)
    local src = ({ manual = L.srcManual, role = L.srcRole, mt = L.srcMT })[S.tankSrc] or "?"
    return (type(n) == "string" and n or S.tank) .. " (" .. src .. ")"
end

-- Commandes « on | off ». Sans on ni off : affiche l'état actuel, sans rien changer.
-- word : mot de la commande ; set : fonction du réglage ; text : texte d'état ; isOn : état actuel.
local function OnOff(word, rest, set, text, isOn)
    rest = rest:lower()
    if rest == "on" or rest == "off" then
        set(rest == "on")
    else
        Print(text:format(isOn and L.enabled or L.disabled) .. "  (/tt " .. word .. " on | off)")
    end
end

SLASH_TANKTRAIL1 = "/tt"
SLASH_TANKTRAIL2 = "/tanktrail"
SlashCmdList.TANKTRAIL = function(msg)
    if not db then return end
    msg = (msg or ""):match("^%s*(.-)%s*$")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()

    if cmd == "lock" then
        SetLocked(true)
    elseif cmd == "unlock" then
        SetLocked(false)
    elseif cmd == "reset" then
        ResetPosition()
    elseif cmd == "tank" then
        if rest:lower() == "auto" then
            ns.SetManualTank(nil)
        elseif rest ~= "" then
            ns.SetManualTank(rest)
        else
            ns.SetManualTank("target")
        end
    elseif cmd == "raid" then
        OnOff(cmd, rest, ns.SetRaid, L.raidState, db.raid)
    elseif cmd == "world" then
        OnOff(cmd, rest, ns.SetWorld, L.worldState, db.world)
    elseif cmd == "portrait" then
        OnOff(cmd, rest, ns.SetPortrait, L.portraitState, db.portrait)
    elseif cmd == "scale" then
        if rest == "" then
            Print(L.scaleState:format(ns.ScaleText()))
            Print(L.scaleUsage)
        else
            ns.SetScale((rest:gsub(",", ".")))
        end
    elseif cmd == "sound" then
        OnOff(cmd, rest, ns.SetSound, L.soundState, db.sound)
    elseif cmd == "minimap" then
        if ns.SetMinimapShown then
            OnOff(cmd, rest, ns.SetMinimapShown, L.minimapState, ns.IsMinimapShown())
        end
    elseif cmd == "test" then
        ns.SetTest(not S.test)
    elseif cmd == "diag" then
        Diag()
    elseif cmd == "options" or cmd == "config" then
        if not (ns.OpenOptions and ns.OpenOptions()) then Print(L.optionsUnavailable) end
    else
        Help()
    end
end

-- Libellés du raccourci (Échap > Raccourcis > AddOns)
BINDING_HEADER_TANKTRAIL = "TankTrail"
_G["BINDING_NAME_CLICK TankTrailButton:LeftButton"] = L.bindingName

---------------------------------------------------------------------------
-- Événements
---------------------------------------------------------------------------

local ev = CreateFrame("Frame")

local function LoadDB()
    if type(TankTrailDB) ~= "table" then TankTrailDB = {} end
    db = TankTrailDB
    for k, v in pairs(DEFAULTS) do
        if db[k] == nil and v ~= nil then db[k] = v end
    end
    if type(db.locked) ~= "boolean" then db.locked = true end
    if type(db.raid) ~= "boolean" then db.raid = false end
    if type(db.world) ~= "boolean" then db.world = false end
    if type(db.portrait) ~= "boolean" then db.portrait = true end
    if type(db.sound) ~= "boolean" then db.sound = false end
    db.scale = tonumber(db.scale) or 1
    if db.scale < SCALE_MIN or db.scale > SCALE_MAX then db.scale = 1 end
    -- v2 : le portrait passe activé par défaut (les anciennes sauvegardes avaient false)
    if (tonumber(db.version) or 1) < 2 then
        db.portrait = true
        db.version = 2
    end
    if db.manualTank ~= nil and type(db.manualTank) ~= "string" then db.manualTank = nil end
    if db.pos ~= nil and (type(db.pos) ~= "table" or type(db.pos[1]) ~= "string") then db.pos = nil end
end

local handlers = {}

function handlers.ADDON_LOADED(name)
    if name ~= ADDON_NAME then return end
    LoadDB()
    ev:UnregisterEvent("ADDON_LOADED")
    Evaluate()
end

handlers.PLAYER_ENTERING_WORLD  = Evaluate
handlers.ZONE_CHANGED_NEW_AREA  = Evaluate
handlers.GROUP_ROSTER_UPDATE    = Evaluate
handlers.PLAYER_ROLES_ASSIGNED  = Evaluate
handlers.PARTY_MEMBERS_CHANGED  = Evaluate     -- anciens clients
handlers.RAID_ROSTER_UPDATE     = Evaluate     -- anciens clients
handlers.RAID_TARGET_UPDATE     = Refresh

function handlers.PLAYER_TARGET_CHANGED()
    if S.test then ResetPortrait() end      -- en test, la cible du tank est la mienne
    Refresh()
end

function handlers.UNIT_TARGET(unit)
    if unit == S.tank then ResetPortrait() end
    if unit == S.tank or unit == "player" then Refresh() end
end

function handlers.UNIT_NAME_UPDATE()
    -- un nom qui arrive peut permettre de résoudre le tank forcé
    if db and db.manualTank and not S.tank then Evaluate() else Refresh() end
end

-- Déclenché juste AVANT le verrouillage de combat : dernière chance de
-- reverrouiller le cadre (attributs et glisser) proprement.
function handlers.PLAYER_REGEN_DISABLED()
    -- le son peut retentir dès le début du combat si je tape déjà autre chose
    S.alertOn = false
    if db and not db.locked then
        SetLocked(true, true)
        Print(L.combatRelocked)
    end
end

-- Fin du combat : on applique tout ce qui a été mis en attente.
function handlers.PLAYER_REGEN_ENABLED()
    Evaluate()
end

ev:SetScript("OnEvent", function(_, event, ...)
    local h = handlers[event]
    if h and (db or event == "ADDON_LOADED") then h(...) end
end)

-- Certains événements peuvent manquer sur Forever : on ignore ceux qui sont refusés.
for event in pairs(handlers) do
    pcall(ev.RegisterEvent, ev, event)
end

-- Filet de sécurité : rafraîchissement visuel toutes les 0,2 s (cadre visible seulement).
local elapsed = 0
ev:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < THROTTLE then return end
    elapsed = 0
    if db and S.wantShown then Refresh() end
end)
