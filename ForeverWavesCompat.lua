local addonName, NS = ...
-- ============================================================================
-- ForeverWaves: Standalone Compat, Roster, Theme & Zero-Conflict WOWEngine Bridge
-- Built exclusively for World of Warcraft: Forever (1.60.1 / Interface 16001)
-- Zero-conflict single-instance registry via _G.WOWEngineModules["ForeverWaves"]
-- 100% Free Forever (MIT) | 100% Blizzard TOS-compliant | Strictly HIGH strata
-- ============================================================================

local pairs, ipairs, type, tostring, tonumber, pcall = pairs, ipairs, type, tostring, tonumber, pcall
local string, table, math = string, table, math

_G.ForeverWaves = NS
_G.WOWEngineModules = _G.WOWEngineModules or {}

NS.Version = "1.0.2"
NS.Brand = "IllusoryBias"
NS.AddonLabel = "ForeverWaves"
NS.Modules = {}
NS.attachedToWOWEngine = false
NS.wowEngineNS = nil

-- ----------------------------------------------------------------------------
-- 1. CORE PRINT & COMPAT SHIM (Exact subset needed by WavePlannerEngine/Gantt/UI)
-- ----------------------------------------------------------------------------
function NS:Print(msg)
    if NS.wowEngineNS and type(NS.wowEngineNS.Print) == "function" then
        NS.wowEngineNS:Print(msg)
        return
    end
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cfff5a623[ForeverWaves]|r " .. tostring(msg))
    end
end

function NS:RegisterModule(modName, modData)
    NS.Modules[modName] = modData
end

local C = {}
NS.Compat = C

function C.Trim(s)
    if type(s) ~= "string" then return "" end
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

function C.StripLocalRealm(name)
    if type(name) ~= "string" then return "" end
    local base = name:match("^([^%-]+)") or name
    return C.Trim(base)
end

function C.GetPlayerName()
    local n = (type(UnitName) == "function" and UnitName("player")) or "Player"
    return C.StripLocalRealm(n)
end

function C.CanonicalCharKey(name)
    return string.lower(C.StripLocalRealm(tostring(name or "")))
end

function C.IsCurrentPlayer(name)
    if not name or name == "" then return false end
    return C.CanonicalCharKey(name) == C.CanonicalCharKey(C.GetPlayerName())
end

function C.IsAddOnLoaded(name)
    if C_AddOns and type(C_AddOns.IsAddOnLoaded) == "function" then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
        return ok and loaded == true
    end
    if type(IsAddOnLoaded) == "function" then
        local ok, loaded = pcall(IsAddOnLoaded, name)
        return ok and loaded == true
    end
    return false
end

local PRIMARY_PROF_SET = {
    ["alchemy"] = "Alchemy", ["blacksmithing"] = "Blacksmithing",
    ["enchanting"] = "Enchanting", ["engineering"] = "Engineering",
    ["herbalism"] = "Herbalism", ["leatherworking"] = "Leatherworking",
    ["mining"] = "Mining", ["skinning"] = "Skinning", ["tailoring"] = "Tailoring",
}
local SECONDARY_PROF_SET = {
    ["first aid"] = "First Aid",
    ["cooking"] = "Cooking",
    ["fishing"] = "Fishing",
    ["comprehension"] = "Comprehension",
    ["lockpicking"] = "Lockpicking",
    ["poisons"] = "Poisons",
}

local function PlayerKnowsComprehensionSpell()
    if type(GetSpellInfo) == "function" then
        local okS, sName = pcall(GetSpellInfo, "Comprehend Scroll")
        if okS and type(sName) == "string" and sName ~= "" then
            return true
        end
    end
    if type(GetNumSpellTabs) == "function" and type(GetSpellTabInfo) == "function" and type(GetSpellBookItemName) == "function" then
        local okT, numTabs = pcall(GetNumSpellTabs)
        if okT and tonumber(numTabs) then
            for tab = 1, math.min(2, tonumber(numTabs)) do
                local okI, _, _, offset, numSlots = pcall(GetSpellTabInfo, tab)
                if okI and tonumber(offset) and tonumber(numSlots) then
                    for slot = offset + 1, offset + numSlots do
                        local okN, spName = pcall(GetSpellBookItemName, slot, BOOKTYPE_SPELL or "spell")
                        if okN and type(spName) == "string" then
                            local low = string.lower(spName)
                            if string.find(low, "comprehend", 1, true) or string.find(low, "comprehension", 1, true) then
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

