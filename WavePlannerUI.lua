local addonName, NS = ...
local C = NS.Compat

-- ============================================================================
-- ForeverWaves: Portable Groups x Waves x Phases Dashboard & Auto-Targeting HUD
-- Cleanly decoupled from WOWEngine Profession Gate Notifications.
-- Built exclusively for World of Warcraft: Forever (1.60.1 / Interface 16001)
-- Strictly HIGH strata, SetToplevel(true), 0 DIALOG frames, dual-theme parity!
-- ============================================================================

local pairs, ipairs, type, tostring, tonumber, pcall = pairs, ipairs, type, tostring, tonumber, pcall
local string, table, math = string, table, math

NS.WavePlannerUI = NS.WavePlannerUI or {}
local UI = NS.WavePlannerUI

-- Expose NS.WaveTracker interface when running standalone so WavePlannerEngine & WaveGanttUI
-- operate 100% byte-identically across both ForeverWaves & WOWEngine!
if not NS.WaveTracker then
    NS.WaveTracker = UI
end

UI.frame = nil
UI.questieDock = nil
UI.activeGroupFilter = 0
UI.activeWaveFilter = 0
UI._dockRefreshPending = false

local CLASS_HEX = {
    WARRIOR = "ffc79c6e", PALADIN = "fff58cba", HUNTER = "ffabd473", ROGUE = "fffff569",
    PRIEST  = "ffffffff", SHAMAN  = "ff0070de", MAGE   = "ff69ccf0", WARLOCK = "ff9482c9",
    DRUID   = "ffff7d0a",
}

local function GetClassHex(cls)
    return CLASS_HEX[string.upper(tostring(cls or ""))] or "ffffffff"
end

local function FitBtnText(btn, label)
    if not btn or not btn.SetText then return end
    btn:SetText(tostring(label or ""))
    local fs = btn.GetFontString and btn:GetFontString()
    if fs then
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", btn, "LEFT", 5, 0)
        fs:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
        fs:SetJustifyH("CENTER")
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        if fs.SetMaxLines then fs:SetMaxLines(1) end
    end
end

local function SafeIsFrameShown(fr)
    if type(fr) ~= "table" then return false end
    if type(fr.IsForbidden) == "function" then
        local okF, forb = pcall(fr.IsForbidden, fr)
        if okF and forb then return false end
    end
    if type(fr.IsShown) == "function" then
        local okS, shown = pcall(fr.IsShown, fr)
        return okS and shown == true
    end
    return false
end

local function FindQuestTrackerAnchor()
    local candidates = {
        _G.Questie_HeaderFrame,
        _G.Questie_BaseFrame,
        _G.QuestieTracker,
        _G.ObjectiveTrackerFrame,
        _G.QuestWatchFrame,
    }
    for _, fr in ipairs(candidates) do
        if SafeIsFrameShown(fr) then return fr end
    end
    return nil
end

