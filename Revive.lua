--[[=====================================================================
    Nostalgic Svclutcher Hub  |  Slap Battles
    -----------------------------------------------------------------
    Revived, debugged and modernized from Giang Hub.
    Original script, concept and UI layout: Giangplay
      https://github.com/Giangplay/Slap_Battles
    Original author credit preserved. Only branding was changed.
    -----------------------------------------------------------------
    Rebranded for Nostalgic Svclutcher Hub.
    Supports: main place, Killstreak, Elude, Bob boss, Bus/lab + extras.
=====================================================================]]

--=====================================================================
-- 0. BOOT GUARD
--=====================================================================
if not game:IsLoaded() then game.Loaded:Wait() end

local Players           = game:GetService("Players")
local RS                = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local UIS               = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local StarterGui        = game:GetService("StarterGui")
local BadgeService      = game:GetService("BadgeService")
local LogService        = game:GetService("LogService")

local LP = Players.LocalPlayer
if not LP then repeat task.wait() until Players.LocalPlayer; LP = Players.LocalPlayer end

local ENV = (type(getgenv) == "function" and getgenv()) or _G
local S = ENV.NSV or {}
ENV.NSV = S

S.Anti    = S.Anti    or {}
S.Farm    = S.Farm    or {}
S.Fly     = S.Fly     or {speed = 100, conn = nil}
S.Targets = S.Targets or {}
S.FlySpeed = S.FlySpeed or 100

local CFG = {
    Name   = "Nostalgic Svclutcher Hub",
    Icon   = "rbxassetid://7733658504",
    Logo   = "rbxassetid://15315284749",
    Lib    = "https://raw.githubusercontent.com/Giangplay/Script/main/Orion_Library_PE_V2.lua",
    SelfURL= "https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/NostalgicSvclutcher.lua",
    MainPlaces = { [6403373529] = true, [9015014224] = true },
}

local function identify()
    local ok, res = pcall(function() return identifyexecutor() end)
    return ok and tostring(res) or "Executor"
end

--=====================================================================
-- 1. UTILITY LAYER
--=====================================================================
local function safe(fn, ...)
    local ok, res = pcall(fn, ...)
    return ok and res or nil
end

local function notify(text, dur)
    text = tostring(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = CFG.Name, Text = text, Icon = CFG.Icon, Duration = dur or 5,
        })
    end)
    if OrionLib then
        pcall(function()
            OrionLib:MakeNotification({Name = CFG.Name, Content = text, Image = CFG.Icon, Time = dur or 5})
        end)
    end
end

local function getChar()
    local c = LP.Character
    if c and c.Parent and c:FindFirstChildOfClass("Humanoid") then return c end
    return nil
end
local function getHum()  local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end
local function alive()
    local h = getHum()
    return h ~= nil and h.Health > 0
end
local function inArena()
    local c = getChar()
    return c ~= nil and c:FindFirstChild("entered") ~= nil
end
local function glove()
    local ls = LP:FindFirstChild("leaderstats")
    local g = ls and ls:FindFirstChild("Glove")
    return g and tostring(g.Value) or nil
end
local function slaps()
    local ls = LP:FindFirstChild("leaderstats")
    local s = ls and ls:FindFirstChild("Slaps")
    return s and tonumber(s.Value) or 0
end
local function ragdolled()
    local c = getChar()
    local r = c and c:FindFirstChild("Ragdolled")
    return r and r.Value or false
end
local function waitChar(timeout)
    timeout = timeout or 8
    local elapsed = 0
    repeat
        if getChar() then return getChar() end
        task.wait(0.1); elapsed += 0.1
    until elapsed >= timeout
    return nil
end

-- Remote helpers (never assume the instance still exists)
local function getRemote(name)
    local inst = RS:FindFirstChild(name)
    if inst then return inst end
    return safe(function() return RS:WaitForChild(name, 5) end)
end

local function fire(name, ...)
    local r = getRemote(name)
    if r and r:IsA("RemoteEvent") then
        return safe(r.FireServer, r, ...)
    end
    return nil
end

local function invoke(name, ...)
    local r = getRemote(name)
    if r and r:IsA("RemoteFunction") then
        return safe(r.InvokeServer, r, ...)
    end
    return nil
end

local function touch(part)
    if type(firetouchinterest) ~= "function" or not part then return end
    local c = getChar()
    local probe = (c and c:FindFirstChild("Head")) or getRoot()
    if not probe then return end
    pcall(firetouchinterest, probe, part, 0)
    pcall(firetouchinterest, probe, part, 1)
end

local function click(detector)
    if type(fireclickdetector) ~= "function" or not detector then return end
    pcall(fireclickdetector, detector)
end

local function prompt(inst)
    if type(fireproximityprompt) ~= "function" or not inst then return end
    pcall(fireproximityprompt, inst)
end

local function teleport(cf)
    local root = getRoot()
    if root and cf then pcall(function() root.CFrame = cf end) end
end

local function safeBoxCF()
    local p = workspace:FindFirstChild("SafeBox")
    return p and (p.CFrame * CFrame.new(0, 5, 0))
end
local function safeSpotCF()
    local p = workspace:FindFirstChild("Safespot")
    return p and (p.CFrame * CFrame.new(0, 10, 0))
end
local function bedCF()
    local bed = workspace:FindFirstChild("Bed")
    local b3 = bed and bed:FindFirstChild("Bed3")
    return b3 and (b3.CFrame * CFrame.new(0, 0, -1))
end
local function teleportMode(mode)
    if mode == "SafeSpotBox 1.0" then teleport(safeBoxCF())
    elseif mode == "SafeSpotBox 2.0" then teleport(safeSpotCF())
    elseif mode == "Bed" then teleport(bedCF()) end
end