local function ScanSkillLines()
    local primary, secondary, caps = {}, {}, {}
    if type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
        local okN, numLines = pcall(GetNumSkillLines)
        if okN and tonumber(numLines) then
            for i = 1, tonumber(numLines) do
                local okI, skillName, isHeader, _, skillRank, _, _, skillMaxRank = pcall(GetSkillLineInfo, i)
                if okI and (not isHeader) and type(skillName) == "string" then
                    local low = string.lower(C.Trim(skillName))
                    local rank = tonumber(skillRank) or 0
                    local maxR = tonumber(skillMaxRank) or 0
                    if PRIMARY_PROF_SET[low] then
                        local canon = PRIMARY_PROF_SET[low]
                        primary[canon] = rank
                        caps[canon] = maxR
                    elseif SECONDARY_PROF_SET[low] then
                        local canon = SECONDARY_PROF_SET[low]
                        secondary[canon] = rank
                        caps[canon] = maxR
                    else
                        for subKey, canon in pairs(SECONDARY_PROF_SET) do
                            if string.find(low, subKey, 1, true) then
                                if (not secondary[canon]) or rank > secondary[canon] then
                                    secondary[canon] = rank
                                    caps[canon] = maxR
                                end
                                break
                            end
                        end
                    end
                end
            end
        end
    end
    -- ERR-061: C_TradeSkillUI catches secondary/class skills (e.g. Mage Comprehension) even if Skills headers are collapsed
    if C_TradeSkillUI and type(C_TradeSkillUI.GetAllProfessionTradeSkillLines) == "function"
        and type(C_TradeSkillUI.GetProfessionInfoBySkillLineID) == "function" then
        local okL, lineIDs = pcall(C_TradeSkillUI.GetAllProfessionTradeSkillLines)
        if okL and type(lineIDs) == "table" then
            for _, lineID in ipairs(lineIDs) do
                local okP, pInfo = pcall(C_TradeSkillUI.GetProfessionInfoBySkillLineID, lineID)
                if okP and type(pInfo) == "table" then
                    local rawName = pInfo.professionName or pInfo.parentProfessionName
                    if type(rawName) == "string" then
                        local low = string.lower(C.Trim(rawName))
                        local rank = tonumber(pInfo.skillLevel) or 0
                        local maxR = tonumber(pInfo.maxSkillLevel) or 0
                        if rank > 0 or maxR > 0 then
                            for subKey, canon in pairs(SECONDARY_PROF_SET) do
                                if low == subKey or string.find(low, subKey, 1, true) then
                                    local r = (rank > 0) and rank or 1
                                    if (not secondary[canon]) or r > secondary[canon] then
                                        secondary[canon] = r
                                        caps[canon] = math.max(caps[canon] or 0, maxR)
                                    end
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if not secondary["Comprehension"] and PlayerKnowsComprehensionSpell() then
        secondary["Comprehension"] = 1
    end
    return primary, secondary, caps
end

function C.GetPlayerProfessions()
    if NS.wowEngineNS and NS.wowEngineNS.Compat and type(NS.wowEngineNS.Compat.GetPlayerProfessions) == "function" then
        return NS.wowEngineNS.Compat.GetPlayerProfessions()
    end
    local primary = ScanSkillLines()
    return primary
end

function C.GetPlayerSubProfessions()
    if NS.wowEngineNS and NS.wowEngineNS.Compat and type(NS.wowEngineNS.Compat.GetPlayerSubProfessions) == "function" then
        return NS.wowEngineNS.Compat.GetPlayerSubProfessions()
    end
    local _, secondary = ScanSkillLines()
    return secondary
end

