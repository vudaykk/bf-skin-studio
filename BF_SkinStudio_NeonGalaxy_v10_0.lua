--====================================================================
-- BF Skin Studio - Neon Galaxy v10.0 (VFX Pro & Debug Edition)
-- Engineered for:
--   * Owner-aware recoloring for local Tools and recent local casts
--   * NPC / other-player / movement-effect protection before recoloring
--   * Event-driven property locks for supported visual properties
--   * Bounded per-frame VFX queue and capped weapon highlights
--   * Live telemetry, probe/inspector, log export and cache controls
--   * Client-side visual tint only; it does not replace source texture images
--====================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end

local SAVE_FILE = "BF_SkinStudio_Loadouts.json"
local ENGINE_HIGHLIGHT_CAP = 24
local PERF_HIGHLIGHT_CAP = 12
local QUEUE_BUDGET_NORMAL = 55
local QUEUE_BUDGET_PERF = 22
local QUEUE_TIME_BUDGET = 0.003 -- 3ms max per frame to prevent frame spikes
local LOG_MAX_ENTRIES = 30

--====================================================================
-- CLEAN PREVIOUS INSTANCE (Prevents duplicate loops/connections)
--====================================================================
local env = (getgenv and getgenv()) or _G
if env.__BF_SKIN_STUDIO_CLEANUP then
	pcall(env.__BF_SKIN_STUDIO_CLEANUP)
	env.__BF_SKIN_STUDIO_CLEANUP = nil
end

pcall(function()
	local old = CoreGui:FindFirstChild("BF_SkinStudio_NeonGalaxy")
	if old then old:Destroy() end
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then
		local old2 = pg:FindFirstChild("BF_SkinStudio_NeonGalaxy")
		if old2 then old2:Destroy() end
	end
end)

--====================================================================
-- 16 CANON PRESET SKINS
--====================================================================
local SKIN_ORDER = {
	"Galaxy Empyrean",
	"Ember Kitsune",
	"Purple Lightning",
	"Blue Lightning",
	"Green Lightning",
	"Red Lightning",
	"Yellow Lightning",
	"Super Spirit Pain",
	"Azure Kitsune",
	"Ember West Dragon",
	"Crimson Empyrean",
	"Celestial Pain",
	"Torment Pain",
	"Sadness Pain",
	"Divine Portal",
	"Hellfire Gas",
}

local PRESET_SKINS = {
	["Galaxy Empyrean"] = {
		accent = Color3.fromRGB(157, 68, 255),
		stops = {
			{ name = "Đen vũ trụ sâu", color = Color3.fromRGB(11, 12, 22), weight = 10 },
			{ name = "Xanh nửa đêm", color = Color3.fromRGB(20, 26, 61), weight = 10 },
			{ name = "Tím hoàng gia đậm", color = Color3.fromRGB(78, 32, 138), weight = 12 },
			{ name = "Tím neon rực", color = Color3.fromRGB(157, 68, 255), weight = 15 },
			{ name = "Hồng tím rực rỡ", color = Color3.fromRGB(214, 92, 255), weight = 10 },
			{ name = "Tím oải hương nhạt", color = Color3.fromRGB(205, 164, 255), weight = 8 },
			{ name = "Xanh mòng két sáng", color = Color3.fromRGB(28, 196, 212), weight = 8 },
			{ name = "Xanh ngọc lam điện tử", color = Color3.fromRGB(0, 229, 255), weight = 10 },
			{ name = "Vàng kim rực sáng", color = Color3.fromRGB(255, 215, 64), weight = 7 },
			{ name = "Vàng cam hổ phách", color = Color3.fromRGB(255, 160, 0), weight = 5 },
			{ name = "Trắng ánh sao", color = Color3.fromRGB(245, 248, 255), weight = 5 },
		},
	},
	["Ember Kitsune"] = {
		accent = Color3.fromRGB(255, 115, 20),
		stops = {
			{ name = "Nâu đỏ sẫm", color = Color3.fromRGB(95, 18, 18), weight = 10 },
			{ name = "Đỏ thẫm", color = Color3.fromRGB(168, 14, 28), weight = 15 },
			{ name = "Đỏ tươi rực", color = Color3.fromRGB(235, 35, 35), weight = 20 },
			{ name = "Cam cháy", color = Color3.fromRGB(255, 115, 20), weight = 20 },
			{ name = "Vàng hổ phách", color = Color3.fromRGB(255, 175, 25), weight = 12 },
			{ name = "Vàng chanh rực sáng", color = Color3.fromRGB(255, 232, 75), weight = 8 },
			{ name = "Xám kem nhạt", color = Color3.fromRGB(212, 200, 194), weight = 7 },
			{ name = "Trắng ngà ấm", color = Color3.fromRGB(245, 240, 232), weight = 8 },
		},
	},
	["Purple Lightning"] = {
		accent = Color3.fromRGB(187, 85, 255),
		stops = {
			{ name = "Đen tuyền", color = Color3.fromRGB(15, 15, 20), weight = 12 },
			{ name = "Đen than ánh tím", color = Color3.fromRGB(34, 26, 46), weight = 13 },
			{ name = "Tím đậm", color = Color3.fromRGB(110, 42, 185), weight = 20 },
			{ name = "Tím neon sáng", color = Color3.fromRGB(187, 85, 255), weight = 28 },
			{ name = "Tím oải hương sáng", color = Color3.fromRGB(224, 158, 255), weight = 17 },
			{ name = "Hồng tím pastel", color = Color3.fromRGB(242, 198, 255), weight = 10 },
		},
	},
	["Blue Lightning"] = {
		accent = Color3.fromRGB(0, 240, 255),
		stops = {
			{ name = "Xanh nửa đêm", color = Color3.fromRGB(12, 24, 78), weight = 12 },
			{ name = "Xanh dương bão tố", color = Color3.fromRGB(25, 48, 96), weight = 13 },
			{ name = "Xanh coban đậm", color = Color3.fromRGB(22, 62, 168), weight = 20 },
			{ name = "Xanh dương điện tử", color = Color3.fromRGB(35, 130, 255), weight = 25 },
			{ name = "Xanh cyan rực", color = Color3.fromRGB(0, 240, 255), weight = 20 },
			{ name = "Trắng xanh băng", color = Color3.fromRGB(190, 252, 255), weight = 10 },
		},
	},
	["Green Lightning"] = {
		accent = Color3.fromRGB(57, 255, 20),
		stops = {
			{ name = "Đen tuyền", color = Color3.fromRGB(12, 16, 14), weight = 12 },
			{ name = "Xanh rêu đen", color = Color3.fromRGB(22, 42, 28), weight = 13 },
			{ name = "Xanh lục bảo đậm", color = Color3.fromRGB(16, 128, 52), weight = 20 },
			{ name = "Xanh lá neon", color = Color3.fromRGB(57, 255, 20), weight = 28 },
			{ name = "Xanh lá mạ sáng", color = Color3.fromRGB(158, 255, 110), weight = 17 },
			{ name = "Trắng xanh bạc hà", color = Color3.fromRGB(220, 255, 215), weight = 10 },
		},
	},
	["Red Lightning"] = {
		accent = Color3.fromRGB(255, 72, 72),
		stops = {
			{ name = "Đỏ đô sẫm", color = Color3.fromRGB(115, 12, 20), weight = 18 },
			{ name = "Đỏ thắm rực", color = Color3.fromRGB(214, 24, 34), weight = 27 },
			{ name = "Đỏ san hô sáng", color = Color3.fromRGB(255, 72, 72), weight = 28 },
			{ name = "Hồng đỏ nhạt", color = Color3.fromRGB(255, 148, 148), weight = 17 },
			{ name = "Trắng hồng nhạt", color = Color3.fromRGB(255, 218, 218), weight = 10 },
		},
	},
	["Yellow Lightning"] = {
		accent = Color3.fromRGB(255, 234, 48),
		stops = {
			{ name = "Cam vàng đậm", color = Color3.fromRGB(214, 112, 0), weight = 15 },
			{ name = "Vàng hổ phách rực", color = Color3.fromRGB(255, 168, 18), weight = 25 },
			{ name = "Vàng chanh rực", color = Color3.fromRGB(255, 234, 48), weight = 32 },
			{ name = "Vàng kem nhạt", color = Color3.fromRGB(255, 246, 150), weight = 18 },
			{ name = "Trắng vàng ấm", color = Color3.fromRGB(255, 253, 224), weight = 10 },
		},
	},
	["Super Spirit Pain"] = {
		accent = Color3.fromRGB(0, 245, 255),
		stops = {
			{ name = "Vàng kim rực", color = Color3.fromRGB(255, 221, 28), weight = 20 },
			{ name = "Vàng cam", color = Color3.fromRGB(255, 156, 20), weight = 12 },
			{ name = "Xanh ngọc lam", color = Color3.fromRGB(36, 209, 214), weight = 18 },
			{ name = "Xanh da trời đậm", color = Color3.fromRGB(64, 158, 232), weight = 15 },
			{ name = "Xanh da trời nhạt", color = Color3.fromRGB(118, 208, 255), weight = 13 },
			{ name = "Xanh cyan điện tử", color = Color3.fromRGB(0, 245, 255), weight = 14 },
			{ name = "Trắng tinh khiết", color = Color3.fromRGB(255, 255, 255), weight = 8 },
		},
	},
	["Azure Kitsune"] = {
		accent = Color3.fromRGB(0, 210, 255),
		stops = {
			{ name = "Xanh đen sâu", color = Color3.fromRGB(10, 18, 42), weight = 14 },
			{ name = "Xanh dương thẫm", color = Color3.fromRGB(22, 68, 175), weight = 24 },
			{ name = "Xanh thiên thanh", color = Color3.fromRGB(30, 155, 255), weight = 28 },
			{ name = "Xanh ngọc sáng", color = Color3.fromRGB(0, 235, 255), weight = 22 },
			{ name = "Trắng băng", color = Color3.fromRGB(225, 250, 255), weight = 12 },
		},
	},
	["Ember West Dragon"] = {
		accent = Color3.fromRGB(255, 100, 20),
		stops = {
			{ name = "Than tro sẫm", color = Color3.fromRGB(28, 16, 18), weight = 14 },
			{ name = "Đỏ dung nham", color = Color3.fromRGB(190, 28, 24), weight = 26 },
			{ name = "Cam rực", color = Color3.fromRGB(255, 105, 18), weight = 30 },
			{ name = "Vàng lửa", color = Color3.fromRGB(255, 205, 45), weight = 20 },
			{ name = "Trắng lõi nhiệt", color = Color3.fromRGB(255, 245, 205), weight = 10 },
		},
	},
	["Crimson Empyrean"] = {
		accent = Color3.fromRGB(235, 30, 65),
		stops = {
			{ name = "Đen huyết", color = Color3.fromRGB(22, 8, 14), weight = 16 },
			{ name = "Đỏ rượu vang", color = Color3.fromRGB(130, 12, 34), weight = 24 },
			{ name = "Đỏ thẫm rực", color = Color3.fromRGB(225, 28, 58), weight = 30 },
			{ name = "Hồng ruby", color = Color3.fromRGB(255, 92, 130), weight = 20 },
			{ name = "Trắng ánh hồng", color = Color3.fromRGB(255, 224, 235), weight = 10 },
		},
	},
	["Celestial Pain"] = {
		accent = Color3.fromRGB(135, 180, 255),
		stops = {
			{ name = "Tím chàm sâu", color = Color3.fromRGB(28, 24, 72), weight = 15 },
			{ name = "Xanh hoàng gia", color = Color3.fromRGB(72, 108, 235), weight = 25 },
			{ name = "Xanh thiên hà", color = Color3.fromRGB(135, 185, 255), weight = 25 },
			{ name = "Vàng ánh sao", color = Color3.fromRGB(255, 228, 120), weight = 20 },
			{ name = "Trắng tinh vân", color = Color3.fromRGB(245, 250, 255), weight = 15 },
		},
	},
	["Torment Pain"] = {
		accent = Color3.fromRGB(175, 40, 255),
		stops = {
			{ name = "Đen vực thẳm", color = Color3.fromRGB(14, 10, 22), weight = 18 },
			{ name = "Đỏ tía", color = Color3.fromRGB(125, 18, 82), weight = 24 },
			{ name = "Tím ma mị", color = Color3.fromRGB(175, 40, 255), weight = 30 },
			{ name = "Hồng neon", color = Color3.fromRGB(255, 80, 195), weight = 18 },
			{ name = "Trắng tím", color = Color3.fromRGB(245, 215, 255), weight = 10 },
		},
	},
	["Sadness Pain"] = {
		accent = Color3.fromRGB(80, 145, 255),
		stops = {
			{ name = "Xanh biển thẫm", color = Color3.fromRGB(14, 24, 52), weight = 18 },
			{ name = "Xanh xám mưa", color = Color3.fromRGB(48, 82, 145), weight = 26 },
			{ name = "Xanh lam dịu", color = Color3.fromRGB(85, 150, 255), weight = 30 },
			{ name = "Xanh băng nhạt", color = Color3.fromRGB(165, 215, 255), weight = 16 },
			{ name = "Trắng sương", color = Color3.fromRGB(232, 244, 255), weight = 10 },
		},
	},
	["Divine Portal"] = {
		accent = Color3.fromRGB(255, 215, 95),
		stops = {
			{ name = "Xanh không gian", color = Color3.fromRGB(24, 34, 88), weight = 16 },
			{ name = "Ngọc lam thần thánh", color = Color3.fromRGB(42, 198, 225), weight = 24 },
			{ name = "Vàng thần thánh", color = Color3.fromRGB(255, 205, 68), weight = 30 },
			{ name = "Vàng nhạt rực", color = Color3.fromRGB(255, 238, 150), weight = 18 },
			{ name = "Trắng thánh quang", color = Color3.fromRGB(255, 252, 235), weight = 12 },
		},
	},
	["Hellfire Gas"] = {
		accent = Color3.fromRGB(155, 255, 85),
		stops = {
			{ name = "Đen khói độc", color = Color3.fromRGB(16, 20, 18), weight = 16 },
			{ name = "Tím khí độc", color = Color3.fromRGB(95, 28, 145), weight = 22 },
			{ name = "Xanh độc tố", color = Color3.fromRGB(48, 210, 75), weight = 28 },
			{ name = "Xanh neon axit", color = Color3.fromRGB(165, 255, 75), weight = 22 },
			{ name = "Trắng khói sáng", color = Color3.fromRGB(228, 255, 215), weight = 12 },
		},
	},
}