-- ----------------------------------------------------------------------------
-- 1. AUTO-TARGETING COMPACT QUESTIE-DOCKED HUD (Lowest Incomplete Group -> Wave -> Phase)
-- ----------------------------------------------------------------------------
function UI:InitQuestieDock()
    -- If WOWEngine already owns WOWEngineQuestieHeading, never spawn a duplicate HUD!
    if NS.attachedToWOWEngine and _G.WOWEngineQuestieHeading then
        if UI.questieDock then UI.questieDock:Hide() end
        return
    end
    local ws = (NS.GetWaveState and NS:GetWaveState()) or {}
    if ws.dockQuestieHeader == false then
        if UI.questieDock then UI.questieDock:Hide() end
        return
    end

    if not UI.questieDock then
        local template = BackdropTemplateMixin and "BackdropTemplate" or nil
        local dock = CreateFrame("Frame", "ForeverWavesHudFrame", UIParent, template)
        dock:SetSize(272, 118)
        dock:SetFrameStrata("HIGH")
        dock:SetToplevel(true)
        dock:SetClampedToScreen(true)
        dock:SetMovable(true)
        dock:EnableMouse(true)
        dock:RegisterForDrag("LeftButton")
        dock:SetScript("OnDragStart", function(self) self:StartMoving() end)
        dock:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

        local hdrBtn = CreateFrame("Button", nil, dock)
        hdrBtn:SetPoint("TOPLEFT", 2, -2)
        hdrBtn:SetPoint("TOPRIGHT", -2, -2)
        hdrBtn:SetHeight(22)
        hdrBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        local hdrBg = hdrBtn:CreateTexture(nil, "BACKGROUND")
        hdrBg:SetAllPoints(hdrBtn)
        if hdrBg.SetColorTexture then hdrBg:SetColorTexture(0.06, 0.17, 0.36, 0.94) end

        local toggleTxt = hdrBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        toggleTxt:SetPoint("RIGHT", hdrBtn, "RIGHT", -8, 0)
        toggleTxt:SetText("[-]")
        dock.toggleTxt = toggleTxt

        local hdrTxt = hdrBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        hdrTxt:SetPoint("LEFT", hdrBtn, "LEFT", 8, 0)
        hdrTxt:SetPoint("RIGHT", toggleTxt, "LEFT", -6, 0)
        hdrTxt:SetJustifyH("LEFT")
        if hdrTxt.SetWordWrap then hdrTxt:SetWordWrap(false) end
        dock.hdrTxt = hdrTxt

        local body = CreateFrame("Frame", nil, dock)
        body:SetPoint("TOPLEFT", 4, -25)
        body:SetPoint("BOTTOMRIGHT", -4, 4)
        dock.body = body

        local pinBtn = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
        pinBtn:SetSize(46, 17)
        pinBtn:SetPoint("TOPRIGHT", body, "TOPRIGHT", -2, -2)
        FitBtnText(pinBtn, "Auto")
        pinBtn:SetScript("OnClick", function()
            local db = NS.WavePlanner and NS.WavePlanner:GetPlanDB()
            if db and db.planConfig then
                db.planConfig.pinMyGroup = not (db.planConfig.pinMyGroup == true)
            end
            UI:RefreshQuestieDock()
        end)
        dock.pinBtn = pinBtn

        local line1 = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        line1:SetPoint("TOPLEFT", body, "TOPLEFT", 4, -3)
        line1:SetPoint("RIGHT", pinBtn, "LEFT", -4, 0)
        line1:SetJustifyH("LEFT")
        if line1.SetWordWrap then line1:SetWordWrap(false) end
        dock.line1 = line1

        local line2 = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        line2:SetPoint("TOPLEFT", line1, "BOTTOMLEFT", 0, -4)
        line2:SetPoint("RIGHT", body, "RIGHT", -4, 0)
        line2:SetJustifyH("LEFT")
        if line2.SetWordWrap then line2:SetWordWrap(false) end
        dock.line2 = line2

        local barBg = body:CreateTexture(nil, "BACKGROUND")
        barBg:SetPoint("TOPLEFT", line2, "BOTTOMLEFT", 0, -5)
        barBg:SetPoint("RIGHT", body, "RIGHT", -4, 0)
        barBg:SetHeight(12)
        barBg:SetTexture("Interface\\Buttons\\WHITE8x8")
        barBg:SetVertexColor(0.05, 0.11, 0.22, 0.95)
        dock.barBg = barBg

        local barFill = body:CreateTexture(nil, "ARTWORK")
        barFill:SetPoint("TOPLEFT", barBg, "TOPLEFT", 1, -1)
        barFill:SetPoint("BOTTOMLEFT", barBg, "BOTTOMLEFT", 1, 1)
        barFill:SetWidth(2)
        barFill:SetTexture("Interface\\Buttons\\WHITE8x8")
        barFill:SetVertexColor(0.18, 0.78, 0.36, 0.92)
        dock.barFill = barFill

        local barTxt = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        barTxt:SetPoint("CENTER", barBg, "CENTER", 0, 0)
        dock.barTxt = barTxt

        local bWave = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
        bWave:SetSize(82, 20)
        bWave:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 4, 4)
        FitBtnText(bWave, "Wave")
        bWave:SetScript("OnClick", function() UI:ShowUI("groups") end)

        local bGantt = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
        bGantt:SetSize(82, 20)
        bGantt:SetPoint("LEFT", bWave, "RIGHT", 4, 0)
        FitBtnText(bGantt, "Gantt")
        bGantt:SetScript("OnClick", function()
            if NS.WaveGantt and NS.WaveGantt.Toggle then NS.WaveGantt:Toggle() end
        end)

        local bPlan = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
        bPlan:SetSize(82, 20)
        bPlan:SetPoint("LEFT", bGantt, "RIGHT", 4, 0)
        FitBtnText(bPlan, "Plan")
        bPlan:SetScript("OnClick", function()
            if NS.WavePlanner and NS.WavePlanner.OpenPlanWizard then NS.WavePlanner:OpenPlanWizard() end
        end)

        hdrBtn:SetScript("OnClick", function(_, btn)
            if btn == "RightButton" then
                UI:ShowUI("groups")
                return
            end
            local st = NS:GetWaveState()
            st.dockCollapsed = not (st.dockCollapsed == true)
            UI:RefreshQuestieDock()
        end)

        if NS.Theme and NS.Theme.RegisterFrame then
            NS.Theme:RegisterFrame(dock, { kind = "hud", headerBg = hdrBg })
        end

        local anchor = FindQuestTrackerAnchor()
        if anchor then
            dock:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 4)
        else
            dock:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -24, -220)
        end

        UI.questieDock = dock
    end

    UI.questieDock:Show()
    UI:RefreshQuestieDock()
end