function C.GetPlayerProfessionCaps()
    if NS.wowEngineNS and NS.wowEngineNS.Compat and type(NS.wowEngineNS.Compat.GetPlayerProfessionCaps) == "function" then
        return NS.wowEngineNS.Compat.GetPlayerProfessionCaps()
    end
    local _, _, caps = ScanSkillLines()
    return caps
end

function C.IsQuestFlaggedCompleted(qid)
    if not qid then return false end
    if C_QuestLog and type(C_QuestLog.IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, qid)
        return ok and done == true
    end
    if type(IsQuestFlaggedCompleted) == "function" then
        local ok, done = pcall(IsQuestFlaggedCompleted, qid)
        return ok and done == true
    end
    return false
end

function C.IsQuestActive(qid)
    if not qid then return false end
    if C_QuestLog and type(C_QuestLog.IsOnQuest) == "function" then
        local ok, onQ = pcall(C_QuestLog.IsOnQuest, qid)
        return ok and onQ == true
    end
    return false
end

-- ----------------------------------------------------------------------------
-- 2. SAVEDVARIABLES & ONE-TIME NON-DESTRUCTIVE WOWENGINE UPGRADE IMPORT
-- ----------------------------------------------------------------------------
function NS:GetContextKeys()
    if NS.wowEngineNS and type(NS.wowEngineNS.GetContextKeys) == "function" then
        return NS.wowEngineNS:GetContextKeys()
    end
    local realm = (type(GetRealmName) == "function" and GetRealmName()) or "Forever"
    local fac = (type(UnitFactionGroup) == "function" and UnitFactionGroup("player")) or "Horde"
    return realm, (fac == "Alliance" and "Alliance" or "Horde")
end

local function DeepCopyTable(src, seen)
    if type(src) ~= "table" then return src end
    seen = seen or {}
    if seen[src] then return seen[src] end
    local dst = {}
    seen[src] = dst
    for k, v in pairs(src) do
        dst[DeepCopyTable(k, seen)] = DeepCopyTable(v, seen)
    end
    return dst
end

function NS:EnsureDB()
    _G.ForeverWavesDB = _G.ForeverWavesDB or {}
    local db = _G.ForeverWavesDB
    db.theme = db.theme or "default"
    db.minimapHide = (db.minimapHide == true)
    db.minimapAngle = tonumber(db.minimapAngle) or 210
    db.rosterByRealm = db.rosterByRealm or {}
    db.wavePlannerByRealm = db.wavePlannerByRealm or {}
    db.waveStateByRealm = db.waveStateByRealm or {}
    db.charPlansByRealm = db.charPlansByRealm or {}

    local realm, faction = NS:GetContextKeys()
    db.rosterByRealm[realm] = db.rosterByRealm[realm] or {}
    db.rosterByRealm[realm][faction] = db.rosterByRealm[realm][faction] or {}
    db.wavePlannerByRealm[realm] = db.wavePlannerByRealm[realm] or {}
    db.wavePlannerByRealm[realm][faction] = db.wavePlannerByRealm[realm][faction] or {}
    db.waveStateByRealm[realm] = db.waveStateByRealm[realm] or {}
    db.waveStateByRealm[realm][faction] = db.waveStateByRealm[realm][faction] or {
        dockQuestieHeader = true,
        dockCollapsed = false,
        gates = { 15, 25, 40, 50, 60 },
    }
    db.charPlansByRealm[realm] = db.charPlansByRealm[realm] or {}
    db.charPlansByRealm[realm][faction] = db.charPlansByRealm[realm][faction] or {}

    -- One-time non-destructive import from WOWEngineDB when upgrading to standalone ForeverWaves
    if (not db.importedFromWOWEngine) and type(_G.WOWEngineDB) == "table" then
        local weDB = _G.WOWEngineDB
        local wePlan = weDB.wavePlannerByRealm and weDB.wavePlannerByRealm[realm] and weDB.wavePlannerByRealm[realm][faction]
        local curPlan = db.wavePlannerByRealm[realm][faction]
        if type(wePlan) == "table" and tonumber(wePlan.schemaRev) and (not tonumber(curPlan.schemaRev)) then
            db.wavePlannerByRealm[realm][faction] = DeepCopyTable(wePlan)
        end
        local weRoster = weDB.roster and weDB.roster[realm] and weDB.roster[realm][faction]
        if type(weRoster) == "table" then
            local dstRoster = db.rosterByRealm[realm][faction]
            for k, v in pairs(weRoster) do
                if type(v) == "table" and not dstRoster[k] then
                    dstRoster[k] = DeepCopyTable(v)
                end
            end
        end
        local weCharPlans = weDB.charPlansByRealm and weDB.charPlansByRealm[realm] and weDB.charPlansByRealm[realm][faction]
        if type(weCharPlans) == "table" then
            local dstPlans = db.charPlansByRealm[realm][faction]
            for k, v in pairs(weCharPlans) do
                if type(v) == "table" and not dstPlans[k] then
                    dstPlans[k] = DeepCopyTable(v)
                end
            end
        end
        db.importedFromWOWEngine = true
    end

    return db
