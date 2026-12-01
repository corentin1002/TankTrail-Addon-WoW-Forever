-- TankTrail : gestion des langues. Chargé en premier, avant les fichiers du dossier Locales.
--
-- Chaque langue est un fichier Locales\<langue>.lua qui appelle ns.RegisterLocale(clé, données).
-- AJOUTER UNE LANGUE :
--   1. copier Locales\en.lua en Locales\<langue>.lua (ex. ru.lua) ;
--   2. changer la clé ("ru") et la liste clients (ex. { "ruRU" }) ;
--   3. traduire les textes de L (garder les %s et les codes couleur |cff...|r) ;
--   4. ajouter la ligne Locales\<langue>.lua dans TankTrail.toc (avant TankTrail.lua), et une ligne ## Notes-xxXX.
-- Un texte manquant est pris dans la langue par défaut (anglais).
-- Les mots des commandes (/tt lock, tank, auto, raid on…) ne se traduisent pas : ils sont les mêmes partout.
local _, ns = ...

ns.LOCALES = {}
ns.DEFAULT_LOCALE = "en"

function ns.RegisterLocale(key, data)
    ns.LOCALES[key] = data
end

-- Choisit la langue d'après le client du jeu (appelé au début de TankTrail.lua). Remplit ns.LOCALE et ns.L.
function ns.SelectLocale()
    local client = (GetLocale and GetLocale()) or "enUS"
    local key = ns.DEFAULT_LOCALE
    for k, data in pairs(ns.LOCALES) do
        for _, c in ipairs(data.clients) do
            if c == client then key = k end
        end
    end
    ns.LOCALE = key
    ns.L = setmetatable(ns.LOCALES[key].L, { __index = ns.LOCALES[ns.DEFAULT_LOCALE].L })
end