function UI:RefreshQuestieDock()
    if NS.attachedToWOWEngine and _G.WOWEngineQuestieHeading then
        if UI.questieDock then UI.questieDock:Hide() end
        return
    end
    local dock = UI.questieDock
    if not dock or not dock:IsShown() then return end
    local WP = NS.WavePlanner
    if not WP or type(WP.ResolveAutoHudTarget) ~= "function" then return end

    local ws = NS:GetWaveState()
    local collapsed = (ws.dockCollapsed == true)
    local tgt = WP:ResolveAutoHudTarget()
    local g = tgt.group
    local wId = tgt.wave or 1
    local ph = tgt.phase
    local focus = tgt.focusChar

    local gShort = (g and g.short) or "G1"
    local phId = (ph and ph.id) or "P1.1"
    dock.hdrTxt:SetText(string.format("|cfff5a623ForeverWaves:|r %s • W%d %s", tostring(gShort), tonumber(wId) or 1, tostring(phId)))
    dock.toggleTxt:SetText(collapsed and "[+]" or "[-]")

    if collapsed then
        dock.body:Hide()
        dock:SetHeight(26)
        return
    end

    dock.body:Show()
    dock:SetHeight(118)
    FitBtnText(dock.pinBtn, tgt.pinMyGroup and "Pin" or "Auto")

    local fName = (focus and tostring(focus.name):gsub("^Illusorybias%s+", "")) or "Plan"
    if tgt.isLoggedInInGroup then
        dock.line1:SetText(string.format("|cff00ff88On Target:|r %s (Lv%d)", fName, tonumber(focus and focus.level) or 1))
    else
        dock.line1:SetText(string.format("|cffffd100Switch ->|r %s (%s)", fName, tostring(gShort)))
    end

    local nextStep = (ph and ph.short) or "Check Wave Plan"
    if focus and ph and focus.phaseResults and focus.phaseResults[ph.id] then
        local pr = focus.phaseResults[ph.id]
        if pr.missing and #pr.missing > 0 then
            nextStep = tostring(pr.missing[1])
        end
    end
    dock.line2:SetText("|cff88ccffNext:|r " .. nextStep)

    local gPct = (g and g.wavePct and tonumber(g.wavePct[wId])) or 0
    local gReady = (g and g.waveReady and tonumber(g.waveReady[wId])) or 0
    local gTotal = (g and g.chars and #g.chars) or 4
    local rReady = (tgt.snapshot and tgt.snapshot.rosterWaveReady and tonumber(tgt.snapshot.rosterWaveReady[wId])) or 0
    local rTotal = (tgt.snapshot and tonumber(tgt.snapshot.totalChars)) or 18
    local maxW = math.max(120, (dock.barBg:GetWidth() or 250) - 2)
    dock.barFill:SetWidth(math.max(2, math.floor(maxW * (math.min(100, math.max(0, gPct)) / 100))))
    dock.barTxt:SetText(string.format("%s W%d: %d%% (%d/%d) | Roster %d/%d", tostring(gShort), wId, gPct, gReady, gTotal, rReady, rTotal))
end

UI._dockRefreshPending = false
UI._dockScanNeeded = false

function UI:ScheduleQuestieDockRefresh(needsPlayerScan)
    if needsPlayerScan then UI._dockScanNeeded = true end
    if UI._dockRefreshPending then return end
    UI._dockRefreshPending = true
    local function doRefresh()
        UI._dockRefreshPending = false
        local doScan = UI._dockScanNeeded
        UI._dockScanNeeded = false
        if doScan and NS.Roster and type(NS.Roster.ScanCurrentPlayer) == "function" then
            pcall(NS.Roster.ScanCurrentPlayer, NS.Roster)
        end
        UI:RefreshQuestieDock()
        if UI.frame and UI.frame:IsShown() then UI:RefreshUI() end
        if NS.WaveGantt and NS.WaveGantt.frame and NS.WaveGantt.frame:IsShown() then
            NS.WaveGantt:Refresh()
        end
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.25, doRefresh)
    else
        doRefresh()
    end
end