end

function NS:GetWavePlannerDB()
    -- Share live DB with WOWEngine when bridged so both stay 100% synchronized!
    if NS.wowEngineNS and type(NS.wowEngineNS.GetWavePlannerDB) == "function" then
        return NS.wowEngineNS:GetWavePlannerDB()
    end
    local db = NS:EnsureDB()
    local realm, faction = NS:GetContextKeys()
    return db.wavePlannerByRealm[realm][faction]
end

function NS:GetWaveState()
    if NS.wowEngineNS and type(NS.wowEngineNS.GetWaveState) == "function" then
        return NS.wowEngineNS:GetWaveState()
    end
    local db = NS:EnsureDB()
    local realm, faction = NS:GetContextKeys()
    return db.waveStateByRealm[realm][faction]
end

function NS:GetCharPlans()
    if NS.wowEngineNS and type(NS.wowEngineNS.GetCharPlans) == "function" then
        return NS.wowEngineNS:GetCharPlans()
    end
    local db = NS:EnsureDB()
    local realm, faction = NS:GetContextKeys()
    return db.charPlansByRealm[realm][faction]
end

function NS:GetActiveRoster()
    if NS.wowEngineNS and type(NS.wowEngineNS.GetActiveRoster) == "function" then
        return NS.wowEngineNS:GetActiveRoster()
    end
    local db = NS:EnsureDB()
    local realm, faction = NS:GetContextKeys()
    return db.rosterByRealm[realm][faction]
end

-- ----------------------------------------------------------------------------
-- 3. LIGHTWEIGHT STANDALONE ROSTER SCANNER (Own Alts + Optional DataStore/Altoholic)
-- ----------------------------------------------------------------------------
NS.Roster = {}

