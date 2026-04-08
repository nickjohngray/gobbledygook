-- ═══════════════════════════════════════════════════════════════
-- gobbledygook / Hammerspoon init.lua
--
-- This file is symlinked to ~/.hammerspoon/init.lua
-- It loads all Hammerspoon modules from this repo.
-- ═══════════════════════════════════════════════════════════════

-- Resolve the real directory of this file (follows symlink)
-- hs.configdir points to ~/.hammerspoon, but init.lua is a symlink
-- into the gobbledygook repo. We resolve via the symlink target.
local handle = io.popen("dirname \"$(readlink ~/.hammerspoon/init.lua || echo ~/.hammerspoon/init.lua)\"")
local realDir = handle:read("*a"):gsub("%s+$", "")
handle:close()

-- Load modules
dofile(realDir .. "/copilot-yesman.lua")

print("🔧 gobbledygook Hammerspoon config loaded")

