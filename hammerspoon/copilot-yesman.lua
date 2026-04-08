-- ═══════════════════════════════════════════════════════════════
-- gobbledygook / copilot-yesman.lua
--
-- Hammerspoon auto-clicker for WebStorm's Copilot agent panel.
-- Watches for Add, Keep All, and Continue buttons and clicks
-- them automatically so you don't have to babysit long sessions.
--
-- Hotkeys:
--   Ctrl+Opt+Cmd+D — toggle watcher on/off
--   Ctrl+Opt+Cmd+B — dump all buttons to console (debug)
--
-- Priority: Add > Keep All > Continue
--
-- Managed by: https://github.com/<you>/gobbledygook
-- ═══════════════════════════════════════════════════════════════

local watcherTimer = nil
local POLL_INTERVAL = 3  -- seconds between checks

-- Button labels in priority order (highest first)
local TARGET_LABELS = { "Add", "Keep All", "Continue" }

-- Fast lookup set for target labels
local TARGET_SET = {}
for _, v in ipairs(TARGET_LABELS) do TARGET_SET[v] = true end

-- Dedup: record the timestamp of the last Continue click.
-- Allow clicking again after a cooldown (gives Copilot time to consume
-- the click, do its work, and potentially show a new Continue).
local lastContinueClickTime = 0
local CONTINUE_COOLDOWN = 8  -- seconds before we'll click Continue again

-- ── Helpers ──────────────────────────────────────────────────

local function getStr(element, attr)
    local ok, v = pcall(function() return element:attributeValue(attr) end)
    if ok and v ~= nil then return tostring(v) end
    return nil
end

-- ── Collect target buttons ──────────────────────────────────
-- Walk the AX tree looking for buttons whose AXDescription (or title/value)
-- matches one of our targets.  For most chat-history buttons (Helpful,
-- Unhelpful, Delete …) the description won't match so we skip quickly
-- after a single AX call.

local function walk(element, depth, results, ownerApp)
    if not element or depth > 15 then return end

    local role = getStr(element, "AXRole") or ""

    if role == "AXButton" then
        -- Check AXDescription first — this is where our targets appear
        local desc = getStr(element, "AXDescription") or ""
        if TARGET_SET[desc] then
            table.insert(results, { el = element, label = desc, app = ownerApp })
        elseif desc == "" then
            -- Fallback: check title and value only if description was empty
            local title = getStr(element, "AXTitle") or ""
            if TARGET_SET[title] then
                table.insert(results, { el = element, label = title, app = ownerApp })
            else
                local value = getStr(element, "AXValue") or ""
                if TARGET_SET[value] then
                    table.insert(results, { el = element, label = value, app = ownerApp })
                end
            end
        end
        return  -- buttons don't have interesting children
    end

    -- Recurse into children
    local ok, kids = pcall(function() return element:attributeValue("AXChildren") end)
    if ok and kids then
        for _, k in ipairs(kids) do walk(k, depth + 1, results, ownerApp) end
    end
end

--- Collect all running WebStorm processes (separate projects = separate PIDs)
local function findAllWebStorms()
    local found = {}
    for _, a in ipairs(hs.application.runningApplications()) do
        local name = a:name() or ""
        if name == "WebStorm" then table.insert(found, a) end
    end
    return found
end

local function scan()
    local apps = findAllWebStorms()
    if #apps == 0 then return nil end
    local results = {}
    for _, app in ipairs(apps) do
        local axApp = hs.axuielement.applicationElement(app)
        if axApp then
            local ok, wins = pcall(function() return axApp:attributeValue("AXWindows") end)
            if ok and wins then
                for _, w in ipairs(wins) do walk(w, 0, results, app) end
            end
        end
    end
    return results
end

-- ── Click a button via AXPress ──────────────────────────────

local function clickButton(btn)
    local ok = pcall(function() btn.el:performAction("AXPress") end)
    return ok
end

-- ── Pick the best button and click it ───────────────────────