function NS.Roster:ScanCurrentPlayer()
    if NS.wowEngineNS and NS.wowEngineNS.Roster and type(NS.wowEngineNS.Roster.ScanCurrentPlayer) == "function" then
        pcall(NS.wowEngineNS.Roster.ScanCurrentPlayer, NS.wowEngineNS.Roster)
        return
    end
    local roster = NS:GetActiveRoster()
    local name = C.GetPlayerName()
    if not name or name == "" then return end
    local _, classToken = UnitClass("player")
    local raceName = (type(UnitRace) == "function" and UnitRace("player")) or ""
    local lv = (type(UnitLevel) == "function" and UnitLevel("player")) or 1
    local profs = C.GetPlayerProfessions()
    local subProfs = C.GetPlayerSubProfessions()
    local profCaps = C.GetPlayerProfessionCaps()

    local restedPct = 0
    if type(GetXPExhaustion) == "function" and type(UnitXPMax) == "function" then
        local ex = tonumber(GetXPExhaustion()) or 0
        local mx = tonumber(UnitXPMax("player")) or 0
        if ex > 0 and mx > 0 then
            restedPct = math.min(150, math.floor((ex / mx) * 100 + 0.5))
        end
    end

    local bindLoc = (type(GetBindLocation) == "function" and GetBindLocation()) or ""
    local hasSB = false
    if type(GetItemCount) == "function" then
        local okSB, cnt = pcall(GetItemCount, 211527, true)
        if okSB and (tonumber(cnt) or 0) > 0 then hasSB = true end
    end
    if not hasSB and C.IsQuestFlaggedCompleted(79976) then
        hasSB = true
    end

    local rec = roster[name] or {}
    rec.name = name
    rec.class = classToken or rec.class or "WARRIOR"
    rec.race = raceName ~= "" and raceName or rec.race
    rec.level = lv
    rec.verified = true
    rec.isOwnAlt = true
    rec.source = "login"
    rec.professions = profs
    rec.subProfessions = subProfs
    rec.professionCaps = profCaps
    rec.restedPct = restedPct
    rec.bindLocation = bindLoc ~= "" and bindLoc or rec.bindLocation
    if hasSB then rec.hasSleepingBag = true end
    if NS.WavePlanner and type(NS.WavePlanner.ScanCurrentPlayerSubSpecs) == "function" then
        local subSpecs = NS.WavePlanner:ScanCurrentPlayerSubSpecs()
        if next(subSpecs) ~= nil then rec.subSpecs = subSpecs end
    end
    rec.lastSeen = (type(time) == "function" and time()) or 0
    roster[name] = rec

    -- Optional Altoholic / DataStore offline alt import when installed standalone
    if _G.DataStore and type(_G.DataStore.GetCharacters) == "function" then
        pcall(function()
            local realm, faction = NS:GetContextKeys()
            local chars = _G.DataStore:GetCharacters(realm)
            if type(chars) == "table" then
                for charName, charKey in pairs(chars) do
                    local cFac = _G.DataStore.GetCharacterFaction and _G.DataStore:GetCharacterFaction(charKey)
                    if (not cFac) or cFac == faction then
                        local cleanName = C.StripLocalRealm(charName)
                        if cleanName ~= "" and (not roster[cleanName]) then
                            local _, engClass = _G.DataStore.GetCharacterClass and _G.DataStore:GetCharacterClass(charKey)
                            local cLv = (_G.DataStore.GetCharacterLevel and tonumber(_G.DataStore:GetCharacterLevel(charKey))) or 1
                            roster[cleanName] = {
                                name = cleanName,
                                class = engClass or "WARRIOR",
                                level = cLv,
                                verified = true,
                                isOwnAlt = true,
                                source = "altoholic",
                                professions = {},
                                subProfessions = {},
                                lastSeen = 0,
                            }
                        end
                    end
                end
            end
        end)
    end

    if NS.WavePlanner and type(NS.WavePlanner.SyncCurrentPlayerTelemetry) == "function" then
        pcall(NS.WavePlanner.SyncCurrentPlayerTelemetry, NS.WavePlanner)
    end
end

-- ----------------------------------------------------------------------------
-- 4. DUAL THEME ENGINE (IllusoryBias Navy/Gold vs Standard WoW + WOWEngine Sync)
-- ----------------------------------------------------------------------------
local Theme = { entries = {} }
NS.Theme = Theme

function Theme:GetMode()
    if NS.wowEngineNS and NS.wowEngineNS.Theme and type(NS.wowEngineNS.Theme.GetMode) == "function" then
        return NS.wowEngineNS.Theme:GetMode()
    end
    local db = NS:EnsureDB()
    return (db.theme == "wow") and "wow" or "default"
end