-- ----------------------------------------------------------------------------
-- 2. GROUPS x WAVES x PHASES DASHBOARD WINDOW (/waves / /fw)
-- ----------------------------------------------------------------------------
function UI:EnsureDashboardFrame()
    if UI.frame then return UI.frame end
    local template = BackdropTemplateMixin and "BackdropTemplate" or nil
    local f = CreateFrame("Frame", "ForeverWavesDashboardFrame", UIParent, template)
    f:SetSize(760, 585)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 14)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    if UISpecialFrames then
        table.insert(UISpecialFrames, "ForeverWavesDashboardFrame")
    end

    local headerBg = f:CreateTexture(nil, "ARTWORK")
    headerBg:SetPoint("TOPLEFT", 4, -4)
    headerBg:SetPoint("TOPRIGHT", -4, -4)
    headerBg:SetHeight(46)
    if headerBg.SetColorTexture then headerBg:SetColorTexture(0.06, 0.16, 0.34, 0.96) end

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -4, -4)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -10)
    title:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    title:SetJustifyH("LEFT")
    title:SetText("|cfff5a623ForeverWaves|r |cff88ccff— Wave Planner 2.0 (Groups x Waves x Phases)|r")

    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 16, -32)
    sub:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    sub:SetJustifyH("LEFT")
    f.sub = sub

    -- Top Action Buttons (Gantt Chart, Plan Wizard, Switch Theme)
    local ganttBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    ganttBtn:SetSize(112, 22)
    ganttBtn:SetPoint("TOPRIGHT", -14, -56)
    FitBtnText(ganttBtn, "Gantt Chart")
    ganttBtn:SetScript("OnClick", function()
        if NS.WaveGantt and NS.WaveGantt.Open then NS.WaveGantt:Open() end
    end)

    local wizBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    wizBtn:SetSize(108, 22)
    wizBtn:SetPoint("RIGHT", ganttBtn, "LEFT", -6, 0)
    FitBtnText(wizBtn, "Plan Wizard")
    wizBtn:SetScript("OnClick", function()
        if NS.WavePlanner and NS.WavePlanner.OpenPlanWizard then NS.WavePlanner:OpenPlanWizard() end
    end)

    local themeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    themeBtn:SetSize(82, 22)
    themeBtn:SetPoint("RIGHT", wizBtn, "LEFT", -6, 0)
    FitBtnText(themeBtn, "Theme")
    themeBtn:SetScript("OnClick", function()
        if NS.Theme and NS.Theme.Toggle then NS.Theme:Toggle(true) end
    end)

    local guideBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    guideBtn:SetSize(76, 22)
    guideBtn:SetPoint("RIGHT", themeBtn, "LEFT", -6, 0)
    FitBtnText(guideBtn, "|cfff5a623? Guide|r")
    guideBtn:SetScript("OnClick", function()
        if NS.WaveGantt and NS.WaveGantt.ShowGuide then NS.WaveGantt:ShowGuide(1, true) end
    end)

    -- Group Filter Pills (All, G1..G5)
    f.groupPills = {}
    local gLabels = { {0, "All"}, {1, "G1"}, {2, "G2"}, {3, "G3"}, {4, "G4"}, {5, "G5"} }
    for idx, pair in ipairs(gLabels) do
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(46, 22)
        b:SetPoint("TOPLEFT", 14 + (idx - 1) * 50, -56)
        b._val = pair[1]
        FitBtnText(b, pair[2])
        b:SetScript("OnClick", function(self)
            UI.activeGroupFilter = self._val
            UI:RefreshGroupsDashboard()
        end)
        f.groupPills[idx] = b
    end

    -- Wave Filter Pills (Auto, W1..W5)
    f.wavePills = {}
    local wLabels = { {0, "Auto"}, {1, "W1"}, {2, "W2"}, {3, "W3"}, {4, "W4"}, {5, "W5"} }
    for idx, pair in ipairs(wLabels) do
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(52, 20)
        b:SetPoint("TOPLEFT", 14 + (idx - 1) * 56, -84)
        b._val = pair[1]
        FitBtnText(b, pair[2])
        b:SetScript("OnClick", function(self)
            UI.activeWaveFilter = self._val
            UI:RefreshGroupsDashboard()
        end)
        f.wavePills[idx] = b
    end

    local scroll = CreateFrame("ScrollFrame", "ForeverWavesDashScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -110)
    scroll:SetPoint("BOTTOMRIGHT", -34, 16)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(708, 420)
    scroll:SetScrollChild(child)
    f.groupsScrollChild = child
    f.groupCards = {}
    f.groupCharRows = {}

    if NS.Theme and NS.Theme.RegisterFrame then
        NS.Theme:RegisterFrame(f, { kind = "window", closeBtn = closeBtn, titleFS = title, headerBg = headerBg })
    end

    f:Hide()
    UI.frame = f
    return f
end

function UI:RefreshGroupsDashboard()
    local f = UI.frame
    if not f or not f:IsShown() then return end
    local WP = NS.WavePlanner
    if not WP or type(WP.ComputePlanSnapshot) ~= "function" then return end

    local snap = WP:ComputePlanSnapshot()
    local tgt = WP:ResolveAutoHudTarget(snap)
    local db = snap.db
    local activeFilter = tonumber(UI.activeGroupFilter) or 0
    local waveView = tonumber(UI.activeWaveFilter) or 0

    local activeW = (tgt and tgt.wave) or 1
    f.sub:SetText(string.format("|cffffd100Active Focus:|r %s (W%d %s)  |  |cff88ccffRoster W%d Ready:|r %d/%d  |  |cffaaaaaaClick Phase pill for manual override; click Group header to fold|r",
        tostring(tgt and tgt.group and tgt.group.name or "G1"), activeW,
        tostring(tgt and tgt.phase and tgt.phase.id or "P1.1"),
        activeW, tonumber(snap.rosterWaveReady and snap.rosterWaveReady[activeW]) or 0, tonumber(snap.totalChars) or 0))

    for _, gp in ipairs(f.groupPills) do
        local lbl = (gp._val == 0) and "All" or ("G" .. tostring(gp._val))
        FitBtnText(gp, (gp._val == activeFilter) and ("|cffffd100[" .. lbl .. "]|r") or lbl)
    end
    for _, wp in ipairs(f.wavePills) do
        local lbl = (wp._val == 0) and "Auto" or ("W" .. tostring(wp._val))
        FitBtnText(wp, (wp._val == waveView) and ("|cffffd100[" .. lbl .. "]|r") or lbl)
    end

    local child = f.groupsScrollChild
    local cardUsed, rowUsed = 0, 0
    local curY = 2

    for _, g in ipairs(snap.groups or {}) do
        if activeFilter == 0 or activeFilter == g.index then
            local showWave = (waveView > 0) and waveView or (g.activeWave or 1)
            local wPct = (g.wavePct and g.wavePct[showWave]) or 0
            local wReady = (g.waveReady and g.waveReady[showWave]) or 0
            local gExpanded = not (db and db.dashCollapsed and db.dashCollapsed[g.index] == true)

            cardUsed = cardUsed + 1
            local hdr = f.groupCards[cardUsed]
            if not hdr then
                hdr = CreateFrame("Button", nil, child)
                hdr:SetHeight(28)
                local bg = hdr:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints(hdr)
                hdr.bg = bg
                local fill = hdr:CreateTexture(nil, "ARTWORK")
                fill:SetPoint("TOPLEFT", hdr, "TOPLEFT", 1, -1)
                fill:SetPoint("BOTTOMLEFT", hdr, "BOTTOMLEFT", 1, 1)
                hdr.fill = fill
                local txt = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                txt:SetPoint("LEFT", 10, 0)
                txt:SetPoint("RIGHT", -110, 0)
                txt:SetJustifyH("LEFT")
                hdr.txt = txt
                local rollTxt = hdr:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rollTxt:SetPoint("RIGHT", -8, 0)
                rollTxt:SetJustifyH("RIGHT")
                hdr.rollTxt = rollTxt
                f.groupCards[cardUsed] = hdr
            end
            hdr:ClearAllPoints()
            hdr:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -curY)
            hdr:SetPoint("TOPRIGHT", child, "TOPRIGHT", 0, -curY)
            if hdr.bg.SetColorTexture then hdr.bg:SetColorTexture(0.06, 0.14, 0.28, 0.94) end
            hdr.fill:SetWidth(math.max(2, math.floor(690 * (wPct / 100))))
            if hdr.fill.SetColorTexture then
                if wPct >= 100 then hdr.fill:SetColorTexture(0.10, 0.44, 0.20, 0.55)
                else hdr.fill:SetColorTexture(0.14, 0.34, 0.62, 0.45) end
            end
            hdr.txt:SetText(string.format("%s |cffffd100%s|r |cffaaaaaa(%s)|r",
                gExpanded and "[-]" or "[+]", tostring(g.name), tostring(g.role or "")))
            hdr.rollTxt:SetText(string.format("|cff00ff88W%d: %d%% (%d/%d)|r", showWave, wPct, wReady, #(g.chars or {})))
            hdr:SetScript("OnClick", function()
                if db then
                    db.dashCollapsed = db.dashCollapsed or {}
                    db.dashCollapsed[g.index] = not (db.dashCollapsed[g.index] == true)
                end
                UI:RefreshGroupsDashboard()
            end)
            hdr:Show()
            curY = curY + 30

            if gExpanded then
                local wPhases = WP.PHASES_BY_WAVE[showWave] or {}
                for _, cEval in ipairs(g.chars or {}) do
                    rowUsed = rowUsed + 1
                    local row = f.groupCharRows[rowUsed]
                    if not row then
                        row = CreateFrame("Frame", nil, child)
                        row:SetHeight(44)
                        local bg = row:CreateTexture(nil, "BACKGROUND")
                        bg:SetAllPoints(row)
                        row.bg = bg
                        local topTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                        topTxt:SetPoint("TOPLEFT", 12, -5)
                        topTxt:SetWidth(680)
                        topTxt:SetJustifyH("LEFT")
                        if topTxt.SetWordWrap then topTxt:SetWordWrap(false) end
                        row.topTxt = topTxt
                        row.pills = {}
                        for pIdx = 1, 6 do
                            local pb = CreateFrame("Button", nil, row)
                            pb:SetSize(108, 18)
                            pb:SetPoint("TOPLEFT", 12 + (pIdx - 1) * 112, -22)
                            local pbg = pb:CreateTexture(nil, "BACKGROUND")
                            pbg:SetAllPoints(pb)
                            pb.bg = pbg
                            local pt = pb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                            pt:SetAllPoints(pb)
                            pt:SetJustifyH("CENTER")
                            pb.txt = pt
                            -- OPT-4: Bind once on pool creation (0 closures per refresh!)
                            pb:SetScript("OnClick", function(self)
                                local ctx = self._phaseCtx
                                if ctx and ctx.cEval and ctx.cEval.isCreated and ctx.ph and NS.WavePlanner then
                                    NS.WavePlanner:ToggleManualPhaseCheck(ctx.cEval.key, ctx.ph.id)
                                    UI:RefreshGroupsDashboard()
                                    UI:ScheduleQuestieDockRefresh(false)
                                end
                            end)
                            pb:SetScript("OnEnter", function(self)
                                local ctx = self._phaseCtx
                                if not (GameTooltip and ctx and ctx.cEval and ctx.ph) then return end
                                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                                GameTooltip:AddLine(string.format("|cff00aeff%s|r — %s: %s", tostring(ctx.cEval.name), ctx.ph.id, ctx.ph.name or ctx.ph.short))
                                GameTooltip:AddLine(string.format("Progress: |cffffd100%d%%|r (Click to toggle manual override)", tonumber(ctx.pct) or 0), 0.9, 0.9, 0.9)
                                if ctx.pr and ctx.pr.completed then
                                    for _, line in ipairs(ctx.pr.completed) do GameTooltip:AddLine("  + " .. tostring(line), 0.3, 1.0, 0.4, true) end
                                end
                                if ctx.pr and ctx.pr.missing then
                                    for _, line in ipairs(ctx.pr.missing) do GameTooltip:AddLine("  - " .. tostring(line), 1.0, 0.65, 0.3, true) end
                                end
                                GameTooltip:Show()
                            end)
                            pb:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
                            row.pills[pIdx] = pb
                        end
                        f.groupCharRows[rowUsed] = row
                    end
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -curY)
                    row:SetPoint("TOPRIGHT", child, "TOPRIGHT", 0, -curY)
                    if row.bg.SetColorTexture then
                        row.bg:SetColorTexture(0.04, 0.09, 0.19, (rowUsed % 2 == 0) and 0.60 or 0.35)
                    end

                    local s = cEval.slot
                    local cHex = GetClassHex(s.class)
                    local liveTag = cEval.isLive and " |cff00aeff(You)|r" or (not cEval.isCreated and " |cffff6655[Uncreated]|r" or "")
                    local restTag = (cEval.restedPct and cEval.restedPct > 0) and string.format(" |cff69ccf0Rest:%d%%|r", cEval.restedPct) or ""
                    local subStr = (s.subSpec and s.subSpec ~= "") and (" [" .. s.subSpec .. "]") or ""
                    row.topTxt:SetText(string.format("|c%s%s|r%s • Lv%d %s • |cffffd100%s|r | |cff00ff88%s + %s%s|r%s",
                        cHex, tostring(cEval.name), liveTag, tonumber(cEval.level) or 0, tostring(s.race or ""),
                        tostring(s.specPrimary or ""), tostring(s.p1 or ""), tostring(s.p2 or ""), subStr, restTag))

                    for pIdx = 1, 6 do
                        local pb = row.pills[pIdx]
                        local ph = wPhases[pIdx]
                        if ph then
                            local pr = cEval.phaseResults[ph.id]
                            local isDone = pr and pr.done
                            local pct = pr and pr.pct or 0
                            if pb.bg.SetColorTexture then
                                if isDone then pb.bg:SetColorTexture(0.12, 0.58, 0.24, 0.90)
                                elseif pct >= 40 then pb.bg:SetColorTexture(0.76, 0.54, 0.10, 0.88)
                                else pb.bg:SetColorTexture(0.16, 0.22, 0.34, 0.88) end
                            end
                            pb.txt:SetText(string.format("%s %s", ph.id, isDone and "OK" or (pct .. "%")))
                            pb._phaseCtx = pb._phaseCtx or {}
                            pb._phaseCtx.cEval = cEval
                            pb._phaseCtx.ph = ph
                            pb._phaseCtx.pr = pr
                            pb._phaseCtx.pct = pct
                            pb:Show()
                        else
                            pb:Hide()
                        end
                    end
                    row:Show()
                    curY = curY + 46
                end
            end
            curY = curY + 4
        end
    end

    for i = cardUsed + 1, #f.groupCards do f.groupCards[i]:Hide() end
    for i = rowUsed + 1, #f.groupCharRows do f.groupCharRows[i]:Hide() end
    child:SetHeight(math.max(360, curY + 10))
end

function UI:RefreshUI()
    UI:RefreshGroupsDashboard()
end

function UI:ShowUI()
    local f = UI:EnsureDashboardFrame()
    f:Show()
    if f.Raise then pcall(function() f:Raise() end) end
    UI:RefreshGroupsDashboard()
    if NS.WaveGantt and NS.WaveGantt.MaybeShowFirstOpenGuide then
        NS.WaveGantt:MaybeShowFirstOpenGuide()
    end
end

function UI:ToggleUI()
    local f = UI:EnsureDashboardFrame()
    if f:IsShown() then f:Hide() else UI:ShowUI() end
end

-- ----------------------------------------------------------------------------
-- 3. STANDALONE MINIMAP BUTTON (3-Tier _G.IllusoryBiasHub Governance!)
-- ----------------------------------------------------------------------------
local function HideStandaloneMinimapButton()
    if NS.minimapButton and NS.minimapButton.Hide then
        NS.minimapButton:Hide()
    end
end

local function InitStandaloneMinimapButton()
    local db = NS:EnsureDB()
    if db.minimapHide then
        HideStandaloneMinimapButton()
        return
    end
    local hub = _G.IllusoryBiasHub
    if type(hub) == "table" and type(hub.ShouldAddonShowOwnMinimapButton) == "function" then
        if not hub:ShouldAddonShowOwnMinimapButton("ForeverWaves") then
            HideStandaloneMinimapButton()
            return
        end
    elseif NS.attachedToWOWEngine then
        HideStandaloneMinimapButton()
        return
    end
    if NS.minimapButton then NS.minimapButton:Show(); return end

    local btn = CreateFrame("Button", "ForeverWavesMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local overlay = btn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT")

    local icon = btn:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture("Interface\\AddOns\\ForeverWaves\\Media\\ForeverWaves-Icon")

    local function UpdatePos()
        local ang = math.rad(tonumber(db.minimapAngle) or 210)
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(ang) * 80, math.sin(ang) * 80)
    end
    UpdatePos()

    btn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            if NS.WaveGantt and NS.WaveGantt.Toggle then NS.WaveGantt:Toggle() end
        else
            UI:ToggleUI()
        end
    end)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("|cfff5a623ForeverWaves|r |cff88ccffv" .. tostring(NS.Version) .. "|r")
        GameTooltip:AddLine("Left-Click: Wave Planner Dashboard (/waves)", 1, 1, 1)
        GameTooltip:AddLine("Right-Click: Wave Project Plan & Gantt (/gantt)", 0.8, 0.9, 1)
        GameTooltip:AddLine("Wizard: /waveplan  |  Separate Icon: /fw separate", 0.7, 0.9, 0.7)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    NS.minimapButton = btn