local function tick()
    local buttons = scan()
    if not buttons or #buttons == 0 then
        return
    end

    -- Group found buttons by label
    local byLabel = {}
    for _, b in ipairs(buttons) do
        if not byLabel[b.label] then byLabel[b.label] = {} end
        table.insert(byLabel[b.label], b)
    end

    for _, wanted in ipairs(TARGET_LABELS) do
        local candidates = byLabel[wanted]
        if candidates and #candidates > 0 then
            -- Pick the LAST one (most recent in tree walk order)
            local best = candidates[#candidates]

            if wanted == "Continue" then
                local now = hs.timer.secondsSinceEpoch()
                if (now - lastContinueClickTime) < CONTINUE_COOLDOWN then
                    return  -- cooldown not expired yet
                end
                lastContinueClickTime = now
            end

            best.app:activate()
            hs.timer.usleep(200000)
            if clickButton(best) then
                print("✅ clicked " .. wanted)
            else
                print("⚠️  AXPress failed for " .. wanted)
            end
            return
        end
    end
end

-- ── Toggle watcher ──────────────────────────────────────────

hs.hotkey.bind({ "ctrl", "alt", "cmd" }, "D", function()
    if watcherTimer then
        watcherTimer:stop()
        watcherTimer = nil
        lastContinueClickTime = 0
        hs.alert.show("⏹ watcher stopped")
        print("⏹ watcher stopped")
    else
        lastContinueClickTime = 0
        watcherTimer = hs.timer.doEvery(POLL_INTERVAL, tick)
        tick()  -- run immediately
        hs.alert.show("▶️ watcher started")
        print("▶️ watcher started")
    end
end)

-- ── Debug: dump every button in WebStorm's AX tree ──────────

hs.hotkey.bind({ "ctrl", "alt", "cmd" }, "B", function()
    print("\n🔍 === DEBUG DUMP ===")
    local apps = findAllWebStorms()
    if #apps == 0 then
        print("❌ WebStorm not running")
        hs.alert.show("❌ WebStorm not found")
        return
    end
    print("✅ Found " .. #apps .. " WebStorm process(es)")

    local totalCount = 0

    local function dumpWalk(el, depth)
        if not el or depth > 25 then return end
        local role = getStr(el, "AXRole") or ""
        if role == "AXButton" then
            local title = getStr(el, "AXTitle") or ""
            local desc  = getStr(el, "AXDescription") or ""
            local value = getStr(el, "AXValue") or ""
            local help  = getStr(el, "AXHelp") or ""
            if title ~= "" or desc ~= "" or value ~= "" or help ~= "" then
                totalCount = totalCount + 1
                print(string.format("   BTN[%d] depth=%d title=%q desc=%q value=%q help=%q",
                    totalCount, depth, title, desc, value, help))
            end
        end
        local ok2, kids = pcall(function() return el:attributeValue("AXChildren") end)
        if ok2 and kids then
            for _, k in ipairs(kids) do dumpWalk(k, depth + 1) end
        end
    end

    for pi, app in ipairs(apps) do
        print("   === process " .. pi .. ": pid=" .. tostring(app:pid()) .. " ===")
        local axApp = hs.axuielement.applicationElement(app)
        if not axApp then
            print("   ❌ Cannot get AX element")
        else
            local ok, wins = pcall(function() return axApp:attributeValue("AXWindows") end)
            if not ok or not wins then
                print("   ❌ Cannot read AXWindows")
            else
                print("   windows: " .. #wins)
                for i, w in ipairs(wins) do
                    print("   -- window " .. i .. ": " .. (getStr(w, "AXTitle") or "(untitled)"))
                    dumpWalk(w, 0)
                end
            end
        end
    end
    print("   total buttons with text: " .. totalCount)
    print("🔍 === END DUMP ===\n")
    hs.alert.show("🔍 Dumped " .. totalCount .. " buttons from " .. #apps .. " process(es)")
end)

print("🚀 Copilot Yes-Man ready — Ctrl+Opt+Cmd+D to start/stop | Ctrl+Opt+Cmd+B to debug")