local function pickPlayer(excludeSelf)
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            list[#list + 1] = p
        end
    end
    if #list == 0 then return nil end
    return list[math.random(1, #list)]
end

local function findPlayerByAbbrev(text)
    if not text or text == "" or text:lower() == "me" or text:lower() == "username" then
        return LP
    end
    local needle = text:lower()
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name:lower():sub(1, #needle) == needle then return p end
    end
    return nil
end

local function queueTeleport(code)
    local fn = (type(queue_on_teleport) == "function" and queue_on_teleport) or queueonteleport
    if type(fn) == "function" then
        pcall(fn, code)
        return true
    end
    return false
end

local function serverHop()
    local ok, body = pcall(function()
        return game:HttpGetAsync(
            ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
        )
    end)
    if not ok or not body then return notify("Serverhop: request failed") end
    local ok2, decoded = pcall(HttpService.JSONDecode, HttpService, body)
    if not ok2 or type(decoded) ~= "table" then return notify("Serverhop: bad response") end
    for _, srv in ipairs(decoded.data or {}) do
        if srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 0) then
            return pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, srv.id)
        end
    end
    notify("No joinable server found")
end

--=====================================================================
-- 2. NAME-CALL BYPASS (guarded, single install)
--=====================================================================
local function installBypass(names)
    if type(hookmetamethod) ~= "function" then return false end
    local ok = pcall(function()
        local original
        original = hookmetamethod(game, "__namecall", function(self, ...)
            local method = (type(getnamecallmethod) == "function" and getnamecallmethod()) or ""
            if method == "FireServer" and names[self] then return end
            return original(self, ...)
        end)
    end)
    return ok
end

--=====================================================================
-- 3. STATIC DATA
--=====================================================================
local POTIONS = {
    ["Grug"] = {"Mushroom"},
    ["idIot"] = {"Cake Mix"},
    ["Nightmare"] = {"Dark Root", "Dark Root", "Dark Root"},
    ["Confusion"] = {"Red Crystal", "Blue Crystal", "Glowing Mushroom"},
    ["Power"] = {"Dire Flower", "Red Crystal", "Wild Vine"},
    ["Paralyzing"] = {"Plane Flower", "Plane Flower"},
    ["Haste"] = {"Autumn Sprout", "Jade Stone"},
    ["Invisibility"] = {"Hazel Lily", "Hazel Lily", "Blue Crystal"},
    ["Explosion"] = {"Red Crystal", "Fire Flower", "Fire Flower"},
    ["Invincible"] = {"Elder Wood", "Mushroom", "Mushroom"},
    ["Toxic"] = {"Dark Root", "Dark Root", "Blood Rose", "Red Crystal"},
    ["Freeze"] = {"Winter Rose", "Winter Rose", "Wild Vine", "Blue Crystal", "Glowing Mushroom"},
    ["Feather"] = {"Mushroom", "Hazel Lily"},
    ["Speed"] = {"Mushroom", "Mushroom", "Plane Flower", "Hazel Lily", "Blue Crystal"},
    ["Slow"] = {"Mushroom", "Mushroom", "Blue Crystal", "Blue Crystal", "Jade Stone", "Plane Flower"},
    ["Antitoxin"] = {"Blue Crystal", "Glowing Mushroom", "Plane Flower", "Plane Flower", "Elder Wood"},
    ["Corrupted Vine"] = {"Wild Vine", "Wild Vine", "Wild Vine", "Blood Rose", "Dark Root", "Elder Wood", "Jade Stone"},
    ["Field"] = {"Hazel Lily", "Plane Flower", "Plane Flower"},
}
do
    local lethal = {}
    for _ = 1, 10 do lethal[#lethal + 1] = "Blood Rose"; lethal[#lethal + 1] = "Dark Root" end
    POTIONS["Lethal"] = lethal
end

local INGREDIENTS = {
    "Autumn Sprout", "Blood Rose", "Blue Crystal", "Cake Mix", "Dark Root", "Dire Flower",
    "Elder Wood", "Fire Flower", "Glowing Mushroom", "Hazel Lily", "Jade Stone", "Lamp Grass",
    "Mushroom", "Plane Flower", "Red Crystal", "Wild Vine", "Winter Rose",
}

-- Gloves that share the generic hit remote
local GENERAL_HIT = {}
for _, g in ipairs({
    "T H I C K", "Squid", "Gummy", "RNG", "Tycoon", "Charge", "Baller", "Tableflip", "Booster",
    "Shield", "Track", "Goofy", "Confusion", "Elude", "Glitch", "Snowball", "fish", "Killerfish",
    "🗿", "Obby", "Voodoo", "Leash", "Flamarang", "Berserk", "Quake", "Rattlebones", "Chain",
    "Ping Pong", "Whirlwind", "Slicer", "Counter", "Hammer", "Excavator", "Home Run", "Psycho",
    "Kraken", "Gravity", "Lure", "Jebaited", "Meteor", "Tinkerer", "Guardian Angel", "Sun",
    "Necromancer", "Zombie", "Dual", "Alchemist", "Parry", "Druid", "Oven", "Jester", "Ferryman",
    "Scythe", "Blackhole", "Santa", "Grapple", "Iceskate", "Pan", "Blasphemy", "Blink",
    "Ultra Instinct", "Admin", "Prop", "Joust", "Slapstick", "Firework", "Run", "Beatdown",
    "L.O.L.B.O.M.B", "Glovel", "Chicken", "Divebomb", "Lamp", "Pocket", "BONK", "Knockoff",
    "Divert", "Frostbite", "Sbeve", "Plank", "Golem", "Spoonful", "Grab", "the schlop", "UFO",
    "el gato", "Siphon", "Hive", "Wrench", "Hunter", "Relude", "Avatar", "Demolition",
    "Shotgun", "Beachball",
}) do GENERAL_HIT[g] = true end

local HIT = {}
for g in pairs(GENERAL_HIT) do HIT[g] = "GeneralHit" end
local HIT_MAP = {
    ["Default"] = "b", ["Extended"] = "b",
    ["ZZZZZZZ"] = "ZZZZZZZHit", ["Brick"] = "BrickHit", ["Snow"] = "SnowHit", ["Pull"] = "PullHit",
    ["Flash"] = "FlashHit", ["Spring"] = "springhit", ["Swapper"] = "HitSwapper", ["Bull"] = "BullHit",
    ["Dice"] = "DiceHit", ["Ghost"] = "GhostHit", ["Thanos"] = "ThanosHit", ["Stun"] = "HtStun",
    ["Za Hando"] = "zhramt", ["Fort"] = "Fort", ["Magnet"] = "MagnetHIT", ["Pusher"] = "PusherHit",
    ["Anchor"] = "hitAnchor", ["Space"] = "HtSpace", ["Boomerang"] = "BoomerangH",
    ["Speedrun"] = "Speedrunhit", ["Mail"] = "MailHit", ["Golden"] = "GoldenHit", ["MR"] = "MisterHit",
    ["Reaper"] = "ReaperHit", ["Replica"] = "ReplicaHit", ["Defense"] = "DefenseHit",
    ["Killstreak"] = "KSHit", ["Reverse"] = "ReverseHit", ["Shukuchi"] = "ShukuchiHit",
    ["Duelist"] = "DuelistHit", ["woah"] = "woahHit", ["Ice"] = "IceHit", ["Adios"] = "hitAdios",
    ["Blocked"] = "BlockedHit", ["Engineer"] = "engiehit", ["Rocky"] = "RockyHit",
    ["Conveyor"] = "ConvHit", ["STOP"] = "STOP", ["Phantom"] = "PhantomHit",
    ["Wormhole"] = "WormHit", ["Acrobat"] = "AcHit", ["Plague"] = "PlagueHit",
    ["[REDACTED]"] = "ReHit", ["bus"] = "hitbus", ["Phase"] = "PhaseH", ["Warp"] = "WarpHt",
    ["Bomb"] = "BombHit", ["Bubble"] = "BubbleHit", ["Jet"] = "JetHit", ["Shard"] = "ShardHIT",
    ["potato"] = "potatohit", ["CULT"] = "CULTHit", ["bob"] = "bobhit", ["Buddies"] = "buddiesHIT",
    ["Spy"] = "SpyHit", ["Detonator"] = "DetonatorHit", ["Rage"] = "GRRRR", ["Trap"] = "traphi",
    ["Orbit"] = "Orbihit", ["Hybrid"] = "HybridCLAP", ["Slapple"] = "SlappleHit",
    ["Disarm"] = "DisarmH", ["Dominance"] = "DominanceHit", ["Link"] = "LinkHit", ["Rojo"] = "RojoHit",
    ["rob"] = "robhit", ["Rhythm"] = "rhythmhit", ["Nightmare"] = "nightmarehit",
    ["Hitman"] = "HitmanHit", ["Thor"] = "ThorHit", ["Retro"] = "RetroHit", ["Cloud"] = "CloudHit",
    ["Null"] = "NullHit", ["spin"] = "spinhit", ["Kinetic"] = "HtStun", ["Recall"] = "HtStun",
    ["Balloony"] = "HtStun", ["Sparky"] = "HtStun", ["Boogie"] = "HtStun", ["Coil"] = "HtStun",
    ["Diamond"] = "DiamondHit", ["Megarock"] = "DiamondHit", ["Moon"] = "CelestialHit",
    ["Jupiter"] = "CelestialHit", ["Mitten"] = "MittenHit", ["Hallow Jack"] = "HallowHIT",
    ["OVERKILL"] = "Overkillhit", ["The Flex"] = "FlexHit", ["Custom"] = "CustomHit",
    ["God's Hand"] = "Godshand", ["Error"] = "Errorhit",
}
for g, r in pairs(HIT_MAP) do HIT[g] = r end

local function slap(part, extra)
    if not part then return end
    local g = glove()
    if not g then return end
    local remoteName = HIT[g]
    if not remoteName then return end
    fire(remoteName, part, extra)
end

--=====================================================================
-- 4. MAP BUILDERS (idempotent)
--=====================================================================
local function newPart(props, parent)
    local p = Instance.new(props.Class or "Part")
    for k, v in pairs(props) do
        if k ~= "Class" and k ~= "CFrame" and k ~= "Position" then pcall(function() p[k] = v end) end
    end
    if props.CFrame then p.CFrame = props.CFrame elseif props.Position then p.Position = props.Position end
    p.Parent = parent
    return p
end

local function buildSafeBox()
    if workspace:FindFirstChild("SafeBox") then return end
    local box = newPart({Name = "SafeBox", Anchored = true, CanCollide = true,
        Transparency = 0.5, Size = Vector3.new(21, 5, 21),
        Position = Vector3.new(-5500, -5000, -5000)}, workspace)
    newPart({Name = "S1", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(20, 13, 2), Position = Vector3.new(-5499.91, -4991.5, -4989.09)}, box)
    newPart({Name = "S2", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(21, 14, 2), Position = Vector3.new(-5510.27979, -4991.5, -5000.08984),
        Rotation = Vector3.new(0, -90, 0)}, box)
    newPart({Name = "S3", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(21, 13, 2), Position = Vector3.new(-5499.3, -4991.5, -5011.12)}, box)
    newPart({Name = "S4", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(22, 13, 2), Position = Vector3.new(-5489.97559, -4991.5, -4999.52637),
        Rotation = Vector3.new(0, -90, 0)}, box)
    newPart({Name = "S5", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(24, 3, 24), Position = Vector3.new(-5499.39, -4984, -5000.07)}, box)
end

local function buildSafeSpot()
    if workspace:FindFirstChild("Safespot") then return end
    local spot = newPart({Name = "Safespot", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(500, 10, 500), Position = Vector3.new(10000, -50, 10000)}, workspace)
    newPart({Name = "DefendPart", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(500, 117, 5), Position = Vector3.new(10000.2, 13, 9752.45)}, spot)
    newPart({Name = "DefendPart1", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(5, 117, 496), Position = Vector3.new(10248.2, 13, 10002.4)}, spot)
    newPart({Name = "DefendPart2", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(497, 117, 6), Position = Vector3.new(9998.13, 13, 10247.2)}, spot)
    newPart({Name = "DefendPart3", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(7, 117, 490), Position = Vector3.new(9752.71, 13, 9999.28)}, spot)
    newPart({Name = "DefendPart4", Anchored = true, CanCollide = true, Transparency = 0.5,
        Size = Vector3.new(491, 10, 491), Position = Vector3.new(10001.1, 76, 9999.66)}, spot)
end

local function buildBed()
    if workspace:FindFirstChild("Bed") then return end
    local bed = newPart({Name = "Bed", Anchored = true, Size = Vector3.new(0.01, 0.01, 10),
        Position = Vector3.new(-100019.5, 104, -1500)}, workspace)
    newPart({Name = "Bed1", Anchored = true, Size = Vector3.new(1, 6, 7),
        BrickColor = BrickColor.new("Burnt Sienna"), Position = Vector3.new(-100025, 104, -1500)}, bed)
    newPart({Name = "Bed2", Anchored = true, Size = Vector3.new(2, 1, 6),
        BrickColor = BrickColor.new("Mid gray"), Position = Vector3.new(-100023, 104.5, -1500)}, bed)
    newPart({Name = "Bed3", Anchored = true, Size = Vector3.new(11, 1, 7),
        BrickColor = BrickColor.new("Crimson"), Position = Vector3.new(-100019, 104, -1500)}, bed)
    newPart({Name = "Bed4", Anchored = true, Size = Vector3.new(1, 6, 7),
        BrickColor = BrickColor.new("Burnt Sienna"), Position = Vector3.new(-100013, 104, -1500)}, bed)
    newPart({Name = "Bed5", Anchored = true, Size = Vector3.new(11, 1, 7),
        BrickColor = BrickColor.new("Dark orange"), Position = Vector3.new(-100019, 103, -1500)}, bed)
end

local BOBWALK = {
    {"BobWalk1", "Part", {-1,0,0,0,-1,0,0,0,1}, {1139.2594,1.5,2048}, Vector3.new(23.2798462,-19.8447475,1.83554196)},
    {"BobWalk2", "Part", {-1,0,0,0,-1,0,0,0,1}, {1139.2594,1.5,2048}, Vector3.new(-458.458344,-9.25,1.83554196)},
    {"BobWalk3", "Part", {-1,0,0,0,-1,0,0,0,1}, {674.8563,0.6048,2048}, Vector3.new(-690.65979,47.25,1.83554196)},
    {"BobWalk4", "Part", {-1,0,0,0,-1,0,0,0,1}, {379.8892,1.5,160.8837}, Vector3.new(402.964996,29.25,222.310089)},
    {"BobWalk5", "Part", {-0.989596844,-0.143868446,0,0.143868446,-0.989596844,0,0,0,1}, {143.9483,1.5,2048}, Vector3.new(178.719162,-18.9417267,1.83554196)},
    {"BobWalk6", "Part", {-0.816968799,-0.576681912,0,0.576681912,-0.816968799,0,0,0,1}, {110.1351,2.74,2048}, Vector3.new(-309.152832,15.4761791,1.83554196)},
    {"BobWalk7", "Part", {-0.838688731,0.544611216,0,-0.544611216,-0.838688731,0,0,0,1}, {89.761,1.5,160.8837}, Vector3.new(174.971924,5.34897423,222.310089)},
    {"BobWalk8", "Part", {2.98e-05,-1.14e-05,-1,-0.668144584,-0.744031429,-1.14e-05,-0.744031489,0.668144584,-2.98e-05}, {74.2305,1,379.8892}, Vector3.new(402.965027,5.49165154,74.8157959)},
    {"BobWalk9", "Part", {-1,0,0,0,-1,0,0,0,1}, {379.8892,1.5,39.7730}, Vector3.new(402.964996,29.9136467,121.981705)},
    {"BobWalk10", "WedgePart", {0.541196942,-0.354067981,0.762719929,-0.840263784,-0.192543149,0.506837189,-0.0325982571,-0.915184677,-0.401714325}, {1,88.6679,34.4297}, Vector3.new(134.084229,-17.8583984,94.3953705)},
    {"BobWalk11", "WedgePart", {-0.350553155,-0.534268022,0.769201458,-0.198098332,0.845035911,0.496660322,-0.915352523,0.0217281878,-0.402067661}, {1,1,82.1865}, Vector3.new(168.441879,2.46393585,125.815231)},
    {"BobWalk12", "WedgePart", {0.534210563,-0.415855825,-0.73599112,-0.845072925,-0.285055399,-0.452321947,-0.021697551,0.863601387,-0.503708005}, {1,13.5361,9.8477}, Vector3.new(206.315063,26.9295502,105.471031)},
    {"BobWalk13", "WedgePart", {-0.53421092,-0.415855944,0.735991359,0.845073164,-0.285055757,0.452322066,0.0216975808,0.863601625,0.503708005}, {1,13.5361,99.8001}, Vector3.new(165.965088,2.12955856,77.8575592)},
    {"BobWalk14", "WedgePart", {-4.58e-05,2.05e-05,1,0.743987858,0.668193102,2.05e-05,-0.668193102,0.743987858,-4.58e-05}, {1,74.2305,80.6999}, Vector3.new(172.67041,5.49164963,74.8157959)},
    {"BobWalk15", "WedgePart", {-0.283976078,-0.95883137,0,0.95883137,-0.283976078,0,0,0,1}, {1,0.8520,39.7730}, Vector3.new(212.753906,30.0632439,121.981705)},
    {"BobWalk16", "WedgePart", {0.544644356,0.33412537,-0.769235253,-0.838644743,0.223680317,-0.496630788,0.00612583756,0.915602207,0.402038693}, {1,36.0890,16.7393}, Vector3.new(212.884216,30.1233234,121.984734)},
    {"BobWalk17", "WedgePart", {-0.544644356,0.33412537,0.769235253,0.838644743,0.223680317,0.496630788,-0.00612583756,0.915602207,-0.402038693}, {1,36.0890,82.1865}, Vector3.new(174.83577,5.55865097,141.871262)},
    {"BobWalk18", "WedgePart", {-0.541196942,-0.354067981,-0.762719929,0.840263784,-0.192543149,-0.506837189,0.0325982571,-0.915184677,0.401714325}, {1,88.6679,47.7628}, Vector3.new(165.427338,2.97219658,77.884697)},
}

local function buildAntiVoid()
    if workspace:FindFirstChild("Psycho") then return end
    local psycho = newPart({Name = "Psycho", Anchored = true, CanCollide = false, Transparency = 1,
        Material = Enum.Material.ForceField, Size = Vector3.new(2000, 1, 2000),
        Position = Vector3.new(17800.9082, 2947, -226.017517)}, workspace)
    newPart({Name = "Kraken", Anchored = true, CanCollide = false, Transparency = 1,
        Material = Enum.Material.ForceField, Size = Vector3.new(2000, 1, 2000),
        Position = Vector3.new(221, 29, -12632)}, psycho)
    local retro = newPart({Name = "Retro1", Anchored = true, CanCollide = false, Transparency = 1,
        Material = Enum.Material.ForceField, Size = Vector3.new(2000, 1, 2000),
        Position = Vector3.new(-16643.62890625, 770.0464477539062, 4707.8193359375)}, psycho)
    newPart({Name = "Retro2", Anchored = true, CanCollide = false, Transparency = 1,
        Material = Enum.Material.ForceField, Size = Vector3.new(2000, 1, 2000),
        Position = Vector3.new(-16862.791015625, -7.879573822021484, 4791.55517578125)}, retro)
    newPart({Name = "Retro3", Anchored = true, CanCollide = false, Transparency = 1,
        Material = Enum.Material.ForceField, Size = Vector3.new(2000, 1, 2000),
        Position = Vector3.new(-28023.3046875, -219.92381286621094, 4906.6015625)}, retro)
end

local function buildBobWalk()
    if workspace:FindFirstChild("BobWalk1") then return end
    local root
    for _, entry in ipairs(BOBWALK) do
        local name, class, m, size, pos = entry[1], entry[2], entry[3], entry[4], entry[5]
        local cf = CFrame.new(pos.X, pos.Y, pos.Z, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9])
        local p = newPart({Name = name, Class = class, Anchored = true, CanCollide = false,
            Transparency = 1, Size = Vector3.new(size[1], size[2], size[3]), CFrame = cf},
            root or workspace)
        if not root then root = p end
    end
end

local function buildVoidPart(pos, size)
    if workspace:FindFirstChild("VoidPart") then return end
    local v = newPart({Name = "VoidPart", Anchored = true, CanCollide = false, Transparency = 1,
        Material = Enum.Material.ForceField, Size = size, Position = pos}, workspace)
    newPart({Name = "VoidPart1", Anchored = true, CanCollide = false, Transparency = 1,
        Size = Vector3.new(2048, 70, 2048), Position = Vector3.new(0, -50026.5, 0)}, v)
end

local function buildNametagValues()
    if workspace:FindFirstChild("NametagChanged") then return end
    local tag = Instance.new("StringValue")
    tag.Name = "NametagChanged"; tag.Value = ""; tag.Parent = workspace
    local slapTag = Instance.new("StringValue")
    slapTag.Name = "SlapChanged"; slapTag.Value = ""; slapTag.Parent = tag
end

local function buildAll()
    safe(buildSafeBox); safe(buildSafeSpot); safe(buildBed)
    safe(buildAntiVoid); safe(buildBobWalk); safe(buildNametagValues)
end

--=====================================================================
-- 5. KEYPAD
--=====================================================================
local function keypadCode()
    return tostring((#Players:GetPlayers() * 25) + 1100 - 7)
end

local function keypadPress(digit, pause)
    local pad = workspace:FindFirstChild("Keypad")
    if not pad then return false end
    local buttons = pad:FindFirstChild("Buttons")
    local btn = buttons and buttons:FindFirstChild(tostring(digit))
    local cd = btn and btn:FindFirstChild("ClickDetector")
    if cd then click(cd) end
    if pause then task.wait(pause) end
    return cd ~= nil
end

local function solveKeypad(code, doEnter)
    local cam = workspace.CurrentCamera
    local pad = workspace:FindFirstChild("Keypad")
    if not pad then return notify("Server has no keypad") end
    local buttons = pad:FindFirstChild("Buttons")
    if not buttons then return notify("Keypad buttons missing") end
    if cam then cam.CameraSubject = buttons:FindFirstChild("Enter") or cam.CameraSubject end
    local reset = buttons:FindFirstChild("Reset")
    if reset then click(reset:FindFirstChild("ClickDetector")) end
    for i = 1, #code do keypadPress(code:sub(i, i), 0.5) end
    if doEnter then
        task.wait(1)
        local enter = buttons:FindFirstChild("Enter")
        if enter then click(enter:FindFirstChild("ClickDetector")) end
    end
end

--=====================================================================
-- 6. FLY (LinearVelocity + AlignOrientation)
--=====================================================================
local controlModule
local function getMoveVector()
    if not controlModule then
        controlModule = safe(function()
            local pm = LP.PlayerScripts:WaitForChild("PlayerModule", 5)
            return pm and require(pm:WaitForChild("ControlModule", 5))
        end)
    end
    local ok, vec = pcall(function() return controlModule:GetMoveVector() end)
    return ok and vec or Vector3.zero
end

local function stopFly()
    local f = S.Fly
    if f.conn then pcall(function() f.conn:Disconnect() end); f.conn = nil end
    for _, obj in ipairs({f.lv, f.ao, f.att}) do
        if obj then pcall(function() obj:Destroy() end) end
    end
    f.lv, f.ao, f.att = nil, nil, nil
    local h = getHum()
    if h then pcall(function() h.PlatformStand = false end) end
end

local function startFly()
    local root, hum = getRoot(), getHum()
    if not root or not hum then return false end
    stopFly()
    local att = Instance.new("Attachment")
    att.Name = "NSV_FlyAtt"; att.Parent = root

    local lv = Instance.new("LinearVelocity")
    lv.Name = "NSV_FlyVelocity"
    lv.Attachment0 = att
    lv.RelativeTo = Enum.ActuatorRelativeTo.World
    lv.MaxForce = math.huge
    lv.VectorVelocity = Vector3.zero
    lv.Parent = root

    local ao = Instance.new("AlignOrientation")
    ao.Name = "NSV_FlyGyro"
    ao.Attachment0 = att
    ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
    ao.MaxTorque = math.huge
    ao.Responsiveness = 200
    ao.Parent = root

    hum.PlatformStand = true
    S.Fly.lv, S.Fly.ao, S.Fly.att = lv, ao, att
    S.Fly.conn = RunService.Heartbeat:Connect(function()
        local cam = workspace.CurrentCamera
        local h, r = getHum(), getRoot()
        if not cam or not h or not r or h.Health <= 0 then return end
        local mv = getMoveVector()
        lv.VectorVelocity = (cam.CFrame.LookVector * -mv.Z + cam.CFrame.RightVector * mv.X) * S.FlySpeed
        ao.CFrame = cam.CFrame
    end)
    return true
end

--=====================================================================
-- 7. FARM ROUTINES
--=====================================================================
local function inDefaultArena()
    local c = getChar()
    local flag = c and c:FindFirstChild("IsInDefaultArena")
    return flag ~= nil and flag.Value == true
end

local function enterArena(teleportName)
    if inArena() then return true end
    local lobby = workspace:FindFirstChild("Lobby")
    local tp = lobby and lobby:FindFirstChild(teleportName or "Teleport1")
    local probe = tp and tp:FindFirstChild("TouchInterest")
    if not probe then return false end
    for _ = 1, 40 do
        if inArena() then return true end
        touch(probe.Parent)
        task.wait(0.1)
    end
    return inArena()
end

local function spamBaller()
    while S.Farm.Baller and glove() == "Baller" and inArena() do
        fire("GeneralAbility")
        task.wait(30.05)
    end
end

local function spamReplica()
    while S.Farm.Replica and glove() == "Replica" and inDefaultArena() do
        fire("Duplicate", true)
        task.wait(20)
    end
end

local function spamBlink()
    while S.Farm.Blink and glove() == "Blink" and inArena() do
        fire("Blink", "OutOfBody", {dir = Vector3.zero, ismoving = false, mousebehavior = Enum.MouseBehavior.Default})
        task.wait(50.05)
    end
end

local function spamReplicaBaller()
    local origin = getRoot() and getRoot().CFrame
    while S.Farm.ReplicaBaller do
        if not waitChar() then break end
        enterArena("Teleport2")
        task.wait(0.25)
        fire("GeneralAbility")
        task.wait(0.09)
        fire("HumanoidDied", getChar(), false)
        task.wait(3.75)
        local lobby = workspace:FindFirstChild("Lobby")
        local replica = lobby and lobby:FindFirstChild("Replica")
        if replica then click(replica:FindFirstChild("ClickDetector")) end
        task.wait(0.25)
        enterArena("Teleport2")
        task.wait(0.25)
        if S.TeleportFarm == "Up To You" then teleport(origin)
        else teleportMode(S.TeleportFarm) end
        task.wait(0.5)
        fire("Duplicate")
        task.wait(20)
        fire("HumanoidDied", getChar(), false)
        task.wait(3.75)
        local baller = lobby and lobby:FindFirstChild("Baller")
        if baller then click(baller:FindFirstChild("ClickDetector")) end
        task.wait(0.2)
    end
end

local function slapOwnClones(extra)
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name:find(LP.Name, 1, true) and v:FindFirstChild("HumanoidRootPart") then
            fire(HIT[glove() or ""] or "b", v:FindFirstChild("Head") or v.HumanoidRootPart, extra)
        end
    end
end

local function spamReplicaReverse()
    local origin = getRoot() and getRoot().CFrame
    while S.Farm.ReplicaReverse do
        if not waitChar() then break end
        if not inArena() and glove() == "Reverse" then
            fire("ReverseAbility")
            task.wait()
            local lobby = workspace:FindFirstChild("Lobby")
            local rep = lobby and lobby:FindFirstChild("Replica")
            if rep then click(rep:FindFirstChild("ClickDetector")) end
            task.wait(0.01)
            enterArena("Teleport2")
            task.wait(0.04)
            if S.TeleportFarm == "Up To You" then teleport(origin) else teleportMode(S.TeleportFarm) end
            task.wait(0.1)
            fire("Duplicate")
            task.wait(20)
            if alive() then fire("HumanoidDied", getChar(), false) end
            task.wait(3.75)
            local rev = lobby and lobby:FindFirstChild("Reverse")
            if rev then click(rev:FindFirstChild("ClickDetector")) end
            task.wait(0.8)
        else
            task.wait(0.1)
        end
    end
end

local function spamBlinkReverse()
    local origin = getRoot() and getRoot().CFrame
    while S.Farm.BlinkReverse do
        if not waitChar() then break end
        if not inArena() and glove() == "Reverse" then
            fire("ReverseAbility")
            task.wait()
            local lobby = workspace:FindFirstChild("Lobby")
            local bl = lobby and lobby:FindFirstChild("Blink")
            if bl then click(bl:FindFirstChild("ClickDetector")) end
            task.wait(0.01)
            enterArena("Teleport2")
            task.wait(0.04)
            if S.TeleportFarm == "Up To You" then teleport(origin) else teleportMode(S.TeleportFarm) end
            task.wait(0.1)
            fire("Blink", "OutOfBody", {dir = Vector3.zero, ismoving = false, mousebehavior = Enum.MouseBehavior.Default})
            task.wait(50.05)
            if alive() then fire("HumanoidDied", getChar(), false) end
            task.wait(3.75)
            local rev = lobby and lobby:FindFirstChild("Reverse")
            if rev then click(rev:FindFirstChild("ClickDetector")) end
            task.wait(0.8)
        else
            task.wait(0.1)
        end
    end
end

local function spamReplicaBallerBlink()
    local origin = getRoot() and getRoot().CFrame
    while S.Farm.ReplicaBallerBlink do
        if not waitChar() then break end
        teleport(origin)
        task.wait(0.25)
        fire("Blink", "OutOfBody", {dir = Vector3.zero, ismoving = false, mousebehavior = Enum.MouseBehavior.Default})
        local lobby = workspace:FindFirstChild("Lobby")
        local baller = lobby and lobby:FindFirstChild("Baller")
        if baller then click(baller:FindFirstChild("ClickDetector")) end
        task.wait(0.25)
        enterArena("Teleport2")
        task.wait(0.25)
        if S.TeleportFarm == "Up To You" then teleport(origin) else teleportMode(S.TeleportFarm) end
        task.wait(0.25)
        fire("GeneralAbility")
        task.wait(0.09)
        fire("HumanoidDied", getChar(), false)
        task.wait(3.75)
        local replica = lobby and lobby:FindFirstChild("Replica")
        if replica then click(replica:FindFirstChild("ClickDetector")) end
        task.wait(0.5)
        enterArena("Teleport2")
        task.wait(0.25)
        teleport(origin)
        fire("Duplicate")
        task.wait(20)
        fire("HumanoidDied", getChar(), false)
        task.wait(3.75)
        local bl = lobby and lobby:FindFirstChild("Blink")
        if bl then click(bl:FindFirstChild("ClickDetector")) end
        task.wait(0.2)
    end
end

local function startFarm(key, fn)
    if S.Farm[key] then return end
    S.Farm[key] = true
    task.spawn(function()
        local ok, err = pcall(fn)
        S.Farm[key] = false
        if not ok then notify("Farm stopped: " .. tostring(err)) end
    end)
end

--=====================================================================
-- 8. ABILITY SPAM (single dispatcher)
--=====================================================================
local ABILITY = {
    ["Fort"]        = {r = "Fortlol", cd = 3.1},
    ["Home Run"]    = {fn = function() fire("HomeRun", {start = true}); fire("HomeRun", {finished = true}) end, cd = 4.1},
    ["🗿"]          = {r = "GeneralAbility", args = function() return getChar() and getChar().Head.CFrame * CFrame.new(0, -2, -10) end, cd = 3.1},
    ["Reverse"]     = {r = "ReverseAbility", cd = 5.7},
    ["rob"]         = {r = "rob", cd = 3},
    ["bob"]         = {r = "bob", cd = 9},
    ["Kraken"]      = {r = "KrakenArm", cd = 5},
    ["Sbeve"]       = {r = "KrakenArm", cd = 0.2},
    ["Psycho"]      = {fn = function() invoke("Psychokinesis", {grabEnabled = true}) end, cd = 0.2},
    ["Killstreak"]  = {r = "KSABILI", cd = 6.9},
    ["bus"]         = {r = "busmoment", cd = 5.1},
    ["Mitten"]      = {r = "MittenA", cd = 5.1},
    ["Defense"]     = {r = "Barrier", cd = 0.25},
    ["Bomb"]        = {fn = function() fire("BombThrow"); task.wait(2.5); fire("BombThrow") end, cd = 4.1},
    ["Replica"]     = {r = "Duplicate", args = function() return true end, cd = 5.1},
    ["Pusher"]      = {r = "PusherWall", cd = 5.1},
    ["Tableflip"]   = {r = "GeneralAbility", cd = 3.1},
    ["Shield"]      = {r = "GeneralAbility", cd = 3.1},
    ["Rocky"]       = {r = "RockyShoot", cd = 7.5},
    ["God's Hand"]  = {fn = function() fire("TimestopJump"); fire("Timestopchoir"); fire("Timestop") end, cd = 50.1},
    ["Za Hando"]    = {r = "Erase", cd = 5.1},
    ["Baller"]      = {r = "GeneralAbility", cd = 4.1},
    ["Glitch"]      = {r = "GeneralAbility", cd = 5.34},
    ["STOP"]        = {r = "STOP", args = function() return true end, cd = 4.1},
    ["Quake"]       = {fn = function() fire("QuakeQuake", {start = true}); fire("QuakeQuake", {finished = true}) end, cd = 0.3},
    ["Mail"]        = {r = "MailSend", cd = 3.1},
    ["Shard"]       = {r = "Shards", cd = 4.1},
    ["fish"]        = {r = "GeneralAbility", cd = 3.05},
    ["Null"]        = {r = "NullAbility", cd = 0.01},
    ["Voodoo"]      = {r = "GeneralAbility", cd = 6.27},
    ["Swapper"]     = {r = "SLOC", cd = 5.1},
    ["Gravity"]     = {r = "GeneralAbility", cd = 0.2},
    ["Bubble"]      = {r = "BubbleThrow", cd = 3.1},
    ["Detonator"]   = {r = "Fart", cd = 0.2},
    ["Berserk"]     = {fn = function() local c = getChar(); if c and c:FindFirstChild("Berserk") then fire("BerserkCharge", c.Berserk) end end, cd = 2.1},
    ["Rojo"]        = {fn = function() local r = getRoot(); fire("RojoAbility", "Release", {r and r.CFrame or CFrame.new()}) end, cd = 0.2},
    ["Dominance"]   = {fn = function() local r = getRoot(); if r then fire("DominanceAc", r.Position) end end, cd = 3.1},
    ["[REDACTED]"]  = {r = "Well", cd = 5.1},
    ["Duelist"]     = {r = "DuelistAbility", cd = 5.1},
    ["Engineer"]    = {r = "Sentry", cd = 5.1},
    ["Brick"]       = {r = "lbrick", cd = 1.1},
    ["Trap"]        = {r = "funnyhilariousbeartrap", cd = 3.1},
    ["woah"]        = {r = "VineThud", cd = 5.1},
    ["Ping Pong"]   = {r = "GeneralAbility", cd = 0.1},
    ["Recall"]      = {fn = function() local c = getChar(); if c and c:FindFirstChild("Recall") then invoke("Recall", c.Recall) end end, cd = 3.1},
    ["ZZZZZZZ"]     = {r = "ZZZZZZZSleep", cd = 0.2},
    ["Adios"]       = {r = "AdiosActivated", cd = 8.3},
    ["Phase"]       = {r = "PhaseA", cd = 5.475},
    ["Hallow Jack"] = {r = "Hallow", cd = 3.1},
    ["Phantom"]     = {fn = function() local c = getChar(); local ph = c and c:FindFirstChild("Phantom"); if ph then invoke("PhantomDash", ph) end end, cd = 0.2},
    ["Sparky"]      = {fn = function() local c = getChar(); if c and c:FindFirstChild("Sparky") then fire("Sparky", c.Sparky) end end, cd = 0.2},
    ["Charge"]      = {fn = function() local c = getChar(); if c and c:FindFirstChild("Charge") then fire("GeneralAbility", c.Charge) end end, cd = 3.1},
    ["Coil"]        = {fn = function() local c = getChar(); if c and c:FindFirstChild("Coil") then fire("GeneralAbility", c.Coil) end end, cd = 3.1},
    ["Diamond"]     = {r = "Rockmode", cd = 0.2},
    ["MEGAROCK"]    = {r = "Rockmode", cd = 0.2},
    ["Thor"]        = {fn = function() local r = getRoot(); if r then fire("ThorAbility", r.CFrame) end end, cd = 0.2},
    ["Meteor"]      = {r = "GeneralAbility", cd = 0.2},
    ["Sun"]         = {r = "GeneralAbility", args = function() return "Cast" end, cd = 0.2},
    ["Whirlwind"]   = {r = "GeneralAbility", cd = 0.2},
    ["Parry"]       = {r = "GeneralAbility", cd = 0.2},
    ["MR"]          = {r = "Spherify", cd = 0.2},
    ["Druid"]       = {r = "GeneralAbility", cd = 3.21},
    ["Oven"]        = {fn = function() local r = getRoot(); if r then fire("GeneralAbility", r.CFrame) end end, cd = 0.2},
    ["Jester"]      = {r = "GeneralAbility", args = function() return "Ability1" end, cd = 0.2},
    ["Scythe"]      = {r = "GeneralAbility", cd = 0.2},
    ["Blackhole"]   = {r = "GeneralAbility", cd = 0.2},
    ["Jebaited"]    = {fn = function() local r = getRoot(); if r then fire("GeneralAbility", r.Position) end end, cd = 0.2},
    ["Blink"]       = {r = "Blink", args = function() return "OutOfBody", {dir = Vector3.zero, ismoving = false, mousebehavior = Enum.MouseBehavior.Default} end, cd = 0.2},
    ["Joust"]       = {r = "GeneralAbility", args = function() return "Start" end, cd = 0.2},
    ["Slapstick"]   = {r = "slapstick", args = function() return "charge" end, cd = 0.2},
    ["Firework"]    = {r = "GeneralAbility", cd = 0.2},
    ["Chicken"]     = {r = "GeneralAbility", cd = 0.2},
    ["Lamp"]        = {r = "GeneralAbility", cd = 0.2},
    ["BONK"]        = {r = "BONK", cd = 0.2},
    ["Frostbite"]   = {r = "GeneralAbility", args = function() return 2 end, cd = 0.2},
    ["Golem"]       = {r = "GeneralAbility", args = function() return "recall" end, cd = 0.2},
    ["Grab"]        = {r = "GeneralAbility", cd = 0.2},
    ["el gato"]     = {r = "GeneralAbility", cd = 0.2},
    ["Hive"]        = {r = "GeneralAbility", cd = 0.2},
    ["Demolition"]  = {fn = function() fire("GeneralAbility", "c4"); fire("c4") end, cd = 0.2},
    ["Shotgun"]     = {r = "GeneralAbility", args = function() return "buckshot" end, cd = 0.2},
    ["Stun"]        = {fn = function() local c = getChar(); if c and c:FindFirstChild("Stun") then fire("StunR", c.Stun) end end, cd = 10.1},
    ["Counter"]     = {fn = function() fire("Counter"); local h = getHum(); if h then h.WalkSpeed = 20 end end, cd = 6.2},
    ["Jet"]         = {fn = function() local t = pickPlayer(true); if t then fire("AirStrike", t.Character) end end, cd = 5.1},
    ["Track"]       = {fn = function() local t = pickPlayer(true); if t then fire("GeneralAbility", t.Character) end end, cd = 10.1},
    ["Guardian Angel"] = {fn = function() fire("GeneralAbility", LP) end, cd = 0.2},
    ["Ferryman"]    = {fn = function()
        local c = getChar()
        local staff = c and c:FindFirstChild("FerrymanStaff")
        local cfg = staff and staff:FindFirstChild("StaffConfig")
        local ev = cfg and cfg:FindFirstChild("AbilityEvent")
        local t = pickPlayer(true)
        if ev and t and t.Character then
            ev:FireServer("Leap"); task.wait(1.85)
            ev:FireServer("FinishLeap", t.Character.HumanoidRootPart.Position)
        end
    end, cd = 3.9},
    ["Shukuchi"]    = {fn = function() local t = pickPlayer(true); if t then fire("SM", t) end end, cd = 0.8},
    ["UFO"]         = {fn = function()
        if workspace:FindFirstChild(LP.Name .. "'s UFO") or workspace:FindFirstChild(LP.Name .. "'s UFO VFX") then return end
        fire("GeneralAbility")
    end, cd = 0.3},
    ["Siphon"]      = {fn = function() local r = getRoot(); if r then fire("Events", nil) ; local ev = RS:FindFirstChild("Events"); local rem = ev and ev:FindFirstChild("Siphon"); if rem then rem:FireServer({cf = r.CFrame}) end end end, cd = 0.2},
    ["Beachball"]   = {fn = function()
        local balls = workspace:FindFirstChild("Balls")
        local mine = balls and balls:FindFirstChild(LP.Name .. "'s Ball")
        if not mine then fire("GeneralAbility") end
        task.wait(0.2)
        local cam = workspace.CurrentCamera
        if mine and cam then
            local ev = RS:FindFirstChild("Events"); local rem = ev and ev:FindFirstChild("BeachBall")
            if rem then
                rem:FireServer(mine, Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z).Unit * 0.2)
            end
        end
    end, cd = 0.2},
    ["Spoonful"]    = {fn = function() fire("GeneralAbility", {state = "vfx", vfx = "jumptween", sendplr = LP}) end, cd = 0.2},
    ["Excavator"]   = {fn = function() invoke("Excavator"); fire("ExcavatorCancel") end, cd = 7.3},
    ["Slapple"]     = {fn = function() local r = getRoot(); if r then fire("funnyTree", r.Position) end end, cd = 3.1},
    ["Kinetic"]     = {fn = function()
        local origin = getRoot() and getRoot().CFrame
        local h = getHum()
        if h then pcall(function() h:UnequipTools() end) end
        for _ = 1, 100 do fire("SelfKnockback", {Force = 0, Direction = Vector3.new(0, 0.01, 0)}); task.wait(0.05) end
        task.wait(2)
        teleport(origin)
        local c = getChar()
        local bp = LP:FindFirstChild("Backpack")
        local tool = bp and bp:FindFirstChild("Kinetic")
        if h and tool then pcall(function() h:EquipTool(tool) end) end
        if c and c:FindFirstChild("Kinetic") then fire("KineticExpl", c.Kinetic, origin and origin.Position) end
        if h then pcall(function() h:UnequipTools() end) end
    end, cd = 2.2},
}

local function runAbilitySpam()
    while S.Farm.Ability do
        local g = glove()
        local spec = g and ABILITY[g]
        if spec and alive() then
            if spec.fn then safe(spec.fn)
            elseif spec.args then fire(spec.r, spec.args())
            else fire(spec.r) end
            task.wait(spec.cd or 0.2)
        else
            task.wait(0.1)
        end
    end
end

--=====================================================================
-- 9. ANTI ENGINE
--=====================================================================
local ANTI = {}

local function flag(key) return S.Anti[key] == true end

local function antiVoid(on)
    local part = workspace:FindFirstChild("VoidPart")
    local tour = part and part:FindFirstChild("TAntiVoid")
    if part then part.CanCollide = on; part.Transparency = on and (S.VoidTransparency or 0.5) or 1 end
    if tour then tour.CanCollide = on; tour.Transparency = on and (S.VoidTransparency or 0.5) or 1 end
end

local function antiPortals(on)
    local lobby = workspace:FindFirstChild("Lobby")
    if not lobby then return end
    for _, name in ipairs({"Teleport2", "Teleport3", "Teleport4", "Teleport6"}) do
        local tp = lobby:FindFirstChild(name)
        if tp then tp.CanTouch = not on end
    end
end

local function antiKick(on)
    if not on then return end
    local gui = LP:FindFirstChild("PlayerGui")
    local prompt = gui and gui:FindFirstChild("RobloxPromptGui")
    local overlay = prompt and prompt:FindFirstChild("promptOverlay")
    if not overlay then return end
    for _, v in ipairs(overlay:GetDescendants()) do
        if v.Name == "ErrorPrompt" then
            pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, game.JobId, LP)
            break
        end
    end
end

local function antiAfk(on)
    if type(getconnections) ~= "function" then return end
    local conns = safe(function() return getconnections(LP.Idled) end)
    if not conns then return end
    for _, c in ipairs(conns) do
        if on then pcall(function() c:Disable() end)
        else pcall(function() c:Enable() end) end
    end
end

local function antiAdmin(on)
    if not on then return end
    for _, p in ipairs(Players:GetPlayers()) do
        local rank = safe(function() return p:GetRankInGroup(9950771) end) or 0
        if rank >= 2 then
            S.Anti.Kick = false
            pcall(function() LP:Kick(CFG.Name .. ": staff detected [" .. p.Name .. "]") end)
            return
        end
    end
end

local function forWorkspace(pattern, apply)
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name:find(pattern, 1, true) then apply(v) end
    end
end

local function antiObby(on)
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name:find("LavaSpinner", 1, true) or v.Name:find("LavaBlock", 1, true) then
            pcall(function() v.CanTouch = not on end)
        end
    end
end

local function antiRock(on)
    for _, p in ipairs(Players:GetPlayers()) do
        local c = p.Character
        local rock = c and c:FindFirstChild("rock")
        if rock then pcall(function() rock.CanTouch = not on; rock.CanQuery = not on end) end
    end
end

local function antiSbeve(on)
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local c = p.Character
            local body = c and c:FindFirstChild("stevebody")
            if body then pcall(function() body.CanTouch = not on; body.CanQuery = not on; body.CanCollide = false end) end
        end
    end
end

local function antiNamed(name, apply)
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name == name then pcall(apply, v) end
    end
end

local function antiMail(on)
    local c = getChar()
    local mail = c and c:FindFirstChild("YouHaveGotMail")
    if mail then pcall(function() mail.Disabled = on end) end
end

local function antiLure(on)
    if not on then return end
    local root = getRoot()
    if not root then return end
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name:find("_lure", 1, true) then
            local r = v:FindFirstChild("Root")
            local w = v:FindFirstChild("watercircle")
            if r then pcall(function() r.CFrame = root.CFrame end) end
            if w then pcall(function() w.CFrame = root.CFrame end) end
        end
    end
end

local function antiSquid(on)
    local gui = LP:FindFirstChild("PlayerGui")
    local ink = gui and gui:FindFirstChild("SquidInk")
    if ink then ink.Enabled = not on end
end

local function antiMitten(on)
    local gui = LP:FindFirstChild("PlayerGui")
    local blind = gui and gui:FindFirstChild("MittenBlind")
    if blind and on then pcall(function() blind:Destroy() end) end
end

local function antiIce(on)
    local c = getChar()
    local hum = getHum()
    if not c then return end
    for _, v in ipairs(c:GetChildren()) do
        if v.Name == "Icecube" then
            pcall(function() v:Destroy() end)
            if hum then pcall(function() hum.PlatformStand = false; hum.AutoRotate = true end) end
        end
    end
end

local function antiRagdoll(on)
    local c = getChar()
    if not c then return end
    local torso = c:FindFirstChild("Torso")
    if not torso then return end
    local r = c:FindFirstChild("Ragdolled")
    if r and r.Value then torso.Anchored = true
    elseif on and torso.Anchored then torso.Anchored = false end
end

local function antiRecord()
    if not flag("Record") then return end
    local watch = {
        "recording", "rec", "record", "discor", "disco", "disc", "ticket", "tickets",
        "ds", "dc", "dizzy", "dizzycord", "clip", "proof", "evidence",
    }
    local function handler(p, msg)
        if not flag("Record") then return end
        local low = " " .. msg:lower() .. " "
        for _, word in ipairs(watch) do
            if low:find(word, 1, true) then
                S.Anti.Kick = false
                pcall(function()
                    LP:Kick(("%s: possible recording [%s] [%s]"):format(CFG.Name, p.Name, msg))
                end)
                return
            end
        end
    end
    S.Recorded = S.Recorded or {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and not S.Recorded[p] then
            S.Recorded[p] = true
            p.Chatted:Connect(function(msg) handler(p, msg) end)
        end
    end
end

local function antiReaper()
    local c = getChar()
    local mark = c and c:FindFirstChild("DeathMark")
    if not mark then return end
    fire("ReaperGone", mark)
    local lighting = game:GetService("Lighting")
    local cc = lighting:FindFirstChild("DeathMarkColorCorrection")
    if cc then pcall(function() cc:Destroy() end) end
end

local function antiRun()
    local c = getChar()
    if not c or not c:FindFirstChild("InLabyrinth") then return end
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name:find("Labyrinth", 1, true) then
            local doors = v:FindFirstChild("Doors")
            if doors then
                for _, door in ipairs(doors:GetChildren()) do
                    local hit = door:FindFirstChild("Hitbox")
                    if hit then touch(hit) end
                end
            end
        end
    end
end

local function antiNull()
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name == "Imp" then
            local body = v:FindFirstChild("Body")
            if body then fire(HIT[glove() or ""] or "b", body, true) end
        end
    end
end

local function antiTime(on)
    if not on then return end
    local c = getChar()
    if not c then return end
    for _, v in ipairs(c:GetChildren()) do
        if v:IsA("BasePart") then v.Anchored = false end
    end
end

local ANTI_STEPS = {
    Void          = function(on) antiVoid(on) end,
    Portal        = function(on) antiPortals(on) end,
    Kick          = function(on) antiKick(on) end,
    Admin         = function(on) antiAdmin(on) end,
    Afk           = function(on) antiAfk(on) end,
    Obby          = function(on) antiObby(on) end,
    Rock          = function(on) antiRock(on) end,
    Sbeve         = function(on) antiSbeve(on) end,
    BallBaller    = function(on) antiNamed("ClonedBall", function(v) v.CanTouch = not on; v.CanCollide = true end) end,
    Bus           = function(on) antiNamed("BusModel", function(v) v.CanTouch = not on end) end,
    Plank         = function(on) antiNamed(LP.Name .. "'s Plank", function(v) v.CanTouch = not on; v.CanQuery = not on end) end,
    Mail          = function(on) antiMail(on) end,
    Lure          = function(on) antiLure(on) end,
    Squid         = function(on) antiSquid(on) end,
    Mitten        = function(on) antiMitten(on) end,
    Ice           = function(on) antiIce(on) end,
    Time          = function(on) antiTime(on) end,
    Ragdoll       = function(on) antiRagdoll(on) end,
    Record        = function(on) if on then antiRecord() end end,
    Reaper        = function() antiReaper() end,
    Run           = function() antiRun() end,
    Null          = function() antiNull() end,
    Brazil        = function(on)
        local lobby = workspace:FindFirstChild("Lobby")
        local brazil = lobby and lobby:FindFirstChild("brazil")
        if not brazil then return end
        for _, v in ipairs(brazil:GetChildren()) do pcall(function() v.CanTouch = not on end) end
    end,
    Za            = function() antiNamed("Part", function(v) if v.ClassName == "Part" then v:Destroy() end end) end,
    Pusher        = function(on) antiNamed("wall", function(v) v.CanCollide = not on end) end,
    Fort          = function(on) antiNamed("Part", function(v) v.CanCollide = not on end) end,
    Bubble        = function()
        for _, v in ipairs(workspace:GetChildren()) do
            if v.Name == "BubbleObject" then
                local weld = v:FindFirstChild("Weld")
                if weld then pcall(function() weld:Destroy() end) end
            end
        end
    end,
    Stun          = function(on)
        if not on then return end
        local h = getHum()
        if h and workspace:FindFirstChild("Shockwave") and not ragdolled() then h.PlatformStand = false end
    end,
    COD           = function(on)
        local area = workspace:FindFirstChild("Arena")
        local cubeArea = area and area:FindFirstChild("CubeOfDeathArea")
        local cube = cubeArea and cubeArea:FindFirstChild("the cube of death(i heard it kills)")
        if not cube then return end
        pcall(function() cube.CanTouch = not on end)
        local part = cube:FindFirstChild("Part")
        if part then pcall(function() part.CanTouch = not on end) end
    end,
    Death         = function(on)
        for _, name in ipairs({"DEATHBARRIER", "DEATHBARRIER2", "dedBarrier", "ArenaBarrier", "AntiDefaultArena"}) do
            local bar = workspace:FindFirstChild(name)
            if bar then pcall(function() bar.CanTouch = not on end) end
        end
        local db = workspace:FindFirstChild("DEATHBARRIER")
        if db then
            for _, v in ipairs(db:GetChildren()) do
                if v.Name == "BLOCK" then pcall(function() v.CanTouch = not on end) end
            end
        end
    end,
    Defend        = function(on) forWorkspace("ÅBarrier", function(v) pcall(function() v.CanCollide = not on end) end) end,
    Brick         = function(on) antiNamed("Union", function(v) v.CanTouch = not on; v.CanQuery = not on end) end,
    Jack          = function(on)
        local ps = LP:FindFirstChild("PlayerScripts")
        local script = ps and ps:FindFirstChild("HallowJackAbilities")
        if script then script.Disabled = on end
    end,
    Conveyor      = function(on)
        local ps = LP:FindFirstChild("PlayerScripts")
        local script = ps and ps:FindFirstChild("ConveyorVictimized")
        if script then script.Disabled = on end
    end,
    Redacted      = function(on)
        local ps = LP:FindFirstChild("PlayerScripts")
        local script = ps and ps:FindFirstChild("Well")
        if script then script.Disabled = on end
    end,
    Booster       = function()
        local c = getChar()
        if not c then return end
        for _, v in ipairs(c:GetDescendants()) do
            if v.Name == "BoosterObject" then pcall(function() v:Destroy() end) end
        end
    end,
    Nightmare     = function(on)
        local ps = LP:FindFirstChild("PlayerScripts")
        local vfx = ps and ps:FindFirstChild("VFXListener")
        local effect = vfx and vfx:FindFirstChild("NightmareEffect")
        if not effect then return end
        effect.Parent = on and game:GetService("Lighting") or vfx
    end,
}

local function runAntiLoop()
    while S.AntiRunning do
        for key, step in pairs(ANTI_STEPS) do
            if flag(key) then safe(step, true) end
        end
        task.wait(0.1)
    end
end

local function setAnti(key, on)
    S.Anti[key] = on
    if not on then safe(ANTI_STEPS[key], false) end
    if not S.AntiRunning then
        S.AntiRunning = true
        task.spawn(function()
            local ok = pcall(runAntiLoop)
            S.AntiRunning = false
            if not ok then notify("Anti loop stopped") end
        end)
    end
end

--=====================================================================
-- 10. ESP / VISUAL HELPERS
--=====================================================================
local function clearEsp(name)
    for _, p in ipairs(Players:GetPlayers()) do
        local c = p.Character
        local head = c and c:FindFirstChild("Head")
        local tag = head and head:FindFirstChild(name)
        if tag then pcall(function() tag:Destroy() end) end
    end
end

local function makeBillboard(head, name, text, color)
    local gui = Instance.new("BillboardGui")
    gui.Name = name
    gui.Adornee = head
    gui.Size = UDim2.new(0, 100, 0, 150)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.AlwaysOnTop = true
    gui.Parent = head
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(0, 100, 0, 100)
    label.TextSize = 20
    label.Font = Enum.Font.FredokaOne
    label.TextColor3 = color
    label.TextStrokeTransparency = 0.5
    label.Text = text
    label.Parent = gui
    return gui
end

local function runGloveEsp()
    while S.Farm.GloveEsp do
        local color = S.EspColor or Color3.fromRGB(111, 255, 0)
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local c = p.Character
                local head = c and c:FindFirstChild("Head")
                local ls = p:FindFirstChild("leaderstats")
                local g = ls and ls:FindFirstChild("Glove")
                if head and g then
                    local tag = head:FindFirstChild("NSV_GloveEsp")
                    if tag then
                        local label = tag:FindFirstChild("TextLabel")
                        if label then
                            label.TextColor3 = color
                            label.Text = "Glove [ " .. tostring(g.Value) .. " ]"
                        end
                    else
                        makeBillboard(head, "NSV_GloveEsp", "Glove [ " .. tostring(g.Value) .. " ]", color)
                    end
                end
            end
        end
        task.wait(0.15)
    end
    clearEsp("NSV_GloveEsp")
end

--=====================================================================
-- 11. UI
--=====================================================================
local okLib, OrionLib = pcall(function()
    return loadstring(game:HttpGet(CFG.Lib))()
end)
if not okLib or type(OrionLib) ~= "table" then
    notify("OrionLib failed to load")
    return
end

local function newWindow(subtitle)
    return OrionLib:MakeWindow({
        IntroText = CFG.Name,
        IntroIcon = CFG.Logo,
        Name = CFG.Name .. " | " .. subtitle .. " | " .. identify(),
        IntroToggleIcon = "rbxassetid://7734091286",
        HidePremium = false,
        SaveConfig = false,
        IntroEnabled = true,
        ConfigFolder = "NostalgicSvclutcher",
    })
end

local function addToggle(tab, name, default, key, extra)
    return tab:AddToggle({
        Name = name,
        Default = default,
        Callback = function(v)
            if extra and extra.before then extra.before(v) end
            if extra and extra.custom then extra.custom(v) else S.Farm[key] = v end
            if extra and extra.after then extra.after(v) end
        end,
    })
end

local function addAnti(tab, name, key)
    return tab:AddToggle({
        Name = name,
        Default = false,
        Callback = function(v) setAnti(key, v) end,
    })
end

local function addButton(tab, name, fn)
    return tab:AddButton({Name = name, Callback = function() safe(fn) end})
end

local function addPlayerBox(tab, name, default, store)
    return tab:AddTextbox({
        Name = name,
        Default = default or "Username",
        TextDisappear = false,
        Callback = function(v)
            local p = findPlayerByAbbrev(v)
            if p then
                store(p)
                notify("Found player [" .. p.Name .. "]")
            else
                notify("Player not found")
            end
        end,
    })
end

--=====================================================================
-- 12. MAIN PLACE
--=====================================================================
if CFG.MainPlaces[game.PlaceId] then
    installBypass({
        [RS:FindFirstChild("Ban")] = true,
        [RS:FindFirstChild("AdminGUI")] = true,
        [RS:FindFirstChild("WalkSpeedChanged")] = true,
    })
    buildAll()
    buildVoidPart(Vector3.new(-80.5, -10.005, -246.5), Vector3.new(2048, 1, 2048))

    local Window = newWindow("Slap Battles")

    local TabInfo    = Window:MakeTab({Name = "Info", Icon = "rbxassetid://7734053426", PremiumOnly = false})
    local TabScripts = Window:MakeTab({Name = "Scripts", Icon = "rbxassetid://8997387937", PremiumOnly = false})
    local TabAnti    = Window:MakeTab({Name = "Anti", Icon = "rbxassetid://7734056608", PremiumOnly = false})
    local TabBadges  = Window:MakeTab({Name = "Badges", Icon = "rbxassetid://7733673987", PremiumOnly = false})
    local TabLocal   = Window:MakeTab({Name = "Local", Icon = "rbxassetid://4335489011", PremiumOnly = false})
    local TabMisc    = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    local TabGloves  = Window:MakeTab({Name = "Gloves", Icon = "rbxassetid://7733955740", PremiumOnly = false})
    local TabTroll   = Window:MakeTab({Name = "Troller", Icon = "rbxassetid://7733917120", PremiumOnly = false})
    local TabCredit  = Window:MakeTab({Name = "Credit", Icon = "rbxassetid://7733955511", PremiumOnly = false})

    -- ---------------- INFO ----------------
    TabInfo:AddParagraph(CFG.Name,
        "Revived build. Original script by Giangplay (Giang Hub). Feature set preserved, internals modernized.")

    local infoSection = TabInfo:AddSection({Name = "Server"})
    local lblFps    = TabInfo:AddLabel("FPS [ 0 ]")
    local lblPing   = TabInfo:AddLabel("Ping [ 0 ]")
    local lblPlayers= TabInfo:AddLabel("Players [ 0 / 0 ]")
    local lblUptime = TabInfo:AddLabel("Server time [ 0s ]")
    local lblCode   = TabInfo:AddLabel("Keypad code [ - ]")
    local lblSlaps  = TabInfo:AddLabel("Slaps [ 0 ]")
    local lblGlove  = TabInfo:AddLabel("Glove [ - ]")
    local lblState  = TabInfo:AddLabel("State [ - ]")
    local lblPos    = TabInfo:AddLabel("Position [ - ]")
    TabInfo:AddParagraph("Place ID [ " .. game.PlaceId .. " ]", "Job ID [ " .. game.JobId .. " ]")

    local infoSection2 = TabInfo:AddSection({Name = "Local player"})
    local lblHp     = TabInfo:AddLabel("Health [ - ]")
    local lblWs     = TabInfo:AddLabel("WalkSpeed [ - ]")
    local lblJp     = TabInfo:AddLabel("JumpPower [ - ]")
    local lblGrav   = TabInfo:AddLabel("Gravity [ - ]")

    local function refreshInfo()
        lblFps:Set(("FPS [ %d ]"):format(math.floor(workspace:GetRealPhysicsFPS())))
        local stats = game:GetService("Stats")
        local ping = stats.Network.ServerStatsItem["Data Ping"]
        lblPing:Set("Ping [ " .. ping:GetValueString() .. " ]")
        lblPlayers:Set(("Players [ %d / %d ]"):format(#Players:GetPlayers(), Players.MaxPlayers))
        lblUptime:Set(("Server time [ %ds ]"):format(math.floor(workspace.DistributedGameTime)))
        lblCode:Set("Keypad code [ " .. keypadCode() .. " ]")
        lblSlaps:Set("Slaps [ " .. slaps() .. " ]")
        lblGlove:Set("Glove [ " .. tostring(glove() or "none") .. " ]")
        lblState:Set("State [ " .. (inArena() and "arena" or "lobby") .. " ]")
        local root = getRoot()
        if root then
            local p = root.Position
            lblPos:Set(("Position [ %d, %d, %d ]"):format(p.X, p.Y, p.Z))
        else
            lblPos:Set("Position [ no character ]")
        end
        local h = getHum()
        lblHp:Set("Health [ " .. (h and math.floor(h.Health) or "-") .. " ]")
        lblWs:Set("WalkSpeed [ " .. (h and h.WalkSpeed or "-") .. " ]")
        lblJp:Set("JumpPower [ " .. (h and h.JumpPower or "-") .. " ]")
        lblGrav:Set("Gravity [ " .. workspace.Gravity .. " ]")
    end
    TabInfo:AddToggle({Name = "Live info", Default = true, Callback = function(v)
        S.LiveInfo = v
        if v then task.spawn(function() while S.LiveInfo do refreshInfo(); task.wait(0.5) end end) end
    end})
    refreshInfo()

    -- ---------------- SCRIPTS ----------------
    local external = {
        ["Synapse X [PE]"] = "https://raw.githubusercontent.com/delta-hydro/secret-host-haha/main/syn_ui_new.lua",
        ["Codex [PE]"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Codex.lua",
        ["Kiwi [PE]"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Kiwi-Ui.lua",
        ["Krypton [PE]"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Krypton.lua",
        ["Arceus X [PE]"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Arceus_X_V3.lua",
        ["Animation GUI [PE]"] = "https://raw.githubusercontent.com/IlikeyocutgHAH12/EGEGESGGH/main/FE%20Animation%20GUI.txt",
        ["Kill Player [PE]"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Kill%20player",
        ["Rejoin GUI"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Rejoin.lua",
        ["Infinite Yield"] = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
        ["Dex V3"] = "https://raw.githubusercontent.com/Babyhamsta/RBLX_Scripts/main/Universal/BypassedDarkDexV3.lua",
        ["Simple Spy"] = "https://raw.githubusercontent.com/Giangplay/Script/main/RemoteSpy-V2.lua",
        ["TP Player GUI"] = "https://raw.githubusercontent.com/Giangplay/Script/main/TP_Player.lua",
        ["Position GUI"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Position_Gui.lua",
        ["Fly V3"] = "https://raw.githubusercontent.com/Giangplay/Script/main/Fly_V3.lua",
    }
    for label, url in pairs(external) do
        addButton(TabScripts, label, function()
            local ok, err = pcall(function() loadstring(game:HttpGet(url, true))() end)
            if not ok then notify(label .. " failed: " .. tostring(err)) end
        end)
    end

    -- ---------------- ANTI ----------------
    TabAnti:AddToggle({Name = "All anti", Default = false, Callback = function(v)
        for key in pairs(ANTI_STEPS) do setAnti(key, v) end
    end})
    TabAnti:AddSlider({Name = "Void transparency", Min = 0, Max = 1, Default = 0.5, Increment = 0.1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "T",
        Callback = function(v) S.VoidTransparency = v; if flag("Void") then antiVoid(true) end end})

    for _, entry in ipairs({
        {"Anti void", "Void"}, {"Anti portal", "Portal"}, {"Anti kick", "Kick"},
        {"Anti staff detection", "Admin"}, {"Anti AFK", "Afk"}, {"Anti obby hazards", "Obby"},
        {"Anti rock", "Rock"}, {"Anti sbeve", "Sbeve"}, {"Anti baller ball", "BallBaller"},
        {"Anti bus", "Bus"}, {"Anti plank", "Plank"}, {"Anti mail", "Mail"}, {"Anti lure", "Lure"},
        {"Anti squid ink", "Squid"}, {"Anti mitten blind", "Mitten"}, {"Anti ice", "Ice"},
        {"Anti timestop", "Time"}, {"Anti ragdoll", "Ragdoll"}, {"Anti record", "Record"},
        {"Anti reaper", "Reaper"}, {"Anti labyrinth", "Run"}, {"Anti null", "Null"},
        {"Anti brazil", "Brazil"}, {"Anti za hando", "Za"}, {"Anti pusher", "Pusher"},
        {"Anti fort", "Fort"}, {"Anti bubble", "Bubble"}, {"Anti stun", "Stun"},
        {"Anti cube of death", "COD"}, {"Anti death barriers", "Death"}, {"Anti barrier", "Defend"},
        {"Anti brick", "Brick"}, {"Anti hallow jack", "Jack"}, {"Anti conveyor", "Conveyor"},
        {"Anti [REDACTED]", "Redacted"}, {"Anti booster", "Booster"},
        {"Anti nightmare / potion", "Nightmare"},
    }) do addAnti(TabAnti, entry[1], entry[2]) end

    -- ---------------- BADGES ----------------
    addButton(TabBadges, "Reset player", function()
        if alive() then fire("HumanoidDied", getChar(), false) else notify("Already dead") end
    end)

    TabBadges:AddDropdown({Name = "Safe teleport", Default = "SafeSpotBox 1.0",
        Options = {"SafeSpotBox 1.0", "SafeSpotBox 2.0", "Bed"},
        Callback = function(v) teleportMode(v) end})

    addButton(TabBadges, "Get glove Kinetic", function()
        if glove() ~= "Stun" or not inArena() then return notify("Need Stun + arena") end
        local origin = getRoot() and getRoot().CFrame
        for _ = 1, 150 do fire("SelfKnockback", {Force = 0, Direction = Vector3.new(0, 0.01, 0)}); task.wait(0.05) end
        task.wait(1.5)
        for _ = 1, 25 do
            local t = pickPlayer(true)
            if t and t.Character and t.Character:FindFirstChild("entered") and not ragdolled() then
                teleport(t.Character.HumanoidRootPart.CFrame * CFrame.new(0, -20, 0))
                task.wait(0.25)
                local c = getChar()
                local stun = c and c:FindFirstChild("Stun")
                if stun then fire("StunR", stun) end
                teleport(origin)
                task.wait(0.5)
                local counter = c and c:FindFirstChild("EMPStunBadgeCounter")
                if counter and counter.Value >= 50 then break end
                task.wait(12.3)
            else
                task.wait(0.5)
            end
        end
        notify("Kinetic loop finished")
    end)

    addButton(TabBadges, "Win psycho obby", function()
        local map = workspace:FindFirstChild("RepressedMemoriesMap")
        if not map then return notify("Show the map first") end
        local psycho = map:FindFirstChild("Psychokinesis")
        local trig = psycho and psycho:FindFirstChild("Triggers")
        local startTrig = trig and trig:FindFirstChild("StartPsychoEvent")
        local stopTrig = trig and trig:FindFirstChild("StopPsychoEvent")
        local root = getRoot()
        if not startTrig or not stopTrig or not root then return notify("Triggers missing") end
        local a, b = startTrig.CFrame, stopTrig.CFrame
        startTrig.CFrame = root.CFrame; task.wait(2.5); startTrig.CFrame = a; task.wait(2.5)
        stopTrig.CFrame = root.CFrame; task.wait(2.5); stopTrig.CFrame = b
        notify("Psycho obby triggered")
    end)

    addButton(TabBadges, "Get glove Bomb", function()
        if glove() ~= "Warp" then return notify("Need Warp") end
        local has = safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 2124919840) end)
        if has then return notify("Badge already owned") end
        local t = pickPlayer(true)
        if not t or not t.Character or not t.Character:FindFirstChild("HumanoidRootPart") then return notify("No target") end
        local barrier = workspace:FindFirstChild("DEATHBARRIER")
        teleport(t.Character.HumanoidRootPart.CFrame)
        task.wait(0.2)
        fire("WarpHt", t.Character.HumanoidRootPart)
        task.wait(0.15)
        if barrier then
            local old = barrier.CanTouch
            barrier.CanTouch = true
            teleport(barrier.CFrame)
            task.wait(0.1)
            fire("WLOC")
            task.wait(0.2)
            barrier.CanTouch = old
        end
    end)

    addButton(TabBadges, "Get glove Warp", function()
        if glove() ~= "Swapper" then return notify("Need Swapper") end
        local has = safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 2124914780) end)
        if has then return notify("Badge already owned") end
        local best, bestDist = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character and p.Character:FindFirstChild("entered") then
                local a, b = getRoot(), p.Character:FindFirstChild("HumanoidRootPart")
                if a and b then
                    local d = (a.Position - b.Position).Magnitude
                    if d < bestDist then best, bestDist = p, d end
                end
            end
        end
        if not best then return notify("No target in arena") end
        local head = best.Character:FindFirstChild("Head")
        if not head then return notify("Target head missing") end
        teleport(head.CFrame)
        task.wait(0.17)
        fire("HitSwapper", head)
        teleportMode("SafeSpotBox 1.0")
        for _ = 1, 60 do
            local r = best.Character and best.Character:FindFirstChild("HumanoidRootPart")
            if r and r.Position.Y < -10 then break end
            task.wait(0.15)
        end
        local r = best.Character and best.Character:FindFirstChild("HumanoidRootPart")
        if r then teleport(r.CFrame * CFrame.new(0, 10, 0)) end
        task.wait(0.15)
        fire("SLOC")
    end)

    addButton(TabBadges, "Get glove Plank", function()
        if glove() ~= "Fort" then return notify("Need Fort") end
        local has = safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 4031317971987872) end)
        if has then return notify("Badge already owned") end
        local origin = getRoot() and getRoot().CFrame
        local root = getRoot()
        teleport(CFrame.new(8, 97, 4)); task.wait(0.2)
        if root then root.Anchored = true end
        task.wait(0.3)
        fire("Fortlol")
        task.wait(3.5)
        if root then root.Anchored = false end
        task.wait(0.1)
        teleport(CFrame.new(8, 106, -6)); task.wait(0.5)
        teleport(origin)
    end)

    addButton(TabBadges, "Get glove Blasphemy", function()
        if glove() ~= "bus" then return notify("Need bus") end
        local has = safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 3335299217032061) end)
        if has then return notify("Badge already owned") end
        local origin = getRoot() and getRoot().CFrame
        for _ = 1, 30 do
            if not alive() or not inArena() then break end
            local t = pickPlayer(true)
            if t and t.Character and t.Character:FindFirstChild("HumanoidRootPart") then
                teleport(t.Character.HumanoidRootPart.CFrame)
                task.wait(0.34)
                fire("busmoment")
                teleport(origin)
                task.wait(1.5)
                fire("SelfKnockback", {Force = 0, Direction = Vector3.new(0, 0.01, 0)})
                task.wait(0.8)
                for _ = 1, 50 do
                    for _, v in ipairs(workspace:GetChildren()) do
                        if v.Name == "BusModel" then pcall(function() v.CFrame = getRoot() and getRoot().CFrame or v.CFrame end) end
                    end
                    task.wait()
                end
            end
            task.wait(3.5)
            if safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 3335299217032061) end) then break end
        end
    end)

    addButton(TabBadges, "Quest chest (all gloves)", function()
        if not inArena() then return notify("Enter the arena first") end
        repeat
            task.wait()
            teleport(CFrame.new(289, 13, 261))
            fire("DigEvent", {index = 2, cf = CFrame.new(42.7222366, -6.17449856, 91.5175781)})
            local folder = workspace:FindFirstChild("TreasureChestFolder")
        until folder and folder:FindFirstChild("TreasureChest")
        local chest = folder and folder:FindFirstChild("TreasureChest")
        task.wait(1)
        local open = chest and chest:FindFirstChild("OpenRemote")
        if open then open:FireServer() end
        task.wait(0.9)
        fire("HumanoidDied", getChar(), false)
        task.wait(3.75)
        local room = workspace:FindFirstChild("BountyHunterRoom")
        local booth = room and room:FindFirstChild("BountyHunterBooth")
        local cfgPart = booth and booth:FindFirstChild("_configPart")
        if cfgPart then teleport(cfgPart.CFrame * CFrame.new(-5, 0, 0)) end
    end)

    addButton(TabBadges, "Auto Frostbite (teleport)", function()
        queueTeleport([[
            if not game:IsLoaded() then game.Loaded:Wait() end
            repeat task.wait() until game.Players.LocalPlayer and game.Players.LocalPlayer.Character
            game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(-554, 177, 56)
            task.wait(0.7)
            for _, v in ipairs(game:GetService("Workspace"):GetDescendants()) do
                if v.ClassName == "ProximityPrompt" then pcall(fireproximityprompt, v) end
            end
        ]])
        pcall(TeleportService.Teleport, TeleportService, 17290438723)
    end)

    addButton(TabBadges, "Get glove Chain (1000+ slaps)", function()
        if slaps() < 1000 then return notify("Need 1000 slaps") end
        queueTeleport([[
            if not game:IsLoaded() then game.Loaded:Wait() end
            repeat task.wait() until game.Players.LocalPlayer
            repeat task.wait() until workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("CodeBrick")
            local gui = workspace.Map.CodeBrick:FindFirstChild("SurfaceGui")
            if gui then
                local tpl = gui:FindFirstChild("IMGTemplate")
                if tpl then
                    for _, n in ipairs({"1st", "2nd", "3rd", "4th"}) do tpl.Name = n; task.wait() end
                end
                local map = {
                    [9648769161]="4",[9648765536]="2",[9648762863]="3",[9648759883]="9",
                    [9648755440]="8",[9648752438]="2",[9648749145]="8",[9648745618]="3",
                    [9648742013]="7",[9648738553]="8",[9648734698]="2",[9648730082]="6",
                    [9648723237]="3",[9648718450]="6",[9648715920]="6",[9648712563]="2",
                }
                local digits = {}
                for _, slot in ipairs({"1st", "2nd", "3rd", "4th"}) do
                    for _, img in ipairs(gui:GetChildren()) do
                        if img.Name == slot then
                            local id = tonumber((tostring(img.Image):gsub("%D", "")))
                            digits[slot] = map[id]
                        end
                    end
                end
                local pad = workspace.Map.OriginOffice.Door.Keypad.Buttons
                pcall(fireclickdetector, pad.Reset.ClickDetector); task.wait(0.1)
                for _, slot in ipairs({"1st", "2nd", "3rd", "4th"}) do
                    if digits[slot] then pcall(fireclickdetector, pad[digits[slot]].ClickDetector) end
                    task.wait(0.1)
                end
                pcall(fireclickdetector, pad.Enter.ClickDetector); task.wait(2)
            end
            game:GetService("TeleportService"):Teleport(6403373529)
        ]])
        pcall(TeleportService.Teleport, TeleportService, 9431156611)
    end)

    TabBadges:AddDropdown({Name = "Elude mode", Default = "Auto keypad", Options = {"Teleport", "Auto keypad"},
        Callback = function(v) S.EludeMode = v end})

    addButton(TabBadges, "Get Counter + Elude", function()
        if S.EludeMode == "Auto keypad" and not workspace:FindFirstChild("Keypad") then
            notify("No keypad, hopping")
            return serverHop()
        end
        queueTeleport([[
            if not game:IsLoaded() then game.Loaded:Wait() end
            repeat task.wait() until game.Players.LocalPlayer and game.Players.LocalPlayer.Character
            task.wait(3)
            local lever = workspace:FindFirstChild("CounterLever")
            if lever then pcall(fireclickdetector, lever.ClickDetector) end
            local hrp = game.Players.LocalPlayer.Character.HumanoidRootPart
            hrp.CFrame = CFrame.new(0, 100, 0); task.wait(0.2); hrp.Anchored = true
            for i = 121, 1, -1 do
                game:GetService("StarterGui"):SetCore("SendNotification", {
                    Title = "Nostalgic Svclutcher Hub", Text = "Wait " .. i .. "s",
                    Icon = "rbxassetid://7733658504", Duration = 1 })
                task.wait(1)
            end
            hrp.Anchored = false; task.wait(0.5)
            local glovePart = workspace:FindFirstChild("Ruins") and workspace.Ruins:FindFirstChild("Elude") and workspace.Ruins.Elude:FindFirstChild("Glove")
            if glovePart then
                pcall(firetouchinterest, hrp, glovePart, 0)
                pcall(firetouchinterest, hrp, glovePart, 1)
            end
            local maze = workspace:FindFirstChild("Maze")
            if maze then
                for _, v in ipairs(maze:GetDescendants()) do
                    if v:IsA("ClickDetector") then pcall(fireclickdetector, v) end
                end
            end
        ]])
        if S.EludeMode == "Auto keypad" then
            notify("Keypad present, solving locally")
            task.spawn(function() solveKeypad(keypadCode(), true) end)
        else
            pcall(TeleportService.Teleport, TeleportService, 11828384869)
        end
    end)

    addButton(TabBadges, "Get glove [REDACTED] (5000+ slaps)", function()
        if slaps() < 5000 then return notify("Need 5000 slaps") end
        local has = safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 2124847850) end)
        if has then return notify("Badge already owned") end
        local pocket = workspace:FindFirstChild("PocketDimension")
        local doors = pocket and pocket:FindFirstChild("Doors")
        if not doors then return notify("Pocket dimension not open") end
        for i = 1, 10 do
            local door = doors:FindFirstChild(tostring(i))
            local ti = door and door:FindFirstChild("TouchInterest")
            if ti and ti.Parent then touch(ti.Parent); task.wait(3.75) end
        end
    end)

    addButton(TabBadges, "Duck / Orange / Knife badges", function()
        local lobby = workspace:FindFirstChild("Lobby")
        local scene = lobby and lobby:FindFirstChild("Scene")
        local knofe = scene and scene:FindFirstChild("knofe")
        if knofe then click(knofe:FindFirstChild("ClickDetector")) end
        local arena = workspace:FindFirstChild("Arena")
        local island5 = arena and arena:FindFirstChild("island5")
        local orange = island5 and island5:FindFirstChild("Orange")
        if orange then click(orange:FindFirstChild("ClickDetector")) end
        local def = arena and arena:FindFirstChild("default island")
        local duck = def and def:FindFirstChild("Rubber Ducky")
        if duck then click(duck:FindFirstChild("ClickDetector")) end
    end)

    addButton(TabBadges, "Free ice skate", function()
        local has = safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 2906002612987222) end)
        if has then return notify("Already owned") end
        fire("IceSkate", "Freeze")
    end)

    addButton(TabBadges, "Free lamp (ZZZZZZZ)", function()
        if glove() ~= "ZZZZZZZ" then return notify("Need ZZZZZZZ") end
        local has = safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 490455814138437) end)
        if has then return notify("Already owned") end
        for _ = 1, 200 do
            fire("nightmare", "LightBroken")
            if safe(function() return BadgeService:UserHasBadgeAsync(LP.UserId, 490455814138437) end) then break end
            task.wait(0.1)
        end
    end)

    -- ---------------- LOCAL ----------------
    TabLocal:AddSlider({Name = "WalkSpeed", Min = 16, Max = 1000, Default = 16, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "WS",
        Callback = function(v) S.Walkspeed = v; local h = getHum(); if h then h.WalkSpeed = v end end})
    TabLocal:AddToggle({Name = "Keep WalkSpeed", Default = false, Callback = function(v)
        S.KeepWs = v
        if v then task.spawn(function()
            while S.KeepWs do
                local h = getHum()
                if h and S.Walkspeed and h.WalkSpeed ~= S.Walkspeed then h.WalkSpeed = S.Walkspeed end
                task.wait(0.1)
            end
        end) end
    end})
    TabLocal:AddSlider({Name = "JumpPower", Min = 50, Max = 1000, Default = 50, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "JP",
        Callback = function(v) S.Jumppower = v; local h = getHum(); if h then h.JumpPower = v end end})
    TabLocal:AddToggle({Name = "Keep JumpPower", Default = false, Callback = function(v)
        S.KeepJp = v
        if v then task.spawn(function()
            while S.KeepJp do
                local h = getHum()
                if h and S.Jumppower and h.JumpPower ~= S.Jumppower then h.JumpPower = S.Jumppower end
                task.wait(0.1)
            end
        end) end
    end})
    TabLocal:AddSlider({Name = "HipHeight", Min = 0, Max = 100, Default = 0, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "HH",
        Callback = function(v) S.HipHeight = v; local h = getHum(); if h then h.HipHeight = v end end})
    TabLocal:AddSlider({Name = "Gravity", Min = 0, Max = 600, Default = 196, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "G",
        Callback = function(v) workspace.Gravity = v; S.Gravity = v end})
    TabLocal:AddToggle({Name = "Keep gravity", Default = false, Callback = function(v)
        S.KeepGravity = v
        if v then task.spawn(function()
            while S.KeepGravity do
                if S.Gravity and workspace.Gravity ~= S.Gravity then workspace.Gravity = S.Gravity end
                task.wait(0.25)
            end
        end) end
    end})

    -- ---------------- MISC ----------------
    TabMisc:AddToggle({Name = "Infinite jump", Default = false, Callback = function(v) S.InfJump = v end})
    UIS.JumpRequest:Connect(function()
        if S.InfJump then
            local h = getHum()
            if h then pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end) end
        end
    end)

    addButton(TabMisc, "Godmode (log-service tools)", function()
        if inArena() then return notify("Must be in the lobby") end
        enterArena("Teleport1")
        local c = getChar()
        if not c then return end
        for _, v in ipairs(c:GetChildren()) do
            if v:IsA("Tool") then v.Parent = LogService end
        end
        local bp = LP:FindFirstChild("Backpack")
        if bp then
            for _, v in ipairs(bp:GetChildren()) do v.Parent = LogService end
        end
        fire("HumanoidDied", c, false)
        task.wait(3.75)
        for _, v in ipairs(LogService:GetChildren()) do
            if v:IsA("Tool") then v.Parent = LP:FindFirstChild("Backpack") end
        end
        local h = getHum()
        local bp2 = LP:FindFirstChild("Backpack")
        if h and bp2 then
            for _, v in ipairs(bp2:GetChildren()) do
                if v:IsA("Tool") then pcall(function() h:EquipTool(v) end) end
            end
        end
        local origo = workspace:FindFirstChild("Origo")
        if origo then teleport(origo.CFrame * CFrame.new(0, -5, 0)) end
        notify("Godmode applied")
    end)

    TabMisc:AddDropdown({Name = "Teleport", Default = "", Options = {
        "Arena", "Lobby", "Hunter room", "Brazil", "Slapple island", "Plate", "Tournament",
        "Cannon island", "Keypad", "Cube of death", "Moai island", "Default arena",
    }, Callback = function(v)
        local arena = workspace:FindFirstChild("Arena")
        if v == "Arena" then local o = workspace:FindFirstChild("Origo"); if o then teleport(o.CFrame * CFrame.new(0, -5, 0)) end
        elseif v == "Lobby" then teleport(CFrame.new(-800, 328, -2.5))
        elseif v == "Hunter room" then local r = workspace:FindFirstChild("BountyHunterRoom"); local u = r and r:FindFirstChild("Union"); if u then teleport(u.CFrame * CFrame.new(0, 5, 0)) end
        elseif v == "Brazil" then local l = workspace:FindFirstChild("Lobby"); local b = l and l:FindFirstChild("brazil"); local p = b and b:FindFirstChild("portal"); if p then teleport(p.CFrame) end
        elseif v == "Slapple island" then local i5 = arena and arena:FindFirstChild("island5"); local u = i5 and i5:FindFirstChild("Union"); if u then teleport(u.CFrame * CFrame.new(0, 3.25, 0)) end
        elseif v == "Plate" then local pl = arena and arena:FindFirstChild("Plate"); if pl then teleport(pl.CFrame) end
        elseif v == "Tournament" then local b = workspace:FindFirstChild("Battlearena"); local a = b and b:FindFirstChild("Arena"); if a then teleport(a.CFrame * CFrame.new(0, 10, 0)) end
        elseif v == "Cannon island" then local ci = arena and arena:FindFirstChild("CannonIsland"); local cn = ci and ci:FindFirstChild("Cannon"); local base = cn and cn:FindFirstChild("Base"); if base then teleport(base.CFrame * CFrame.new(0, 0, 35)) end
        elseif v == "Keypad" then local pad = workspace:FindFirstChild("Keypad"); local b = pad and pad:FindFirstChild("Buttons"); local e = b and b:FindFirstChild("Enter"); if e then teleport(e.CFrame) else notify("No keypad") end
        elseif v == "Cube of death" then local ca = arena and arena:FindFirstChild("CubeOfDeathArea"); local cube = ca and ca:FindFirstChild("the cube of death(i heard it kills)"); local p = cube and cube:FindFirstChild("Part"); if p then teleport(p.CFrame * CFrame.new(0, 5, 0)) end
        elseif v == "Moai island" then teleport(CFrame.new(215, -15.5, 0.5))
        elseif v == "Default arena" then teleport(CFrame.new(120, 360, -3)) end
    end})

    TabMisc:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Speed",
        Callback = function(v) S.FlySpeed = v end})
    TabMisc:AddToggle({Name = "Fly", Default = false, Callback = function(v)
        if v then
            if not startFly() then notify("No character") end
        else stopFly() end
    end})

    TabMisc:AddToggle({Name = "Glove ESP", Default = false, Callback = function(v)
        S.Farm.GloveEsp = v
        if v then task.spawn(runGloveEsp) end
    end})
    TabMisc:AddColorpicker({Name = "ESP colour", Default = Color3.fromRGB(111, 255, 0),
        Callback = function(c) S.EspColor = c end})

    TabMisc:AddSlider({Name = "Slap aura reach", Min = 5, Max = 50, Default = 25, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Studs",
        Callback = function(v) S.AuraReach = v end})
    TabMisc:AddDropdown({Name = "Aura target", Default = "Everyone", Options = {"Everyone", "Strangers only"},
        Callback = function(v) S.AuraFilter = v end})
    TabMisc:AddToggle({Name = "Slap aura", Default = false, Callback = function(v)
        S.Farm.Aura = v
        if v then task.spawn(function()
            while S.Farm.Aura do
                local root = getRoot()
                if root and alive() and inArena() then
                    for _, p in ipairs(Players:GetPlayers()) do
                        local c = p.Character
                        if p ~= LP and c and c:FindFirstChild("entered") and not c:FindFirstChild("rock") then
                            local hrp = c:FindFirstChild("HumanoidRootPart")
                            local head = c:FindFirstChild("Head")
                            local skip = false
                            if S.AuraFilter == "Strangers only" and LP:IsFriendsWith(p.UserId) then skip = true end
                            if hrp and not skip and (not head or not head:FindFirstChild("UnoReverseCard")) then
                                if (root.Position - hrp.Position).Magnitude <= (S.AuraReach or 25) then
                                    slap(hrp, true)
                                end
                            end
                        end
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    TabMisc:AddSlider({Name = "Hitbox reach", Min = 2, Max = 30, Default = 10, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Studs",
        Callback = function(v) S.HitboxReach = v end})
    TabMisc:AddToggle({Name = "Hitbox expander", Default = false, Callback = function(v)
        S.Farm.Hitbox = v
        if v then task.spawn(function()
            while S.Farm.Hitbox do
                for _, p in ipairs(Players:GetPlayers()) do
                    local c = p.Character
                    local hrp = c and c:FindFirstChild("HumanoidRootPart")
                    if p ~= LP and hrp then
                        local r = S.HitboxReach or 10
                        hrp.Size = Vector3.new(r, r, r)
                        hrp.Transparency = 0.75
                    end
                end
                task.wait(0.2)
            end
            for _, p in ipairs(Players:GetPlayers()) do
                local c = p.Character
                local hrp = c and c:FindFirstChild("HumanoidRootPart")
                if p ~= LP and hrp then hrp.Size = Vector3.new(2, 2, 1); hrp.Transparency = 1 end
            end
        end) end
    end})

    -- ---------------- GLOVES ----------------
    TabGloves:AddSlider({Name = "Slap aura farm reach", Min = 5, Max = 50, Default = 25, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Studs",
        Callback = function(v) S.AuraReach = v end})
    TabGloves:AddDropdown({Name = "Farm teleport mode", Default = "SafeSpotBox 1.0",
        Options = {"Up To You", "SafeSpotBox 1.0", "SafeSpotBox 2.0"},
        Callback = function(v) S.TeleportFarm = v end})
    S.TeleportFarm = S.TeleportFarm or "SafeSpotBox 1.0"

    TabGloves:AddDropdown({Name = "Slap farm speed", Default = "Normal",
        Options = {"Normal", "Fast (laggy)"},
        Callback = function(v) S.SlapSpeed = v end})
    TabGloves:AddSlider({Name = "Slap farm count", Min = 1, Max = 2000, Default = 1, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Hits",
        Callback = function(v) S.SlapCount = v end})

    local function cloneFarmRunner(flagKey)
        task.spawn(function()
            while S.Farm[flagKey] do
                if inArena() and alive() then
                    local hits = (S.SlapSpeed == "Fast (laggy)") and (S.SlapCount or 1) or 1
                    for _ = 1, hits do slapOwnClones(true) end
                end
                task.wait((S.SlapSpeed == "Fast (laggy)") and 0.07 or 0.1)
            end
        end)
    end

    TabGloves:AddToggle({Name = "Reverse + Replica slap farm", Default = false, Callback = function(v)
        S.Farm.ReplicaReverse = v
        if v then
            if glove() ~= "Reverse" then notify("Need Reverse"); S.Farm.ReplicaReverse = false; return end
            task.spawn(spamReplicaReverse)
            cloneFarmRunner("ReplicaReverse")
        end
    end})
    TabGloves:AddToggle({Name = "Reverse + Blink slap farm", Default = false, Callback = function(v)
        S.Farm.BlinkReverse = v
        if v then
            if glove() ~= "Reverse" then notify("Need Reverse"); S.Farm.BlinkReverse = false; return end
            task.spawn(spamBlinkReverse)
            cloneFarmRunner("BlinkReverse")
        end
    end})
    TabGloves:AddToggle({Name = "Reverse + Replica + Blink + Baller farm", Default = false, Callback = function(v)
        S.Farm.ReplicaBallerBlink = v
        if v then
            if glove() ~= "Blink" then notify("Need Blink"); S.Farm.ReplicaBallerBlink = false; return end
            task.spawn(spamReplicaBallerBlink)
            cloneFarmRunner("ReplicaBallerBlink")
        end
    end})
    TabGloves:AddToggle({Name = "Baller + Replica farm", Default = false, Callback = function(v)
        S.Farm.ReplicaBaller = v
        if v then
            if glove() ~= "Baller" then notify("Need Baller"); S.Farm.ReplicaBaller = false; return end
            task.spawn(spamReplicaBaller)
            task.spawn(function()
                while S.Farm.ReplicaBaller do
                    if inArena() then
                        for _, v2 in ipairs(workspace:GetChildren()) do
                            if v2.Name:find(LP.Name, 1, true) and v2:FindFirstChild("HumanoidRootPart") then
                                fire("b", v2.HumanoidRootPart, true)
                            end
                        end
                    end
                    task.wait(0.1)
                end
            end)
        end
    end})
    TabGloves:AddToggle({Name = "Auto slap (Baller)", Default = false, Callback = function(v)
        S.Farm.Baller = v
        if v then
            if glove() ~= "Baller" or not inArena() then notify("Need Baller + arena"); S.Farm.Baller = false; return end
            task.spawn(spamBaller)
            task.spawn(function()
                while S.Farm.Baller do
                    slapOwnClones(true)
                    task.wait(0.1)
                end
            end)
        end
    end})
    TabGloves:AddToggle({Name = "Auto slap (Replica)", Default = false, Callback = function(v)
        S.Farm.Replica = v
        if v then
            if glove() ~= "Replica" or not inDefaultArena() then notify("Need Replica + default arena"); S.Farm.Replica = false; return end
            task.spawn(spamReplica)
            task.spawn(function()
                while S.Farm.Replica do slapOwnClones(true); task.wait(0.1) end
            end)
        end
    end})
    TabGloves:AddToggle({Name = "Auto slap (Blink)", Default = false, Callback = function(v)
        S.Farm.Blink = v
        if v then
            if glove() ~= "Blink" or not inArena() then notify("Need Blink + arena"); S.Farm.Blink = false; return end
            task.spawn(spamBlink)
            task.spawn(function()
                while S.Farm.Blink do slapOwnClones(true); task.wait(0.1) end
            end)
        end
    end})

    TabGloves:AddDropdown({Name = "Ability spam", Default = "Auto (glove)", Options = {"Auto (glove)"},
        Callback = function() end})
    TabGloves:AddToggle({Name = "Spam current glove ability", Default = false, Callback = function(v)
        S.Farm.Ability = v
        if v then
            if not ABILITY[glove() or ""] then notify("Glove has no ability entry") end
            task.spawn(runAbilitySpam)
        end
    end})

    TabGloves:AddToggle({Name = "Auto potion (Alchemist)", Default = false, Callback = function(v)
        S.Farm.Potion = v
        if v then
            if glove() ~= "Alchemist" then notify("Need Alchemist"); S.Farm.Potion = false; return end
            task.spawn(function()
                while S.Farm.Potion do
                    local recipe = POTIONS[S.PotionName or "Speed"]
                    if recipe then
                        local cauldron = workspace:FindFirstChild(LP.Name .. "'s Cauldron")
                        if not cauldron then fire("GeneralAbility") end
                        for _, item in ipairs(recipe) do
                            fire("AlchemistEvent", "AddItem", item)
                            fire("AlchemistEvent", "MixItem", item)
                        end
                        fire("AlchemistEvent", "BrewPotion")
                    end
                    task.wait(0.1)
                end
            end)
        end
    end})
    TabGloves:AddDropdown({Name = "Potion", Default = "Speed", Options = (function()
        local list = {}
        for k in pairs(POTIONS) do list[#list + 1] = k end
        table.sort(list)
        return list
    end)(), Callback = function(v) S.PotionName = v end})

    TabGloves:AddDropdown({Name = "Ingredient", Default = "Mushroom", Options = INGREDIENTS,
        Callback = function(v) S.Ingredient = v end})
    addButton(TabGloves, "Add one ingredient", function()
        if glove() ~= "Alchemist" then return notify("Need Alchemist") end
        fire("AlchemistEvent", "AddItem", S.Ingredient or "Mushroom")
    end)
    addButton(TabGloves, "Add every ingredient", function()
        if glove() ~= "Alchemist" then return notify("Need Alchemist") end
        for _, item in ipairs(INGREDIENTS) do fire("AlchemistEvent", "AddItem", item) end
    end)

    TabGloves:AddSlider({Name = "Hitbox rob size", Min = 5, Max = 400, Default = 20, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Size",
        Callback = function(v) S.RobSize = v end})
    TabGloves:AddToggle({Name = "Hitbox all rob", Default = false, Callback = function(v)
        S.Farm.Rob = v
        if v then task.spawn(function()
            while S.Farm.Rob do
                for _, p in ipairs(workspace:GetChildren()) do
                    if p.Name == "Field" then pcall(function() p.Size = Vector3.new(S.RobSize or 20, S.RobSize or 20, S.RobSize or 20) end) end
                end
                task.wait(0.1)
            end
            for _, p in ipairs(workspace:GetChildren()) do
                if p.Name == "Field" then pcall(function() p.Size = Vector3.new(16, 16, 16) end) end
            end
        end) end
    end})

    TabGloves:AddToggle({Name = "Auto godmode (Reverse)", Default = false, Callback = function(v)
        S.Farm.GodReverse = v
        if v then task.spawn(function()
            while S.Farm.GodReverse do
                local c = getChar()
                if c and glove() == "Reverse" and c:FindFirstChild("entered") and not c:FindFirstChild("SelectionBox") then
                    fire("ReverseAbility")
                end
                task.wait(0.85)
            end
        end) end
    end})
    TabGloves:AddToggle({Name = "Auto godmode (Golden)", Default = false, Callback = function(v)
        S.Farm.GodGolden = v
        if v then task.spawn(function()
            while S.Farm.GodGolden do
                local root = getRoot()
                if root and glove() == "Golden" and root.BrickColor ~= BrickColor.new("New Yeller") then
                    fire("Goldify", true)
                end
                task.wait(0.1)
            end
        end) end
    end})

    TabGloves:AddSlider({Name = "Cloud speed", Min = 0.1, Max = 1.2, Default = 0.5, Increment = 0.1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Mult",
        Callback = function(v) S.CloudSpeed = v end})
    TabGloves:AddToggle({Name = "Apply cloud speed", Default = false, Callback = function(v)
        S.Farm.Cloud = v
        if v then task.spawn(function()
            while S.Farm.Cloud do
                for _, p in ipairs(workspace:GetChildren()) do
                    if p.Name:find(LP.Name, 1, true) then
                        local bv = p:FindFirstChild("BodyVelocity")
                        if bv then pcall(function() bv.Velocity = bv.Velocity * (S.CloudSpeed or 0.5) end) end
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    TabGloves:AddToggle({Name = "Auto full kinetic", Default = false, Callback = function(v)
        S.Farm.Kinetic = v
        if v then task.spawn(function()
            while S.Farm.Kinetic do
                if glove() == "Kinetic" and inArena() then
                    fire("SelfKnockback", {Force = 0, Direction = Vector3.new(0, 0.01, 0)})
                end
                task.wait(0.05)
            end
        end) end
    end})

    addButton(TabGloves, "Infinite invisibility", function()
        if inArena() then return notify("Must be in the lobby") end
        if slaps() < 666 then return notify("Need 666 slaps") end
        local lobby = workspace:FindFirstChild("Lobby")
        local ghost = lobby and lobby:FindFirstChild("Ghost")
        if ghost then click(ghost:FindFirstChild("ClickDetector")) end
        fire("Ghostinvisibilityactivated")
        local old = glove()
        local back = old and lobby and lobby:FindFirstChild(old)
        if back then click(back:FindFirstChild("ClickDetector")) end
        task.wait(1)
        local c = getChar()
        if c then
            for _, v in ipairs(c:GetChildren()) do
                if v:IsA("BasePart") then pcall(function() v.Transparency = 0 end) end
            end
        end
    end)

    TabGloves:AddColorpicker({Name = "Skin colour", Default = Color3.fromRGB(255, 0, 0),
        Callback = function(c) S.SkinColor = c end})
    TabGloves:AddToggle({Name = "Apply skin colour", Default = false, Callback = function(v)
        S.Farm.Skin = v
        if v then task.spawn(function()
            while S.Farm.Skin do
                if glove() == "Golden" then fire("Goldify", false, BrickColor.new(S.SkinColor or Color3.fromRGB(255, 0, 0))) end
                task.wait(0.1)
            end
        end) end
    end})
    TabGloves:AddToggle({Name = "Rainbow skin", Default = false, Callback = function(v)
        S.Farm.Rainbow = v
        if v then task.spawn(function()
            while S.Farm.Rainbow do
                if glove() == "Golden" then fire("Goldify", false, BrickColor.new(math.random(1004, 1032))) end
                task.wait(0.075)
            end
        end) end
    end})
    TabGloves:AddToggle({Name = "Invisible reverse", Default = false, Callback = function(v)
        S.Farm.InvisReverse = v
        if v then task.spawn(function()
            while S.Farm.InvisReverse do
                local c = getChar()
                if c then
                    local head = c:FindFirstChild("Head")
                    local card = head and head:FindFirstChild("UnoReverseCard")
                    if card then card:Destroy() end
                    for _, d in ipairs(c:GetDescendants()) do
                        if d.Name == "SelectionBox" then pcall(function() d:Destroy() end) end
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    -- ---------------- TROLLER ----------------
    addPlayerBox(TabTroll, "Target player", "Username", function(p) S.Targets.Troll = p end)
    TabTroll:AddDropdown({Name = "Target mode", Default = "Username", Options = {"Username", "Random"},
        Callback = function(v) S.TargetMode = v end})
    S.TargetMode = S.TargetMode or "Username"

    local function resolveTarget()
        if S.TargetMode == "Random" then return pickPlayer(true) end
        return S.Targets.Troll
    end

    addButton(TabTroll, "Home Run kill", function()
        local t = resolveTarget()
        if glove() ~= "Home Run" then return notify("Need Home Run") end
        if not t or not t.Character then return notify("No target") end
        local hrp = t.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return notify("Target missing root") end
        local origin = getRoot() and getRoot().CFrame
        local oldSize = hrp.Size
        hrp.Size = Vector3.new(50, 50, 50)
        fire("HomeRun", {start = true})
        task.wait(4.2)
        fire("HomeRun", {finished = true})
        task.wait(0.12)
        teleport(hrp.CFrame)
        task.wait(0.25)
        teleport(origin)
        hrp.Size = oldSize
    end)

    addButton(TabTroll, "Quake player", function()
        local t = resolveTarget()
        if glove() ~= "Quake" then return notify("Need Quake") end
        if not t or not t.Character then return notify("No target") end
        local head = t.Character:FindFirstChild("Head")
        if not head then return notify("Target missing head") end
        local origin = getRoot() and getRoot().CFrame
        local h = getHum()
        if h then pcall(function() h:UnequipTools() end) end
        fire("QuakeQuake", {start = true})
        task.wait(3.45)
        teleport(head.CFrame * CFrame.new(0, 4, 0))
        task.wait(0.18)
        fire("QuakeQuake", {finished = true})
        task.wait(0.17)
        teleport(origin)
    end)

    addButton(TabTroll, "Jester cards", function()
        local t = resolveTarget()
        if glove() ~= "Jester" then return notify("Need Jester") end
        if not t then return notify("No target") end
        fire("GeneralAbility", "Ability3", t)
    end)

    addButton(TabTroll, "Kick player (Recall)", function()
        local t = resolveTarget()
        if glove() ~= "Recall" then return notify("Need Recall") end
        local c = getChar()
        if not c or not c:FindFirstChild("Recall") or not inArena() then return notify("Need Recall in arena") end
        if not t or not t.Character then return notify("No target") end
        local lobby = workspace:FindFirstChild("Lobby")
        local brazil = lobby and lobby:FindFirstChild("brazil")
        if brazil then for _, v in ipairs(brazil:GetChildren()) do pcall(function() v.CanTouch = false end) end end
        local origin = getRoot() and getRoot().CFrame
        teleport(CFrame.new(-725, 310, -2))
        task.wait(0.25)
        invoke("Recall", c.Recall)
        task.wait(2.7)
        local hrp = t.Character:FindFirstChild("HumanoidRootPart")
        if hrp then teleport(hrp.CFrame) end
        task.wait(1)
        teleport(origin)
        if brazil then for _, v in ipairs(brazil:GetChildren()) do pcall(function() v.CanTouch = true end) end end
    end)

    addButton(TabTroll, "Teleport void player", function()
        local t = resolveTarget()
        if glove() ~= "Swapper" then return notify("Need Swapper") end
        if not t or not t.Character then return notify("No target") end
        local origin = getRoot() and getRoot().CFrame
        task.wait(0.25)
        for _ = 1, 60 do
            local hrp = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                teleport(CFrame.new(hrp.Position.X, -70, hrp.Position.Z))
                task.wait(0.37)
                local r = getRoot(); if r then r.Anchored = true end
            end
            if t.Character and t.Character:FindFirstChild("entered") and not ragdolled() then break end
            task.wait(0.1)
        end
        task.wait(0.6)
        fire("SLOC")
        task.wait(0.25)
        local r = getRoot(); if r then r.Anchored = false end
        task.wait(0.05)
        teleport(origin)
    end)

    addButton(TabTroll, "Punish player", function()
        local t = resolveTarget()
        if not t or not t.Character then return notify("No target") end
        if not (getChar() and getChar():FindFirstChild("Swapper")) and not (LP:FindFirstChild("Backpack") and LP.Backpack:FindFirstChild("Swapper")) then
            return notify("Need Swapper")
        end
        local voidPart = workspace:FindFirstChild("VoidPart")
        local v1 = voidPart and voidPart:FindFirstChild("VoidPart1")
        if v1 then v1.CanCollide = true end
        local origin = getRoot() and getRoot().CFrame
        local elapsed = 0
        repeat
            local hrp = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
            if hrp then teleport(CFrame.new(hrp.Position.X, -49999, hrp.Position.Z)) end
            task.wait(0.01)
            elapsed += 0.01
        until (t.Character and t.Character:FindFirstChild("entered") and not ragdolled() and elapsed >= 1) or elapsed > 30
        fire("SLOC")
        task.wait(0.25)
        teleport(origin)
        if v1 then v1.CanCollide = false end
    end)

    addButton(TabTroll, "Sbeve all players", function()
        local c = getChar()
        if glove() ~= "Sbeve" and not (c and c:FindFirstChild("stevebody")) then return notify("Need Sbeve") end
        local body = c and c:FindFirstChild("stevebody")
        if not body then return end
        for _, p in ipairs(Players:GetPlayers()) do
            local pc = p.Character
            if p ~= LP and pc and pc:FindFirstChild("entered") and not pc:FindFirstChild("stevebody") and not pc:FindFirstChild("rock") then
                local hrp = pc:FindFirstChild("HumanoidRootPart")
                if hrp then pcall(function() hrp.CanCollide = false; hrp.CFrame = body.CFrame end) end
            end
        end
    end)

    addButton(TabTroll, "Destroy all tycoons", function()
        for _, v in ipairs(workspace:GetDescendants()) do
            if v.Name == "Destruct" then
                local cd = v:FindFirstChild("ClickDetector")
                if cd then for _ = 1, 110 do click(cd) end end
            end
        end
    end)

    TabTroll:AddDropdown({Name = "Equip glove", Default = "Normal", Options = {"Normal", "Tournament"},
        Callback = function(v) S.EquipMode = v end})
    addButton(TabTroll, "Equip selected glove", function()
        local lobby = workspace:FindFirstChild("Lobby")
        if not lobby then return notify("No lobby") end
        if S.EquipMode == "Tournament" then
            local t = lobby:FindFirstChild("Tournament")
            if t then click(t:FindFirstChild("ClickDetector")) end
            task.wait(0.5)
            enterArena("Teleport1")
            task.wait(0.3)
            local b = workspace:FindFirstChild("Battlearena")
            local a = b and b:FindFirstChild("Arena")
            if a then teleport(a.CFrame * CFrame.new(0, 10, 0)) end
        else
            local name = S.EquipGlove
            if not name then return notify("Set a glove name first") end
            local target = lobby:FindFirstChild(name)
            if target then click(target:FindFirstChild("ClickDetector")) else notify("Glove not in lobby") end
        end
    end})
    TabTroll:AddTextbox({Name = "Glove name", Default = "Glove", TextDisappear = false,
        Callback = function(v) S.EquipGlove = v end})

    -- ---------------- CREDIT ----------------
    TabCredit:AddLabel(CFG.Name .. " — revived build")
    TabCredit:AddLabel("Original script & UI: Giangplay (Giang Hub)")
    TabCredit:AddLabel("github.com/Giangplay/Slap_Battles")
    TabCredit:AddButton({Name = "Copy source repo", Callback = function()
        if type(setclipboard) == "function" then setclipboard("https://github.com/Giangplay/Slap_Battles") end
    end})
    TabCredit:AddButton({Name = "Rejoin server", Callback = function()
        pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, game.JobId, LP)
    end})
    TabCredit:AddButton({Name = "Server hop", Callback = serverHop})
    TabCredit:AddButton({Name = "Destroy hub", Callback = function()
        S.LiveInfo = false; S.AntiRunning = false; stopFly()
        for k in pairs(S.Farm) do S.Farm[k] = false end
        pcall(function() OrionLib:Destroy() end)
        local gui = LP:FindFirstChild("PlayerGui")
        local toggle = gui and gui:FindFirstChild("NSV_Toggle")
        if toggle then toggle:Destroy() end
    end})

    -- draggable watermark toggle
    local hui = safe(function() return gethui and gethui() or LP:FindFirstChild("PlayerGui") end)
    if hui and not hui:FindFirstChild("NSV_Toggle") then
        local screen = Instance.new("ScreenGui")
        screen.Name = "NSV_Toggle"; screen.ResetOnSpawn = false; screen.Parent = hui
        local button = Instance.new("ImageButton")
        button.Size = UDim2.new(0, 45, 0, 45)
        button.Position = UDim2.new(0, 8, 0, 8)
        button.Draggable = true
        button.Image = CFG.Logo
        button.BackgroundColor3 = Color3.fromRGB(255, 186, 117)
        button.BorderColor3 = Color3.fromRGB(255, 186, 117)
        button.Parent = screen
        local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 9); corner.Parent = button
        task.spawn(function()
            while button.Parent do
                for i = 0, 255, 4 do
                    if not button.Parent then break end
                    button.BorderColor3 = Color3.fromHSV(i / 256, 1, 1)
                    button.BackgroundColor3 = Color3.fromHSV(i / 256, 0.5, 0.8)
                    task.wait(0.05)
                end
            end
        end)
        button.MouseButton1Click:Connect(function()
            local root = gethui and gethui() or LP:FindFirstChild("PlayerGui")
            local orion = root and root:FindFirstChild("Orion")
            if orion then orion.Enabled = not orion.Enabled end
        end)
    end

    --=================================================================
    -- 13. SIDE PLACES
    --=================================================================
elseif game.PlaceId == 11520107397 then
    installBypass({
        [RS:FindFirstChild("Ban")] = true,
        [RS:FindFirstChild("AdminGUI")] = true,
        [RS:FindFirstChild("WalkSpeedChanged")] = true,
    })
    buildAll()
    buildVoidPart(Vector3.new(-80.5, -10.005, -246.5), Vector3.new(2048, 1, 2048))
    local Window = newWindow("Killstreak only")
    local Tab = Window:MakeTab({Name = "Combat", Icon = "rbxassetid://7733674079", PremiumOnly = false})
    local TabAnti = Window:MakeTab({Name = "Anti", Icon = "rbxassetid://7734056608", PremiumOnly = false})
    local TabMisc = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    local TabLocal = Window:MakeTab({Name = "Local", Icon = "rbxassetid://4335489011", PremiumOnly = false})

    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)

    Tab:AddSlider({Name = "Slap aura reach", Min = 5, Max = 50, Default = 25, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Studs",
        Callback = function(v) S.AuraReach = v end})
    Tab:AddToggle({Name = "Slap aura", Default = false, Callback = function(v)
        S.Farm.Aura = v
        if v then task.spawn(function()
            while S.Farm.Aura do
                local root = getRoot()
                if root and inArena() then
                    for _, p in ipairs(Players:GetPlayers()) do
                        local c = p.Character
                        local hrp = c and c:FindFirstChild("HumanoidRootPart")
                        if p ~= LP and hrp and c:FindFirstChild("entered") and not ragdolled() then
                            if (root.Position - hrp.Position).Magnitude <= (S.AuraReach or 25) then fire("KSHit", hrp, true) end
                        end
                    end
                end
                task.wait(0.2)
            end
        end) end
    end})

    Tab:AddToggle({Name = "Auto kill farm", Default = false, Callback = function(v)
        S.Farm.Kill = v
        if v then task.spawn(function()
            while S.Farm.Kill do
                local best, bestDist = nil, math.huge
                for _, p in ipairs(Players:GetPlayers()) do
                    local c = p.Character
                    local hrp = c and c:FindFirstChild("HumanoidRootPart")
                    if p ~= LP and hrp and c:FindFirstChild("entered") and not ragdolled() then
                        local d = (getRoot().Position - hrp.Position).Magnitude
                        if d < bestDist then best, bestDist = p, d end
                    end
                end
                if best then
                    local head = best.Character:FindFirstChild("Head")
                    if head then
                        teleport(head.CFrame)
                        task.wait(0.19)
                        fire("KSHit", head)
                        teleportMode("SafeSpotBox 1.0")
                    end
                end
                task.wait(0.4)
            end
        end) end
    end})

    Tab:AddToggle({Name = "Spam Killstreak ability", Default = false, Callback = function(v)
        S.Farm.KSAbility = v
        if v then task.spawn(function()
            while S.Farm.KSAbility do fire("KSABILI"); task.wait(6.9) end
        end) end
    end})

    Tab:AddToggle({Name = "Spam The Force (250 kills)", Default = false, Callback = function(v)
        S.Farm.Force = v
        if v then task.spawn(function()
            while S.Farm.Force do
                local c = getChar()
                if c and c:FindFirstChild("KS250Complete") then fire("TheForce") end
                task.wait(0.1)
            end
        end) end
    end})

    addButton(Tab, "Teleport to safe box", function() teleportMode("SafeSpotBox 1.0") end)

    TabAnti:AddToggle({Name = "All anti", Default = false, Callback = function(v)
        for key in pairs(ANTI_STEPS) do setAnti(key, v) end
    end})
    for _, entry in ipairs({
        {"Anti void", "Void"}, {"Anti portal", "Portal"}, {"Anti kick", "Kick"},
        {"Anti AFK", "Afk"}, {"Anti null", "Null"}, {"Anti brazil", "Brazil"},
        {"Anti cube of death", "COD"}, {"Anti death barriers", "Death"}, {"Anti ragdoll", "Ragdoll"},
        {"Anti record", "Record"},
    }) do addAnti(TabAnti, entry[1], entry[2]) end

    TabMisc:AddToggle({Name = "Glove ESP", Default = false, Callback = function(v)
        S.Farm.GloveEsp = v
        if v then task.spawn(runGloveEsp) end
    end})
    TabMisc:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Speed",
        Callback = function(v) S.FlySpeed = v end})
    TabMisc:AddToggle({Name = "Fly", Default = false, Callback = function(v)
        if v then if not startFly() then notify("No character") end else stopFly() end
    end})
    addButton(TabMisc, "Rejoin", function()
        pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, game.JobId, LP)
    end)

    TabLocal:AddSlider({Name = "WalkSpeed", Min = 16, Max = 1000, Default = 16, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "WS",
        Callback = function(v) S.Walkspeed = v; local h = getHum(); if h then h.WalkSpeed = v end end})
    TabLocal:AddSlider({Name = "JumpPower", Min = 50, Max = 1000, Default = 50, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "JP",
        Callback = function(v) S.Jumppower = v; local h = getHum(); if h then h.JumpPower = v end end})

elseif game.PlaceId == 11828384869 then
    local Window = newWindow("Elude")
    local Tab = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://7733673987", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)
    Tab:AddLabel("Elude shared by DonjoSx originally")

    addButton(Tab, "Get Counter + Elude", function()
        local lever = workspace:FindFirstChild("CounterLever")
        if lever then click(lever:FindFirstChild("ClickDetector")) end
        local root = getRoot()
        if not root then return notify("No character") end
        teleport(CFrame.new(0, 100, 0)); task.wait(0.2); root.Anchored = true
        for i = 121, 1, -1 do
            notify("Waiting " .. i .. "s", 1)
            task.wait(1)
        end
        root.Anchored = false; task.wait(0.7)
        local ruins = workspace:FindFirstChild("Ruins")
        local elude = ruins and ruins:FindFirstChild("Elude")
        local glovePart = elude and elude:FindFirstChild("Glove")
        if glovePart then touch(glovePart) end
        local maze = workspace:FindFirstChild("Maze")
        if maze then
            for _, v in ipairs(maze:GetDescendants()) do
                if v:IsA("ClickDetector") then click(v) end
            end
        end
    end)

    addButton(Tab, "Get Chain (1000+ slaps)", function()
        if slaps() < 1000 then return notify("Need 1000 slaps") end
        pcall(TeleportService.Teleport, TeleportService, 9431156611)
    end)

    addButton(Tab, "Back to Slap Battles", function()
        pcall(TeleportService.Teleport, TeleportService, 6403373529)
    end)

    Tab:AddDropdown({Name = "Alchemist plushie", Default = "Teleport", Options = {"Click", "Teleport"},
        Callback = function(v)
            local obj = workspace:FindFirstChild("_ugcQuestObjectEludeHat")
            local handle = obj and obj:FindFirstChild("Handle")
            if not handle then return notify("Plushie missing") end
            local root = getRoot()
            if root and root.Anchored then root.Anchored = false; task.wait(0.4) end
            teleport(handle.CFrame)
            if v == "Click" then
                task.wait(0.5)
                local cd = obj:FindFirstChild("ClickDetector")
                if cd then click(cd) end
            end
        end})

    Tab:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Speed",
        Callback = function(v) S.FlySpeed = v end})
    Tab:AddToggle({Name = "Fly", Default = false, Callback = function(v)
        if v then if not startFly() then notify("No character") end else stopFly() end
    end})

elseif game.PlaceId == 13833961666 then
    buildVoidPart(Vector3.new(-36, -3, 16), Vector3.new(2000, 1, 2000))
    local Window = newWindow("Bob boss")
    local Tab = Window:MakeTab({Name = "Combat", Icon = "rbxassetid://7733674079", PremiumOnly = false})
    local TabAnti = Window:MakeTab({Name = "Anti", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)

    Tab:AddToggle({Name = "Damage boss", Default = false, Callback = function(v)
        S.Farm.Boss = v
        if v then task.spawn(function()
            while S.Farm.Boss do
                local boss = workspace:FindFirstChild("bobBoss")
                local ev = boss and boss:FindFirstChild("DamageEvent")
                if ev then ev:FireServer() end
                task.wait(0.1)
            end
        end) end
    end})

    Tab:AddToggle({Name = "Auto spawn rob", Default = false, Callback = function(v)
        S.Farm.Rob = v
        if v then task.spawn(function()
            while S.Farm.Rob do fire("rob"); task.wait(15) end
        end) end
    end})

    Tab:AddDropdown({Name = "Bob clone slap remote", Default = "Killstreak",
        Options = {"Killstreak", "Reaper", "God's Hand", "Tycoon"},
        Callback = function(v) S.BobRemote = v end})
    addButton(Tab, "Slap all Bob clones", function()
        local remote = ({Killstreak = "KSHit", Reaper = "ReaperHit", ["God's Hand"] = "Godshand", Tycoon = "GeneralHit"})[S.BobRemote or "Killstreak"]
        for _, v in ipairs(workspace:GetDescendants()) do
            if v.Name == "BobClone" then
                local hrp = v:FindFirstChild("HumanoidRootPart")
                if hrp and remote then fire(remote, hrp) end
            end
        end
    end})

    addButton(Tab, "Anti VFX toggle", function()
        local ps = LP:FindFirstChild("PlayerScripts")
        local vfx = ps and ps:FindFirstChild("VFXListener")
        if vfx then vfx.Parent = RS else
            local stored = RS:FindFirstChild("VFXListener")
            if stored then stored.Parent = ps end
        end
    end})

    TabAnti:AddToggle({Name = "Anti ring", Default = false, Callback = function(v)
        S.Farm.Ring = v
        if v then task.spawn(function()
            while S.Farm.Ring do
                local ring = workspace:FindFirstChild("Ring")
                if ring then pcall(function() ring:Destroy() end) end
                task.wait(0.1)
            end
        end) end
    end})
    TabAnti:AddToggle({Name = "Anti void damage", Default = false, Callback = function(v)
        local vp = workspace:FindFirstChild("VoidPart")
        if vp then vp.CanCollide = v; vp.Transparency = v and 0.5 or 1 end
    end})
    addAnti(TabAnti, "Anti ragdoll", "Ragdoll")