end

-- Register ForeverWaves with shared _G.IllusoryBiasHub (3-Tier Minimap & Dynamic Matrices Hub)
if type(_G.IllusoryBiasHub) == "table" then
    if type(_G.IllusoryBiasHub.RegisterAddon) == "function" then
        _G.IllusoryBiasHub:RegisterAddon("ForeverWaves", {
            title = "ForeverWaves Planner",
            icon = "Interface\\AddOns\\ForeverWaves\\Media\\ForeverWaves-Icon",
            order = 10,
            isLoaded = function() return true end,
            onOpen = function() UI:ToggleUI() end,
            menuActions = {
                { label = "Wave Planner Dashboard", fn = function() UI:ToggleUI() end },
                { label = "Wave Gantt Chart",       fn = function() if NS.WaveGantt and NS.WaveGantt.Toggle then NS.WaveGantt:Toggle() end end },
                { label = "3-Step Plan Builder",    fn = function() if NS.WavePlanner and NS.WavePlanner.OpenPlanWizard then NS.WavePlanner:OpenPlanWizard() end end },
                { label = "ForeverWaves Guide",     fn = function() if NS.WaveGantt and NS.WaveGantt.ShowGuide then NS.WaveGantt:ShowGuide(1, true) end end },
            },
            getMinimapDB = function() return NS:EnsureDB() end,
            showOwnButton = InitStandaloneMinimapButton,
            hideOwnButton = HideStandaloneMinimapButton,
            isSeparateOptOut = function()
                local db = NS:EnsureDB()
                return type(db) == "table" and db.separateMinimapIcon == true
            end,
            setSeparateOptOut = function(v)
                local db = NS:EnsureDB()
                db.separateMinimapIcon = v and true or false
                if _G.IllusoryBiasHub and _G.IllusoryBiasHub.RefreshMinimapButtons then
                    _G.IllusoryBiasHub:RefreshMinimapButtons()
                end
            end,
        })
    end
    if type(_G.IllusoryBiasHub.RegisterMatrixCard) == "function" then
        _G.IllusoryBiasHub:RegisterMatrixCard("wave_planner", {
            moduleId = "waves",
            order = 60,
            title = "Wave Planner 2.0 (Groups x Waves x Phases)",
            desc  = "Groups of 4, targeted spec & professions, auto-detected 5-Wave x 19-Phase progress.",
            btn   = "Open Waves",
            isAvailable = function() return true end,
            fn    = function() UI:ShowUI() end,
        })
        _G.IllusoryBiasHub:RegisterMatrixCard("wave_gantt", {
            moduleId = "waves",
            order = 65,
            title = "Wave Project Plan & Gantt Chart (/gantt)",
            desc  = "Visual 5-Wave x 19-Phase timeline with Group roll-ups, active line & supply-chain flow.",
            btn   = "Open Gantt",
            isAvailable = function() return NS.WaveGantt and type(NS.WaveGantt.Open) == "function" end,
            fn    = function() NS.WaveGantt:Open() end,
        })
    end
