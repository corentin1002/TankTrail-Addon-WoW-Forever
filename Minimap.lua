-- TankTrail : bouton sur le contour de la minimap (déplaçable en le faisant glisser).
--   clic gauche : page d'options ; clic droit : mode test (pour placer le cadre) ; glisser : le déplacer.
-- Bouton ordinaire (non sécurisé) : utilisable en combat, il ne touche jamais au bouton de ciblage.
-- Réglages dans TankTrailDB.minimap = { angle, hide }.

local ADDON_NAME, ns = ...
local L = ns.L

local ICON = "Interface\\Icons\\Ability_Defend"   -- icône du jeu (permise dans le jeu, pas sur CurseForge)
local DEFAULT_ANGLE = 225                          -- en bas à gauche de la minimap

-- math.atan2 peut manquer selon la version de Lua du jeu : math.atan(y, x) fait la même chose
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

local button

local function MinimapDB()
    local db = ns.GetDB and ns.GetDB()
    if not db then return nil end
    if type(db.minimap) ~= "table" then db.minimap = { angle = DEFAULT_ANGLE, hide = false } end
    if type(db.minimap.angle) ~= "number" then db.minimap.angle = DEFAULT_ANGLE end
    return db.minimap
end

local function Place()
    local m = MinimapDB()
    if not (button and m) then return end
    local angle = math.rad(m.angle)
    local radius = (Minimap:GetWidth() / 2) + 10
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function FollowCursor()
    local m = MinimapDB()
    if not m then return end
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    m.angle = math.deg(atan2(py / scale - my, px / scale - mx)) % 360
    Place()
end

local function Create()
    if button or not Minimap then return end
    local b = CreateFrame("Button", "TankTrailMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 7, -5)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then
            ns.SetTest(not ns.IsTest())
        elseif not (ns.OpenOptions and ns.OpenOptions()) then
            ns.Print(L.optionsUnavailable)
        end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("TankTrail")
        GameTooltip:AddLine(L.mmLeft, 1, 1, 1)
        GameTooltip:AddLine(L.mmRight, 1, 1, 1)
        GameTooltip:AddLine(L.mmDrag, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

    button = b
    Place()
    local m = MinimapDB()
    b:SetShown(not (m and m.hide))
end

-- Afficher / masquer le bouton (page d'options, /tt minimap on|off)
function ns.SetMinimapShown(show)
    local m = MinimapDB()
    if not m then return end
    m.hide = not show
    if button then button:SetShown(show) end
    ns.Print(L.minimapState:format(show and L.enabled or L.disabled))
end

function ns.IsMinimapShown()
    local m = MinimapDB()
    return not (m and m.hide)
end

-- Les réglages sont chargés à ADDON_LOADED (TankTrail.lua) : on crée le bouton à la connexion.
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    local ok, err = pcall(Create)
    if not ok then ns.Print(L.minimapError:format(tostring(err))) end
end)