elseif game.PlaceId == 9431156611 then
    installBypass({
        [RS:FindFirstChild("Events") and RS.Events:FindFirstChild("Ban")] = true,
        [RS:FindFirstChild("Events") and RS.Events:FindFirstChild("AdminGUI")] = true,
        [RS:FindFirstChild("Events") and RS.Events:FindFirstChild("WS")] = true,
        [RS:FindFirstChild("Events") and RS.Events:FindFirstChild("WS2")] = true,
    })
    local antiLava = workspace:FindFirstChild("AntiLava")
    if not antiLava then
        antiLava = newPart({Name = "AntiLava", Anchored = true, CanCollide = false, Transparency = 1,
            Size = Vector3.new(150, 30, 150), Position = Vector3.new(-238, -43, 401)}, workspace)
        newPart({Name = "AntiAcid", Anchored = true, CanCollide = false, Transparency = 1,
            Size = Vector3.new(155, 35, 144), Position = Vector3.new(-70, -20, -725)}, antiLava)
    end

    local Window = newWindow("Bus / lab")
    local Tab = Window:MakeTab({Name = "Combat", Icon = "rbxassetid://7733674079", PremiumOnly = false})
    local TabAnti = Window:MakeTab({Name = "Anti", Icon = "rbxassetid://7734056608", PremiumOnly = false})
    local TabMisc = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    local TabLocal = Window:MakeTab({Name = "Local", Icon = "rbxassetid://4335489011", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)

    Tab:AddSlider({Name = "Slap aura reach", Min = 5, Max = 50, Default = 25, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Studs",
        Callback = function(v) S.AuraReach = v end})
    Tab:AddToggle({Name = "Slap aura", Default = false, Callback = function(v)
        S.Farm.Aura = v
        if v then task.spawn(function()
            while S.Farm.Aura do
                local root = getRoot()
                local c = getChar()
                local match = c and c:FindFirstChild("inMatch")
                if root and match and match.Value then
                    for _, p in ipairs(Players:GetPlayers()) do
                        local pc = p.Character
                        local hrp = pc and pc:FindFirstChild("HumanoidRootPart")
                        if p ~= LP and hrp and not pc:FindFirstChild("Dead") and (root.Position - hrp.Position).Magnitude <= (S.AuraReach or 25) then
                            fire("Events", nil)
                            local ev = RS:FindFirstChild("Events")
                            local slapRemote = ev and ev:FindFirstChild("Slap")
                            if slapRemote then slapRemote:FireServer(hrp) end
                        end
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    addButton(Tab, "Leave bus early", function()
        local ev = RS:FindFirstChild("Events")
        local jump = ev and ev:FindFirstChild("BusJumping")
        if jump then jump:FireServer() end
        for _ = 1, 40 do
            local gui = LP:FindFirstChild("PlayerGui")
            local promptGui = gui and gui:FindFirstChild("JumpPrompt")
            if promptGui then promptGui:Destroy(); break end
            task.wait(0.1)
        end
    end)

    Tab:AddToggle({Name = "Auto collect items", Default = false, Callback = function(v)
        S.Farm.Items = v
        if v then task.spawn(function()
            while S.Farm.Items do
                local c = getChar()
                local h = getHum()
                local match = c and c:FindFirstChild("inMatch")
                local items = workspace:FindFirstChild("Items")
                if h and match and match.Value and items then
                    for _, item in ipairs(items:GetChildren()) do
                        local handle = item:FindFirstChild("Handle")
                        if item:IsA("Tool") and handle then
                            pcall(function() handle.Anchored = false; handle.CFrame = h.RootPart.CFrame end)
                            pcall(function() h:EquipTool(item) end)
                            pcall(function() h:UnequipTools() end)
                        end
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    addButton(Tab, "Use power items", function()
        local bp = LP:FindFirstChild("Backpack")
        local h = getHum()
        if not bp or not h then return end
        local names = {
            ["Bull's essence"] = true, ["Potion of Strength"] = true, ["Boba"] = true,
            ["Speed Potion"] = true, ["Frog Potion"] = true, ["Strength Brew"] = true,
            ["Frog Brew"] = true, ["Speed Brew"] = true,
        }
        for _, v in ipairs(bp:GetChildren()) do
            if names[v.Name] then
                pcall(function() h:EquipTool(v); v:Activate() end)
            end
        end
    end)

    addButton(Tab, "Bomb the bus", function()
        local c = getChar()
        local bp = LP:FindFirstChild("Backpack")
        local h = getHum()
        local match = c and c:FindFirstChild("inMatch")
        if not (match and match.Value) then return notify("Bus not started") end
        if not bp or not h then return end
        for _, v in ipairs(bp:GetChildren()) do
            if v.Name == "Bomb" then pcall(function() h:EquipTool(v); v:Activate() end) end
        end
    end})

    addButton(Tab, "Get lab code", function()
        local map = workspace:FindFirstChild("Map")
        local brick = map and map:FindFirstChild("CodeBrick")
        local gui = brick and brick:FindFirstChild("SurfaceGui")
        if not gui then return notify("No code brick") end
        local tpl = gui:FindFirstChild("IMGTemplate")
        if tpl then
            for _, n in ipairs({"1st", "2nd", "3rd", "4th"}) do tpl.Name = n; task.wait() end
        end
        local lookup = {
            [9648769161]="4",[9648765536]="2",[9648762863]="3",[9648759883]="9",[9648755440]="8",
            [9648752438]="2",[9648749145]="8",[9648745618]="3",[9648742013]="7",[9648738553]="8",
            [9648734698]="2",[9648730082]="6",[9648723237]="3",[9648718450]="6",[9648715920]="6",
            [9648712563]="2",
        }
        local code = ""
        for _, slot in ipairs({"1st", "2nd", "3rd", "4th"}) do
            for _, img in ipairs(gui:GetChildren()) do
                if img.Name == slot then
                    local id = tonumber((tostring(img.Image):gsub("%D", "")))
                    code ..= lookup[id] or "?"
                end
            end
        end
        notify("Lab code: " .. code)
        local office = map and map:FindFirstChild("OriginOffice")
        local door = office and office:FindFirstChild("Door")
        local pad = door and door:FindFirstChild("Keypad")
        local buttons = pad and pad:FindFirstChild("Buttons")
        if buttons then
            local reset = buttons:FindFirstChild("Reset")
            if reset then click(reset:FindFirstChild("ClickDetector")) end
            for i = 1, #code do
                local btn = buttons:FindFirstChild(code:sub(i, i))
                if btn then click(btn:FindFirstChild("ClickDetector")) end
                task.wait(0.25)
            end
            local enter = buttons:FindFirstChild("Enter")
            if enter then click(enter:FindFirstChild("ClickDetector")) end
        end
    end)

    TabAnti:AddToggle({Name = "All anti", Default = false, Callback = function(v)
        for key in pairs(ANTI_STEPS) do setAnti(key, v) end
    end})
    for _, entry in ipairs({
        {"Anti ice", "Ice"}, {"Anti lava / acid", "Lava"}, {"Anti record", "Record"},
        {"Anti ragdoll", "Ragdoll"}, {"Anti zone", "Zone"},
    }) do addAnti(TabAnti, entry[1], entry[2]) end

    ANTI_STEPS.Lava = function(on)
        local antiL = workspace:FindFirstChild("AntiLava")
        if antiL then antiL.CanCollide = on; local acid = antiL:FindFirstChild("AntiAcid"); if acid then acid.CanCollide = on end end
    end
    ANTI_STEPS.Zone = function(on)
        local c = getChar()
        local zone = c and c:FindFirstChild("inZone")
        if zone and on and zone.Value then zone.Value = false end
    end

    addButton(TabAnti, "Remove lava / acid parts", function()
        for _, v in ipairs(workspace:GetDescendants()) do
            if v.Name == "Lava" or v.Name == "Acid" then pcall(function() v:Destroy() end) end
        end
    end)

    TabMisc:AddToggle({Name = "Free emotes (chat /e name)", Default = false, Callback = function(v)
        if not v then return end
        local pack = RS:FindFirstChild("AnimationPack")
        local h = getHum()
        if not pack or not h then return notify("No animation pack") end
        local names = {"Floss","Groove","Headless","Helicopter","Kick","L","Laugh","Parker","Spasm","Thriller"}
        local tracks = {}
        local function loadAll()
            for _, n in ipairs(names) do
                local anim = pack:FindFirstChild(n)
                if anim then tracks[n:lower()] = safe(function() return h:LoadAnimation(anim) end) end
            end
        end
        loadAll()
        LP.Chatted:Connect(function(msg)
            if not getChar() then return end
            loadAll()
            local key = msg:lower():gsub("^/e%s+", "")
            local track = tracks[key]
            if track then pcall(function() track:Play() end) end
        end)
        notify("Emotes armed")
    end})

    TabMisc:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Speed",
        Callback = function(v) S.FlySpeed = v end})
    TabMisc:AddToggle({Name = "Fly", Default = false, Callback = function(v)
        if v then if not startFly() then notify("No character") end else stopFly() end
    end})

    TabLocal:AddSlider({Name = "WalkSpeed", Min = 16, Max = 1000, Default = 16, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "WS",
        Callback = function(v) S.Walkspeed = v; local h = getHum(); if h then h.WalkSpeed = v end end})
    TabLocal:AddSlider({Name = "JumpPower", Min = 50, Max = 1000, Default = 50, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "JP",
        Callback = function(v) S.Jumppower = v; local h = getHum(); if h then h.JumpPower = v end end})

elseif game.PlaceId == 14422118326 then
    local Window = newWindow("Dungeon")
    local Tab = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)

    Tab:AddToggle({Name = "Anti null", Default = false, Callback = function(v)
        S.Farm.NullMobs = v
        if v then task.spawn(function()
            while S.Farm.NullMobs do
                local mobs = workspace:FindFirstChild("Mobs")
                if mobs then
                    for _, v2 in ipairs(mobs:GetChildren()) do
                        if v2.Name == "Imp" then
                            local body = v2:FindFirstChild("Body")
                            if body then fire("b", body) end
                        end
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    Tab:AddToggle({Name = "Tool script refresher (cooldown)", Default = false, Callback = function(v)
        S.Farm.Refresh = v
        if v then task.spawn(function()
            while S.Farm.Refresh do
                local c = getChar()
                local bp = LP:FindFirstChild("Backpack")
                local tool = c and c:FindFirstChildOfClass("Tool")
                if not tool and bp then tool = bp:FindFirstChildOfClass("Tool") end
                local scriptInst = tool and tool:FindFirstChildOfClass("LocalScript")
                if scriptInst then
                    local clone = safe(function() return scriptInst:Clone() end)
                    if clone then
                        pcall(function() scriptInst:Destroy() end)
                        clone.Enabled = true
                        clone.Parent = tool
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    Tab:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Speed",
        Callback = function(v) S.FlySpeed = v end})
    Tab:AddToggle({Name = "Fly", Default = false, Callback = function(v)
        if v then if not startFly() then notify("No character") end else stopFly() end
    end})

    Tab:AddDropdown({Name = "Rob plushie", Default = "Teleport", Options = {"Click", "Teleport"},
        Callback = function(v)
            local obj = workspace:FindFirstChild("_ugcQuestObjectBobPlushie")
            local handle = obj and obj:FindFirstChild("Handle")
            if not handle then return notify("Plushie missing") end
            teleport(handle.CFrame)
            if v == "Click" then
                task.wait(0.5)
                local cd = obj:FindFirstChild("ClickDetector")
                if cd then click(cd) end
            end
        end})

elseif game.PlaceId == 15507333474 then
    local anti = workspace:FindFirstChild("AntiVoid")
    if not anti then
        newPart({Name = "AntiVoid", Anchored = true, CanCollide = false, Transparency = 1,
            Size = Vector3.new(2000, 1, 2000), Position = Vector3.new(286, 71, -153)}, workspace)
    end
    local Window = newWindow("Thorns")
    local Tab = Window:MakeTab({Name = "Combat", Icon = "rbxassetid://7733674079", PremiumOnly = false})
    local TabMisc = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)

    Tab:AddSlider({Name = "Slap aura reach", Min = 0, Max = 50, Default = 20, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Studs",
        Callback = function(v) S.AuraReach = v end})
    Tab:AddToggle({Name = "Slap aura", Default = false, Callback = function(v)
        S.Farm.Aura = v
        if v then task.spawn(function()
            while S.Farm.Aura do
                local root = getRoot()
                if root then
                    for _, p in ipairs(Players:GetPlayers()) do
                        local c = p.Character
                        local hrp = c and c:FindFirstChild("HumanoidRootPart")
                        if p ~= LP and hrp and not ragdolled() and (root.Position - hrp.Position).Magnitude <= (S.AuraReach or 20) then
                            fire("GeneralHit", hrp, true)
                        end
                    end
                end
                task.wait(0.7)
            end
        end) end
    end})

    Tab:AddSlider({Name = "Hitbox reach", Min = 2, Max = 30, Default = 20, Increment = 1,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Studs",
        Callback = function(v) S.HitboxReach = v end})
    Tab:AddToggle({Name = "Hitbox expander", Default = false, Callback = function(v)
        S.Farm.Hitbox = v
        if v then task.spawn(function()
            while S.Farm.Hitbox do
                for _, p in ipairs(Players:GetPlayers()) do
                    local c = p.Character
                    local hrp = c and c:FindFirstChild("HumanoidRootPart")
                    if p ~= LP and hrp then
                        local r = S.HitboxReach or 20
                        hrp.Size = Vector3.new(r, r, r); hrp.Transparency = 0.75
                    end
                end
                task.wait(0.2)
            end
        end) end
    end})

    TabMisc:AddToggle({Name = "Anti thorn", Default = false, Callback = function(v)
        local part = workspace:FindFirstChild("AntiVoid")
        if part then part.CanCollide = v; part.Transparency = v and 0.5 or 1 end
    end})
    TabMisc:AddToggle({Name = "Teleport flag", Default = false, Callback = function(v)
        S.Farm.Flag = v
        if v then task.spawn(function()
            while S.Farm.Flag do
                for _, p in ipairs(workspace:GetChildren()) do
                    if p.Name == "Part" and p:FindFirstChild("TouchInterest") then
                        teleport(p.CFrame * CFrame.new(0, -6, 0))
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})
    TabMisc:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Speed",
        Callback = function(v) S.FlySpeed = v end})
    TabMisc:AddToggle({Name = "Fly", Default = false, Callback = function(v)
        if v then if not startFly() then notify("No character") end else stopFly() end
    end})

elseif game.PlaceId == 16034567693 then
    local Window = newWindow("Admin glove")
    local Tab = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)
    addButton(Tab, "Teleport to final room", function()
        teleport(CFrame.new(502, 76, 59))
        task.wait(4)
        if type(getconnections) == "function" then
            for _, c in ipairs(safe(function() return getconnections(LP.Idled) end) or {}) do
                pcall(function() c:Disable() end)
            end
            notify("Anti-AFK enabled — wait out the hour")
        end
    end})

elseif game.PlaceId == 17290438723 then
    local Window = newWindow("Frostbite")
    local Tab = Window:MakeTab({Name = "Main", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)
    addButton(Tab, "Get badge", function()
        teleport(CFrame.new(-554, 177, 56))
        task.wait(0.7)
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("ProximityPrompt") then prompt(v) end
        end
        task.wait(1.5)
        pcall(TeleportService.Teleport, TeleportService, 6403373529)
    end)

elseif game.PlaceId == 18550498098 then
    local vp = workspace:FindFirstChild("VoidPart")
    if not vp then
        vp = newPart({Name = "VoidPart", Anchored = true, CanCollide = false, Transparency = 1,
            Size = Vector3.new(2048, 11, 2048), Position = Vector3.new(538, 55, -231)}, workspace)
        newPart({Name = "Safe", Anchored = true, CanCollide = true, Transparency = 0.5,
            Size = Vector3.new(2000, 10, 2000), Position = Vector3.new(595, 120, -330)}, vp)
    end
    local Window = newWindow("Lantern")
    local Tab = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    local TabAnti = Window:MakeTab({Name = "Anti", Icon = "rbxassetid://7734056608", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)

    addButton(Tab, "Enter dungeon (1 HP)", function()
        teleport(CFrame.new(3258, -68, 823)); task.wait(2.8)
        local cube = workspace:FindFirstChild("the cube of life")
        local part = cube and cube:FindFirstChild("Part")
        if part then teleport(part.CFrame) end
        task.wait(0.5)
        local heart = workspace:FindFirstChild("Big Heart")
        if heart then teleport(heart.CFrame) end
        task.wait(1)
        local shack = workspace:FindFirstChild("ShackLever")
        local base = shack and shack:FindFirstChild("Base")
        if base then teleport(base.CFrame) end
        task.wait(0.5)
        for _, v in ipairs(workspace:GetDescendants()) do
            if v.Name == "ShackLever" then
                local cd = v:FindFirstChild("ClickDetector")
                if cd then click(cd) end
            end
        end
    end)

    addButton(Tab, "Enter dungeon", function()
        teleport(CFrame.new(3258, -68, 823)); task.wait(2)
        for _, v in ipairs(workspace:GetDescendants()) do
            if v.Name == "ShackLever" then
                local cd = v:FindFirstChild("ClickDetector")
                if cd then click(cd) end
            end
        end
    end)

    local function lanternHit(targetName, childName)
        S.Farm.Lantern = true
        task.spawn(function()
            while S.Farm.Lantern do
                local target = workspace:FindFirstChild(targetName)
                local hitPart = target and target:FindFirstChild(childName)
                local bp = LP:FindFirstChild("Backpack")
                local c = getChar()
                if hitPart and c then
                    local lantern = c:FindFirstChild("Lantern") or (bp and bp:FindFirstChild("Lantern"))
                    if lantern then
                        if lantern.Parent ~= c then lantern.Parent = c end
                        pcall(function() lantern:Activate() end)
                        local net = lantern:FindFirstChild("Network")
                        if net then net:FireServer("Hit", hitPart) end
                    end
                end
                task.wait(0.1)
            end
        end)
    end

    Tab:AddToggle({Name = "Fight Trask", Default = false, Callback = function(v)
        if v then lanternHit("TrackGloveMissile", nil)
        else S.Farm.Lantern = false end
    end})
    Tab:AddToggle({Name = "Fight guide NPC", Default = false, Callback = function(v)
        if v then lanternHit("GuideNPC", "HumanoidRootPart")
        else S.Farm.Lantern = false end
    end})
    Tab:AddToggle({Name = "Fight replica NPC", Default = false, Callback = function(v)
        if v then lanternHit("ReplicaNPC", "HumanoidRootPart")
        else S.Farm.Lantern = false end
    end})
    Tab:AddToggle({Name = "Fight golem", Default = false, Callback = function(v)
        if v then lanternHit("golem", "Hitbox")
        else S.Farm.Lantern = false end
    end})
    addButton(Tab, "Fight potato lord", function()
        local target = workspace:FindFirstChild("PotatoLord")
        local hrp = target and target:FindFirstChild("HumanoidRootPart")
        local c = getChar()
        local bp = LP:FindFirstChild("Backpack")
        local lantern = c and (c:FindFirstChild("Lantern") or (bp and bp:FindFirstChild("Lantern")))
        if not hrp or not lantern or not c then return notify("Missing lantern or boss") end
        if lantern.Parent ~= c then lantern.Parent = c end
        pcall(function() lantern:Activate() end)
        local net = lantern:FindFirstChild("Network")
        if net then net:FireServer("Hit", hrp) end
    end)
    addButton(Tab, "Lever start", function()
        for _, v in ipairs(workspace:GetDescendants()) do
            if v.Name == "Gate1Lever" then
                local cd = v:FindFirstChild("ClickDetector")
                if cd then click(cd) end
            end
        end
    end})
    addButton(Tab, "Teleport safe", function()
        local part = workspace:FindFirstChild("VoidPart")
        local safe = part and part:FindFirstChild("Safe")
        if safe then teleport(safe.CFrame * CFrame.new(0, 25, 0)) end
    end)
    addButton(Tab, "Teleport fight area", function()
        local part = workspace:FindFirstChild("VoidPart")
        local safe = part and part:FindFirstChild("Safe")
        if safe then teleport(safe.CFrame * CFrame.new(0, -40, 0)) end
    end)

    TabAnti:AddToggle({Name = "Anti void", Default = false, Callback = function(v)
        local part = workspace:FindFirstChild("VoidPart")
        if part then part.CanCollide = v; part.Transparency = v and 0.5 or 1 end
    end})
    TabAnti:AddToggle({Name = "Anti wall", Default = false, Callback = function(v)
        S.Farm.Wall = v
        if v then task.spawn(function()
            while S.Farm.Wall do
                local w = workspace:FindFirstChild("PusherWall")
                if w then w.CanCollide = false end
                task.wait(0.1)
            end
        end) end
    end})

    Tab:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
        Color = Color3.fromRGB(255, 255, 255), ValueName = "Speed",
        Callback = function(v) S.FlySpeed = v end})
    Tab:AddToggle({Name = "Fly", Default = false, Callback = function(v)
        if v then if not startFly() then notify("No character") end else stopFly() end
    end})

elseif game.PlaceId == 18698003301 then
    local Window = newWindow("Volleyball")
    local Tab = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://4370318685", PremiumOnly = false})
    Tab:AddLabel("Original script by Giangplay — revived by " .. CFG.Name)

    local function remotes()
        local r = RS:FindFirstChild("remotes")
        return r
    end

    Tab:AddToggle({Name = "Auto slap player", Default = false, Callback = function(v)
        S.Farm.Volley = v
        if v then task.spawn(function()
            while S.Farm.Volley do
                local rem = remotes()
                local slapRemote = rem and rem:FindFirstChild("Slap")
                local cam = workspace.CurrentCamera
                if slapRemote and cam then
                    for _, p in ipairs(Players:GetPlayers()) do
                        local c = p.Character
                        local hrp = c and c:FindFirstChild("HumanoidRootPart")
                        if p ~= LP and hrp then
                            slapRemote:FireServer(hrp, Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z).Unit * 0.2)
                        end
                    end
                end
                task.wait(0.1)
            end
        end) end
    end})

    Tab:AddToggle({Name = "Auto slap ball", Default = false, Callback = function(v)
        S.Farm.Ball = v
        if v then task.spawn(function()
            while S.Farm.Ball do
                local rem = remotes()
                local slapRemote = rem and rem:FindFirstChild("Slap")
                local map = workspace:FindFirstChild("Map")
                local balls = map and map:FindFirstChild("Balls")
                local ball = balls and balls:FindFirstChild("ball")
                local cam = workspace.CurrentCamera
                if slapRemote and ball and cam then
                    slapRemote:FireServer(ball, Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z).Unit * 0.2)
                end
                task.wait(0.1)
            end
        end) end
    end})

    Tab:AddToggle({Name = "Watch ball", Default = false, Callback = function(v)
        S.Farm.Watch = v
        if v then task.spawn(function()
            while S.Farm.Watch do
                local cam = workspace.CurrentCamera
                local map = workspace:FindFirstChild("Map")
                local balls = map and map:FindFirstChild("Balls")
                local ball = balls and balls:FindFirstChild("ball")
                local hum = getHum()
                if cam then
                    if ball then cam.CameraSubject = ball
                    elseif hum then cam.CameraSubject = hum end
                end
                task.wait(0.2)
            end
        end) end
    end})
end

--=====================================================================
-- 14. STARTUP
--=====================================================================
installBypass(installBypass.installed and {} or {
    [RS:FindFirstChild("Ban")] = true,
})
notify("Loaded. Original by Giangplay.")
task.spawn(function()
    local ok, err = pcall(function()
        -- global safety net: recover from resets
        LP.CharacterAdded:Connect(function()
            task.wait(1)
            stopFly()
            if S.Anti.Void then safe(antiVoid, true) end
            if S.KeepWs then
                local h = getHum(); if h and S.Walkspeed then h.WalkSpeed = S.Walkspeed end
            end
        end)
        if LP.Character then
            local h = getHum()
            if h and S.Walkspeed then h.WalkSpeed = S.Walkspeed end
        end
    end)
    if not ok then notify("Startup warning: " .. tostring(err)) end
end)