end

-- ----------------------------------------------------------------------------
-- 4. SLASH COMMANDS (/waves, /fw, /gantt, /waveplan) & LIVE EVENTS
-- ----------------------------------------------------------------------------
SLASH_FOREVERWAVES1 = "/waves"
SLASH_FOREVERWAVES2 = "/fw"
SlashCmdList["FOREVERWAVES"] = function(msg)
    local cmd = string.lower(C.Trim(msg or ""))
    if cmd == "gantt" or cmd == "plan" or cmd == "chart" then
        if NS.WaveGantt and NS.WaveGantt.Toggle then NS.WaveGantt:Toggle() end
    elseif cmd == "wizard" or cmd == "setup" or cmd == "waveplan" then
        if NS.WavePlanner and NS.WavePlanner.OpenPlanWizard then NS.WavePlanner:OpenPlanWizard() end
    elseif cmd == "guide" or cmd == "tutorial" or cmd == "walkthrough" then
        if NS.WaveGantt and NS.WaveGantt.ShowGuide then NS.WaveGantt:ShowGuide(1, true) end
    elseif cmd == "theme" then
        if NS.Theme and NS.Theme.Toggle then NS.Theme:Toggle(true) end
    elseif cmd == "hud" or cmd == "dock" then
        local ws = NS:GetWaveState()
        ws.dockQuestieHeader = not (ws.dockQuestieHeader == true)
        if ws.dockQuestieHeader then UI:InitQuestieDock() elseif UI.questieDock then UI.questieDock:Hide() end
    elseif cmd == "separate" or cmd == "split" then
        local db = NS:EnsureDB()
        db.separateMinimapIcon = not (db.separateMinimapIcon == true)
        if type(_G.IllusoryBiasHub) == "table" and type(_G.IllusoryBiasHub.RefreshMinimapButtons) == "function" then
            _G.IllusoryBiasHub:RefreshMinimapButtons()
        end
        NS:Print("Separate ForeverWaves minimap icon: " .. (db.separateMinimapIcon and "|cff00ff00ON|r" or "|cffff9900OFF (managed by IllusoryBias Suite Hub)|r"))
    elseif cmd == "help" then
        NS:Print("=== ForeverWaves v" .. tostring(NS.Version) .. " (WoW: Forever 1.60.1) ===")
        NS:Print("|cffffd100/waves|r or |cffffd100/fw|r - Toggle Groups x Waves x Phases Dashboard")
        NS:Print("|cffffd100/gantt|r - Toggle Wave Project Plan & Gantt Chart (5 Waves x 19 Phases)")
        NS:Print("|cffffd100/waveplan|r - Open Simplified 3-Step Wave Plan Builder Wizard")
        NS:Print("|cffffd100/fw theme|r - Switch IllusoryBias Navy/Gold vs Standard WoW Theme")
        NS:Print("|cffffd100/fw hud|r - Toggle Auto-Targeting Questie HUD")
        NS:Print("|cffffd100/fw guide|r - Open the 4-Step Interactive Quick-Start Guide")
    else
        UI:ToggleUI()
    end
