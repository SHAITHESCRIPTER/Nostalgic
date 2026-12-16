--[[=====================================================================
    Nostalgic Svclutcher Hub  |  Slap Battles  |  lightweight build
    Original script, concept and UI layout: Giangplay
      https://github.com/Giangplay/Slap_Battles
=====================================================================]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players      = game:GetService("Players")
local RS           = game:GetService("ReplicatedStorage")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local StarterGui   = game:GetService("StarterGui")
local Teleport     = game:GetService("TeleportService")
local BadgeService = game:GetService("BadgeService")
local HttpService  = game:GetService("HttpService")

local LP = Players.LocalPlayer
if not LP then repeat task.wait() until Players.LocalPlayer; LP = Players.LocalPlayer end

local ENV = (type(getgenv) == "function" and getgenv()) or _G
local S = ENV.NSV or {}
ENV.NSV = S
S.Farm = S.Farm or {}
S.Anti = S.Anti or {}
S.FlySpeed = S.FlySpeed or 100

local CFG = {
    Name = "Nostalgic Svclutcher Hub",
    Icon = "rbxassetid://7733658504",
    Lib  = "https://raw.githubusercontent.com/Giangplay/Script/main/Orion_Library_PE_V2.lua",
}

local OrionLib

--=========================================================================
-- HELPERS
--=========================================================================
local function safe(fn, ...)
    local ok, res = pcall(fn, ...)
    return ok and res or nil
end

local function notify(text, dur)
    text = tostring(text)
    pcall(StarterGui.SetCore, StarterGui, "SendNotification", {
        Title = CFG.Name, Text = text, Icon = CFG.Icon, Duration = dur or 4,
    })
    if type(OrionLib) == "table" and OrionLib.MakeNotification then
        pcall(OrionLib.MakeNotification, OrionLib, {Name = CFG.Name, Content = text, Image = CFG.Icon, Time = dur or 4})
    end
end

local function getChar()
    local c = LP.Character
    if c and c.Parent and c:FindFirstChildOfClass("Humanoid") then return c end
end
local function getHum()  local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c = getChar(); return c and c:FindFirstChild("HumanoidRootPart") end
local function alive()   local h = getHum(); return h ~= nil and h.Health > 0 end
local function inArena() local c = getChar(); return c ~= nil and c:FindFirstChild("entered") ~= nil end
local function ragdolled() local c = getChar(); local r = c and c:FindFirstChild("Ragdolled"); return r and r.Value or false end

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

local function getRemote(name)
    local inst = RS:FindFirstChild(name)
    if inst then return inst end
    return safe(function() return RS:WaitForChild(name, 4) end)
end

local MISSING = {}
local function markMissing(name, why)
    if MISSING[name] then return end
    MISSING[name] = true
    warn(("[NSV] %s %s"):format(tostring(name), why))
end

local function fire(name, ...)
    local r = getRemote(name)
    if not r then markMissing(name, "missing") return nil end
    if not r:IsA("RemoteEvent") then markMissing(name, "is " .. r.ClassName) return nil end
    local ok, err = pcall(r.FireServer, r, ...)
    if not ok then warn(("[NSV] fire %s failed: %s"):format(name, tostring(err))) end
    return ok
end

local function invoke(name, ...)
    local r = getRemote(name)
    if not r then markMissing(name, "missing") return nil end
    if not r:IsA("RemoteFunction") then markMissing(name, "is " .. r.ClassName) return nil end
    local ok, res = pcall(r.InvokeServer, r, ...)
    return ok and res or nil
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

local function teleport(cf)
    local root = getRoot()
    if root and cf then pcall(function() root.CFrame = cf end) end
end

local function safeBoxCF()
    local p = workspace:FindFirstChild("SafeBox")
    return p and p.CFrame * CFrame.new(0, 5, 0)
end

local function pickPlayer()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        local c = p.Character
        if p ~= LP and c and c:FindFirstChild("HumanoidRootPart") and c:FindFirstChild("entered") and not c:FindFirstChild("rock") then
            list[#list + 1] = p
        end
    end
    if #list == 0 then return nil end
    return list[math.random(1, #list)]
end

local function serverHop()
    local ok, body = pcall(function()
        return game:HttpGetAsync(("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId))
    end)
    if not ok or not body then return notify("Serverhop request failed") end
    local ok2, data = pcall(HttpService.JSONDecode, HttpService, body)
    if not ok2 or type(data) ~= "table" then return notify("Bad server list") end
    for _, srv in ipairs(data.data or {}) do
        if srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 0) then
            return pcall(Teleport.TeleportToPlaceInstance, Teleport, game.PlaceId, srv.id)
        end
    end
    notify("No open server")
end

--=========================================================================
-- BYPASS
--=========================================================================
local function bypassList(...)
    local t = {}
    for i = 1, select("#", ...) do
        local inst = select(i, ...)
        if inst then t[inst] = true end
    end
    return t
end

if type(hookmetamethod) == "function" then
    pcall(function()
        local names = bypassList(
            RS:FindFirstChild("Ban"),
            RS:FindFirstChild("AdminGUI"),
            RS:FindFirstChild("WalkSpeedChanged")
        )
        local original
        original = hookmetamethod(game, "__namecall", function(self, ...)
            local m = (type(getnamecallmethod) == "function" and getnamecallmethod()) or ""
            if m == "FireServer" and names[self] then return end
            return original(self, ...)
        end)
    end)
end

--=========================================================================
-- HIT REMOTE MAP
--=========================================================================
local HIT = {}
for g in ([[T H I C K,Squid,Gummy,RNG,Tycoon,Charge,Baller,Tableflip,Booster,Shield,Track,Goofy,Confusion,Elude,Glitch,Snowball,fish,Killerfish,🗿,Obby,Voodoo,Leash,Flamarang,Berserk,Quake,Rattlebones,Chain,Ping Pong,Whirlwind,Slicer,Counter,Hammer,Excavator,Home Run,Psycho,Kraken,Gravity,Lure,Jebaited,Meteor,Tinkerer,Guardian Angel,Sun,Necromancer,Zombie,Dual,Alchemist,Parry,Druid,Oven,Jester,Ferryman,Scythe,Blackhole,Santa,Grapple,Iceskate,Pan,Blasphemy,Blink,Ultra Instinct,Admin,Prop,Joust,Slapstick,Firework,Run,Beatdown,L.O.L.B.O.M.B,Glovel,Chicken,Divebomb,Lamp,Pocket,BONK,Knockoff,Divert,Frostbite,Sbeve,Plank,Golem,Spoonful,Grab,the schlop,UFO,el gato,Siphon,Hive,Wrench,Hunter,Relude,Avatar,Demolition,Shotgun,Beachball]]):gmatch("[^,]+") do
    HIT[g] = "GeneralHit"
end
for entry in ([[Default|b;Extended|b;ZZZZZZZ|ZZZZZZZHit;Brick|BrickHit;Snow|SnowHit;Pull|PullHit;Flash|FlashHit;Spring|springhit;Swapper|HitSwapper;Bull|BullHit;Dice|DiceHit;Ghost|GhostHit;Thanos|ThanosHit;Stun|HtStun;Za Hando|zhramt;Fort|Fort;Magnet|MagnetHIT;Pusher|PusherHit;Anchor|hitAnchor;Space|HtSpace;Boomerang|BoomerangH;Speedrun|Speedrunhit;Mail|MailHit;Golden|GoldenHit;MR|MisterHit;Reaper|ReaperHit;Replica|ReplicaHit;Defense|DefenseHit;Killstreak|KSHit;Reverse|ReverseHit;Shukuchi|ShukuchiHit;Duelist|DuelistHit;woah|woahHit;Ice|IceHit;Adios|hitAdios;Blocked|BlockedHit;Engineer|engiehit;Rocky|RockyHit;Conveyor|ConvHit;STOP|STOP;Phantom|PhantomHit;Wormhole|WormHit;Acrobat|AcHit;Plague|PlagueHit;[REDACTED]|ReHit;bus|hitbus;Phase|PhaseH;Warp|WarpHt;Bomb|BombHit;Bubble|BubbleHit;Jet|JetHit;Shard|ShardHIT;potato|potatohit;CULT|CULTHit;bob|bobhit;Buddies|buddiesHIT;Spy|SpyHit;Detonator|DetonatorHit;Rage|GRRRR;Trap|traphi;Orbit|Orbihit;Hybrid|HybridCLAP;Slapple|SlappleHit;Disarm|DisarmH;Dominance|DominanceHit;Link|LinkHit;Rojo|RojoHit;rob|robhit;Rhythm|rhythmhit;Nightmare|nightmarehit;Hitman|HitmanHit;Thor|ThorHit;Retro|RetroHit;Cloud|CloudHit;Null|NullHit;spin|spinhit;Kinetic|HtStun;Recall|HtStun;Balloony|HtStun;Sparky|HtStun;Boogie|HtStun;Coil|HtStun;Diamond|DiamondHit;Megarock|DiamondHit;Moon|CelestialHit;Jupiter|CelestialHit;Mitten|MittenHit;Hallow Jack|HallowHIT;OVERKILL|Overkillhit;The Flex|FlexHit;Custom|CustomHit;God's Hand|Godshand;Error|Errorhit]]):gmatch("[^;]+") do
    local g, r = entry:match("^(.-)|(.+)$")
    if g and r then HIT[g] = r end
end

local function slap(part, extra)
    local g = glove()
    local r = g and HIT[g]
    if part and r then fire(r, part, extra) end
end

--=========================================================================
-- MAP BUILDERS
--=========================================================================
local function newPart(props, parent)
    local p = Instance.new("Part")
    for k, v in pairs(props) do
        if k ~= "CFrame" and k ~= "Position" then pcall(function() p[k] = v end) end
    end
    if props.CFrame then p.CFrame = props.CFrame elseif props.Position then p.Position = props.Position end
    p.Parent = parent
    return p
end

local function buildMap()
    if not workspace:FindFirstChild("SafeBox") then
        newPart({Name = "SafeBox", Anchored = true, CanCollide = true, Transparency = 0.5,
            Size = Vector3.new(21, 5, 21), Position = Vector3.new(-5500, -5000, -5000)}, workspace)
    end
    if not workspace:FindFirstChild("Safespot") then
        newPart({Name = "Safespot", Anchored = true, CanCollide = true, Transparency = 0.5,
            Size = Vector3.new(500, 10, 500), Position = Vector3.new(10000, -50, 10000)}, workspace)
    end
    if not workspace:FindFirstChild("VoidPart") then
        newPart({Name = "VoidPart", Anchored = true, CanCollide = false, Transparency = 1,
            Material = Enum.Material.ForceField, Size = Vector3.new(2048, 1, 2048),
            Position = Vector3.new(-80.5, -10.005, -246.5)}, workspace)
    end
end
safe(buildMap)

--=========================================================================
-- FLY
--=========================================================================
local controlModule
local function moveVector()
    if not controlModule then
        controlModule = safe(function()
            local pm = LP.PlayerScripts:WaitForChild("PlayerModule", 4)
            return pm and require(pm:WaitForChild("ControlModule", 4))
        end)
    end
    local ok, v = pcall(function() return controlModule:GetMoveVector() end)
    return ok and v or Vector3.zero
end

local fly = {conn = nil}

local function stopFly()
    if fly.conn then pcall(function() fly.conn:Disconnect() end); fly.conn = nil end
    for _, o in ipairs({fly.lv, fly.ao, fly.att}) do
        if o then pcall(function() o:Destroy() end) end
    end
    fly.lv, fly.ao, fly.att = nil, nil, nil
    local h = getHum()
    if h then pcall(function() h.PlatformStand = false end) end
end

local function startFly()
    local root, hum = getRoot(), getHum()
    if not root or not hum then return false end
    stopFly()
    local att = Instance.new("Attachment"); att.Parent = root
    local lv = Instance.new("LinearVelocity")
    lv.Attachment0 = att
    lv.RelativeTo = Enum.ActuatorRelativeTo.World
    lv.MaxForce = math.huge
    lv.VectorVelocity = Vector3.zero
    lv.Parent = root
    local ao = Instance.new("AlignOrientation")
    ao.Attachment0 = att
    ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
    ao.MaxTorque = math.huge
    ao.Responsiveness = 200
    ao.Parent = root
    hum.PlatformStand = true
    fly.lv, fly.ao, fly.att = lv, ao, att
    fly.conn = RunService.Heartbeat:Connect(function()
        local cam = workspace.CurrentCamera
        local h = getHum()
        if not cam or not h or h.Health <= 0 then return end
        local mv = moveVector()
        lv.VectorVelocity = (cam.CFrame.LookVector * -mv.Z + cam.CFrame.RightVector * mv.X) * S.FlySpeed
        ao.CFrame = cam.CFrame
    end)
    return true
end

--=========================================================================
-- KEYPAD
--=========================================================================
local function keypadCode() return tostring((#Players:GetPlayers() * 25) + 1100 - 7) end

local function pressKey(digit, pause)
    local pad = workspace:FindFirstChild("Keypad")
    local buttons = pad and pad:FindFirstChild("Buttons")
    local btn = buttons and buttons:FindFirstChild(tostring(digit))
    local cd = btn and btn:FindFirstChild("ClickDetector")
    if cd then click(cd) end
    if pause then task.wait(pause) end
    return cd ~= nil
end

local function solveKeypad(code, doEnter)
    if not workspace:FindFirstChild("Keypad") then return notify("No keypad here") end
    local cam = workspace.CurrentCamera
    local buttons = workspace.Keypad:FindFirstChild("Buttons")
    if cam and buttons then cam.CameraSubject = buttons:FindFirstChild("Enter") or cam.CameraSubject end
    if buttons then
        local reset = buttons:FindFirstChild("Reset")
        if reset then click(reset:FindFirstChild("ClickDetector")) end
    end
    for i = 1, #code do pressKey(code:sub(i, i), 0.5) end
    if doEnter then
        task.wait(1)
        if buttons then
            local enter = buttons:FindFirstChild("Enter")
            if enter then click(enter:FindFirstChild("ClickDetector")) end
        end
    end
end

--=========================================================================
-- ABILITY SPAM
--=========================================================================
local ABILITY = {
    ["Fort"] = {r = "Fortlol", cd = 3.1},
    ["Home Run"] = {fn = function() fire("HomeRun", {start = true}); fire("HomeRun", {finished = true}) end, cd = 4.1},
    ["Reverse"] = {r = "ReverseAbility", cd = 5.7},
    ["Killstreak"] = {r = "KSABILI", cd = 6.9},
    ["bus"] = {r = "busmoment", cd = 5.1},
    ["Mitten"] = {r = "MittenA", cd = 5.1},
    ["Bomb"] = {fn = function() fire("BombThrow"); task.wait(2.5); fire("BombThrow") end, cd = 4.1},
    ["Replica"] = {r = "Duplicate", args = function() return true end, cd = 5.1},
    ["Baller"] = {r = "GeneralAbility", cd = 4.1},
    ["Glitch"] = {r = "GeneralAbility", cd = 5.34},
    ["Quake"] = {fn = function() fire("QuakeQuake", {start = true}); fire("QuakeQuake", {finished = true}) end, cd = 0.4},
    ["Za Hando"] = {r = "Erase", cd = 5.1},
    ["God's Hand"] = {fn = function() fire("TimestopJump"); fire("Timestopchoir"); fire("Timestop") end, cd = 50.1},
    ["STOP"] = {r = "STOP", args = function() return true end, cd = 4.1},
    ["Null"] = {r = "NullAbility", cd = 0.05},
    ["Swapper"] = {r = "SLOC", cd = 5.1},
    ["Gravity"] = {r = "GeneralAbility", cd = 0.2},
    ["Bubble"] = {r = "BubbleThrow", cd = 3.1},
    ["fish"] = {r = "GeneralAbility", cd = 3.05},
    ["Voodoo"] = {r = "GeneralAbility", cd = 6.27},
    ["Shard"] = {r = "Shards", cd = 4.1},
    ["Mail"] = {r = "MailSend", cd = 3.1},
    ["Detonator"] = {r = "Fart", cd = 0.2},
    ["Berserk"] = {fn = function() local c = getChar(); local b = c and c:FindFirstChild("Berserk"); if b then fire("BerserkCharge", b) end end, cd = 2.1},
    ["Rojo"] = {fn = function() local r = getRoot(); fire("RojoAbility", "Release", {r and r.CFrame or CFrame.new()}) end, cd = 0.2},
    ["[REDACTED]"] = {r = "Well", cd = 5.1},
    ["Duelist"] = {r = "DuelistAbility", cd = 5.1},
    ["Engineer"] = {r = "Sentry", cd = 5.1},
    ["Brick"] = {r = "lbrick", cd = 1.1},
    ["Trap"] = {r = "funnyhilariousbeartrap", cd = 3.1},
    ["woah"] = {r = "VineThud", cd = 5.1},
    ["Ping Pong"] = {r = "GeneralAbility", cd = 0.1},
    ["ZZZZZZZ"] = {r = "ZZZZZZZSleep", cd = 0.2},
    ["Adios"] = {r = "AdiosActivated", cd = 8.3},
    ["Phase"] = {r = "PhaseA", cd = 5.475},
    ["Hallow Jack"] = {r = "Hallow", cd = 3.1},
    ["Sparky"] = {fn = function() local c = getChar(); local s = c and c:FindFirstChild("Sparky"); if s then fire("Sparky", s) end end, cd = 0.2},
    ["Diamond"] = {r = "Rockmode", cd = 0.2},
    ["MEGAROCK"] = {r = "Rockmode", cd = 0.2},
    ["Thor"] = {fn = function() local r = getRoot(); if r then fire("ThorAbility", r.CFrame) end end, cd = 0.2},
    ["Sun"] = {r = "GeneralAbility", args = function() return "Cast" end, cd = 0.2},
    ["MR"] = {r = "Spherify", cd = 0.2},
    ["Blink"] = {r = "Blink", args = function() return "OutOfBody", {dir = Vector3.zero, ismoving = false, mousebehavior = Enum.MouseBehavior.Default} end, cd = 0.2},
    ["Stun"] = {fn = function() local c = getChar(); local s = c and c:FindFirstChild("Stun"); if s then fire("StunR", s) end end, cd = 10.1},
    ["Jet"] = {fn = function() local t = pickPlayer(); if t then fire("AirStrike", t.Character) end end, cd = 5.1},
    ["Guardian Angel"] = {fn = function() fire("GeneralAbility", LP) end, cd = 0.3},
    ["Shukuchi"] = {fn = function() local t = pickPlayer(); if t then fire("SM", t) end end, cd = 0.8},
    ["Siphon"] = {fn = function()
        local r, ev = getRoot(), RS:FindFirstChild("Events")
        local rem = ev and ev:FindFirstChild("Siphon")
        if r and rem then rem:FireServer({cf = r.CFrame}) end
    end, cd = 0.2},
    ["Excavator"] = {fn = function() invoke("Excavator"); fire("ExcavatorCancel") end, cd = 7.3},
    ["Kinetic"] = {fn = function()
        local origin = getRoot() and getRoot().CFrame
        local h = getHum()
        if h then pcall(function() h:UnequipTools() end) end
        for _ = 1, 100 do fire("SelfKnockback", {Force = 0, Direction = Vector3.new(0, 0.01, 0)}); task.wait(0.05) end
        task.wait(2)
        teleport(origin)
        local c = getChar()
        local tool = c and c:FindFirstChild("Kinetic")
        if h and tool then pcall(function() h:EquipTool(tool) end) end
        if c and c:FindFirstChild("Kinetic") and origin then fire("KineticExpl", c.Kinetic, origin.Position) end
        if h then pcall(function() h:UnequipTools() end) end
    end, cd = 2.2},
}

local function abilityLoop()
    while S.Farm.Ability do
        local spec = ABILITY[glove() or ""]
        if spec and alive() then
            if spec.fn then safe(spec.fn)
            elseif spec.args then fire(spec.r, spec.args())
            else fire(spec.r) end
            task.wait(spec.cd or 0.2)
        else
            task.wait(0.15)
        end
    end
end

--=========================================================================
-- ANTI
--=========================================================================
local function antiVoid(on)
    local v = workspace:FindFirstChild("VoidPart")
    if not v then return end
    v.CanCollide = on
    v.Transparency = on and 0.5 or 1
end

local function antiPortals(on)
    local lobby = workspace:FindFirstChild("Lobby")
    if not lobby then return end
    for _, n in ipairs({"Teleport2", "Teleport3", "Teleport4", "Teleport6"}) do
        local tp = lobby:FindFirstChild(n)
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
            pcall(Teleport.TeleportToPlaceInstance, Teleport, game.PlaceId, game.JobId, LP)
            break
        end
    end
end

local function antiAfk(on)
    if type(getconnections) ~= "function" then return end
    for _, c in ipairs(safe(function() return getconnections(LP.Idled) end) or {}) do
        pcall(function()
            if on then c:Disable() else c:Enable() end
        end)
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
        local c = p.Character
        local body = c and c:FindFirstChild("stevebody")
        if body and p ~= LP then pcall(function() body.CanTouch = not on; body.CanQuery = not on end) end
    end
end

local function antiNamed(name, fn)
    for _, v in ipairs(workspace:GetChildren()) do
        if v.Name == name then pcall(fn, v) end
    end
end

local function antiMail(on)
    local c = getChar()
    local mail = c and c:FindFirstChild("YouHaveGotMail")
    if mail then pcall(function() mail.Disabled = on end) end
end

local function antiIce()
    local c, hum = getChar(), getHum()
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
    local torso = c and c:FindFirstChild("Torso")
    if not torso then return end
    local r = c:FindFirstChild("Ragdolled")
    if r and r.Value then torso.Anchored = true
    elseif on then torso.Anchored = false end
end

local function antiSquid(on)
    local gui = LP:FindFirstChild("PlayerGui")
    local ink = gui and gui:FindFirstChild("SquidInk")
    if ink then ink.Enabled = not on end
end

local function antiRecord()
    if not S.Anti.Record then return end
    local words = {"recording", "rec", "record", "discor", "disco", "disc", "ticket", "ds", "dc", "clip", "proof", "evidence"}
    S.Watched = S.Watched or {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and not S.Watched[p] then
            S.Watched[p] = true
            p.Chatted:Connect(function(msg)
                if not S.Anti.Record then return end
                local low = " " .. msg:lower() .. " "
                for _, w in ipairs(words) do
                    if low:find(w, 1, true) then
                        pcall(function() LP:Kick(CFG.Name .. ": possible recording [" .. p.Name .. "]") end)
                        return
                    end
                end
            end)
        end
    end
end

local ANTI = {
    Void     = antiVoid,
    Portal   = antiPortals,
    Kick     = antiKick,
    Afk      = antiAfk,
    Obby     = antiObby,
    Rock     = antiRock,
    Sbeve    = antiSbeve,
    Mail     = antiMail,
    Ragdoll  = antiRagdoll,
    Squid    = antiSquid,
    Ice      = function() antiIce() end,
    Record   = function(on) if on then antiRecord() end end,
    BallBaller = function(on) antiNamed("ClonedBall", function(v) v.CanTouch = not on end) end,
    Bus      = function(on) antiNamed("BusModel", function(v) v.CanTouch = not on end) end,
    Plank    = function(on) antiNamed(LP.Name .. "'s Plank", function(v) v.CanTouch = not on; v.CanQuery = not on end) end,
    Pusher   = function(on) antiNamed("wall", function(v) v.CanCollide = not on end) end,
    COD      = function(on)
        local area = workspace:FindFirstChild("Arena")
        local ca = area and area:FindFirstChild("CubeOfDeathArea")
        local cube = ca and ca:FindFirstChild("the cube of death(i heard it kills)")
        if not cube then return end
        pcall(function() cube.CanTouch = not on end)
        local part = cube:FindFirstChild("Part")
        if part then pcall(function() part.CanTouch = not on end) end
    end,
    Death    = function(on)
        for _, n in ipairs({"DEATHBARRIER", "DEATHBARRIER2", "dedBarrier", "ArenaBarrier", "AntiDefaultArena"}) do
            local bar = workspace:FindFirstChild(n)
            if bar then pcall(function() bar.CanTouch = not on end) end
        end
    end,
    Brazil   = function(on)
        local lobby = workspace:FindFirstChild("Lobby")
        local brazil = lobby and lobby:FindFirstChild("brazil")
        if not brazil then return end
        for _, v in ipairs(brazil:GetChildren()) do pcall(function() v.CanTouch = not on end) end
    end,
    Null     = function()
        for _, v in ipairs(workspace:GetChildren()) do
            if v.Name == "Imp" then
                local body = v:FindFirstChild("Body")
                if body then slap(body, true) end
            end
        end
    end,
    Time     = function(on)
        if not on then return end
        local c = getChar()
        if not c then return end
        for _, v in ipairs(c:GetChildren()) do
            if v:IsA("BasePart") then v.Anchored = false end
        end
    end,
}

local function setAnti(key, on)
    S.Anti[key] = on
    if not on and ANTI[key] then safe(ANTI[key], false) end
    if not S.AntiRunning then
        S.AntiRunning = true
        task.spawn(function()
            while S.AntiRunning do
                for k, fn in pairs(ANTI) do
                    if S.Anti[k] then safe(fn, true) end
                end
                task.wait(0.15)
            end
        end)
    end
end

--=========================================================================
-- ESP
--=========================================================================
local function runEsp()
    while S.Farm.Esp do
        local color = S.EspColor or Color3.fromRGB(111, 255, 0)
        for _, p in ipairs(Players:GetPlayers()) do
            local c = p.Character
            local head = c and c:FindFirstChild("Head")
            local ls = p:FindFirstChild("leaderstats")
            local g = ls and ls:FindFirstChild("Glove")
            if p ~= LP and head and g then
                local tag = head:FindFirstChild("NSV_Esp")
                if tag then
                    local label = tag:FindFirstChild("TextLabel")
                    if label then
                        label.TextColor3 = color
                        label.Text = "Glove [ " .. tostring(g.Value) .. " ]"
                    end
                else
                    local gui = Instance.new("BillboardGui")
                    gui.Name = "NSV_Esp"
                    gui.Adornee = head
                    gui.Size = UDim2.new(0, 100, 0, 40)
                    gui.StudsOffset = Vector3.new(0, 3, 0)
                    gui.AlwaysOnTop = true
                    gui.Parent = head
                    local label = Instance.new("TextLabel")
                    label.BackgroundTransparency = 1
                    label.Size = UDim2.fromScale(1, 1)
                    label.TextSize = 18
                    label.Font = Enum.Font.FredokaOne
                    label.TextColor3 = color
                    label.TextStrokeTransparency = 0.5
                    label.Text = "Glove [ " .. tostring(g.Value) .. " ]"
                    label.Parent = gui
                end
            end
        end
        task.wait(0.2)
    end
    for _, p in ipairs(Players:GetPlayers()) do
        local c = p.Character
        local head = c and c:FindFirstChild("Head")
        local tag = head and head:FindFirstChild("NSV_Esp")
        if tag then pcall(function() tag:Destroy() end) end
    end
end

--=========================================================================
-- LIBRARY LOADER (fixed: keeps return value, load() fallback, mirrors)
--=========================================================================
local LIB_MIRRORS = {
    CFG.Lib,
    "https://raw.githubusercontent.com/shlexware/Orion/main/source",
    "https://raw.githubusercontent.com/jensonhirst/Orion/main/source",
}

local function loadLibrary()
    local last = "no attempt"
    for _, url in ipairs(LIB_MIRRORS) do
        local okFetch, src = pcall(function() return game:HttpGet(url) end)
        if okFetch and type(src) == "string" and #src > 2000 then
            local chunk
            if type(loadstring) == "function" then
                chunk = loadstring(src, "NSV_OrionLib")
            end
            if not chunk and type(load) == "function" then
                chunk = load(src, "NSV_OrionLib")
            end
            if chunk then
                local okRun, res = pcall(chunk)
                local lib = okRun and res
                if type(lib) ~= "table" then lib = ENV.OrionLib or ENV.Orion end
                if type(lib) == "table" then return lib, url end
                last = okRun and ("chunk returned " .. type(res)) or ("chunk error: " .. tostring(res))
            else
                last = "loadstring/load unavailable"
            end
        else
            last = "fetch failed: " .. tostring(src)
        end
    end
    return nil, last
end

local lib, libErr = loadLibrary()
if not lib then
    warn("[NSV] library load failed: " .. tostring(libErr))
    notify("Library load failed: " .. tostring(libErr), 10)
    return
end
OrionLib = lib

--=========================================================================
-- UI
--=========================================================================
local Window = OrionLib:MakeWindow({
    IntroText = CFG.Name,
    IntroIcon = "rbxassetid://15315284749",
    Name = CFG.Name .. " | " .. (safe(function() return identifyexecutor() end) or "executor"),
    IntroToggleIcon = "rbxassetid://7734091286",
    HidePremium = false,
    SaveConfig = false,
    IntroEnabled = true,
    ConfigFolder = "NostalgicSvclutcher",
})

local Main = Window:MakeTab({Name = "Main", Icon = "rbxassetid://7733674079", PremiumOnly = false})
local AntiTab = Window:MakeTab({Name = "Anti", Icon = "rbxassetid://7734056608", PremiumOnly = false})
local LocalTab = Window:MakeTab({Name = "Local", Icon = "rbxassetid://4335489011", PremiumOnly = false})

Main:AddLabel("Original script by Giangplay — revived build")

--=========================================================================
-- SLAP AURA CORE
--   single instance, generation-guarded, cooldown + per-target debounce,
--   remote resolved once per sweep, friend lookups cached, fully pcall'd
--=========================================================================
local Aura = {
    running = false,
    busy    = false,
    gen     = 0,
    last    = {},   -- [player] = os.clock() of last slap
    friends = {},   -- [player] = bool, invalidated on PlayerRemoving
}

local AURA_CD_MIN, AURA_CD_MAX, AURA_CD_DEF = 0.05, 2, 0.25

local function auraCooldown()
    local ms = tonumber(S.AuraCd) or (AURA_CD_DEF * 1000)
    return math.clamp(ms / 1000, AURA_CD_MIN, AURA_CD_MAX)
end

local function auraIsFriend(p)
    local cached = Aura.friends[p]
    if cached ~= nil then return cached end
    local ok, res = pcall(LP.IsFriendsWith, LP, p.UserId)
    cached = (ok and res) and true or false
    Aura.friends[p] = cached
    return cached
end

local function auraRemote()
    local g = glove()
    local name = g and HIT[g]
    if not name then return nil end
    local r = getRemote(name)
    if r and r:IsA("RemoteEvent") then return r end
    return nil
end

Players.PlayerRemoving:Connect(function(p)
    Aura.friends[p] = nil
    Aura.last[p] = nil
end)

local function auraSweep()
    if Aura.busy then return end
    Aura.busy = true

    local root = getRoot()
    if not root or not alive() or not inArena() then
        Aura.busy = false
        return
    end

    local remote = auraRemote()
    if not remote then
        Aura.busy = false
        return
    end

    local now     = os.clock()
    local cd      = auraCooldown()
    local reach   = tonumber(S.Reach) or 25
    local strangersOnly = S.AuraFilter == "Strangers"
    local origin  = root.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local c = p.Character
            local hrp = c and c:FindFirstChild("HumanoidRootPart")
            if hrp and c:FindFirstChild("entered") and not c:FindFirstChild("rock") then
                local head = c:FindFirstChild("Head")
                local valid = (not head) or (not head:FindFirstChild("UnoReverseCard"))
                if valid and strangersOnly then valid = not auraIsFriend(p) end
                if valid and (origin - hrp.Position).Magnitude <= reach then
                    if now - (Aura.last[p] or 0) >= cd then
                        Aura.last[p] = now
                        local ok, err = pcall(remote.FireServer, remote, hrp, true)
                        if not ok then warn("[NSV] aura slap failed: " .. tostring(err)) end
                    end
                end
            end
        end
    end

    Aura.busy = false
end

local function auraStop()
    Aura.running = false
    Aura.gen = Aura.gen + 1
    Aura.busy = false
    for k in pairs(Aura.last) do Aura.last[k] = nil end
end

local function auraStart()
    if Aura.running then return end
    Aura.running = true
    Aura.gen = Aura.gen + 1
    local gen = Aura.gen
    task.spawn(function()
        while Aura.running and Aura.gen == gen and S.Farm.Aura do
            local started = os.clock()
            local ok, err = pcall(auraSweep)
            if not ok then
                Aura.busy = false
                warn("[NSV] aura sweep: " .. tostring(err))
            end
            local elapsed = os.clock() - started
            local cd = auraCooldown()
            if elapsed < cd then task.wait(cd - elapsed) end
        end
        if Aura.gen == gen then Aura.running = false end
    end)
end

-- ---------- combat ----------
Main:AddSlider({Name = "Aura reach", Min = 5, Max = 50, Default = 25, Increment = 1,
    Color = Color3.fromRGB(255, 255, 255), ValueName = "studs",
    Callback = function(v) S.Reach = v end})

Main:AddSlider({Name = "Aura cooldown", Min = 50, Max = 2000, Default = 250, Increment = 50,
    Color = Color3.fromRGB(255, 255, 255), ValueName = "ms",
    Callback = function(v) S.AuraCd = v end})

Main:AddDropdown({Name = "Aura target", Default = "Everyone", Options = {"Everyone", "Strangers"},
    Callback = function(v) S.AuraFilter = v end})
S.AuraFilter = "Everyone"

Main:AddToggle({Name = "Slap aura", Default = false, Callback = function(v)
    S.Farm.Aura = v
    if v then auraStart() else auraStop() end
end})

Main:AddToggle({Name = "Ability spam", Default = false, Callback = function(v)
    S.Farm.Ability = v
    if not v then return end
    if not ABILITY[glove() or ""] then notify("This glove has no entry") end
    task.spawn(abilityLoop)
end})

Main:AddToggle({Name = "Auto slap nearest", Default = false, Callback = function(v)
    S.Farm.Nearest = v
    if not v then return end
    task.spawn(function()
        while S.Farm.Nearest do
            local t = pickPlayer()
            if t and alive() then
                local head = t.Character:FindFirstChild("Head")
                if head then
                    teleport(head.CFrame)
                    task.wait(0.2)
                    slap(head)
                    local sb = safeBoxCF()
                    if sb then teleport(sb) end
                end
            end
            task.wait(0.35)
        end
    end)
end})

Main:AddToggle({Name = "Auto enter arena", Default = false, Callback = function(v)
    S.Farm.Enter = v
    if not v then return end
    task.spawn(function()
        while S.Farm.Enter do
            if not inArena() then
                local lobby = workspace:FindFirstChild("Lobby")
                local tp = lobby and lobby:FindFirstChild("Teleport1")
                local ti = tp and tp:FindFirstChild("TouchInterest")
                if ti then touch(ti.Parent) end
            end
            task.wait(0.3)
        end
    end)
end})

-- ---------- utility ----------
Main:AddDropdown({Name = "Teleport", Options = {"Arena", "Lobby", "Safe box", "Safespot", "Slapple island", "Plate"},
    Callback = function(v)
        if v == "Arena" then
            local o = workspace:FindFirstChild("Origo")
            if o then teleport(o.CFrame * CFrame.new(0, -5, 0)) end
        elseif v == "Lobby" then teleport(CFrame.new(-800, 328, -2.5))
        elseif v == "Safe box" then teleport(safeBoxCF())
        elseif v == "Safespot" then
            local p = workspace:FindFirstChild("Safespot")
            if p then teleport(p.CFrame * CFrame.new(0, 10, 0)) end
        elseif v == "Slapple island" then
            local a = workspace:FindFirstChild("Arena")
            local i5 = a and a:FindFirstChild("island5")
            local u = i5 and i5:FindFirstChild("Union")
            if u then teleport(u.CFrame * CFrame.new(0, 3.25, 0)) end
        elseif v == "Plate" then
            local a = workspace:FindFirstChild("Arena")
            local p = a and a:FindFirstChild("Plate")
            if p then teleport(p.CFrame) end
        end
    end})

Main:AddButton({Name = "Solve keypad", Callback = function() safe(solveKeypad, keypadCode(), true) end})
Main:AddButton({Name = "Keypad code", Callback = function() notify("Code: " .. keypadCode(), 8) end})

Main:AddSlider({Name = "Fly speed", Min = 10, Max = 500, Default = 100, Increment = 5,
    Color = Color3.fromRGB(255, 255, 255), ValueName = "speed",
    Callback = function(v) S.FlySpeed = v end})

Main:AddToggle({Name = "Fly", Default = false, Callback = function(v)
    if v then
        if not startFly() then notify("No character") end
    else
        stopFly()
    end
end})

Main:AddToggle({Name = "Glove ESP", Default = false, Callback = function(v)
    S.Farm.Esp = v
    if v then task.spawn(runEsp) end
end})
Main:AddColorpicker({Name = "ESP colour", Default = Color3.fromRGB(111, 255, 0),
    Callback = function(c) S.EspColor = c end})

-- ---------- anti ----------
local AntiToggles = {}

for _, e in ipairs({
    {"Anti void", "Void"}, {"Anti portal", "Portal"}, {"Anti kick", "Kick"},
    {"Anti AFK", "Afk"}, {"Anti ragdoll", "Ragdoll"}, {"Anti rock", "Rock"},
    {"Anti sbeve", "Sbeve"}, {"Anti obby", "Obby"}, {"Anti bus", "Bus"},
    {"Anti plank", "Plank"}, {"Anti mail", "Mail"}, {"Anti ice", "Ice"},
    {"Anti squid ink", "Squid"}, {"Anti timestop", "Time"}, {"Anti record", "Record"},
    {"Anti null", "Null"}, {"Anti brazil", "Brazil"}, {"Anti cube of death", "COD"},
    {"Anti death barrier", "Death"}, {"Anti pusher", "Pusher"}, {"Anti baller ball", "BallBaller"},
}) do
    AntiToggles[e[2]] = AntiTab:AddToggle({Name = e[1], Default = false,
        Callback = function(v) setAnti(e[2], v) end})
end

AntiTab:AddToggle({Name = "All anti", Default = false, Callback = function(v)
    for k, t in pairs(AntiToggles) do
        if t and type(t.Set) == "function" then
            pcall(function() t:Set(v) end)
        else
            setAnti(k, v)
        end
    end
end})

-- ---------- local ----------
LocalTab:AddSlider({Name = "WalkSpeed", Min = 16, Max = 1000, Default = 16, Increment = 1,
    Color = Color3.fromRGB(255, 255, 255), ValueName = "ws",
    Callback = function(v)
        S.Ws = v
        local h = getHum(); if h then h.WalkSpeed = v end
    end})
LocalTab:AddSlider({Name = "JumpPower", Min = 50, Max = 1000, Default = 50, Increment = 1,
    Color = Color3.fromRGB(255, 255, 255), ValueName = "jp",
    Callback = function(v)
        S.Jp = v
        local h = getHum(); if h then h.JumpPower = v end
    end})
LocalTab:AddSlider({Name = "Gravity", Min = 0, Max = 600, Default = 196, Increment = 1,
    Color = Color3.fromRGB(255, 255, 255), ValueName = "g",
    Callback = function(v) workspace.Gravity = v; S.Grav = v end})

LocalTab:AddToggle({Name = "Keep values", Default = false, Callback = function(v)
    S.Keep = v
    if not v then return end
    task.spawn(function()
        while S.Keep do
            local h = getHum()
            if h then
                if S.Ws and h.WalkSpeed ~= S.Ws then h.WalkSpeed = S.Ws end
                if S.Jp and h.JumpPower ~= S.Jp then h.JumpPower = S.Jp end
            end
            if S.Grav and workspace.Gravity ~= S.Grav then workspace.Gravity = S.Grav end
            task.wait(0.2)
        end
    end)
end})

LocalTab:AddToggle({Name = "Infinite jump", Default = false, Callback = function(v) S.InfJump = v end})
UIS.JumpRequest:Connect(function()
    if not S.InfJump then return end
    local h = getHum()
    if h then pcall(function() h:ChangeState(Enum.HumanoidStateType.Jumping) end) end
end)

LocalTab:AddButton({Name = "Rejoin", Callback = function()
    pcall(Teleport.TeleportToPlaceInstance, Teleport, game.PlaceId, game.JobId, LP)
end})
LocalTab:AddButton({Name = "Server hop", Callback = serverHop})
LocalTab:AddButton({Name = "Unload", Callback = function()
    S.Farm.Aura, S.Farm.Ability, S.Farm.Nearest, S.Farm.Enter, S.Farm.Esp = false, false, false, false, false
    S.AntiRunning = false
    S.Keep, S.InfJump = false, false
    stopFly()
    pcall(function() OrionLib:Destroy() end)
    local gui = LP:FindFirstChild("PlayerGui")
    local wm = gui and gui:FindFirstChild("NSV_WM")
    if wm then wm:Destroy() end
end})

-- ---------- watermark ----------
local host = safe(function() return (type(gethui) == "function" and gethui()) or LP:FindFirstChild("PlayerGui") end)
if host and not host:FindFirstChild("NSV_WM") then
    local screen = Instance.new("ScreenGui")
    screen.Name = "NSV_WM"
    screen.ResetOnSpawn = false
    screen.Parent = host
    local btn = Instance.new("ImageButton")
    btn.Size = UDim2.fromOffset(40, 40)
    btn.Position = UDim2.fromOffset(8, 8)
    btn.Draggable = true
    btn.Image = "rbxassetid://15315284749"
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.Parent = screen
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = btn
    btn.MouseButton1Click:Connect(function()
        local root = safe(function() return (type(gethui) == "function" and gethui()) or LP:FindFirstChild("PlayerGui") end)
        local orion = root and root:FindFirstChild("Orion")
        if orion then orion.Enabled = not orion.Enabled end
    end)
end

-- ---------- reset recovery ----------
LP.CharacterAdded:Connect(function()
    task.wait(1)
    stopFly()
    if S.Anti.Void then safe(antiVoid, true) end
    local h = getHum()
    if h and S.Ws then h.WalkSpeed = S.Ws end
end)

notify("Loaded — original by Giangplay")