--====================================================================
-- CONFIGURATION & RUNTIME CACHES (Weak tables prevent memory leaks)
--====================================================================
local DEFAULT_CONFIG = {
	Enabled = true,
	ActiveCategory = "Sword",
	SelectedTarget = "Mặc định danh mục",
	CategorySkins = {
		Sword = "Galaxy Empyrean",
		Fruit = "Galaxy Empyrean",
		Gun = "Ember West Dragon",
		Melee = "Super Spirit Pain",
	},
	ItemSkins = {},
	CustomWeights = {},
	GlowMode = "White",
	GlowIntensity = 0.75,
	OutlineOpacity = 0.75,
	OwnVFXOnly = true,
	KeepOriginalKen = true,
	-- v10.0 options (strict ownership and supported visual-property coverage)
	RecolorLights = true,
	RecolorOverlays = true, -- Decals, Textures, SurfaceAppearance, BillboardGui/SurfaceGui
	AllowVFXMaterials = true, -- Allow Ice/Rock/Lava/Snow inside VFX folders
	PerformanceMode = false,
	DebugTagAttributes = false, -- Off by default (saves CPU on combat spawns)
	DebugProbeActive = false,
}

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local r = {}
	for k, v in pairs(t) do r[k] = deepCopy(v) end
	return r
end

local Config = deepCopy(DEFAULT_CONFIG)

local GlobalConns = {}
local function trackGlobalConn(conn)
	if conn then table.insert(GlobalConns, conn) end
	return conn
end

local OriginalProps = setmetatable({}, { __mode = "k" })
local InstanceLockConns = setmetatable({}, { __mode = "k" })
local InstanceTargetState = setmetatable({}, { __mode = "k" })
local TransparencyWatchConns = setmetatable({}, { __mode = "k" })
local StudioHighlights = setmetatable({}, { __mode = "k" })
local ActiveHighlightCount = 0

local RootSkinCache = setmetatable({}, { __mode = "k" })
local PaletteCache = {}
local GlobalIDCounter = 0
local ActiveLockCount = 0
local TrackedPropCount = 0

local LastCastTime = 0
local LastCastCategory = "Sword"
local LastCastToolName = nil
local LastCastKey = "M1"
local LastAimPos = nil
local KeysHeld = {}

-- Cached Workspace Folders (Avoids repeated FindFirstChild per descendant)
local FolderCache = {
	Map = nil,
	Boats = nil,
	NPCs = nil,
	Enemies = nil,
	Bosses = nil,
	SeaBeasts = nil,
	Effects = nil,
	_WorldOrigin = nil,
	FX = nil,
	Projectiles = nil,
	Bullets = nil,
}

local function refreshFolderCache()
	for name in pairs(FolderCache) do
		FolderCache[name] = Workspace:FindFirstChild(name)
	end
end
refreshFolderCache()

trackGlobalConn(Workspace.ChildAdded:Connect(function(ch)
	if FolderCache[ch.Name] == nil and (
		ch.Name == "Map" or ch.Name == "Boats" or ch.Name == "NPCs" or
		ch.Name == "Enemies" or ch.Name == "Bosses" or ch.Name == "SeaBeasts" or
		ch.Name == "Effects" or ch.Name == "_WorldOrigin" or ch.Name == "FX" or
		ch.Name == "Projectiles" or ch.Name == "Bullets"
	) then
		FolderCache[ch.Name] = ch
	elseif FolderCache[ch.Name] ~= nil then
		FolderCache[ch.Name] = ch
	end
end))
trackGlobalConn(Workspace.ChildRemoved:Connect(function(ch)
	if FolderCache[ch.Name] == ch then
		FolderCache[ch.Name] = nil
	end
end))

--====================================================================
-- DEBUG TELEMETRY & RING-BUFFER LOGGER
--====================================================================
local DebugStats = {
	Recolored = 0,
	Protected = 0,
	SkippedOther = 0,
	SkippedQueue = 0,
	LockOverrides = 0,
	Unsupported = 0,
	LastQueueDepth = 0,
	FPS = 60,
	FrameMs = 16.6,
}

local DebugLogs = {}
local DebugLogHead = 0
local DebugLogFilter = "ALL" -- "ALL", "OK", "PROT", "MISS", "LOCK"
local UnknownClasses = {}
local OnDebugLogUpdated = nil

local function pushDebugLog(status, cls, name, detail)
	local entry = {
		t = os.date("%H:%M:%S"),
		status = status, -- "OK", "PROT", "MISS", "LOCK"
		cls = tostring(cls or "?"),
		name = tostring(name or "?"),
		detail = tostring(detail or ""),
	}
	DebugLogHead = (DebugLogHead % LOG_MAX_ENTRIES) + 1
	DebugLogs[DebugLogHead] = entry
	if OnDebugLogUpdated then OnDebugLogUpdated() end
end

local function getOrderedLogs(filter)
	local out = {}
	for i = 0, LOG_MAX_ENTRIES - 1 do
		local idx = ((DebugLogHead - 1 - i) % LOG_MAX_ENTRIES) + 1
		local e = DebugLogs[idx]
		if e then
			if not filter or filter == "ALL" or e.status == filter then
				table.insert(out, e)
			end
		end
	end
	return out
end

local function copyToClipboard(str)
	if setclipboard then
		return pcall(setclipboard, str)
	elseif toclipboard then
		return pcall(toclipboard, str)
	elseif syn and syn.write_clipboard then
		return pcall(syn.write_clipboard, str)
	end
	return false
end

--====================================================================
--====================================================================
-- CLASSIFIER & TAGGING (v10: path-aware; categories are actually enforced)
--====================================================================
local VFX_CONTAINER_NAMES
local CLASSIFIER_RULES = {
    { cat = "Move_Dash", tokens = { "dash", "dodge", "roll", "evade", "quickstep" } },
    { cat = "Move_Soru", tokens = { "soru", "flashstep", "shave" } },
    { cat = "Move_Jump", tokens = { "geppo", "skyjump", "airjump", "doublejump" } },
    { cat = "Haki_Ken", tokens = { "ken", "observation", "instinct" } },
    { cat = "Haki_Buso", tokens = { "buso", "armament", "haki", "aura" } },
    { cat = "Haki_Conqueror", tokens = { "conqueror", "haoshoku", "kingshaki" } },
    { cat = "Race_V4", tokens = { "racev4", "awakening", "cyborg", "ghoul", "mink", "angel", "shark", "draco" } },
    { cat = "Status_Effect", tokens = { "burn", "freeze", "frozen", "stun", "poison", "bleed", "slow", "shock" } },
    { cat = "Summon_Entity", tokens = { "summon", "spirit", "seabeast", "pet", "clone", "shadow", "dragonmodel" } },
    { cat = "Micro_Particle", tokens = { "spark", "ember", "dust", "smoke", "orb", "dot", "speck", "tiny" } },
}

local MOVEMENT_EXCLUDE_TOKENS = {
    "dash", "dodge", "roll", "evade", "quickstep", "soru", "flashstep", "shave",
    "geppo", "skyjump", "airjump", "doublejump",
}

local Engine = {}

function Engine.normalizeName(value)
    local normalized = string.lower(tostring(value or "")):gsub("[%s%p_]+", "")
    return normalized
end

function Engine.getContextNames(inst, maxDepth)
    local names = {}
    local cur = inst
    local depth = 0
    maxDepth = maxDepth or 10
    while cur and cur ~= Workspace and depth < maxDepth do
        table.insert(names, Engine.normalizeName(cur.Name))
        if cur:IsA("Tool") then break end
        if cur == LocalPlayer.Character or VFX_CONTAINER_NAMES[cur.Name] then break end
        cur = cur.Parent
        depth = depth + 1
    end
    return names
end

function Engine.contextHasToken(inst, tokens)
    for _, name in ipairs(Engine.getContextNames(inst, 10)) do
        for _, token in ipairs(tokens) do
            if string.find(name, Engine.normalizeName(token), 1, true) then
                return true, token
            end
        end
    end
    return false, nil
end

function Engine.classifyNameCategory(inst)
    for _, rule in ipairs(CLASSIFIER_RULES) do
        if Engine.contextHasToken(inst, rule.tokens) then return rule.cat end
    end
    if inst:IsA("ParticleEmitter") then return "Micro_Particle" end
    if inst:IsA("Trail") or inst:IsA("Beam") then return "Skill_Trail" end
    return "Feature_Obj"
end

local MemTags = setmetatable({}, { __mode = "k" })

function Engine.tagEntity(inst, domainPrefix, subLabel, forceAttr)
    if not inst then return nil end
    local existing = MemTags[inst]
    if existing and not forceAttr then return existing end

    GlobalIDCounter = GlobalIDCounter + 1
    local sysCat = Engine.classifyNameCategory(inst)
    local cleanSub = tostring(subLabel or sysCat):gsub("[%s%p]+", "")
    local cleanName = tostring(inst.Name):gsub("[%s%p]+", "")
    local tagStr = string.format("%s_%s_%s_%d", domainPrefix, cleanSub, cleanName, GlobalIDCounter)
    MemTags[inst] = tagStr

    if forceAttr or Config.DebugTagAttributes then
        pcall(function()
            inst:SetAttribute("BF_ID", GlobalIDCounter)
            inst:SetAttribute("BF_Domain", domainPrefix)
            inst:SetAttribute("BF_Class", sysCat)
            inst:SetAttribute("BF_Tag", tagStr)
        end)
    end
    return tagStr
end

local isWorldTagging = false
function Engine.tagAllWorldAsync(onDone)
    if isWorldTagging then return end
    isWorldTagging = true
    task.spawn(function()
        local count = 0
        if LocalPlayer.Character then Engine.tagEntity(LocalPlayer.Character, "Self", LocalPlayer.Name, true) end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                Engine.tagEntity(plr.Character, "OtherPlayer", plr.Name, true)
            end
        end
        for _, folderName in ipairs({ "Enemies", "NPCs", "Bosses", "SeaBeasts" }) do
            local folder = FolderCache[folderName] or Workspace:FindFirstChild(folderName)
            if folder then
                for _, child in ipairs(folder:GetChildren()) do
                    Engine.tagEntity(child, (folderName == "NPCs") and "NPC_Quest" or "Mob_Enemy", child.Name, true)
                    count = count + 1
                    if count % 150 == 0 then task.wait() end
                end
            end
        end
        local mapFolder = FolderCache.Map or Workspace:FindFirstChild("Map")
        if mapFolder then
            for _, desc in ipairs(mapFolder:GetDescendants()) do
                if desc:IsA("BasePart") or desc:IsA("Model") or desc:IsA("ParticleEmitter") or desc:IsA("Beam") or desc:IsA("Trail") then
                    Engine.tagEntity(desc, "Map", "Obj", true)
                    count = count + 1
                    if count % 150 == 0 then task.wait() end
                end
            end
        end
        isWorldTagging = false
        pushDebugLog("OK", "WorldTag", "MapScan", "Tagged " .. tostring(count) .. " objects")
        if onDone then onDone(count) end
    end)
end