end

SLASH_FOREVERWAVESGANTT1 = "/gantt"
SlashCmdList["FOREVERWAVESGANTT"] = function()
    if NS.WaveGantt and NS.WaveGantt.Toggle then NS.WaveGantt:Toggle() end
end

SLASH_FOREVERWAVESWIZARD1 = "/waveplan"
SlashCmdList["FOREVERWAVESWIZARD"] = function()
    if NS.WavePlanner and NS.WavePlanner.OpenPlanWizard then NS.WavePlanner:OpenPlanWizard() end
end

local evFrame = CreateFrame("Frame")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
evFrame:RegisterEvent("PLAYER_LEVEL_UP")
evFrame:RegisterEvent("SKILL_LINES_CHANGED")
evFrame:RegisterEvent("QUEST_LOG_UPDATE")
pcall(evFrame.RegisterEvent, evFrame, "TRADE_SKILL_UPDATE")
pcall(evFrame.RegisterEvent, evFrame, "SPELLS_CHANGED")
pcall(evFrame.RegisterEvent, evFrame, "PLAYER_UPDATE_RESTING")
pcall(evFrame.RegisterEvent, evFrame, "UPDATE_EXHAUSTION")

evFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        NS:EnsureDB()
        if type(_G.WOWEngine) == "table" and _G.WOWEngine.Brand == "IllusoryBias" and (not NS.attachedToWOWEngine) then
            NS:AttachWOWEngine(_G.WOWEngine)
        end
        NS.Roster:ScanCurrentPlayer()
        if C_Timer and C_Timer.After then
            C_Timer.After(1.5, function()
                InitStandaloneMinimapButton()
                UI:InitQuestieDock()
            end)
        else
            InitStandaloneMinimapButton()
            UI:InitQuestieDock()
        end
    elseif event == "QUEST_LOG_UPDATE" then
        -- OPT-2: Never run ScanCurrentPlayer() on bursty QUEST_LOG_UPDATE ticks!
        UI:ScheduleQuestieDockRefresh(false)
    else
        -- OPT-2: Coalesce skill/level/resting scans inside 0.25s debounce!
        UI:ScheduleQuestieDockRefresh(true)
    end
end)