local function ApplyThemeToEntry(entry, mode)
    local f = entry and entry.frame
    if not f then return end
    local opts = entry.opts or {}
    local isWoW = (mode == "wow")

    if f.SetBackdrop then
        pcall(function()
            if isWoW then
                f:SetBackdrop({
                    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                    tile = true, tileSize = 32, edgeSize = 16,
                    insets = { left = 4, right = 4, top = 4, bottom = 4 },
                })
                f:SetBackdropColor(0.08, 0.08, 0.08, opts.alpha or 0.96)
                f:SetBackdropBorderColor(0.85, 0.78, 0.58, 1.0)
            else
                f:SetBackdrop({
                    bgFile = "Interface\\Buttons\\WHITE8x8",
                    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                    tile = true, tileSize = 16, edgeSize = 14,
                    insets = { left = 3, right = 3, top = 3, bottom = 3 },
                })
                f:SetBackdropColor(0.04, 0.09, 0.19, opts.alpha or 0.97)
                f:SetBackdropBorderColor(0.95, 0.78, 0.18, 1.0)
            end
        end)
    end

    if opts.headerBg and opts.headerBg.SetColorTexture then
        if isWoW then
            opts.headerBg:SetColorTexture(0.14, 0.11, 0.07, 0.94)
        else
            opts.headerBg:SetColorTexture(0.06, 0.16, 0.34, 0.96)
        end
    end

    if opts.closeBtn then
        pcall(function()
            opts.closeBtn:SetFrameStrata(f:GetFrameStrata())
            opts.closeBtn:SetFrameLevel((f:GetFrameLevel() or 10) + 2)
        end)
    end

    if type(opts.onThemeChanged) == "function" then
        pcall(opts.onThemeChanged, mode)
    end
end

function Theme:RegisterFrame(frame, opts)
    if not frame then return end
    if frame.SetToplevel then pcall(frame.SetToplevel, frame, true) end
    if NS.wowEngineNS and NS.wowEngineNS.Theme and type(NS.wowEngineNS.Theme.RegisterFrame) == "function" then
        NS.wowEngineNS.Theme:RegisterFrame(frame, opts)
        return
    end
    local entry = { frame = frame, opts = type(opts) == "table" and opts or {} }
    table.insert(Theme.entries, entry)
    ApplyThemeToEntry(entry, Theme:GetMode())
end

function Theme:Toggle(announce)
    if NS.wowEngineNS and NS.wowEngineNS.Theme and type(NS.wowEngineNS.Theme.Toggle) == "function" then
        NS.wowEngineNS.Theme:Toggle(announce)
        return
    end
    local db = NS:EnsureDB()
    db.theme = (db.theme == "wow") and "default" or "wow"
    for _, entry in ipairs(Theme.entries) do
        ApplyThemeToEntry(entry, db.theme)
    end
    if announce then
        NS:Print("UI Theme switched to: " .. (db.theme == "wow" and "|cffffd100Standard WoW|r" or "|cff00aeffIllusoryBias Navy & Gold|r"))
    end
end

-- ----------------------------------------------------------------------------
-- 5. UNIVERSAL _G.WOWEngineModules["ForeverWaves"] ZERO-CONFLICT BRIDGE
-- ----------------------------------------------------------------------------
function NS:AttachWOWEngine(weNS)
    if type(weNS) ~= "table" then return end
    NS.wowEngineNS = weNS
    NS.attachedToWOWEngine = true

    -- Re-register any existing standalone frames with WOWEngine's ThemeManager so theme toggles stay unified
    if weNS.Theme and type(weNS.Theme.RegisterFrame) == "function" then
        for _, entry in ipairs(Theme.entries) do
            pcall(weNS.Theme.RegisterFrame, weNS.Theme, entry.frame, entry.opts)
        end
    end

    -- Hide standalone minimap icon automatically when attached to WOWEngine (zero duplicate buttons!)
    if NS.minimapButton and NS.minimapButton.Hide then
        NS.minimapButton:Hide()
    end

    -- Bind our standalone single-instance API directly onto WOWEngine NS
    if NS.WavePlanner then weNS.WavePlanner = NS.WavePlanner end
    if NS.WaveGantt then weNS.WaveGantt = NS.WaveGantt end
    weNS.ForeverWaves = NS
end

_G.WOWEngineModules["ForeverWaves"] = {
    id = "ForeverWaves",
    version = NS.Version,
    loaded = true,
    standalone = true,
    owner = "standalone",
    api = NS,
    attachWOWEngine = function(weNS)
        NS:AttachWOWEngine(weNS)
    end,
}

-- If WOWEngine already loaded before ForeverWaves, attach immediately!
if type(_G.WOWEngine) == "table" and _G.WOWEngine.Brand == "IllusoryBias" then
    NS:AttachWOWEngine(_G.WOWEngine)
end