--====================================================================
-- PROTECTION FILTERS (v10: NPC/player/movement protection before ownership)
--====================================================================
local EXCLUDED_MATERIALS = {
    [Enum.Material.Water] = true, [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true,
    [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true, [Enum.Material.Rock] = true,
    [Enum.Material.Slate] = true, [Enum.Material.Sand] = true, [Enum.Material.Mud] = true,
    [Enum.Material.Pebble] = true, [Enum.Material.Ground] = true, [Enum.Material.Asphalt] = true,
    [Enum.Material.Basalt] = true, [Enum.Material.CrackedLava] = true, [Enum.Material.Glacier] = true,
    [Enum.Material.Snow] = true, [Enum.Material.Ice] = true, [Enum.Material.Salt] = true,
    [Enum.Material.Sandstone] = true, [Enum.Material.Limestone] = true, [Enum.Material.Cobblestone] = true,
    [Enum.Material.Brick] = true, [Enum.Material.Concrete] = true, [Enum.Material.Pavement] = true,
}

local STRICT_TREE_ROCK_TOKENS = {
    "tree", "leaves", "leaf", "trunk", "branch", "foliage", "bush",
    "boulder", "cliff", "treedebris", "wooddebris", "ocean", "seabase",
}

local AVATAR_BODY_PARTS = {
    Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
    LeftArm = true, RightArm = true, LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
    RightUpperArm = true, RightLowerArm = true, RightHand = true,
    LeftLeg = true, RightLeg = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
    RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
    HumanoidRootPart = true,
}

VFX_CONTAINER_NAMES = {
    Effects = true, _WorldOrigin = true, FX = true, Projectiles = true,
    Bullets = true, Terrain = true,
}

local PROTECTED_ANCESTOR_NAMES = {
    npcs = true, npc = true, enemies = true, enemy = true, bosses = true,
    boss = true, seabeasts = true, boats = true, questnpcs = true,
}

function Engine.isInVFXContainer(inst)
    for _, key in ipairs({ "Effects", "_WorldOrigin", "FX", "Projectiles", "Bullets" }) do
        local folder = FolderCache[key]
        if folder and (inst == folder or inst:IsDescendantOf(folder)) then return true end
    end
    local camera = Workspace.CurrentCamera
    if camera and inst:IsDescendantOf(camera) then return true end
    return false
end

function Engine.isProtectedInstance(inst)
    if not inst or not inst.Parent then return true, "NilOrUnparented" end
    if inst == Workspace or inst == Workspace.Terrain then return true, "WorkspaceRoot" end
    if inst:IsA("Lighting") or inst:IsA("PostEffect") or inst:IsA("Sky") or inst:IsA("Atmosphere") then
        return true, "EnvironmentLighting"
    end

    if Engine.contextHasToken(inst, MOVEMENT_EXCLUDE_TOKENS) then return true, "MovementVFX" end

    if Config.KeepOriginalKen then
        local hit = Engine.contextHasToken(inst, { "ken", "observation", "instinct" })
        if hit then return true, "Haki_Ken" end
    end

    local char = LocalPlayer.Character
    local ownBackpack = LocalPlayer:FindFirstChild("Backpack")
    local tool = inst:IsA("Tool") and inst or inst:FindFirstAncestorOfClass("Tool")
    local ownTool = tool and ((char and tool:IsDescendantOf(char)) or (ownBackpack and tool:IsDescendantOf(ownBackpack))) or false
    if tool and not ownTool then return true, "OtherPlayerTool" end

    local mapFolder = FolderCache.Map
    if mapFolder and (inst == mapFolder or inst:IsDescendantOf(mapFolder)) then return true, "MapFolder" end

    local current = inst
    local depth = 0
    while current and current ~= Workspace and depth < 20 do
        local normalized = Engine.normalizeName(current.Name)
        local isContainer = current:IsA("Folder") or current:IsA("Model")
        local hasNpcName = string.find(normalized, "npc", 1, true)
            or string.find(normalized, "enemy", 1, true)
            or string.find(normalized, "boss", 1, true)
        if current ~= char and isContainer and (PROTECTED_ANCESTOR_NAMES[normalized] or hasNpcName) then
            return true, "ProtectedContainer:" .. tostring(current.Name)
        end
        if current:IsA("Model") then
            local humanoid = current:FindFirstChildOfClass("Humanoid")
            if humanoid and current ~= char then
                return true, "NonLocalHumanoidModel"
            end
            if current ~= char and (string.find(normalized, "npc", 1, true) or string.find(normalized, "enemy", 1, true)
                or string.find(normalized, "boss", 1, true)) then
                return true, "NPCOrEnemyModelName"
            end
        end
        current = current.Parent
        depth = depth + 1
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and inst:IsDescendantOf(player.Character) then
            return true, "OtherPlayer"
        end
    end

    if char and inst:IsDescendantOf(char) then
        if inst:IsA("Accessory") or inst:FindFirstAncestorOfClass("Accessory")
            or inst:IsA("Shirt") or inst:IsA("Pants") or inst:IsA("ShirtGraphic")
            or inst:IsA("BodyColors") or inst:IsA("Humanoid") then
            return true, "SelfAvatar"
        end
        if inst:IsA("BasePart") and AVATAR_BODY_PARTS[inst.Name] then
            return true, "SelfBodyPart"
        end
    end

    if inst:IsA("Light") and not Config.RecolorLights then return true, "LightDisabled" end

    local inVFX = Engine.isInVFXContainer(inst)
    -- Map/environment material filtering must not reject local Tool parts or local-character VFX.
    if inst:IsA("BasePart") and not ownTool and not (char and inst:IsDescendantOf(char)) then
        if (not inVFX or not Config.AllowVFXMaterials) and EXCLUDED_MATERIALS[inst.Material] then
            return true, "Material:" .. inst.Material.Name
        end
        local sizeLimit = inVFX and 380 or 140
        if inst.Size.X > sizeLimit or inst.Size.Z > sizeLimit or inst.Size.Magnitude > (sizeLimit * 1.8) then
            return true, "LargePart:" .. math.floor(inst.Size.Magnitude)
        end
    end

    if not inVFX then
        local cur = inst
        local scanDepth = 0
        while cur and cur ~= Workspace and scanDepth < 8 do
            local lowName = Engine.normalizeName(cur.Name)
            for _, token in ipairs(STRICT_TREE_ROCK_TOKENS) do
                if string.find(lowName, Engine.normalizeName(token), 1, true) then
                    return true, "EnvToken:" .. token
                end
            end
            cur = cur.Parent
            scanDepth = scanDepth + 1
        end
    end

    return false, nil
end

--====================================================================
-- TOOL / CATEGORY DETECTION & OWNER-AWARE VFX ROOT RESOLUTION
--====================================================================
local TOOL_NAME_HINTS = {
    Fruit = {
        kitsune=true, dragon=true, yeti=true, spirit=true, rumble=true, portal=true, pain=true,
        gas=true, trex=true, mammoth=true, buddha=true, dough=true, leopard=true, control=true,
        venom=true, shadow=true, blizzard=true, phoenix=true, sound=true, spider=true, love=true,
        quake=true, magma=true, light=true, dark=true, sand=true, flame=true, ice=true, rubber=true,
        barrier=true, ghost=true, falcon=true, diamond=true, spring=true, chop=true, smoke=true,
        spike=true, rocket=true,
    },
    Gun = {
        dragonstorm=true, soulguitar=true, skullguitar=true, kabucha=true, acidumrifle=true,
        serpentbow=true, flintlock=true, musket=true, bazooka=true, cannon=true, slingshot=true,
    },
    Melee = {
        godhuman=true, sanguineart=true, sharkmankarate=true, electricclaw=true, deathstep=true,
        dragontalon=true, superhuman=true, darkstep=true, waterkungfu=true, fishmankarate=true,
        dragonbreath=true, combat=true,
    },
}

function Engine.getToolAncestor(inst)
    if not inst then return nil end
    if inst:IsA("Tool") then return inst end
    return inst:FindFirstAncestorOfClass("Tool")
end

function Engine.isLocalTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    return (char and tool:IsDescendantOf(char)) or (backpack and tool:IsDescendantOf(backpack)) or false
end

function Engine.detectToolCategory(tool)
    if not tool or not tool:IsA("Tool") then return "Sword" end
    local tip = string.lower(tostring(tool.ToolTip or ""))
    local name = Engine.normalizeName(tool.Name)

    if string.find(tip, "gun", 1, true) or TOOL_NAME_HINTS.Gun[name] then return "Gun" end
    if string.find(tip, "blox fruit", 1, true) or string.find(tip, "fruit", 1, true) or TOOL_NAME_HINTS.Fruit[name] then
        return "Fruit"
    end
    if string.find(tip, "melee", 1, true) or string.find(tip, "fighting", 1, true) or TOOL_NAME_HINTS.Melee[name] then
        return "Melee"
    end
    return "Sword"
end

function Engine.getEquippedTool()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Tool") or nil
end

function Engine.getAllPlayerTools()
    local list, seen = {}, {}
    local function scan(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") and not seen[child] then
                seen[child] = true
                table.insert(list, child)
            end
        end
    end
    scan(LocalPlayer.Character)
    scan(LocalPlayer:FindFirstChild("Backpack"))
    return list
end

function Engine.getSkinForTool(toolName, category)
    if toolName and Config.ItemSkins[toolName] then return Config.ItemSkins[toolName] end
    return Config.CategorySkins[category or Config.ActiveCategory] or "Galaxy Empyrean"
end

local STRICT_VFX_HINTS = {
    { kw = "dragonstorm", cat = "Gun", tool = "Dragonstorm" },
    { kw = "dragonheart", cat = "Sword", tool = "Dragonheart" },
    { kw = "sharkanchor", cat = "Sword", tool = "Shark Anchor" },
    { kw = "soulguitar", cat = "Gun", tool = "Soul Guitar" },
    { kw = "skullguitar", cat = "Gun", tool = "Skull Guitar" },
    { kw = "godhuman", cat = "Melee", tool = "Godhuman" },
    { kw = "sanguineart", cat = "Melee", tool = "Sanguine Art" },
    { kw = "kitsune", cat = "Fruit" },
    { kw = "spirit", cat = "Fruit" },
    { kw = "lightning", cat = "Fruit" },
    { kw = "rumble", cat = "Fruit" },
    { kw = "portal", cat = "Fruit" },
    { kw = "pain", cat = "Fruit" },
    { kw = "gas", cat = "Fruit" },
    { kw = "yeti", cat = "Fruit" },
    { kw = "dragon", cat = "Fruit" },
}

function Engine.findIsolatedVFXRoot(inst)
    if not inst then return nil end
    local tool = Engine.getToolAncestor(inst)
    if tool then return tool end

    local cur = inst
    local char = LocalPlayer.Character
    while cur and cur.Parent do
        local parent = cur.Parent
        if parent == Workspace or parent == char or parent == Workspace.CurrentCamera or VFX_CONTAINER_NAMES[parent.Name] then
            break
        end
        if char and parent.Parent == char and AVATAR_BODY_PARTS[parent.Name] then
            break
        end
        cur = parent
    end
    return cur
end

local CastState = { Serial = 0, CaptureWindow = 0.95, MovementSuppressWindow = 1.0, LastMovementInputTime = 0 }

function Engine.isCastingNow()
    local now = os.clock()
    -- Q/Shift/Space are treated as movement input; suppress recent attack capture briefly
    -- so a generic unnamed Dash/Soru particle cannot inherit the previous weapon skin.
    if CastState.LastMovementInputTime > 0 and (now - CastState.LastMovementInputTime) <= CastState.MovementSuppressWindow then
        return false
    end
    for _, held in pairs(KeysHeld) do
        if held then return true end
    end
    return LastCastTime > 0 and (now - LastCastTime) <= CastState.CaptureWindow
end

function Engine.resolveSkinForRoot(root)
    if not root or not root.Parent then return nil, nil end
    local cached = RootSkinCache[root]
    if type(cached) == "string" then return cached, (root.Name or "Tool") end
    if type(cached) == "table" and cached.serial == CastState.Serial then
        return cached.skin, cached.source
    end

    if Engine.isProtectedInstance(root) then return nil, nil end
    if Engine.contextHasToken(root, MOVEMENT_EXCLUDE_TOKENS) then return nil, nil end

    local tool = Engine.getToolAncestor(root)
    if tool then
        if not Engine.isLocalTool(tool) then return nil, nil end
        local category = Engine.detectToolCategory(tool)
        local skin = Engine.getSkinForTool(tool.Name, category)
        RootSkinCache[root] = skin
        return skin, "Item_" .. category .. "_" .. tool.Name
    end

    -- World-space VFX have no trustworthy owner field in many games. Only associate them
    -- with a short, explicit local attack-capture window; never use a long proximity-only guess.
    if not Engine.isCastingNow() then return nil, nil end

    local character = LocalPlayer.Character
    local nearCast = character ~= nil and root:IsDescendantOf(character)
    local position
    if root:IsA("BasePart") then
        position = root.Position
    elseif root:IsA("Model") then
        local ok, pivot = pcall(function() return root:GetPivot() end)
        if ok and pivot then position = pivot.Position end
    elseif root:IsA("Attachment") then
        position = root.WorldPosition
    elseif root:IsA("Beam") and root.Attachment0 then
        position = root.Attachment0.WorldPosition
    else
        local part = root:FindFirstAncestorWhichIsA("BasePart")
        position = part and part.Position or nil
    end
    if not nearCast and position then
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        local maxDistance = Config.OwnVFXOnly and 95 or 220
        nearCast = (hrp and (position - hrp.Position).Magnitude <= maxDistance)
            or (LastAimPos and (position - LastAimPos).Magnitude <= 125) or false
    end
    if not nearCast then return nil, nil end

    local path = table.concat(Engine.getContextNames(root, 12), "_")
    local hint
    for _, candidate in ipairs(STRICT_VFX_HINTS) do
        if string.find(path, candidate.kw, 1, true) then hint = candidate; break end
    end
    -- If an effect is spawned into a shared world folder and carries no recognizable
    -- weapon/fruit name, owner attribution is ambiguous. Skip it rather than recolor
    -- an NPC attack or an unrelated player's effect.
    if not nearCast or (not (character and root:IsDescendantOf(character)) and not hint) then
        return nil, nil
    end
    local category = (hint and hint.cat) or LastCastCategory or Config.ActiveCategory
    local toolName = (hint and hint.tool) or LastCastToolName
    local skin = Engine.getSkinForTool(toolName, category)
    local source = hint and (hint.tool or hint.cat) or ("Cast_" .. tostring(toolName or category) .. "_" .. tostring(LastCastKey))
    RootSkinCache[root] = { skin = skin, source = source, serial = CastState.Serial }
    return skin, source
end

-- PALETTE ENGINE (Preserves ALL stops inside Roblox 20-keypoint cap)
--====================================================================
function Engine.getEffectiveStops(skinName)
	local preset = PRESET_SKINS[skinName] or PRESET_SKINS["Galaxy Empyrean"]
	local custom = Config.CustomWeights[skinName]
	local list, total = {}, 0

	for i, s in ipairs(preset.stops) do
		local w = (custom and custom[i] ~= nil) and tonumber(custom[i]) or s.weight
		w = math.max(0, w or 0)
		total = total + w
		table.insert(list, { name = s.name, color = s.color, weight = w })
	end
	if total <= 0 then
		for i, s in ipairs(preset.stops) do
			list[i].weight = s.weight
			total = total + s.weight
		end
	end
	return list, total
end

function Engine.makeSteppedSequence(stopsList, totalWeight)
	local keypoints, accum = {}, 0
	local useSingleKeyPerStop = (#stopsList > 10)

	for i, s in ipairs(stopsList) do
		local fracStart = (i == 1) and 0 or math.clamp(accum / totalWeight, 0, 1)
		local fracEnd = (i == #stopsList) and 1 or math.clamp((accum + s.weight) / totalWeight, 0, 1)

		if useSingleKeyPerStop then
			local t = (i == 1) and 0 or ((i == #stopsList) and 1 or ((fracStart + fracEnd) * 0.5))
			if #keypoints == 0 or t > keypoints[#keypoints].Time + 0.001 then
				table.insert(keypoints, ColorSequenceKeypoint.new(t, s.color))
			end
		else
			local holdEnd = fracStart + (fracEnd - fracStart) * 0.78
			if #keypoints == 0 or fracStart > keypoints[#keypoints].Time + 0.001 then
				table.insert(keypoints, ColorSequenceKeypoint.new(fracStart, s.color))
			end
			if holdEnd > keypoints[#keypoints].Time + 0.002 and holdEnd < 0.998 then
				table.insert(keypoints, ColorSequenceKeypoint.new(holdEnd, s.color))
			end
		end
		accum = accum + s.weight
	end

	if #keypoints == 0 then
		return ColorSequence.new(Color3.new(1, 1, 1))
	elseif #keypoints == 1 then
		return ColorSequence.new(keypoints[1].Value)
	end
	if keypoints[1].Time > 0 then
		table.insert(keypoints, 1, ColorSequenceKeypoint.new(0, keypoints[1].Value))
	end
	if keypoints[#keypoints].Time < 1 then
		table.insert(keypoints, ColorSequenceKeypoint.new(1, stopsList[#stopsList].color))
	end
	if #keypoints > 20 then
		local trimmed = { keypoints[1] }
		local step = (#keypoints - 1) / 18
		for idx = 1, 17 do
			local k = keypoints[math.clamp(math.floor(1 + idx * step), 2, #keypoints - 1)]
			if k.Time > trimmed[#trimmed].Time + 0.001 and k.Time < 0.999 then
				table.insert(trimmed, k)
			end
		end
		table.insert(trimmed, keypoints[#keypoints])
		keypoints = trimmed
	end
	return ColorSequence.new(keypoints)
end

function Engine.buildPaletteData(skinName)
	if PaletteCache[skinName] then return PaletteCache[skinName] end

	local stops, total = Engine.getEffectiveStops(skinName)
	local activeStops, vibrantStops, vibrantTotal = {}, {}, 0

	for _, s in ipairs(stops) do
		if s.weight > 0 then
			table.insert(activeStops, s)
			local lum = 0.299 * s.color.R + 0.587 * s.color.G + 0.114 * s.color.B
			if lum >= 0.16 then
				table.insert(vibrantStops, s)
				vibrantTotal = vibrantTotal + s.weight
			end
		end
	end
	if #activeStops == 0 then activeStops = stops end
	if #vibrantStops == 0 then vibrantStops = activeStops; vibrantTotal = total end

	local sorted = deepCopy(activeStops)
	table.sort(sorted, function(a, b) return a.weight > b.weight end)

	local data = {
		sequence = Engine.makeSteppedSequence(activeStops, total),
		vibrantSequence = Engine.makeSteppedSequence(vibrantStops, vibrantTotal),
		stops = activeStops,
		total = total,
		primary = sorted[1].color,
	}
	PaletteCache[skinName] = data
	return data
end

function Engine.invalidatePalette(skinName)
	if skinName then PaletteCache[skinName] = nil else PaletteCache = {} end
end

function Engine.pickStopByHash(palette, seedStr)
	local h = 0
	for i = 1, #seedStr do
		h = (h * 31 + string.byte(seedStr, i)) % 100000
	end
	local target = (h % 1000) / 1000 * palette.total
	local acc = 0
	for _, s in ipairs(palette.stops) do
		acc = acc + s.weight
		if target <= acc then return s.color end
	end
	return palette.primary
end

--====================================================================
--====================================================================
-- PER-INSTANCE SKIN & LOCK ENGINE (v10: every changed property is restored and locked)
--====================================================================
local InstanceBoundProps = setmetatable({}, { __mode = "k" })
local CleanupBound = setmetatable({}, { __mode = "k" })

local function saveOriginalProp(inst, prop)
    local bag = OriginalProps[inst]
    if not bag then
        bag = {}
        OriginalProps[inst] = bag
        TrackedPropCount = TrackedPropCount + 1
    end
    if bag[prop] == nil then
        local ok, value = pcall(function() return inst[prop] end)
        if ok then bag[prop] = value end
    end
end

local function disconnectInstanceLocks(inst)
    local list = InstanceLockConns[inst]
    if list then
        for _, connection in ipairs(list) do
            pcall(function() connection:Disconnect() end)
            ActiveLockCount = math.max(0, ActiveLockCount - 1)
        end
        InstanceLockConns[inst] = nil
    end
    local transparencyConnection = TransparencyWatchConns[inst]
    if transparencyConnection then
        pcall(function() transparencyConnection:Disconnect() end)
        TransparencyWatchConns[inst] = nil
    end
    InstanceBoundProps[inst] = nil
    CleanupBound[inst] = nil
end

local function bindLock(inst, prop, getter, setter, cmp)
    local bound = InstanceBoundProps[inst]
    if not bound then
        bound = {}
        InstanceBoundProps[inst] = bound
    end
    if bound[prop] then return end

    local ok, signal = pcall(function() return inst:GetPropertyChangedSignal(prop) end)
    if not ok or not signal then return end

    local locking = false
    local connection = signal:Connect(function()
        if locking or not Config.Enabled then return end
        local state = InstanceTargetState[inst]
        local target = state and state[prop]
        if target == nil then return end
        local success, current = pcall(getter, inst)
        if not success then return end
        if cmp and cmp(current, target) then return end
        locking = true
        pcall(setter, inst, target)
        DebugStats.LockOverrides = DebugStats.LockOverrides + 1
        locking = false
    end)

    bound[prop] = true
    local list = InstanceLockConns[inst]
    if not list then list = {}; InstanceLockConns[inst] = list end
    table.insert(list, connection)
    ActiveLockCount = ActiveLockCount + 1
end

local function bindCleanupOnDestroy(inst)
    if CleanupBound[inst] then return end
    CleanupBound[inst] = true
    local list = InstanceLockConns[inst]
    if not list then list = {}; InstanceLockConns[inst] = list end
    local connection = inst.AncestryChanged:Connect(function(_, newParent)
        if newParent == nil then
            local highlight = StudioHighlights[inst]
            if highlight then
                pcall(function() highlight:Destroy() end)
                StudioHighlights[inst] = nil
                ActiveHighlightCount = math.max(0, ActiveHighlightCount - 1)
            end
            disconnectInstanceLocks(inst)
            InstanceTargetState[inst] = nil
            if OriginalProps[inst] then
                OriginalProps[inst] = nil
                TrackedPropCount = math.max(0, TrackedPropCount - 1)
            end
        end
    end)
    table.insert(list, connection)
    ActiveLockCount = ActiveLockCount + 1
end

local function cleanupDeadHighlights()
    local alive = 0
    for target, highlight in pairs(StudioHighlights) do
        if highlight and highlight.Parent and target and target.Parent then
            alive = alive + 1
        else
            if highlight and highlight.Parent then pcall(function() highlight:Destroy() end) end
            StudioHighlights[target] = nil
        end
    end
    ActiveHighlightCount = alive
end

local function destroyAllHighlights()
    for target, highlight in pairs(StudioHighlights) do
        pcall(function() if highlight and highlight.Parent then highlight:Destroy() end end)
        StudioHighlights[target] = nil
    end
    ActiveHighlightCount = 0
end

local function getHighlightCap()
    return Config.PerformanceMode and PERF_HIGHLIGHT_CAP or ENGINE_HIGHLIGHT_CAP
end

local function applyHighlightToTarget(target, skinColor, isWeaponPart)
    if not isWeaponPart then return end
    local highlight = StudioHighlights[target]
    if Config.GlowMode == "Off" then
        if highlight then
            pcall(function() highlight:Destroy() end)
            StudioHighlights[target] = nil
            ActiveHighlightCount = math.max(0, ActiveHighlightCount - 1)
        end
        return
    end

    if not highlight or not highlight.Parent then
        if ActiveHighlightCount >= getHighlightCap() then
            cleanupDeadHighlights()
            if ActiveHighlightCount >= getHighlightCap() then return end
        end
        highlight = Instance.new("Highlight")
        highlight.Name = "BF_GalaxyHL"
        highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        highlight.Adornee = target
        highlight.Parent = target
        StudioHighlights[target] = highlight
        ActiveHighlightCount = ActiveHighlightCount + 1
    end

    highlight.FillColor = skinColor
    highlight.FillTransparency = math.clamp(0.48 - Config.GlowIntensity * 0.22, 0.24, 0.48)
    highlight.Enabled = target:IsA("BasePart") and target.Transparency < 0.95
    if Config.GlowMode == "White" then
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.OutlineTransparency = math.clamp(1 - Config.OutlineOpacity, 0, 0.90)
    elseif Config.GlowMode == "Black" then
        highlight.OutlineColor = Color3.fromRGB(5, 5, 10)
        highlight.OutlineTransparency = math.clamp(1 - Config.OutlineOpacity, 0, 0.90)
    else
        highlight.OutlineTransparency = 1
    end
end

local function ensureTargetState(inst)
    local state = InstanceTargetState[inst]
    if not state then
        state = {}
        InstanceTargetState[inst] = state
    end
    return state
end

local function colorEq(a, b) return a == b end
local function numEq(a, b) return math.abs((a or 0) - (b or 0)) <= 0.02 end
local function vecEq(a, b) return a and b and (a - b).Magnitude <= 0.02 end

local function setTargetProperty(inst, prop, value)
    if not inst or not inst.Parent then return false end
    saveOriginalProp(inst, prop)
    local state = ensureTargetState(inst)
    state[prop] = value
    local ok = pcall(function() inst[prop] = value end)
    if not ok then return false end

    local comparator = colorEq
    if typeof(value) == "number" then comparator = numEq
    elseif typeof(value) == "Vector3" then comparator = vecEq end
    bindLock(inst, prop, function(object) return object[prop] end,
        function(object, nextValue) object[prop] = nextValue end, comparator)
    bindCleanupOnDestroy(inst)
    return true
end

local function applySkinToInstance(inst, skinName, sourceLabel, ignoreProtection)
    if not Config.Enabled or not inst or not inst.Parent then return false end

    local blocked, reason = Engine.isProtectedInstance(inst)
    if blocked then
        DebugStats.Protected = DebugStats.Protected + 1
        if reason ~= "MapFolder" and reason ~= "EnvToken:tree" and reason ~= "EnvToken:leaves" then
            pushDebugLog("PROT", inst.ClassName, inst.Name, reason)
        end
        return false
    end

    local tool = Engine.getToolAncestor(inst)
    local isWeapon = tool ~= nil and Engine.isLocalTool(tool)
    local seed = Engine.tagEntity(inst, isWeapon and "Self_Item" or "Self_VFX", sourceLabel) or (inst.Name .. inst.ClassName)
    local palette = Engine.buildPaletteData(skinName)
    local chosenColor = Engine.pickStopByHash(palette, seed)
    local applied = false

    if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
        saveOriginalProp(inst, "LightEmission")
        local originalEmission = (OriginalProps[inst] and OriginalProps[inst].LightEmission) or 0.5
        local additive = originalEmission >= 0.45
        local sequence = additive and palette.vibrantSequence or palette.sequence
        local targetEmission
        if additive then
            targetEmission = (Config.GlowMode == "White") and math.clamp(0.85 + Config.GlowIntensity * 0.15, 0.85, 1) or math.max(originalEmission, 0.88)
        else
            targetEmission = (Config.GlowMode == "White") and math.clamp(originalEmission + Config.GlowIntensity * 0.5, 0.2, 0.85)
                or ((Config.GlowMode == "Black") and 0.08 or originalEmission)
        end
        applied = setTargetProperty(inst, "Color", sequence) or applied
        applied = setTargetProperty(inst, "LightEmission", targetEmission) or applied

    elseif inst:IsA("SpecialMesh") then
        local vertex = Vector3.new(
            math.clamp(chosenColor.R * 1.15, 0, 1),
            math.clamp(chosenColor.G * 1.15, 0, 1),
            math.clamp(chosenColor.B * 1.15, 0, 1)
        )
        applied = setTargetProperty(inst, "VertexColor", vertex) or applied

    elseif Config.RecolorOverlays and inst:IsA("SurfaceAppearance") then
        applied = setTargetProperty(inst, "Color", chosenColor) or applied

    elseif inst:IsA("BasePart") then
        applied = setTargetProperty(inst, "Color", chosenColor) or applied
        if Config.RecolorOverlays then
            local surface = inst:FindFirstChildOfClass("SurfaceAppearance")
            if surface then setTargetProperty(surface, "Color", chosenColor) end
        end
        applyHighlightToTarget(inst, chosenColor, isWeapon)
        if not TransparencyWatchConns[inst] and isWeapon then
            TransparencyWatchConns[inst] = inst:GetPropertyChangedSignal("Transparency"):Connect(function()
                if not Config.Enabled then return end
                local highlight = StudioHighlights[inst]
                if inst.Transparency >= 0.95 then
                    if highlight then highlight.Enabled = false end
                elseif highlight and highlight.Parent then
                    highlight.Enabled = true
                else
                    local state = InstanceTargetState[inst]
                    local targetColor = state and state.Color or chosenColor
                    applyHighlightToTarget(inst, targetColor, true)
                end
            end)
        end

    elseif Config.RecolorOverlays and (inst:IsA("Decal") or inst:IsA("Texture")) then
        applied = setTargetProperty(inst, "Color3", chosenColor) or applied

    elseif Config.RecolorLights and inst:IsA("Light") then
        applied = setTargetProperty(inst, "Color", chosenColor) or applied

    elseif inst:IsA("Fire") then
        applied = setTargetProperty(inst, "Color", chosenColor) or applied
        applied = setTargetProperty(inst, "SecondaryColor", palette.primary) or applied

    elseif inst:IsA("Smoke") then
        applied = setTargetProperty(inst, "Color", chosenColor) or applied

    elseif inst:IsA("Sparkles") then
        applied = setTargetProperty(inst, "SparkleColor", chosenColor) or applied

    elseif inst:IsA("HandleAdornment") or inst:IsA("SelectionBox") then
        applied = setTargetProperty(inst, "Color3", chosenColor) or applied

    elseif Config.RecolorOverlays and (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) then
        if inst:FindFirstAncestorOfClass("BillboardGui") or inst:FindFirstAncestorOfClass("SurfaceGui") then
            applied = setTargetProperty(inst, "ImageColor3", chosenColor) or applied
        end

    elseif Config.RecolorOverlays and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
        if inst:FindFirstAncestorOfClass("BillboardGui") or inst:FindFirstAncestorOfClass("SurfaceGui") then
            applied = setTargetProperty(inst, "TextColor3", chosenColor) or applied
        end

    elseif Config.RecolorOverlays and inst:IsA("Frame") then
        if (inst:FindFirstAncestorOfClass("BillboardGui") or inst:FindFirstAncestorOfClass("SurfaceGui"))
            and inst.BackgroundTransparency < 1 then
            applied = setTargetProperty(inst, "BackgroundColor3", chosenColor) or applied
        end

    elseif Config.RecolorOverlays and inst:IsA("UIStroke") then
        if inst:FindFirstAncestorOfClass("BillboardGui") or inst:FindFirstAncestorOfClass("SurfaceGui") then
            applied = setTargetProperty(inst, "Color", chosenColor) or applied
        end

    elseif Config.RecolorOverlays and inst:IsA("UIGradient") then
        if inst:FindFirstAncestorOfClass("BillboardGui") or inst:FindFirstAncestorOfClass("SurfaceGui") then
            applied = setTargetProperty(inst, "Color", palette.vibrantSequence) or applied
        end

    else
        local cls = inst.ClassName
        if cls ~= "Attachment" and cls ~= "Weld" and cls ~= "WeldConstraint" and cls ~= "Motor6D"
            and cls ~= "Folder" and cls ~= "Model" and cls ~= "Configuration" and cls ~= "Sound"
            and cls ~= "ObjectValue" and cls ~= "BoolValue" and cls ~= "StringValue" and cls ~= "NumberValue"
            and cls ~= "IntValue" and cls ~= "CFrameValue" and cls ~= "Vector3Value"
            and cls ~= "BodyVelocity" and cls ~= "BodyPosition" and cls ~= "BodyGyro"
            and cls ~= "LinearVelocity" and cls ~= "AngularVelocity" and cls ~= "AlignPosition" and cls ~= "AlignOrientation"
            and cls ~= "VectorForce" and cls ~= "Tool" and cls ~= "BillboardGui" and cls ~= "SurfaceGui"
            and cls ~= "UICorner" and cls ~= "UIAspectRatioConstraint" and cls ~= "Highlight" then
            UnknownClasses[cls] = (UnknownClasses[cls] or 0) + 1
            DebugStats.Unsupported = DebugStats.Unsupported + 1
            if Config.DebugProbeActive then pushDebugLog("MISS", cls, inst.Name, "Unsupported visual class") end
        end
    end

    if applied then
        DebugStats.Recolored = DebugStats.Recolored + 1
        if Config.DebugProbeActive or DebugLogFilter == "OK" then
            pushDebugLog("OK", inst.ClassName, inst.Name, skinName)
        end
    end
    return applied
end

local function applySkinToTree(root, skinName, sourceLabel, ignoreProtection)
    if not root or not root.Parent then return 0 end
    local blocked = Engine.isProtectedInstance(root)
    if blocked then return 0 end
    if root:IsA("Tool") then RootSkinCache[root] = skinName end

    local count = 0
    if isVisualCandidate(root) and not root:IsA("Tool") then
        if applySkinToInstance(root, skinName, sourceLabel, false) then count = count + 1 end
    end
    for _, desc in ipairs(root:GetDescendants()) do
        if isVisualCandidate(desc) and not desc:IsA("Tool") then
            if applySkinToInstance(desc, skinName, sourceLabel, false) then count = count + 1 end
        end
    end
    return count
end

--====================================================================
-- OWNER-AWARE VFX QUEUE (v10: no permanent false ownership cache)
--====================================================================
local function isVisualCandidate(inst)
    if not inst then return false end
    return inst:IsA("BasePart") or inst:IsA("ParticleEmitter")
        or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("SpecialMesh")
        or inst:IsA("SurfaceAppearance") or inst:IsA("Decal") or inst:IsA("Texture")
        or inst:IsA("Light") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles")
        or inst:IsA("HandleAdornment") or inst:IsA("SelectionBox") or inst:IsA("ImageLabel")
        or inst:IsA("ImageButton") or inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")
        or inst:IsA("Frame") or inst:IsA("UIStroke") or inst:IsA("UIGradient")
end

local VFXQueue = {}
local VFXQueueHead = 1
local VFXQueueTail = 0
local VFXQueuedSet = setmetatable({}, { __mode = "k" })

local function enqueueVFX(inst, retryCount)
    if not inst or not inst.Parent or not isVisualCandidate(inst) or VFXQueuedSet[inst] then return end
    VFXQueuedSet[inst] = true
    VFXQueueTail = VFXQueueTail + 1
    VFXQueue[VFXQueueTail] = { inst = inst, retries = retryCount or 0 }
end

local function clearVFXQueue()
    VFXQueue = {}
    VFXQueueHead = 1
    VFXQueueTail = 0
    VFXQueuedSet = setmetatable({}, { __mode = "k" })
end

local function processVFXQueue()
    if VFXQueueHead > VFXQueueTail then
        VFXQueueHead = 1
        VFXQueueTail = 0
        DebugStats.LastQueueDepth = 0
        return
    end

    local maxItems = Config.PerformanceMode and QUEUE_BUDGET_PERF or QUEUE_BUDGET_NORMAL
    local startTime = os.clock()
    local processed = 0

    while VFXQueueHead <= VFXQueueTail and processed < maxItems do
        if processed > 0 and (os.clock() - startTime) > QUEUE_TIME_BUDGET then break end
        local item = VFXQueue[VFXQueueHead]
        VFXQueue[VFXQueueHead] = nil
        VFXQueueHead = VFXQueueHead + 1
        processed = processed + 1

        local inst = item and item.inst
        if inst then VFXQueuedSet[inst] = nil end
        if inst and inst.Parent and Config.Enabled then
            local blocked, reason = Engine.isProtectedInstance(inst)
            if not blocked then
                local root = Engine.findIsolatedVFXRoot(inst)
                local skin, source = Engine.resolveSkinForRoot(root)
                if skin then
                    applySkinToInstance(inst, skin, source, false)
                elseif item.retries < 1 and root and root.Parent then
                    task.delay(0.06, function()
                        if inst and inst.Parent and Config.Enabled then enqueueVFX(inst, 1) end
                    end)
                end
            elseif reason == "NonLocalHumanoidModel" or reason == "ProtectedContainer:NPCs" then
                DebugStats.SkippedOther = DebugStats.SkippedOther + 1
            end
        end
    end

    DebugStats.LastQueueDepth = math.max(0, VFXQueueTail - VFXQueueHead + 1)
end

--====================================================================
-- FULL PURGE, CACHE FLUSH, RESTORE & REAPPLY
--====================================================================
local function flushCaches()
    RootSkinCache = setmetatable({}, { __mode = "k" })
    UnknownClasses = {}
    clearVFXQueue()
    cleanupDeadHighlights()
    pushDebugLog("OK", "System", "FlushCache", "Tool-root cache cleared")
end

local function restoreOriginalColors()
    clearVFXQueue()
    for inst in pairs(InstanceLockConns) do disconnectInstanceLocks(inst) end
    for inst, connection in pairs(TransparencyWatchConns) do
        pcall(function() connection:Disconnect() end)
        TransparencyWatchConns[inst] = nil
    end
    InstanceLockConns = setmetatable({}, { __mode = "k" })
    InstanceBoundProps = setmetatable({}, { __mode = "k" })
    CleanupBound = setmetatable({}, { __mode = "k" })
    TransparencyWatchConns = setmetatable({}, { __mode = "k" })
    InstanceTargetState = setmetatable({}, { __mode = "k" })
    ActiveLockCount = 0

    destroyAllHighlights()
    RootSkinCache = setmetatable({}, { __mode = "k" })

    for inst, props in pairs(OriginalProps) do
        if inst and inst.Parent then
            for prop, originalValue in pairs(props) do
                pcall(function() inst[prop] = originalValue end)
            end
        end
    end
    OriginalProps = setmetatable({}, { __mode = "k" })
    TrackedPropCount = 0
end

local function reapplyAll()
    local function enqueueContainerAsync(container)
        if not container then return end
        task.spawn(function()
            local descendants = container:GetDescendants()
            for index, desc in ipairs(descendants) do
                if isVisualCandidate(desc) then enqueueVFX(desc, 0) end
                if index % 160 == 0 then task.wait() end
            end
        end)
    end

    restoreOriginalColors()
    if not Config.Enabled then return end

    -- Tools are scanned directly, independent of their names or whether they were equipped.
    for _, tool in ipairs(Engine.getAllPlayerTools()) do
        local category = Engine.detectToolCategory(tool)
        local skin = Engine.getSkinForTool(tool.Name, category)
        applySkinToTree(tool, skin, tool.Name, false)
    end

    -- Character VFX are queued individually; body parts/accessories are protected centrally.
    local char = LocalPlayer.Character
    if char then
        task.spawn(function()
            local descendants = char:GetDescendants()
            for index, desc in ipairs(descendants) do
                if not Engine.getToolAncestor(desc) and isVisualCandidate(desc) then enqueueVFX(desc, 0) end
                if index % 160 == 0 then task.wait() end
            end
        end)
    end

    -- Scan only known effect containers; the resolver still requires a recent local cast.
    local containers = {}
    for _, container in pairs({ FolderCache.Effects, FolderCache._WorldOrigin, FolderCache.FX,
        FolderCache.Projectiles, FolderCache.Bullets, Workspace.CurrentCamera }) do
        if container then table.insert(containers, container) end
    end
    for _, container in ipairs(containers) do enqueueContainerAsync(container) end
end

local function resetEverythingToDefault()
    Config.Enabled = false
    Config.CategorySkins = deepCopy(DEFAULT_CONFIG.CategorySkins)
    Config.ItemSkins = {}
    Config.CustomWeights = {}
    Config.GlowMode = "White"
    Config.GlowIntensity = 0.75
    Config.OutlineOpacity = 0.75
    Engine.invalidatePalette()
    restoreOriginalColors()
end

local function runFlashTest()
    local savedColors = {}
    for inst, state in pairs(InstanceTargetState) do
        if inst and inst.Parent then
            if inst:IsA("BasePart") then
                savedColors[inst] = { prop = "Color", value = inst.Color }
                inst.Color = Color3.fromRGB(0, 255, 220)
            elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
                savedColors[inst] = { prop = "Color", value = inst.Color }
                inst.Color = ColorSequence.new(Color3.fromRGB(255, 0, 120))
            end
        end
    end
    pushDebugLog("OK", "FlashTest", "AllTracked", "Flashed active VFX")
    task.delay(0.55, function()
        for inst, saved in pairs(savedColors) do
            if inst and inst.Parent then pcall(function() inst[saved.prop] = saved.value end) end
        end
    end)
end

--====================================================================
-- EVENT HOOKS (v10: capture on press only; never treat equip/dash as a cast)
--====================================================================
local function recordCastInput(tool, keyName)
    LastCastTime = os.clock()
    LastCastKey = keyName or "M1"
    CastState.Serial = CastState.Serial + 1

    local equipped = tool or Engine.getEquippedTool()
    if equipped then
        LastCastToolName = equipped.Name
        LastCastCategory = Engine.detectToolCategory(equipped)
    else
        LastCastToolName = nil
        LastCastCategory = Config.ActiveCategory
    end

    local camera = Workspace.CurrentCamera
    if camera then
        local mouse = UserInputService:GetMouseLocation()
        local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
        local result = Workspace:Raycast(ray.Origin, ray.Direction * 400)
        LastAimPos = result and result.Position or (ray.Origin + ray.Direction * 150)
    end
end

local SKILL_KEYS = {
    [Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C",
    [Enum.KeyCode.V] = "V", [Enum.KeyCode.F] = "F",
}

trackGlobalConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if SKILL_KEYS[input.KeyCode] then
        KeysHeld[input.KeyCode] = true
        recordCastInput(nil, SKILL_KEYS[input.KeyCode])
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        KeysHeld.M1 = true
        recordCastInput(nil, "M1")
    elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.R
        or input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.Space then
        CastState.LastMovementInputTime = os.clock()
    end
end))

trackGlobalConn(UserInputService.InputEnded:Connect(function(input)
    if SKILL_KEYS[input.KeyCode] then
        KeysHeld[input.KeyCode] = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        KeysHeld.M1 = false
    end
end))

trackGlobalConn(Workspace.DescendantAdded:Connect(function(inst)
    if Config.Enabled and isVisualCandidate(inst) then
        local blocked = Engine.isProtectedInstance(inst)
        if not blocked then enqueueVFX(inst, 0) end
    end
end))

local HookedInstances = {
    Backpacks = setmetatable({}, { __mode = "k" }),
    Characters = setmetatable({}, { __mode = "k" }),
}

local function hookBackpack(backpack)
    if not backpack or HookedInstances.Backpacks[backpack] then return end
    HookedInstances.Backpacks[backpack] = true
    trackGlobalConn(backpack.ChildAdded:Connect(function(child)
        if Config.Enabled and child:IsA("Tool") then
            task.defer(function()
                if child and child.Parent and Engine.isLocalTool(child) then
                    local category = Engine.detectToolCategory(child)
                    applySkinToTree(child, Engine.getSkinForTool(child.Name, category), child.Name, false)
                end
            end)
        end
    end))
    for _, child in ipairs(backpack:GetChildren()) do
        if child:IsA("Tool") and Config.Enabled then
            task.defer(function()
                if child and child.Parent then
                    local category = Engine.detectToolCategory(child)
                    applySkinToTree(child, Engine.getSkinForTool(child.Name, category), child.Name, false)
                end
            end)
        end
    end
end

local function hookCharacter(character)
    if not character or HookedInstances.Characters[character] then return end
    HookedInstances.Characters[character] = true
    Engine.tagEntity(character, "Self", LocalPlayer.Name)
    RootSkinCache = setmetatable({}, { __mode = "k" })

    local humanoid = character:WaitForChild("Humanoid", 5)
    if humanoid then
        trackGlobalConn(humanoid.Died:Connect(function()
            KeysHeld = {}
            flushCaches()
        end))
    end

    trackGlobalConn(character.ChildAdded:Connect(function(child)
        if Config.Enabled and child:IsA("Tool") then
            -- Equipping is not a cast. Apply the Tool appearance without opening a cast window.
            task.defer(function()
                if child and child.Parent then
                    local category = Engine.detectToolCategory(child)
                    applySkinToTree(child, Engine.getSkinForTool(child.Name, category), child.Name, false)
                end
            end)
        end
    end))

    hookBackpack(LocalPlayer:FindFirstChild("Backpack"))
    task.delay(0.35, reapplyAll)
end

if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
trackGlobalConn(LocalPlayer.CharacterAdded:Connect(hookCharacter))
trackGlobalConn(LocalPlayer.ChildAdded:Connect(function(child)
    if child:IsA("Backpack") then hookBackpack(child) end
end))

local fpsSmooth = 60
trackGlobalConn(RunService.Heartbeat:Connect(function(dt)
    if dt > 0 then
        local currentFPS = 1 / dt
        fpsSmooth = fpsSmooth * 0.9 + currentFPS * 0.1
        DebugStats.FPS = math.floor(fpsSmooth + 0.5)
        DebugStats.FrameMs = math.floor(dt * 10000 + 0.5) / 10
    end
    if Config.Enabled then processVFXQueue() end
end))

-- PERSISTENCE & NEON GALAXY UI (600x400 with 4th Debug Tab)
--====================================================================
local function readLoadouts()
	if not isfile or not readfile then return {} end
	local ok, raw = pcall(function()
		return isfile(SAVE_FILE) and HttpService:JSONDecode(readfile(SAVE_FILE)) or {}
	end)
	return (ok and type(raw) == "table") and raw or {}
end

local function writeLoadouts(data)
	if not writefile then return false end
	return pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(data)) end)
end

local guiParent = CoreGui
pcall(function() if gethui then guiParent = gethui() end end)

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BF_SkinStudio_NeonGalaxy"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local function styleText(obj, size, bold)
	obj.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
	obj.TextSize = size or 13
	obj.TextColor3 = Color3.fromRGB(240, 245, 255)
	obj.TextStrokeColor3 = Color3.new(0, 0, 0)
	obj.TextStrokeTransparency = 0
end

local function addCorner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = inst
	return c
end

local ReopenBtn = Instance.new("TextButton", ScreenGui)
ReopenBtn.Size = UDim2.fromOffset(122, 34)
ReopenBtn.Position = UDim2.new(0, 16, 0.5, -17)
ReopenBtn.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
ReopenBtn.Text = "★ Galaxy UI"
ReopenBtn.Visible = false
styleText(ReopenBtn, 13, true)
addCorner(ReopenBtn, 17)
local rStroke = Instance.new("UIStroke", ReopenBtn)
rStroke.Color = Color3.fromRGB(0, 229, 255)
rStroke.Thickness = 1.5

local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size = UDim2.fromOffset(600, 400)
MainFrame.Position = UDim2.new(0.5, -300, 0.5, -200)
MainFrame.BackgroundColor3 = Color3.fromRGB(11, 13, 24)
MainFrame.BackgroundTransparency = 0.06
MainFrame.ClipsDescendants = true
MainFrame.Active = true
MainFrame.Draggable = true
addCorner(MainFrame, 12)

local UIScale = Instance.new("UIScale", MainFrame)
UIScale.Scale = 0.9
TweenService:Create(UIScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

local BorderStroke = Instance.new("UIStroke", MainFrame)
BorderStroke.Thickness = 2
BorderStroke.Color = Color3.fromRGB(255, 255, 255)
local BorderGrad = Instance.new("UIGradient", BorderStroke)
BorderGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 229, 255)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(157, 68, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 229, 255)),
})

-- Zero-allocation twinkling stars (Single loop, pauses when hidden or PerfMode!)
local StarFrames = {}
local StarLayer = Instance.new("Frame", MainFrame)
StarLayer.Size = UDim2.fromScale(1, 1)
StarLayer.BackgroundTransparency = 1
StarLayer.ZIndex = 1
for i = 1, 16 do
	local st = Instance.new("Frame", StarLayer)
	local sz = (i % 3 == 0) and 3 or 2
	st.Size = UDim2.fromOffset(sz, sz)
	st.Position = UDim2.fromScale((i * 37 % 94 + 3) / 100, (i * 53 % 90 + 5) / 100)
	st.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(190, 245, 255) or Color3.fromRGB(220, 185, 255)
	st.BorderSizePixel = 0
	st.ZIndex = 1
	addCorner(st, 2)
	StarFrames[i] = st
end

local Header = Instance.new("Frame", MainFrame)
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
Header.BackgroundTransparency = 0.2
Header.ZIndex = 3

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Size = UDim2.fromOffset(250, 42)
TitleLbl.Position = UDim2.fromOffset(14, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "✦ NEON GALAXY v10.0"
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.ZIndex = 4
styleText(TitleLbl, 15, true)

local GlowPill = Instance.new("TextButton", Header)
GlowPill.Size = UDim2.fromOffset(118, 26)
GlowPill.Position = UDim2.new(1, -210, 0.5, -13)
GlowPill.BackgroundColor3 = Color3.fromRGB(28, 34, 64)
GlowPill.ZIndex = 4
styleText(GlowPill, 11, true)
addCorner(GlowPill, 13)
local gpStroke = Instance.new("UIStroke", GlowPill)

local MasterBtn = Instance.new("TextButton", Header)
MasterBtn.Size = UDim2.fromOffset(52, 26)
MasterBtn.Position = UDim2.new(1, -86, 0.5, -13)
MasterBtn.ZIndex = 4
styleText(MasterBtn, 11, true)
addCorner(MasterBtn, 13)

local MinBtn = Instance.new("TextButton", Header)
MinBtn.Size = UDim2.fromOffset(26, 26)
MinBtn.Position = UDim2.new(1, -30, 0.5, -13)
MinBtn.BackgroundColor3 = Color3.fromRGB(38, 42, 68)
MinBtn.Text = "—"
MinBtn.ZIndex = 4
styleText(MinBtn, 12, true)
addCorner(MinBtn, 8)

local function toggleUI(show)
	if show then
		ReopenBtn.Visible = false
		MainFrame.Visible = true
		UIScale.Scale = 0.88
		TweenService:Create(UIScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		MainFrame.Visible = false
		ReopenBtn.Visible = true
	end
end

MinBtn.MouseButton1Click:Connect(function() toggleUI(false) end)
ReopenBtn.MouseButton1Click:Connect(function() toggleUI(true) end)
trackGlobalConn(UserInputService.InputBegan:Connect(function(input, gpe)
	if not gpe and input.KeyCode == Enum.KeyCode.RightShift then toggleUI(not MainFrame.Visible) end
end))

local Sidebar = Instance.new("Frame", MainFrame)
Sidebar.Size = UDim2.new(0, 112, 1, -42)
Sidebar.Position = UDim2.fromOffset(0, 42)
Sidebar.BackgroundColor3 = Color3.fromRGB(14, 17, 32)
Sidebar.BackgroundTransparency = 0.25
Sidebar.ZIndex = 3

local ContentArea = Instance.new("Frame", MainFrame)
ContentArea.Size = UDim2.new(1, -118, 1, -48)
ContentArea.Position = UDim2.fromOffset(115, 45)
ContentArea.BackgroundTransparency = 1
ContentArea.ZIndex = 3

local Pages, TabButtons = {}, {}
local CurrentTab = "Skin"
local tabDefs = {
	{ id = "Skin", label = "🎨 Skin" },
	{ id = "Filter", label = "⚡ Filter" },
	{ id = "Save", label = "💾 Lưu" },
	{ id = "Debug", label = "🛠 Debug" },
}

local function switchTab(tabId)
	CurrentTab = tabId
	for id, page in pairs(Pages) do page.Visible = (id == tabId) end
	for id, btn in pairs(TabButtons) do
		btn.BackgroundColor3 = (id == tabId) and Color3.fromRGB(52, 42, 115) or Color3.fromRGB(22, 26, 48)
	end
end

for idx, def in ipairs(tabDefs) do
	local tb = Instance.new("TextButton", Sidebar)
	tb.Size = UDim2.new(1, -14, 0, 36)
	tb.Position = UDim2.fromOffset(7, 10 + (idx - 1) * 44)
	tb.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
	tb.Text = def.label
	tb.ZIndex = 4
	styleText(tb, 13, true)
	addCorner(tb, 8)
	TabButtons[def.id] = tb

	local pg = Instance.new("Frame", ContentArea)
	pg.Size = UDim2.fromScale(1, 1)
	pg.BackgroundTransparency = 1
	pg.Visible = false
	pg.ZIndex = 3
	Pages[def.id] = pg

	tb.MouseButton1Click:Connect(function() switchTab(def.id) end)
end

--====================================================================
-- RATIO MODAL
--====================================================================
local RatioModal = Instance.new("Frame", MainFrame)
RatioModal.Size = UDim2.fromScale(1, 1)
RatioModal.BackgroundColor3 = Color3.fromRGB(6, 8, 16)
RatioModal.BackgroundTransparency = 0.15
RatioModal.Visible = false
RatioModal.Active = true
RatioModal.ZIndex = 50

local ModalBox = Instance.new("Frame", RatioModal)
ModalBox.Size = UDim2.fromOffset(470, 320)
ModalBox.Position = UDim2.new(0.5, -235, 0.5, -160)
ModalBox.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
ModalBox.Active = true
ModalBox.ZIndex = 51
addCorner(ModalBox, 12)
local mStroke = Instance.new("UIStroke", ModalBox)
mStroke.Color = Color3.fromRGB(0, 229, 255)
mStroke.Thickness = 1.5

local ModalTitle = Instance.new("TextLabel", ModalBox)
ModalTitle.Size = UDim2.new(1, -145, 0, 36)
ModalTitle.Position = UDim2.fromOffset(12, 4)
ModalTitle.BackgroundTransparency = 1
ModalTitle.TextXAlignment = Enum.TextXAlignment.Left
ModalTitle.ZIndex = 52
styleText(ModalTitle, 14, true)

local ModalResetBtn = Instance.new("TextButton", ModalBox)
ModalResetBtn.Size = UDim2.fromOffset(92, 26)
ModalResetBtn.Position = UDim2.new(1, -132, 0, 9)
ModalResetBtn.BackgroundColor3 = Color3.fromRGB(150, 48, 58)
ModalResetBtn.Text = "↺ Reset Tỷ Lệ"
ModalResetBtn.ZIndex = 52
styleText(ModalResetBtn, 11, true)
addCorner(ModalResetBtn, 6)

local ModalCloseBtn = Instance.new("TextButton", ModalBox)
ModalCloseBtn.Size = UDim2.fromOffset(28, 26)
ModalCloseBtn.Position = UDim2.new(1, -34, 0, 9)
ModalCloseBtn.BackgroundColor3 = Color3.fromRGB(48, 52, 82)
ModalCloseBtn.Text = "✕"
ModalCloseBtn.ZIndex = 52
styleText(ModalCloseBtn, 12, true)
addCorner(ModalCloseBtn, 6)

local ModalScroll = Instance.new("ScrollingFrame", ModalBox)
ModalScroll.Size = UDim2.new(1, -16, 1, -48)
ModalScroll.Position = UDim2.fromOffset(8, 42)
ModalScroll.BackgroundTransparency = 1
ModalScroll.ScrollBarThickness = 5
ModalScroll.CanvasSize = UDim2.fromOffset(0, 0)
ModalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ModalScroll.ZIndex = 52
Instance.new("UIListLayout", ModalScroll).Padding = UDim.new(0, 6)

ModalCloseBtn.MouseButton1Click:Connect(function() RatioModal.Visible = false end)

local currentModalSkin = nil
local function openRatioModal(skinName)
	currentModalSkin = skinName
	ModalTitle.Text = "⚙ Tỷ lệ màu: " .. skinName
	for _, ch in ipairs(ModalScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end

	local preset = PRESET_SKINS[skinName]
	if not preset then return end

	if not Config.CustomWeights[skinName] then
		Config.CustomWeights[skinName] = {}
		for i, s in ipairs(preset.stops) do
			Config.CustomWeights[skinName][i] = s.weight
		end
	end

	local pctLabels, inputBoxes = {}, {}
	local function refreshPercentages()
		local _, total = Engine.getEffectiveStops(skinName)
		for i, lbl in ipairs(pctLabels) do
			local w = Config.CustomWeights[skinName][i] or 0
			local pct = (total > 0) and math.floor((w / total) * 1000 + 0.5) / 10 or 0
			lbl.Text = string.format("Thực tế: %.1f%%", pct)
			inputBoxes[i].Text = tostring(w)
		end
	end

	local function applyWeightChange(idx, newVal)
		Config.CustomWeights[skinName][idx] = math.clamp(math.floor(newVal + 0.5), 0, 100)
		refreshPercentages()
		Engine.invalidatePalette(skinName)
		if Config.Enabled then reapplyAll() end
	end

	for i, s in ipairs(preset.stops) do
		local row = Instance.new("Frame", ModalScroll)
		row.Size = UDim2.new(1, -8, 0, 38)
		row.BackgroundColor3 = Color3.fromRGB(24, 29, 54)
		row.ZIndex = 53
		addCorner(row, 8)

		local swatch = Instance.new("Frame", row)
		swatch.Size = UDim2.fromOffset(22, 22)
		swatch.Position = UDim2.fromOffset(8, 8)
		swatch.BackgroundColor3 = s.color
		swatch.ZIndex = 54
		addCorner(swatch, 6)
		Instance.new("UIStroke", swatch).Color = Color3.new(1, 1, 1)

		local nameLbl = Instance.new("TextLabel", row)
		nameLbl.Size = UDim2.new(1, -245, 0, 20)
		nameLbl.Position = UDim2.fromOffset(36, 2)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = s.name
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.ZIndex = 54
		styleText(nameLbl, 12, true)

		local pctLbl = Instance.new("TextLabel", row)
		pctLbl.Size = UDim2.new(1, -245, 0, 14)
		pctLbl.Position = UDim2.fromOffset(36, 21)
		pctLbl.BackgroundTransparency = 1
		pctLbl.TextXAlignment = Enum.TextXAlignment.Left
		pctLbl.ZIndex = 54
		styleText(pctLbl, 10, false)
		pctLbl.TextColor3 = Color3.fromRGB(165, 220, 255)
		pctLabels[i] = pctLbl

		local minusBtn = Instance.new("TextButton", row)
		minusBtn.Size = UDim2.fromOffset(32, 26)
		minusBtn.Position = UDim2.new(1, -148, 0.5, -13)
		minusBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 92)
		minusBtn.Text = "-5"
		minusBtn.ZIndex = 54
		styleText(minusBtn, 11, true)
		addCorner(minusBtn, 6)

		local box = Instance.new("TextBox", row)
		box.Size = UDim2.fromOffset(52, 26)
		box.Position = UDim2.new(1, -110, 0.5, -13)
		box.BackgroundColor3 = Color3.fromRGB(12, 15, 28)
		box.ClearTextOnFocus = false
		box.ZIndex = 54
		styleText(box, 12, true)
		addCorner(box, 6)
		inputBoxes[i] = box

		local plusBtn = Instance.new("TextButton", row)
		plusBtn.Size = UDim2.fromOffset(32, 26)
		plusBtn.Position = UDim2.new(1, -52, 0.5, -13)
		plusBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 92)
		plusBtn.Text = "+5"
		plusBtn.ZIndex = 54
		styleText(plusBtn, 11, true)
		addCorner(plusBtn, 6)

		minusBtn.MouseButton1Click:Connect(function() applyWeightChange(i, (Config.CustomWeights[skinName][i] or 0) - 5) end)
		plusBtn.MouseButton1Click:Connect(function() applyWeightChange(i, (Config.CustomWeights[skinName][i] or 0) + 5) end)
		box.FocusLost:Connect(function()
			local num = tonumber(box.Text)
			if num then applyWeightChange(i, num) else refreshPercentages() end
		end)
	end

	refreshPercentages()
	RatioModal.Visible = true
end

ModalResetBtn.MouseButton1Click:Connect(function()
	if currentModalSkin and PRESET_SKINS[currentModalSkin] then
		Config.CustomWeights[currentModalSkin] = nil
		Engine.invalidatePalette(currentModalSkin)
		openRatioModal(currentModalSkin)
		if Config.Enabled then reapplyAll() end
	end
end)

--====================================================================
-- TAB 1: SKIN PAGE
--====================================================================
local SkinPage = Pages.Skin
local CatRow = Instance.new("Frame", SkinPage)
CatRow.Size = UDim2.new(1, 0, 0, 30)
CatRow.BackgroundTransparency = 1

local catDefs = {
	{ id = "Sword", label = "⚔ Kiếm" },
	{ id = "Fruit", label = "🍎 Trái Ác" },
	{ id = "Gun", label = "🔫 Súng" },
	{ id = "Melee", label = "🥊 Melee" },
}
local CatBtns = {}

local TargetBtn = Instance.new("TextButton", SkinPage)
TargetBtn.Size = UDim2.new(1, -132, 0, 28)
TargetBtn.Position = UDim2.fromOffset(0, 35)
TargetBtn.BackgroundColor3 = Color3.fromRGB(24, 30, 56)
styleText(TargetBtn, 11, true)
addCorner(TargetBtn, 7)

local ResetAllBtn = Instance.new("TextButton", SkinPage)
ResetAllBtn.Size = UDim2.fromOffset(126, 28)
ResetAllBtn.Position = UDim2.new(1, -126, 0, 35)
ResetAllBtn.BackgroundColor3 = Color3.fromRGB(165, 46, 58)
ResetAllBtn.Text = "↺ Reset Mặc Định"
styleText(ResetAllBtn, 11, true)
addCorner(ResetAllBtn, 7)

local SkinScroll = Instance.new("ScrollingFrame", SkinPage)
SkinScroll.Size = UDim2.new(1, 0, 1, -70)
SkinScroll.Position = UDim2.fromOffset(0, 68)
SkinScroll.BackgroundTransparency = 1
SkinScroll.ScrollBarThickness = 5
SkinScroll.CanvasSize = UDim2.fromOffset(0, 0)
SkinScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
local skinGrid = Instance.new("UIGridLayout", SkinScroll)
skinGrid.CellSize = UDim2.fromOffset(230, 42)
skinGrid.CellPadding = UDim2.fromOffset(6, 6)

local SkinCards = {}

local function refreshSkinUI()
	for id, btn in pairs(CatBtns) do
		btn.BackgroundColor3 = (Config.ActiveCategory == id) and Color3.fromRGB(0, 145, 200) or Color3.fromRGB(24, 28, 52)
	end

	local activeSkin
	if Config.SelectedTarget == "Mặc định danh mục" then
		TargetBtn.Text = "Áp dụng: Mặc định [" .. Config.ActiveCategory .. "]"
		activeSkin = Config.CategorySkins[Config.ActiveCategory]
	else
		TargetBtn.Text = "Riêng món: " .. Config.SelectedTarget
		activeSkin = Config.ItemSkins[Config.SelectedTarget] or Config.CategorySkins[Config.ActiveCategory]
	end

	for name, info in pairs(SkinCards) do
		local isSel = (name == activeSkin)
		info.stroke.Color = isSel and Color3.fromRGB(0, 240, 255) or Color3.fromRGB(48, 56, 92)
		info.stroke.Thickness = isSel and 2 or 1
		info.card.BackgroundColor3 = isSel and Color3.fromRGB(32, 42, 78) or Color3.fromRGB(20, 24, 46)
	end

	MasterBtn.Text = Config.Enabled and "BẬT" or "TẮT"
	MasterBtn.BackgroundColor3 = Config.Enabled and Color3.fromRGB(22, 165, 95) or Color3.fromRGB(150, 45, 55)

	if Config.GlowMode == "White" then
		GlowPill.Text = "✨ Glow Trắng"
		gpStroke.Color = Color3.fromRGB(255, 255, 255)
	elseif Config.GlowMode == "Black" then
		GlowPill.Text = "🌑 Glow Đen"
		gpStroke.Color = Color3.fromRGB(150, 120, 255)
	else
		GlowPill.Text = "🚫 Tắt Glow"
		gpStroke.Color = Color3.fromRGB(110, 115, 140)
	end
end

for i, def in ipairs(catDefs) do
	local cb = Instance.new("TextButton", CatRow)
	cb.Size = UDim2.new(0.25, -4, 1, 0)
	cb.Position = UDim2.new((i - 1) * 0.25, 0, 0, 0)
	cb.Text = def.label
	styleText(cb, 12, true)
	addCorner(cb, 7)
	CatBtns[def.id] = cb
	cb.MouseButton1Click:Connect(function()
		Config.ActiveCategory = def.id
		Config.SelectedTarget = "Mặc định danh mục"
		refreshSkinUI()
		if Config.Enabled then reapplyAll() end
	end)
end

TargetBtn.MouseButton1Click:Connect(function()
	local opts = { "Mặc định danh mục" }
	for _, t in ipairs(Engine.getAllPlayerTools()) do table.insert(opts, t.Name) end
	local curIdx = 1
	for idx, v in ipairs(opts) do
		if v == Config.SelectedTarget then curIdx = idx break end
	end
	Config.SelectedTarget = opts[(curIdx % #opts) + 1]
	refreshSkinUI()
end)

ResetAllBtn.MouseButton1Click:Connect(function()
	resetEverythingToDefault()
	refreshSkinUI()
end)

for _, skinName in ipairs(SKIN_ORDER) do
	local preset = PRESET_SKINS[skinName]
	local card = Instance.new("Frame", SkinScroll)
	card.BackgroundColor3 = Color3.fromRGB(20, 24, 46)
	addCorner(card, 8)
	local st = Instance.new("UIStroke", card)

	local gearBtn = Instance.new("TextButton", card)
	gearBtn.Size = UDim2.fromOffset(28, 28)
	gearBtn.Position = UDim2.fromOffset(6, 7)
	gearBtn.BackgroundColor3 = Color3.fromRGB(32, 38, 72)
	gearBtn.Text = "⚙"
	styleText(gearBtn, 14, true)
	addCorner(gearBtn, 6)

	local selBtn = Instance.new("TextButton", card)
	selBtn.Size = UDim2.new(1, -48, 1, 0)
	selBtn.Position = UDim2.fromOffset(38, 0)
	selBtn.BackgroundTransparency = 1
	selBtn.Text = skinName
	selBtn.TextXAlignment = Enum.TextXAlignment.Left
	styleText(selBtn, 12, true)

	local dot = Instance.new("Frame", card)
	dot.Size = UDim2.fromOffset(10, 26)
	dot.Position = UDim2.new(1, -14, 0.5, -13)
	dot.BackgroundColor3 = preset.accent
	addCorner(dot, 4)

	SkinCards[skinName] = { card = card, stroke = st }

	gearBtn.MouseButton1Click:Connect(function() openRatioModal(skinName) end)
	selBtn.MouseButton1Click:Connect(function()
		Config.Enabled = true
		if Config.SelectedTarget == "Mặc định danh mục" then
			Config.CategorySkins[Config.ActiveCategory] = skinName
		else
			Config.ItemSkins[Config.SelectedTarget] = skinName
		end
		refreshSkinUI()
		reapplyAll()
	end)
end

MasterBtn.MouseButton1Click:Connect(function()
	Config.Enabled = not Config.Enabled
	refreshSkinUI()
	reapplyAll()
end)

GlowPill.MouseButton1Click:Connect(function()
	if Config.GlowMode == "White" then Config.GlowMode = "Black"
	elseif Config.GlowMode == "Black" then Config.GlowMode = "Off"
	else Config.GlowMode = "White" end
	refreshSkinUI()
	if Config.Enabled then reapplyAll() end
end)

--====================================================================
-- TAB 2: FILTER, VFX COVERAGE & PERFORMANCE
--====================================================================
local FilterPage = Pages.Filter
local FilterScroll = Instance.new("ScrollingFrame", FilterPage)
FilterScroll.Size = UDim2.fromScale(1, 1)
FilterScroll.BackgroundTransparency = 1
FilterScroll.ScrollBarThickness = 5
FilterScroll.CanvasSize = UDim2.fromOffset(0, 0)
FilterScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UIListLayout", FilterScroll).Padding = UDim.new(0, 7)

local function makeToggleRow(parent, text, getter, setter, onAfter)
	local row = Instance.new("TextButton", parent)
	row.Size = UDim2.new(1, -6, 0, 34)
	row.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
	row.TextXAlignment = Enum.TextXAlignment.Left
	styleText(row, 11, true)
	addCorner(row, 8)
	Instance.new("UIPadding", row).PaddingLeft = UDim.new(0, 12)
	local function upd() row.Text = (getter() and "✅ " or "⬜ ") .. text end
	upd()
	row.MouseButton1Click:Connect(function()
		setter(not getter())
		upd()
		if onAfter then onAfter() elseif Config.Enabled then reapplyAll() end
	end)
	return row, upd
end

local function makeStepRow(parent, label, getter, setter)
	local row = Instance.new("Frame", parent)
	row.Size = UDim2.new(1, -6, 0, 36)
	row.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
	addCorner(row, 8)

	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(1, -100, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	styleText(lbl, 11, true)

	local mBtn = Instance.new("TextButton", row)
	mBtn.Size = UDim2.fromOffset(36, 24)
	mBtn.Position = UDim2.new(1, -84, 0.5, -12)
	mBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 88)
	mBtn.Text = "-15%"
	styleText(mBtn, 10, true)
	addCorner(mBtn, 6)

	local pBtn = Instance.new("TextButton", row)
	pBtn.Size = UDim2.fromOffset(36, 24)
	pBtn.Position = UDim2.new(1, -42, 0.5, -12)
	pBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 88)
	pBtn.Text = "+15%"
	styleText(pBtn, 10, true)
	addCorner(pBtn, 6)

	local function upd() lbl.Text = string.format("%s: %d%%", label, math.floor(getter() * 100 + 0.5)) end
	upd()

	mBtn.MouseButton1Click:Connect(function()
		setter(math.clamp(getter() - 0.15, 0.25, 1.0))
		upd()
		if Config.Enabled then reapplyAll() end
	end)
	pBtn.MouseButton1Click:Connect(function()
		setter(math.clamp(getter() + 0.15, 0.25, 1.0))
		upd()
		if Config.Enabled then reapplyAll() end
	end)
end

makeToggleRow(FilterScroll, "Chỉ mình thấy skin của mình (OwnVFXOnly)", function() return Config.OwnVFXOnly end, function(v) Config.OwnVFXOnly = v end)
makeToggleRow(FilterScroll, "Giữ nguyên màu Haki Quan Sát (Ken)", function() return Config.KeepOriginalKen end, function(v) Config.KeepOriginalKen = v end)
makeToggleRow(FilterScroll, "Đổi màu ánh sáng VFX (PointLight / SpotLight)", function() return Config.RecolorLights end, function(v) Config.RecolorLights = v end)
makeToggleRow(FilterScroll, "Đổi màu Decal / Texture / SurfaceAppearance / GUI VFX", function() return Config.RecolorOverlays end, function(v) Config.RecolorOverlays = v end)
makeToggleRow(FilterScroll, "Cho phép Material Ice/Rock/Lava trong thư mục VFX", function() return Config.AllowVFXMaterials end, function(v) Config.AllowVFXMaterials = v end)
makeToggleRow(FilterScroll, "Chế độ Siêu Mượt (giảm hiệu ứng phụ, vẫn giữ khóa màu)", function() return Config.PerformanceMode end, function(v)
	Config.PerformanceMode = v
	StarLayer.Visible = not v
end)
makeStepRow(FilterScroll, "Cường độ Glow (GlowIntensity)", function() return Config.GlowIntensity end, function(v) Config.GlowIntensity = v end)
makeStepRow(FilterScroll, "Độ đậm viền Trắng/Đen (OutlineOpacity)", function() return Config.OutlineOpacity end, function(v) Config.OutlineOpacity = v end)

--====================================================================
-- TAB 3: LOADOUT SAVE / LOAD
--====================================================================
local SavePage = Pages.Save
local NameBox = Instance.new("TextBox", SavePage)
NameBox.Size = UDim2.new(1, -96, 0, 34)
NameBox.BackgroundColor3 = Color3.fromRGB(20, 24, 46)
NameBox.PlaceholderText = "Nhập tên Loadout..."
NameBox.Text = ""
styleText(NameBox, 12, true)
addCorner(NameBox, 8)

local SaveBtn = Instance.new("TextButton", SavePage)
SaveBtn.Size = UDim2.fromOffset(90, 34)
SaveBtn.Position = UDim2.new(1, -90, 0, 0)
SaveBtn.BackgroundColor3 = Color3.fromRGB(0, 155, 210)
SaveBtn.Text = "💾 Lưu"
styleText(SaveBtn, 12, true)
addCorner(SaveBtn, 8)

local LoadoutScroll = Instance.new("ScrollingFrame", SavePage)
LoadoutScroll.Size = UDim2.new(1, 0, 1, -42)
LoadoutScroll.Position = UDim2.fromOffset(0, 40)
LoadoutScroll.BackgroundTransparency = 1
LoadoutScroll.ScrollBarThickness = 5
LoadoutScroll.CanvasSize = UDim2.fromOffset(0, 0)
LoadoutScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UIListLayout", LoadoutScroll).Padding = UDim.new(0, 6)

local function refreshLoadouts()
	for _, ch in ipairs(LoadoutScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end
	for name, data in pairs(readLoadouts()) do
		local row = Instance.new("Frame", LoadoutScroll)
		row.Size = UDim2.new(1, -6, 0, 36)
		row.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
		addCorner(row, 8)

		local lbl = Instance.new("TextLabel", row)
		lbl.Size = UDim2.new(1, -135, 1, 0)
		lbl.Position = UDim2.fromOffset(10, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = name
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		styleText(lbl, 12, true)

		local applyBtn = Instance.new("TextButton", row)
		applyBtn.Size = UDim2.fromOffset(62, 26)
		applyBtn.Position = UDim2.new(1, -124, 0.5, -13)
		applyBtn.BackgroundColor3 = Color3.fromRGB(28, 155, 95)
		applyBtn.Text = "Áp dụng"
		styleText(applyBtn, 11, true)
		addCorner(applyBtn, 6)

		local delBtn = Instance.new("TextButton", row)
		delBtn.Size = UDim2.fromOffset(50, 26)
		delBtn.Position = UDim2.new(1, -56, 0.5, -13)
		delBtn.BackgroundColor3 = Color3.fromRGB(165, 45, 58)
		delBtn.Text = "Xóa"
		styleText(delBtn, 11, true)
		addCorner(delBtn, 6)

		applyBtn.MouseButton1Click:Connect(function()
			Config.CategorySkins = deepCopy(data.CategorySkins or DEFAULT_CONFIG.CategorySkins)
			Config.ItemSkins = deepCopy(data.ItemSkins or {})
			Config.CustomWeights = deepCopy(data.CustomWeights or {})
			Config.GlowMode = data.GlowMode or "White"
			Config.GlowIntensity = data.GlowIntensity or 0.75
			Config.OutlineOpacity = data.OutlineOpacity or 0.75
			Config.RecolorLights = (data.RecolorLights ~= false)
			Config.RecolorOverlays = (data.RecolorOverlays ~= false)
			Config.AllowVFXMaterials = (data.AllowVFXMaterials ~= false)
			Config.Enabled = true
			Engine.invalidatePalette()
			refreshSkinUI()
			reapplyAll()
		end)

		delBtn.MouseButton1Click:Connect(function()
			local cur = readLoadouts()
			cur[name] = nil
			writeLoadouts(cur)
			refreshLoadouts()
		end)
	end
end

SaveBtn.MouseButton1Click:Connect(function()
	local nm = NameBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if nm == "" then nm = "Loadout_" .. os.date("%H%M%S") end
	local all = readLoadouts()
	all[nm] = {
		CategorySkins = Config.CategorySkins,
		ItemSkins = Config.ItemSkins,
		CustomWeights = Config.CustomWeights,
		GlowMode = Config.GlowMode,
		GlowIntensity = Config.GlowIntensity,
		OutlineOpacity = Config.OutlineOpacity,
		RecolorLights = Config.RecolorLights,
		RecolorOverlays = Config.RecolorOverlays,
		AllowVFXMaterials = Config.AllowVFXMaterials,
	}
	writeLoadouts(all)
	NameBox.Text = ""
	refreshLoadouts()
end)

--====================================================================
-- TAB 4: SIGNATURE VFX DEBUG MODULE
--====================================================================
local DebugPage = Pages.Debug

-- Telemetry Card
local TelemetryCard = Instance.new("Frame", DebugPage)
TelemetryCard.Size = UDim2.new(1, -4, 0, 62)
TelemetryCard.BackgroundColor3 = Color3.fromRGB(18, 22, 42)
addCorner(TelemetryCard, 8)
local tcStroke = Instance.new("UIStroke", TelemetryCard)
tcStroke.Color = Color3.fromRGB(0, 180, 220)
tcStroke.Thickness = 1

local TelemetryLbl = Instance.new("TextLabel", TelemetryCard)
TelemetryLbl.Size = UDim2.new(1, -16, 1, -8)
TelemetryLbl.Position = UDim2.fromOffset(8, 4)
TelemetryLbl.BackgroundTransparency = 1
TelemetryLbl.TextXAlignment = Enum.TextXAlignment.Left
TelemetryLbl.TextYAlignment = Enum.TextYAlignment.Top
TelemetryLbl.TextWrapped = true
TelemetryLbl.Font = Enum.Font.Code
TelemetryLbl.TextSize = 11
TelemetryLbl.TextColor3 = Color3.fromRGB(170, 240, 255)
TelemetryLbl.Text = "Đang khởi tạo Telemetry..."

-- Action Buttons Row
local ActionRow = Instance.new("Frame", DebugPage)
ActionRow.Size = UDim2.new(1, -4, 0, 28)
ActionRow.Position = UDim2.fromOffset(0, 68)
ActionRow.BackgroundTransparency = 1

local function makeDbgBtn(parent, xScale, widthScale, text, color, cb)
	local b = Instance.new("TextButton", parent)
	b.Size = UDim2.new(widthScale, -4, 1, 0)
	b.Position = UDim2.new(xScale, 0, 0, 0)
	b.BackgroundColor3 = color
	b.Text = text
	styleText(b, 10, true)
	addCorner(b, 6)
	b.MouseButton1Click:Connect(cb)
	return b
end

local lastProbedInst = nil
local DebugStatusLbl = Instance.new("TextLabel", DebugPage)
DebugStatusLbl.Size = UDim2.new(1, -4, 0, 32)
DebugStatusLbl.Position = UDim2.fromOffset(0, 102)
DebugStatusLbl.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
DebugStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
DebugStatusLbl.TextWrapped = true
DebugStatusLbl.Font = Enum.Font.Code
DebugStatusLbl.TextSize = 10
DebugStatusLbl.TextColor3 = Color3.fromRGB(255, 232, 130)
DebugStatusLbl.Text = " Probe: Nhấn 'Soi VFX' để kiểm tra hiệu ứng gần nhất / tại tâm chuột."
addCorner(DebugStatusLbl, 6)

local function buildDebugReport()
	local lines = {
		"=== BF Skin Studio v10.0 Debug Report ===",
		string.format("FPS: %d (%.1f ms) | Queue: %d | Highlights: %d/%d", DebugStats.FPS, DebugStats.FrameMs, DebugStats.LastQueueDepth, ActiveHighlightCount, getHighlightCap()),
		string.format("TrackedProps: %d | ActiveLocks: %d | LockOverrides: %d", TrackedPropCount, ActiveLockCount, DebugStats.LockOverrides),
		string.format("Recolored: %d | Protected: %d | OtherPlayer: %d | Unsupported: %d", DebugStats.Recolored, DebugStats.Protected, DebugStats.SkippedOther, DebugStats.Unsupported),
		string.format("Config: Enabled=%s OwnOnly=%s Lights=%s Overlays=%s VFXMat=%s Perf=%s Glow=%s",
			tostring(Config.Enabled), tostring(Config.OwnVFXOnly), tostring(Config.RecolorLights),
			tostring(Config.RecolorOverlays), tostring(Config.AllowVFXMaterials), tostring(Config.PerformanceMode), Config.GlowMode),
		"--- Unsupported Classes ---",
	}
	for cls, cnt in pairs(UnknownClasses) do
		table.insert(lines, string.format("  %s: %d", cls, cnt))
	end
	table.insert(lines, "--- Recent Logs ---")
	for _, e in ipairs(getOrderedLogs("ALL")) do
		table.insert(lines, string.format("[%s][%s] %s (%s) - %s", e.t, e.status, e.name, e.cls, e.detail))
	end
	return table.concat(lines, "\n")
end

local function probeNearestVFX()
	local cam = Workspace.CurrentCamera
	local target = nil
	if cam then
		local ml = UserInputService:GetMouseLocation()
		local ray = cam:ViewportPointToRay(ml.X, ml.Y)
		local res = Workspace:Raycast(ray.Origin, ray.Direction * 300)
		if res and res.Instance then target = res.Instance end
	end
	if not target and FolderCache.Effects then
		local ch = FolderCache.Effects:GetChildren()
		target = ch[#ch]
	end
	if not target then
		DebugStatusLbl.Text = " Probe: Không tìm thấy VFX tại tâm chuột hoặc Effects."
		return nil
	end
	lastProbedInst = target
	local blocked, reason = Engine.isProtectedInstance(target)
	local root = Engine.findIsolatedVFXRoot(target)
	local sk = Engine.resolveSkinForRoot(root)
	local matStr = target:IsA("BasePart") and target.Material.Name or "-"
	local transStr = target:IsA("BasePart") and string.format("%.2f", target.Transparency) or "-"
	DebugStatusLbl.Text = string.format(
		" [%s] %s | Mat:%s Trans:%s | Prot:%s | Skin:%s",
		target.ClassName, target.Name, matStr, transStr,
		blocked and tostring(reason) or "NO", tostring(sk or "Owner not confirmed")
	)
	pushDebugLog(blocked and "PROT" or "OK", target.ClassName, target.Name, "Probed: " .. (blocked and reason or "OK"))
	return target
end

makeDbgBtn(ActionRow, 0.00, 0.20, "🎯 Soi VFX", Color3.fromRGB(0, 128, 185), probeNearestVFX)
makeDbgBtn(ActionRow, 0.20, 0.20, "⚡ Ép Đổi Màu", Color3.fromRGB(115, 58, 195), function()
	if not lastProbedInst or not lastProbedInst.Parent then
		probeNearestVFX()
	end
	if lastProbedInst and lastProbedInst.Parent then
		local root = Engine.findIsolatedVFXRoot(lastProbedInst)
		local sk = Engine.getSkinForTool(LastCastToolName, Config.ActiveCategory)
		local cnt = applySkinToTree(root, sk, "ForceProbe", true)
		DebugStatusLbl.Text = string.format(" Forced %d obj(s) on %s -> %s", cnt, root.Name, sk)
		pushDebugLog("OK", root.ClassName, root.Name, "ForceRecolor x" .. cnt)
	end
end)
makeDbgBtn(ActionRow, 0.40, 0.20, "🎨 Flash Test", Color3.fromRGB(185, 72, 130), runFlashTest)
makeDbgBtn(ActionRow, 0.60, 0.20, "🧹 Flush Cache", Color3.fromRGB(45, 135, 95), flushCaches)
makeDbgBtn(ActionRow, 0.80, 0.20, "📤 Copy Log", Color3.fromRGB(60, 72, 120), function()
	local ok = copyToClipboard(buildDebugReport())
	DebugStatusLbl.Text = ok and " Đã copy Debug Report vào Clipboard!" or " Executor không hỗ trợ setclipboard."
end)

-- Filter Bar + Debug Toggles Row
local FilterBar = Instance.new("Frame", DebugPage)
FilterBar.Size = UDim2.new(1, -4, 0, 24)
FilterBar.Position = UDim2.fromOffset(0, 140)
FilterBar.BackgroundTransparency = 1

local filterBtns = {}
local function refreshFilterBtns()
	for id, b in pairs(filterBtns) do
		b.BackgroundColor3 = (DebugLogFilter == id) and Color3.fromRGB(0, 145, 200) or Color3.fromRGB(28, 34, 62)
	end
end

local LogScroll = Instance.new("ScrollingFrame", DebugPage)
LogScroll.Size = UDim2.new(1, -4, 1, -206)
LogScroll.Position = UDim2.fromOffset(0, 168)
LogScroll.BackgroundColor3 = Color3.fromRGB(14, 17, 30)
LogScroll.ScrollBarThickness = 5
LogScroll.CanvasSize = UDim2.fromOffset(0, 0)
LogScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
addCorner(LogScroll, 8)
local logLayout = Instance.new("UIListLayout", LogScroll)
logLayout.Padding = UDim.new(0, 2)
Instance.new("UIPadding", LogScroll).PaddingLeft = UDim.new(0, 6)

local function renderDebugLogs()
	if not MainFrame.Visible or CurrentTab ~= "Debug" then return end
	for _, ch in ipairs(LogScroll:GetChildren()) do
		if ch:IsA("TextLabel") then ch:Destroy() end
	end
	local items = getOrderedLogs(DebugLogFilter)
	for _, e in ipairs(items) do
		local l = Instance.new("TextLabel", LogScroll)
		l.Size = UDim2.new(1, -10, 0, 16)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.Code
		l.TextSize = 10
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextTruncate = Enum.TextTruncate.AtEnd
		if e.status == "OK" then l.TextColor3 = Color3.fromRGB(110, 255, 165)
		elseif e.status == "PROT" then l.TextColor3 = Color3.fromRGB(255, 205, 95)
		elseif e.status == "LOCK" then l.TextColor3 = Color3.fromRGB(190, 150, 255)
		else l.TextColor3 = Color3.fromRGB(255, 110, 115) end
		l.Text = string.format("[%s][%s] %s (%s): %s", e.t, e.status, e.name, e.cls, e.detail)
	end
end

for i, fid in ipairs({ "ALL", "OK", "PROT", "MISS" }) do
	local fb = Instance.new("TextButton", FilterBar)
	fb.Size = UDim2.new(0.16, -4, 1, 0)
	fb.Position = UDim2.new((i - 1) * 0.16, 0, 0, 0)
	fb.Text = fid
	styleText(fb, 10, true)
	addCorner(fb, 5)
	filterBtns[fid] = fb
	fb.MouseButton1Click:Connect(function()
		DebugLogFilter = fid
		refreshFilterBtns()
		renderDebugLogs()
	end)
end

local TagWorldBtn = Instance.new("TextButton", FilterBar)
TagWorldBtn.Size = UDim2.new(0.36, -2, 1, 0)
TagWorldBtn.Position = UDim2.new(0.64, 0, 0, 0)
TagWorldBtn.BackgroundColor3 = Color3.fromRGB(52, 46, 98)
TagWorldBtn.Text = "🏷 Quét Tag Map"
styleText(TagWorldBtn, 10, true)
addCorner(TagWorldBtn, 5)
TagWorldBtn.MouseButton1Click:Connect(function()
	TagWorldBtn.Text = "⏳ Đang quét..."
	Engine.tagAllWorldAsync(function(c)
		TagWorldBtn.Text = "✅ Đã tag " .. tostring(c)
		task.delay(2, function()
			if TagWorldBtn and TagWorldBtn.Parent then TagWorldBtn.Text = "🏷 Quét Tag Map" end
		end)
	end)
end)

-- Bottom Debug Toggles
local DbgToggleRow = Instance.new("Frame", DebugPage)
DbgToggleRow.Size = UDim2.new(1, -4, 0, 30)
DbgToggleRow.Position = UDim2.new(0, 0, 1, -32)
DbgToggleRow.BackgroundTransparency = 1

local AttrToggleBtn = Instance.new("TextButton", DbgToggleRow)
AttrToggleBtn.Size = UDim2.new(0.5, -3, 1, 0)
AttrToggleBtn.BackgroundColor3 = Color3.fromRGB(24, 28, 52)
styleText(AttrToggleBtn, 10, true)
addCorner(AttrToggleBtn, 6)

local VerboseToggleBtn = Instance.new("TextButton", DbgToggleRow)
VerboseToggleBtn.Size = UDim2.new(0.5, -3, 1, 0)
VerboseToggleBtn.Position = UDim2.new(0.5, 3, 0, 0)
VerboseToggleBtn.BackgroundColor3 = Color3.fromRGB(24, 28, 52)
styleText(VerboseToggleBtn, 10, true)
addCorner(VerboseToggleBtn, 6)

local function refreshDbgToggles()
	AttrToggleBtn.Text = (Config.DebugTagAttributes and "✅ " or "⬜ ") .. "Ghi Attribute BF_Tag"
	VerboseToggleBtn.Text = (Config.DebugProbeActive and "✅ " or "⬜ ") .. "Log chi tiết [OK]"
end
AttrToggleBtn.MouseButton1Click:Connect(function()
	Config.DebugTagAttributes = not Config.DebugTagAttributes
	refreshDbgToggles()
end)
VerboseToggleBtn.MouseButton1Click:Connect(function()
	Config.DebugProbeActive = not Config.DebugProbeActive
	refreshDbgToggles()
end)

local logDirty = false
OnDebugLogUpdated = function()
	logDirty = true
end

local function refreshTelemetry()
	if not MainFrame.Visible or CurrentTab ~= "Debug" then return end
	TelemetryLbl.Text = string.format(
		"FPS: %d (%.1fms) | Queue: %d | HL: %d/%d | Props: %d | Locks: %d\n" ..
		"Recolor: %d | Prot: %d | Other: %d | Unsupp: %d | Override: %d\n" ..
		"Cast: [%s] Tool=%s | Cat=%s | Casting=%s",
		DebugStats.FPS, DebugStats.FrameMs, DebugStats.LastQueueDepth, ActiveHighlightCount, getHighlightCap(), TrackedPropCount, ActiveLockCount,
		DebugStats.Recolored, DebugStats.Protected, DebugStats.SkippedOther, DebugStats.Unsupported, DebugStats.LockOverrides,
		tostring(LastCastKey), tostring(LastCastToolName or "None"), tostring(LastCastCategory), tostring(Engine.isCastingNow())
	)
	if logDirty then
		logDirty = false
		renderDebugLogs()
	end
end

--====================================================================
-- SINGLE UNIFIED UI ANIMATION & TELEMETRY LOOP (Pauses when hidden!)
--====================================================================
local running = true
task.spawn(function()
	local rot = 0
	local tick = 0
	while running and ScreenGui.Parent do
		if MainFrame.Visible then
			if not Config.PerformanceMode then
				rot = (rot + 2) % 360
				BorderGrad.Rotation = rot
				tick = tick + 1
				if tick % 4 == 0 then
					for i, st in ipairs(StarFrames) do
						local wave = 0.5 + 0.35 * math.sin(os.clock() * (1.5 + (i % 4) * 0.35) + i)
						st.BackgroundTransparency = wave
					end
				end
			end
			if CurrentTab == "Debug" and (tick % 8 == 0 or Config.PerformanceMode) then
				refreshTelemetry()
			end
		end
		task.wait(Config.PerformanceMode and 0.35 or 0.05)
	end
end)

--====================================================================
-- GLOBAL DEBUG API & CLEANUP HOOK
--====================================================================
env.BF_SkinStudio_Debug = {
	GetStats = function() return deepCopy(DebugStats) end,
	GetLogs = function(filter) return getOrderedLogs(filter) end,
	ProbeNearest = probeNearestVFX,
	ForceRecolor = function(inst, skinName)
		if not inst then return 0 end
		return applySkinToTree(inst, skinName or Config.CategorySkins[Config.ActiveCategory], "API_Force", true)
	end,
	FlashTest = runFlashTest,
	FlushCaches = flushCaches,
	ExportReport = buildDebugReport,
}

env.__BF_SKIN_STUDIO_CLEANUP = function()
	running = false
	for _, c in ipairs(GlobalConns) do
		pcall(function() c:Disconnect() end)
	end
	GlobalConns = {}
	restoreOriginalColors()
	if ScreenGui and ScreenGui.Parent then
		pcall(function() ScreenGui:Destroy() end)
	end
	env.BF_SkinStudio_Debug = nil
end

switchTab("Skin")
refreshSkinUI()
refreshFilterBtns()
refreshDbgToggles()
refreshLoadouts()
pushDebugLog("OK", "Init", "NeonGalaxy_v10", "Ready (Budgeted Queue Active)")
