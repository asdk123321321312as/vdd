--[[ sleepvd ]] хуйхуй
if getgenv and getgenv().sleepvd_unload then pcall(getgenv().sleepvd_unload) end

local Players  = game:GetService("Players")
local RS       = game:GetService("RunService")
local UIS      = game:GetService("UserInputService")
local WS       = game:GetService("Workspace")
local HS       = game:GetService("HttpService")
local CS       = game:GetService("CollectionService")
local TS       = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local LP     = Players.LocalPlayer
local Camera = WS.CurrentCamera
WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = WS.CurrentCamera end)

local Drawing = rawget(getfenv(0), "Drawing") or Drawing

---------------------------------------------------------------------------
-- FEATURES
---------------------------------------------------------------------------
local FEATURES = {
    {id = "Players",    label = "players",    tag = "player",  kind = "player", def = Color3.fromRGB(0, 255, 170)},
    {id = "Killers",    label = "killers",    tag = "killer",  kind = "killer", def = Color3.fromRGB(255, 74, 96)},
    {id = "Pallets",    label = "pallets",    tag = "pallet",  kind = "obj", pats = {"pallet"},           def = Color3.fromRGB(255, 190, 60)},
    {id = "Windows",    label = "windows",    tag = "window",  kind = "obj", pats = {"window", "vault"},  def = Color3.fromRGB(90, 190, 255)},
    {id = "Generators", label = "generators", tag = "gen",     kind = "obj", pats = {"generator", "gen"}, def = Color3.fromRGB(150, 130, 255)},
    {id = "Exits",      label = "exits",      tag = "exit",    kind = "obj", pats = {"exit", "gate"},     def = Color3.fromRGB(215, 120, 255)},
}

local State = {
    enabled = {}, binds = {}, colors = {},
    fov = 70, labels = true,
    cap = 240, shadows = false, fx = false, parts = false,
}
for _, f in ipairs(FEATURES) do
    State.enabled[f.id] = false
    State.colors[f.id]  = f.def
end
for _, id in ipairs({"fov", "labels", "menu", "noslow", "snap", "headless", "korblox", "boost", "shadows", "fx", "parts"}) do
    State.enabled[id] = false
end
State.enabled.labels = true
State.binds.menu = Enum.KeyCode.RightShift

---------------------------------------------------------------------------
-- CONFIG
---------------------------------------------------------------------------
local PATH = "sleepvd.json"

local function save()
    local d = {enabled = {}, binds = {}, colors = {}, fov = State.fov, cap = State.cap}
    for k, v in pairs(State.enabled) do d.enabled[k] = v end
    for k, v in pairs(State.binds)   do d.binds[k]   = v.Name end
    for k, v in pairs(State.colors)  do d.colors[k]  = {math.floor(v.R * 255), math.floor(v.G * 255), math.floor(v.B * 255)} end
    pcall(function() writefile(PATH, HS:JSONEncode(d)) end)
end

local function load()
    local ok, raw = pcall(function() return readfile(PATH) end)
    if not ok or not raw then return end
    local ok2, d = pcall(function() return HS:JSONDecode(raw) end)
    if not ok2 or type(d) ~= "table" then return end
    for k, v in pairs(d.enabled or {}) do if State.enabled[k] ~= nil then State.enabled[k] = v and true or false end end
    for k, v in pairs(d.binds   or {}) do local kc = Enum.KeyCode[v]; if kc then State.binds[k] = kc end end
    for k, v in pairs(d.colors  or {}) do
        if State.colors[k] and type(v) == "table" then
            State.colors[k] = Color3.fromRGB(v[1] or 255, v[2] or 255, v[3] or 255)
        end
    end
    if type(d.fov) == "number" then State.fov = math.clamp(d.fov, 40, 120) end
    if type(d.cap) == "number" then State.cap = math.clamp(d.cap, 30, 360) end
end
load()

---------------------------------------------------------------------------
-- HELPERS
---------------------------------------------------------------------------
local function localHumanoid()
    if not LP then return nil end
    local char = LP.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function isKiller(plr, char)
    if char:GetAttribute("Killer") or plr:GetAttribute("Killer") then return true end
    for _, t in ipairs(CS:GetTags(char)) do if t:lower():find("killer") then return true end end
    for _, t in ipairs(CS:GetTags(plr))  do if t:lower():find("killer") then return true end end
    if plr.Team and plr.Team.Name:lower():find("killer") then return true end
    if plr.Name:lower():find("killer") then return true end
    return false
end

---------------------------------------------------------------------------
-- SNAP TURN
---------------------------------------------------------------------------
local function snapStep()
    if not State.enabled.snap then return end
    local hum = localHumanoid()
    local root = hum and hum.RootPart
    if not root or hum.Health <= 0 then return end
    if hum.AutoRotate then hum.AutoRotate = false end
    local cam = WS.CurrentCamera
    if not cam then return end
    local look = cam.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then return end
    root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
end

---------------------------------------------------------------------------
-- NO TURN SLOW
---------------------------------------------------------------------------
local Turn = {base = nil}

local function turnAssist()
    if not State.enabled.noslow then Turn.base = nil return end
    local hum = localHumanoid()
    if not hum or hum.Health <= 0 then return end
    local root = hum.RootPart
    if not root then return end

    if Turn.base == nil then Turn.base = hum.WalkSpeed end
    if hum.WalkSpeed > Turn.base + 0.4 then Turn.base = hum.WalkSpeed end
    if Turn.base < 1 then Turn.base = 16 end

    if hum.MoveDirection.Magnitude < 0.1 then return end
    if hum.WalkSpeed < Turn.base - 0.4 then hum.WalkSpeed = Turn.base end

    local want = hum.MoveDirection.Unit * Turn.base
    local v = root.AssemblyLinearVelocity
    local horiz = Vector3.new(v.X, 0, v.Z)
    if (horiz - want).Magnitude > 0.6 then
        root.AssemblyLinearVelocity = Vector3.new(want.X, v.Y, want.Z)
    end
end

---------------------------------------------------------------------------
-- FOV
---------------------------------------------------------------------------
local fovWriting = false

local function applyFov()
    if not Camera then return end
    if math.abs(Camera.FieldOfView - State.fov) > 0.2 then
        fovWriting = true
        pcall(function() Camera.FieldOfView = State.fov end)
        fovWriting = false
    end
end

Camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
    if fovWriting or not State.enabled.fov then return end
    applyFov()
end)

---------------------------------------------------------------------------
-- COSMETICS
---------------------------------------------------------------------------
local OrigT = "svd_origT"
local KOR   = "svd_korblox"
local LEG_MESH = "rbxassetid://101851696"
local LEG_TEX  = "rbxassetid://101851254"
local KOR_LIFT = 0.14

local function setHidden(inst, on)
    if not inst then return end
    if not (inst:IsA("BasePart") or inst:IsA("Decal")) then return end
    if on then
        if inst:GetAttribute(OrigT) == nil then
            pcall(function() inst:SetAttribute(OrigT, inst.Transparency) end)
        end
        pcall(function() inst.Transparency = 1 end)
    else
        local o = inst:GetAttribute(OrigT)
        pcall(function() inst.Transparency = o or 0 end)
        pcall(function() inst:SetAttribute(OrigT, nil) end)
    end
end

local function headNodes(char)
    local out = {}
    local head = char:FindFirstChild("Head")
    if not head then return out end
    if head:IsA("BasePart") then out[#out + 1] = head end
    for _, d in ipairs(head:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Decal") then out[#out + 1] = d end
    end
    for _, d in ipairs(char:GetChildren()) do
        if d:IsA("Accessory") or d:IsA("Hat") then
            local w = d:FindFirstChildWhichIsA("Weld", true)
            if w and w.Part0 == head then
                for _, x in ipairs(d:GetDescendants()) do
                    if x:IsA("BasePart") or x:IsA("Decal") then out[#out + 1] = x end
                end
            end
        end
    end
    return out
end

local function applyHeadless(on)
    local char = LP.Character
    if not char then return end
    for _, d in ipairs(headNodes(char)) do setHidden(d, on) end
end

local function rightLeg(char)
    local up = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg") or char:FindFirstChild("RightLeg")
    local low = char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Lower Leg")
    local foot = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Foot")
    if not up then
        for _, d in ipairs(char:GetChildren()) do
            if d:IsA("BasePart") and d.Name:match("^Right.*Leg$") and not d.Name:find("Lower") then up = d break end
        end
    end
    return up, low, foot
end

local function clearKorblox(char)
    if not char then return end
    local p = char:FindFirstChild(KOR)
    if p then pcall(function() p:Destroy() end) end
    local up, low, foot = rightLeg(char)
    setHidden(up, false)
    setHidden(low, false)
    setHidden(foot, false)
end

local function buildKorblox(char, up, low, foot)
    local top = up.CFrame * CFrame.new(0, up.Size.Y / 2 + KOR_LIFT, 0)
    local bottom
    if foot then
        bottom = foot.CFrame * CFrame.new(0, -foot.Size.Y / 2 + KOR_LIFT, 0)
    elseif low then
        bottom = low.CFrame * CFrame.new(0, -low.Size.Y / 2 + KOR_LIFT, 0)
    else
        bottom = up.CFrame * CFrame.new(0, -up.Size.Y + KOR_LIFT, 0)
    end
    local a, b = top.Position, bottom.Position
    local delta = a - b
    local len = math.clamp(delta.Magnitude, 0.5, 9)
    local upv = delta.Magnitude > 1e-3 and delta.Unit or Vector3.new(0, 1, 0)
    local mid = (a + b) / 2 + Vector3.new(0, KOR_LIFT, 0)
    local w = math.clamp(math.max(up.Size.X, up.Size.Z) * 1.05, 0.3, 1.2)

    local part = Instance.new("Part")
    part.Name = KOR
    local sm = Instance.new("SpecialMesh", part)
    sm.MeshType = Enum.MeshType.FileMesh
    sm.MeshId = LEG_MESH
    sm.TextureId = LEG_TEX
    part.Size = Vector3.new(w, len, w)
    part.CFrame = CFrame.lookAt(mid, mid + up.CFrame.RightVector, upv)
    part.Anchored = false
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = true
    part.Transparency = 0
    pcall(function() part.Massless = true end)
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = char

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = part
    weld.Part1 = up
    weld.Parent = part

    setHidden(up, true)
    setHidden(low, true)
    setHidden(foot, true)
end

local function applyKorblox(on)
    local char = LP.Character
    if not char then return end
    if not on then clearKorblox(char) return end
    if char:FindFirstChild(KOR) then return end

    task.spawn(function()
        local up, low, foot
        for _ = 1, 25 do
            if LP.Character ~= char then return end
            up, low, foot = rightLeg(char)
            if up and up.Parent and up.Size.Y > 0.1 then break end
            task.wait(0.1)
        end
        if not up or not up.Parent or LP.Character ~= char then return end
        if char:FindFirstChild(KOR) then return end
        pcall(buildKorblox, char, up, low, foot)
    end)
end

local function korTick()
    if not State.enabled.korblox then return end
    local char = LP.Character
    if not char then return end
    if not char:FindFirstChild(KOR) then
        pcall(applyKorblox, true)
        return
    end
    local up, low, foot = rightLeg(char)
    if up and up.Transparency < 1 then setHidden(up, true) end
    if low and low.Transparency < 1 then setHidden(low, true) end
    if foot and foot.Transparency < 1 then setHidden(foot, true) end
end

---------------------------------------------------------------------------
-- SKY PRESETS
---------------------------------------------------------------------------
local NIGHT = {
    Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296",
    Ft = "rbxassetid://159454293", Lf = "rbxassetid://159454290",
    Rt = "rbxassetid://159454287", Up = "rbxassetid://159454284",
}
local CLASSIC = {
    Bk = "rbxasset://textures/sky/sky512_bk.tex", Dn = "rbxasset://textures/sky/sky512_dn.tex",
    Ft = "rbxasset://textures/sky/sky512_ft.tex", Lf = "rbxasset://textures/sky/sky512_lf.tex",
    Rt = "rbxasset://textures/sky/sky512_rt.tex", Up = "rbxasset://textures/sky/sky512_up.tex",
}

local PRESETS = {
    night    = {set = NIGHT,   clock = 1,    stars = 800,  fog = 700,  tint = Color3.fromRGB(0, 0, 0),       ambient = Color3.fromRGB(12, 12, 20),  outdoor = Color3.fromRGB(20, 20, 32),  brightness = 1.0},
    space    = {set = NIGHT,   clock = 0,    stars = 3000, fog = 6000, tint = Color3.fromRGB(0, 0, 0),       ambient = Color3.fromRGB(0, 0, 0),     outdoor = Color3.fromRGB(10, 10, 18),  brightness = 0.4},
    sunset   = {set = NIGHT,   clock = 18.2, stars = 150,  fog = 1500, tint = Color3.fromRGB(60, 30, 24),    ambient = Color3.fromRGB(42, 22, 26),  outdoor = Color3.fromRGB(84, 46, 40),  brightness = 1.2},
    dusk     = {set = CLASSIC, clock = 17.6, stars = 60,   fog = 1800, tint = Color3.fromRGB(70, 55, 80),    ambient = Color3.fromRGB(45, 38, 55),  outdoor = Color3.fromRGB(70, 55, 80),  brightness = 1.1},
    classic  = {set = CLASSIC, clock = 14,   stars = 0,    fog = 6000, tint = Color3.fromRGB(140, 170, 200), ambient = nil,                          outdoor = nil,                         brightness = 2.0},
    overcast = {set = CLASSIC, clock = 13,   stars = 0,    fog = 800,  tint = Color3.fromRGB(118, 122, 130), ambient = Color3.fromRGB(70, 72, 78),  outdoor = Color3.fromRGB(92, 94, 100), brightness = 1.4},
    void     = {set = nil,     clock = 1,    stars = 0,    fog = 600,  tint = Color3.fromRGB(0, 0, 0),       ambient = Color3.fromRGB(0, 0, 0),     outdoor = Color3.fromRGB(0, 0, 0),     brightness = 0.6},
    inferno  = {set = nil,     clock = 17,   stars = 0,    fog = 420,  tint = Color3.fromRGB(72, 14, 8),     ambient = Color3.fromRGB(44, 12, 8),   outdoor = Color3.fromRGB(62, 20, 12),  brightness = 1.2},
    ice      = {set = nil,     clock = 10,   stars = 0,    fog = 520,  tint = Color3.fromRGB(150, 180, 205), ambient = Color3.fromRGB(32, 42, 52),  outdoor = Color3.fromRGB(46, 62, 78),  brightness = 1.4},
    matrix   = {set = nil,     clock = 2,    stars = 0,    fog = 460,  tint = Color3.fromRGB(6, 42, 12),     ambient = Color3.fromRGB(4, 18, 6),    outdoor = Color3.fromRGB(8, 30, 10),   brightness = 0.9},
    blood    = {set = nil,     clock = 0,    stars = 0,    fog = 340,  tint = Color3.fromRGB(58, 6, 6),      ambient = Color3.fromRGB(30, 4, 4),    outdoor = Color3.fromRGB(44, 8, 8),    brightness = 0.8},
}

local SkySaved, OurSky, SkyMode, SkyFog = nil, nil, "off", 600

local function saveLighting()
    if SkySaved then return end
    SkySaved = {
        sky = Lighting:FindFirstChildOfClass("Sky"),
        ambient = Lighting.Ambient,
        outdoor = Lighting.OutdoorAmbient,
        brightness = Lighting.Brightness,
        fogColor = Lighting.FogColor,
        fogStart = Lighting.FogStart,
        fogEnd = Lighting.FogEnd,
        clock = Lighting.ClockTime,
    }
end

local function restoreLighting()
    if OurSky then pcall(function() OurSky:Destroy() end) OurSky = nil end
    if not SkySaved then return end
    local s = SkySaved
    SkySaved = nil
    if s.sky and s.sky.Parent == nil then pcall(function() s.sky.Parent = Lighting end) end
    pcall(function()
        Lighting.Ambient = s.ambient
        Lighting.OutdoorAmbient = s.outdoor
        Lighting.Brightness = s.brightness
        Lighting.FogColor = s.fogColor
        Lighting.FogStart = s.fogStart
        Lighting.FogEnd = s.fogEnd
        Lighting.ClockTime = s.clock
    end)
end

local function applySky(mode)
    local p = PRESETS[mode]
    SkyMode = mode
    if not p then
        restoreLighting()
        return
    end
    saveLighting()
    if OurSky then pcall(function() OurSky:Destroy() end) OurSky = nil end
    local gameSky = Lighting:FindFirstChildOfClass("Sky")
    if gameSky and gameSky ~= SkySaved.sky then pcall(function() gameSky.Parent = nil end) end
    if SkySaved.sky then pcall(function() SkySaved.sky.Parent = nil end) end

    SkyFog = p.fog
    if p.set then
        OurSky = Instance.new("Sky")
        OurSky.SkyboxBk = p.set.Bk
        OurSky.SkyboxDn = p.set.Dn
        OurSky.SkyboxFt = p.set.Ft
        OurSky.SkyboxLf = p.set.Lf
        OurSky.SkyboxRt = p.set.Rt
        OurSky.SkyboxUp = p.set.Up
        OurSky.StarCount = p.stars
        OurSky.CelestialBodiesShown = true
        OurSky.SunAngularSize = 11
        OurSky.MoonAngularSize = 14
        OurSky.Parent = Lighting
    end

    Lighting.ClockTime = p.clock
    Lighting.Ambient = p.ambient or SkySaved.ambient
    Lighting.OutdoorAmbient = p.outdoor or SkySaved.outdoor
    Lighting.Brightness = p.brightness or SkySaved.brightness
    Lighting.FogColor = p.tint
    Lighting.FogStart = 0
    Lighting.FogEnd = p.fog
end

local function skySync()
    local p = PRESETS[SkyMode]
    if not p then return end
    if p.set and (not OurSky or not OurSky.Parent) then applySky(SkyMode) return end
    if Lighting.FogEnd ~= SkyFog then Lighting.FogEnd = SkyFog end
end

---------------------------------------------------------------------------
-- FPS BOOST
---------------------------------------------------------------------------
local Boost = {orig = nil, parts = {}, fx = {}}

local function boostCapture()
    if Boost.orig then return end
    Boost.orig = {quality = settings().Rendering.QualityLevel, shadows = Lighting.GlobalShadows,
                  diffuse = Lighting.EnvironmentDiffuseScale, spec = Lighting.EnvironmentSpecularScale}
end

local function setQuality(off)
    if off then
        boostCapture()
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    elseif Boost.orig then
        pcall(function() settings().Rendering.QualityLevel = Boost.orig.quality end)
    end
end

local function setShadows(off)
    if off then
        boostCapture()
        Lighting.GlobalShadows = false
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
    elseif Boost.orig then
        Lighting.GlobalShadows = Boost.orig.shadows
        Lighting.EnvironmentDiffuseScale = Boost.orig.diffuse
        Lighting.EnvironmentSpecularScale = Boost.orig.spec
    end
end

local function killFx(off)
    if off then
        for _, d in ipairs(Lighting:GetChildren()) do
            if d:IsA("PostEffect") and d.Enabled then
                d.Enabled = false
                Boost.fx[#Boost.fx + 1] = d
            end
        end
    else
        for _, d in ipairs(Boost.fx) do
            if d.Parent then pcall(function() d.Enabled = true end) end
        end
        table.clear(Boost.fx)
    end
end

local function isFx(d)
    return d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
end

local function killParts(off)
    if off then
        local n = 0
        for _, d in ipairs(WS:GetDescendants()) do
            if isFx(d) and d.Enabled and not d:GetAttribute("svd_own") then
                d.Enabled = false
                Boost.parts[#Boost.parts + 1] = d
                n = n + 1
                if n > 4000 then break end
            end
        end
    else
        for _, d in ipairs(Boost.parts) do
            if d.Parent then pcall(function() d.Enabled = true end) end
        end
        table.clear(Boost.parts)
    end
end

local function setCap()
    if setfpscap then pcall(setfpscap, State.enabled.boost and State.cap or 9999) end
end

local function syncBoost()
    local on = State.enabled.boost
    setQuality(on)
    setShadows(on and State.enabled.shadows)
    killFx(on and State.enabled.fx)
    killParts(on and State.enabled.parts)
    setCap()
end

---------------------------------------------------------------------------
-- ESP
---------------------------------------------------------------------------
local HL_MAX = 30
local pool, Store, ObjStore, Rep, Scanned = {}, {}, {}, {}, setmetatable({}, {__mode = "k"})
for _, f in ipairs(FEATURES) do
    Store[f.id] = {}
    if f.kind == "obj" then ObjStore[f.id] = {} end
end

local function getHL(i)
    local hl = pool[i]
    if hl and hl.Parent then return hl end
    hl = Instance.new("Highlight")
    hl.Name = "svd_hl"
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillTransparency = 0.55
    hl.OutlineTransparency = 1
    hl.Parent = Camera or WS
    pool[i] = hl
    return hl
end

local function clearHL(from)
    for i = from, HL_MAX do
        local hl = pool[i]
        if not hl then break end
        hl.Adornee = nil
    end
end

local function mk(class)
    if not Drawing then return nil end
    local ok, o = pcall(function() return Drawing.new(class) end)
    return ok and o or nil
end

local function newRec(col)
    local dot = mk("Circle")
    local name = mk("Text")
    local dist = mk("Text")
    if not dot or not name or not dist then return nil end
    dot.Filled, dot.Thickness, dot.Color, dot.Transparency, dot.Visible = true, 1, col, 0, false
    dot.Radius = 4
    for _, t in ipairs({name, dist}) do
        t.Size, t.Center, t.Outline, t.Color, t.Visible = 13, true, true, col, false
    end
    dist.Size = 11
    return {dot = dot, name = name, dist = dist}
end

local function dropRec(rec)
    if not rec then return end
    if rec.dot then pcall(function() rec.dot:Remove() end) end
    if rec.name then pcall(function() rec.name:Remove() end) end
    if rec.dist then pcall(function() rec.dist:Remove() end) end
end

local function hideRec(rec)
    if rec.dot then rec.dot.Visible = false end
    if rec.name then rec.name.Visible = false end
    if rec.dist then rec.dist.Visible = false end
end

local function espActive()
    for _, f in ipairs(FEATURES) do if State.enabled[f.id] then return true end end
    return false
end

local function scanObjects()
    for _, f in ipairs(FEATURES) do
        if f.kind == "obj" and State.enabled[f.id] then
            local set = ObjStore[f.id]
            for _, d in ipairs(WS:GetDescendants()) do
                if d:IsA("BasePart") then
                    local hit, node = nil, d
                    for _ = 1, 4 do
                        if not node or node == WS then break end
                        local n = node.Name:lower()
                        for _, p in ipairs(f.pats) do
                            if n:find(p, 1, true) then hit = node break end
                        end
                        node = node.Parent
                    end
                    if hit then
                        local key = hit:IsA("Model") and hit or d
                        local cur = Rep[key]
                        if not cur or d.Size.Magnitude > cur.Size.Magnitude then Rep[key] = d end
                        set[key] = true
                        Scanned[d] = tick()
                    end
                end
            end
            local now = tick()
            for key in pairs(set) do
                local rep = Rep[key]
                if not key:IsDescendantOf(WS) and (not rep or now - (Scanned[rep] or 0) > 45) then
                    set[key] = nil
                    Rep[key] = nil
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- UPDATE (пул таблиц, сортировка по таймеру)
---------------------------------------------------------------------------
local list, listN = {}, 0
local sortAcc = 0

local function add(a, p, d, id, e, t)
    listN = listN + 1
    local it = list[listN]
    if not it then
        it = {}
        list[listN] = it
    end
    it.a, it.p, it.d, it.id, it.e, it.t = a, p, d, id, e, t
end

local function entityGone(ent)
    if ent:IsA("Player") then
        return not (ent.Character and ent.Character.Parent)
    end
    local rep = Rep[ent]
    if rep then
        local ok, pos = pcall(function() return rep.Position end)
        return not ok or not pos
    end
    return not ent.Parent
end

local function updateESP(dt)
    if not Camera then return end
    listN = 0

    if not espActive() then
        for _, recs in pairs(Store) do
            for _, rec in pairs(recs) do hideRec(rec) end
        end
        clearHL(1)
        return
    end

    local frame = tick()
    local camPos = Camera.CFrame.Position

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local char = plr.Character
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local kill = isKiller(plr, char)
                if kill and State.enabled.Killers then
                    add(char, hrp.Position + Vector3.new(0, 2.4, 0), (camPos - hrp.Position).Magnitude, "Killers", plr, "killer")
                elseif not kill and State.enabled.Players then
                    add(char, hrp.Position + Vector3.new(0, 2.4, 0), (camPos - hrp.Position).Magnitude, "Players", plr, plr.DisplayName or plr.Name)
                end
            end
        end
    end

    if State.enabled.Killers then
        for _, obj in ipairs(CS:GetTagged("Killer")) do
            if not Players:GetPlayerFromCharacter(obj) then
                local part = obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")) or obj
                if part and part.Parent then
                    add(obj, part.Position, (camPos - part.Position).Magnitude, "Killers", obj, "killer")
                end
            end
        end
    end

    for _, f in ipairs(FEATURES) do
        if f.kind == "obj" and State.enabled[f.id] then
            for key in pairs(ObjStore[f.id]) do
                local rep = Rep[key] or (key:IsA("BasePart") and key)
                if rep then
                    local ok, pos = pcall(function() return rep.Position end)
                    if ok and pos then
                        add(key:IsDescendantOf(WS) and key or nil, pos, (camPos - pos).Magnitude, f.id, key, f.tag)
                    end
                end
            end
        end
    end

    if listN > 1 then
        for i = #list, listN + 1, -1 do list[i] = nil end
        sortAcc = sortAcc + dt
        if sortAcc > 0.15 then
            sortAcc = 0
            table.sort(list, function(a, b) return a.d < b.d end)
        end
    end

    local used = 0
    for i = 1, math.min(listN, HL_MAX) do
        local it = list[i]
        if it.a then
            local hl = getHL(i)
            hl.Adornee = it.a
            hl.FillColor = State.colors[it.id]
            used = i
        end
    end
    clearHL(used + 1)

    local labelsOn = State.enabled.labels
    local cap = math.min(listN, 400)

    for i = 1, cap do
        local it = list[i]
        local sp = Camera:WorldToViewportPoint(it.p)
        if sp.Z > 0 then
            local recs = Store[it.id]
            local rec = recs[it.e]
            if not rec then
                rec = newRec(State.colors[it.id])
                if rec then recs[it.e] = rec end
            end
            if rec then
                rec.seen = frame
                local x, y = sp.X, sp.Y
                rec.dot.Position = Vector2.new(x, y)
                rec.dot.Radius = math.clamp(140 / math.max(it.d, 1), 2.5, 7)
                rec.dot.Visible = true
                if labelsOn then
                    if rec.nm ~= it.t then
                        rec.nm = it.t
                        rec.name.Text = it.t
                    end
                    rec.name.Position = Vector2.new(x, y - 18)
                    rec.name.Visible = true
                    if not rec.dt or frame - rec.dt > 0.2 then
                        rec.dt = frame
                        rec.dist.Text = math.floor(it.d) .. "m"
                    end
                    rec.dist.Position = Vector2.new(x, y + 6)
                    rec.dist.Visible = true
                else
                    rec.name.Visible = false
                    rec.dist.Visible = false
                end
            end
        end
    end

    for id, recs in pairs(Store) do
        local on = State.enabled[id]
        for ent, rec in pairs(recs) do
            if rec.seen ~= frame then
                if entityGone(ent) or not on then
                    dropRec(rec)
                    recs[ent] = nil
                else
                    hideRec(rec)
                end
            end
        end
    end
end

local function applyColor(id)
    local col = State.colors[id]
    for _, rec in pairs(Store[id]) do
        if rec.dot then rec.dot.Color = col end
        if rec.name then rec.name.Color = col end
        if rec.dist then rec.dist.Color = col end
    end
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local BG     = Color3.fromRGB(8, 12, 16)
local SIDE   = Color3.fromRGB(11, 16, 21)
local ROW    = Color3.fromRGB(14, 21, 27)
local CHIP   = Color3.fromRGB(23, 35, 44)
local LINE   = Color3.fromRGB(32, 60, 74)
local TXT    = Color3.fromRGB(214, 240, 248)
local SUB    = Color3.fromRGB(104, 140, 156)
local ACCENT = Color3.fromRGB(0, 220, 240)

local gui = Instance.new("ScreenGui")
gui.Name = "sleepvd"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5000
gui.Parent = (gethui and gethui()) or game:GetService("CoreGUI") or game:GetService("CoreGui")

local function viewport()
    local cam = WS.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(600, 400)
main.Position = UDim2.fromOffset(18, 60)
main.BackgroundColor3 = BG
main.BorderSizePixel = 0
main.Parent = gui

local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 14); mc.Parent = main
local ms = Instance.new("UIStroke");  ms.Color = LINE; ms.Thickness = 1.5; ms.Parent = main
local mscale = Instance.new("UIScale"); mscale.Parent = main

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 34)
top.BackgroundTransparency = 1
top.Parent = main

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(8, 8)
dot.Position = UDim2.fromOffset(14, 7)
dot.BackgroundColor3 = ACCENT
dot.BorderSizePixel = 0
dot.Parent = top
local dotc = Instance.new("UICorner"); dotc.CornerRadius = UDim.new(1, 0); dotc.Parent = dot

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 16)
title.Position = UDim2.fromOffset(28, 3)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = TXT
title.Text = "sleepvd"
title.Parent = top

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -60, 0, 12)
subtitle.Position = UDim2.fromOffset(28, 18)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 9
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.TextColor3 = SUB
subtitle.Text = "violence district"
subtitle.Parent = top

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(20, 20)
close.Position = UDim2.new(1, -32, 0, 7)
close.BackgroundColor3 = CHIP
close.BorderSizePixel = 0
close.Font = Enum.Font.GothamBold
close.TextSize = 11
close.TextColor3 = SUB
close.Text = "x"
close.AutoButtonColor = false
close.Parent = top
local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(1, 0); cc.Parent = close
close.MouseButton1Click:Connect(function() main.Visible = false end)

local body = Instance.new("Frame")
body.Size = UDim2.new(1, -20, 1, -48)
body.Position = UDim2.fromOffset(10, 40)
body.BackgroundTransparency = 1
body.Parent = main

local side = Instance.new("Frame")
side.Size = UDim2.fromOffset(126, 1)
side.BackgroundColor3 = SIDE
side.BorderSizePixel = 0
side.Parent = body
local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 10); sc.Parent = side
local ss = Instance.new("UIStroke"); ss.Color = LINE; ss.Thickness = 1; ss.Parent = side
local slay = Instance.new("UIListLayout")
slay.Padding = UDim.new(0, 3)
slay.SortOrder = Enum.SortOrder.LayoutOrder
slay.Parent = side
local spad = Instance.new("UIPadding")
spad.PaddingLeft, spad.PaddingRight = UDim.new(0, 5), UDim.new(0, 5)
spad.PaddingTop, spad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
spad.Parent = side

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -134, 1, 0)
content.Position = UDim2.fromOffset(134, 0)
content.BackgroundTransparency = 1
content.Parent = body

local pages, tabs = {}, {}

local function page(id)
    local f = Instance.new("ScrollingFrame")
    f.Size = UDim2.fromScale(1, 1)
    f.BackgroundTransparency = 1
    f.BorderSizePixel = 0
    f.ScrollBarThickness = 2
    f.ScrollBarImageColor3 = ACCENT
    f.ScrollBarImageTransparency = 0.4
    f.CanvasSize = UDim2.new()
    f.AutomaticCanvasSize = Enum.AutomaticSize.Y
    f.Visible = false
    f.Parent = content
    local l = Instance.new("UIListLayout")
    l.Padding = UDim.new(0, 4)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Parent = f
    pages[id] = f
    return f
end

local activeTab

local function setTab(id)
    activeTab = id
    for k, p in pairs(pages) do p.Visible = (k == id) end
    for k, b in pairs(tabs) do
        if k == id then
            b.BackgroundColor3 = ACCENT
            b.TextColor3 = BG
        else
            b.BackgroundColor3 = CHIP
            b.TextColor3 = SUB
        end
    end
end

local function tab(id, label, order)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 26)
    b.BackgroundColor3 = CHIP
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.TextColor3 = SUB
    b.Text = label
    b.AutoButtonColor = false
    b.LayoutOrder = order
    b.Parent = side
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = b
    tabs[id] = b
    b.MouseButton1Click:Connect(function() setTab(id) end)
    page(id)
end

local Swatches, Binds, Toggles, Labels, Knobs, Values, TrackApply = {}, {}, {}, {}, {}, {}, {}
local listening, dragTrack

local function refresh(id)
    local sw, b, tg, lb, kn = Swatches[id], Binds[id], Toggles[id], Labels[id], Knobs[id]
    local on = State.enabled[id]
    if sw then sw.BackgroundColor3 = State.colors[id] end
    if lb then lb.TextColor3 = on and TXT or SUB end
    if tg then
        TS:Create(tg, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            BackgroundColor3 = on and ACCENT or CHIP,
        }):Play()
    end
    if kn then
        TS:Create(kn, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = on and UDim2.fromOffset(19, 2) or UDim2.fromOffset(2, 2),
        }):Play()
    end
    if b then
        local k = State.binds[id]
        b.Text = listening == id and "..." or (k and k.Name or "-")
        b.TextColor3 = k and TXT or SUB
    end
    local v = Values[id]
    if v then
        if id == "fov" then v.Text = tostring(math.floor(State.fov))
        elseif id == "cap" then v.Text = tostring(math.floor(State.cap)) end
    end
end

local handlers = {
    fov      = function(v) if v then applyFov() end end,
    labels   = function() end,
    noslow   = function(v) if not v then Turn.base = nil end end,
    snap     = function(v)
        local hum = localHumanoid()
        if hum then hum.AutoRotate = not v end
    end,
    headless = function(v) pcall(applyHeadless, v) end,
    korblox  = function(v) pcall(applyKorblox, v) end,
    boost    = function() syncBoost() end,
    shadows  = function() syncBoost() end,
    fx       = function() syncBoost() end,
    parts    = function() syncBoost() end,
}
for _, id in ipairs({"Pallets", "Windows", "Generators", "Exits"}) do
    handlers[id] = function() scanObjects() end
end

local function setEnabled(id, v)
    State.enabled[id] = v
    refresh(id)
    local h = handlers[id]
    if h then pcall(h, v) end
    save()
end

local function hitButton(row, pos)
    for _, d in ipairs(row:GetDescendants()) do
        if d:IsA("GuiObject") and (d:IsA("TextButton") or d.Name == "noClick") then
            local p, s = d.AbsolutePosition, d.AbsoluteSize
            if pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y then
                return true
            end
        end
    end
    return false
end

local function section(col, label)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 16)
    f.BackgroundTransparency = 1
    f.Parent = col

    local t = Instance.new("TextLabel")
    t.Size = UDim2.fromOffset(110, 16)
    t.BackgroundTransparency = 1
    t.Font = Enum.Font.GothamBold
    t.TextSize = 9
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextColor3 = ACCENT
    t.Text = label
    t.Parent = f

    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, -116, 0, 1)
    line.Position = UDim2.fromOffset(116, 8)
    line.BackgroundColor3 = LINE
    line.BorderSizePixel = 0
    line.Parent = f
end

local function baseRow(col, id, label, height, variant)
    local h = height or 30
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, -6, 0, h)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.Parent = col
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = r
    local rs = Instance.new("UIStroke"); rs.Color = LINE; rs.Thickness = 1; rs.Parent = r
    local sca = Instance.new("UIScale"); sca.Parent = r

    local txt = Instance.new("TextLabel")
    if variant == "slider" then
        txt.Size = UDim2.new(1, -112, 0, 16)
        txt.Position = UDim2.fromOffset(10, 7)
    elseif variant == "swatch" then
        txt.Size = UDim2.new(1, -134, 1, 0)
        txt.Position = UDim2.fromOffset(30, 0)
    else
        txt.Size = UDim2.new(1, -100, 1, 0)
        txt.Position = UDim2.fromOffset(10, 0)
    end
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamMedium
    txt.TextSize = 10
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.TextColor3 = SUB
    txt.TextTruncate = Enum.TextTruncate.AtEnd
    txt.Text = label
    txt.Parent = r
    Labels[id] = txt

    r.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if hitButton(r, i.Position) then return end
        setEnabled(id, not State.enabled[id])
    end)
    r.MouseEnter:Connect(function()
        TS:Create(sca, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.015}):Play()
    end)
    r.MouseLeave:Connect(function()
        TS:Create(sca, TweenInfo.new(0.18), {Scale = 1}):Play()
    end)
    return r
end

local function bindButton(r, id, pos)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(40, 18)
    b.Position = pos or UDim2.new(1, -84, 0.5, -9)
    b.BackgroundColor3 = CHIP
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 9
    b.TextColor3 = SUB
    b.TextTruncate = Enum.TextTruncate.AtEnd
    b.Text = "-"
    b.AutoButtonColor = false
    b.Parent = r
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = b
    Binds[id] = b
    b.MouseButton1Click:Connect(function()
        listening = (listening == id) and nil or id
        refresh(id)
    end)
    b.MouseButton2Click:Connect(function()
        State.binds[id] = nil
        refresh(id)
        save()
    end)
    return b
end

local function toggleButton(r, id, pos)
    local tg = Instance.new("TextButton")
    tg.Size = UDim2.fromOffset(36, 20)
    tg.Position = pos or UDim2.new(1, -42, 0.5, -10)
    tg.BackgroundColor3 = CHIP
    tg.BorderSizePixel = 0
    tg.Text = ""
    tg.AutoButtonColor = false
    tg.Parent = r
    local tgc = Instance.new("UICorner"); tgc.CornerRadius = UDim.new(1, 0); tgc.Parent = tg
    local kn = Instance.new("Frame")
    kn.Size = UDim2.fromOffset(16, 16)
    kn.Position = UDim2.fromOffset(2, 2)
    kn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    kn.BorderSizePixel = 0
    kn.Parent = tg
    local knc = Instance.new("UICorner"); knc.CornerRadius = UDim.new(1, 0); knc.Parent = kn
    Knobs[id] = kn
    Toggles[id] = tg
    tg.MouseButton1Click:Connect(function()
        setEnabled(id, not State.enabled[id])
    end)
end

local function row(col, id, label, swatch)
    local r = baseRow(col, id, label, 30, swatch and "swatch" or nil)
    toggleButton(r, id)
    bindButton(r, id)
    if swatch then
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(14, 14)
        sw.Position = UDim2.fromOffset(10, 8)
        sw.BackgroundColor3 = State.colors[id]
        sw.BorderSizePixel = 0
        sw.Text = ""
        sw.AutoButtonColor = false
        sw.Parent = r
        local sc2 = Instance.new("UICorner"); sc2.CornerRadius = UDim.new(1, 0); sc2.Parent = sw
        local sst = Instance.new("UIStroke"); sst.Color = LINE; sst.Parent = sw
        Swatches[id] = sw
        sw.MouseButton1Click:Connect(function()
            local ap = sw.AbsolutePosition
            openPicker(id, Vector2.new(math.clamp(ap.X - 70, 4, viewport().X - 190), ap.Y + 20))
        end)
    end
end

local function sliderRow(col, id, label, min, max, get, set, fmt)
    local r = baseRow(col, id, label, 50, "slider")
    toggleButton(r, id, UDim2.new(1, -84, 0, 7))
    bindButton(r, id, UDim2.new(1, -44, 0, 32))

    local val = Instance.new("TextLabel")
    val.Size = UDim2.fromOffset(38, 16)
    val.Position = UDim2.new(1, -44, 0, 7)
    val.BackgroundTransparency = 1
    val.Font = Enum.Font.GothamBold
    val.TextSize = 10
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.TextColor3 = TXT
    val.Text = fmt and fmt(get()) or tostring(math.floor(get()))
    val.Parent = r
    Values[id] = val

    local track = Instance.new("Frame")
    track.Name = "noClick"
    track.Size = UDim2.new(1, -62, 0, 6)
    track.Position = UDim2.fromOffset(10, 36)
    track.BackgroundColor3 = CHIP
    track.BorderSizePixel = 0
    track.Parent = r
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

    local fill = Instance.new("Frame")
    fill.Name = "noClick"
    fill.Size = UDim2.new((get() - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = ACCENT
    fill.BorderSizePixel = 0
    fill.Parent = track
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

    local knob = Instance.new("Frame")
    knob.Name = "noClick"
    knob.Size = UDim2.fromOffset(11, 11)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new((get() - min) / (max - min), 0, 0.5, 0)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = track
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1, 0); kc.Parent = knob
    local ks = Instance.new("UIStroke"); ks.Color = LINE; ks.Parent = knob

    local function setv(v)
        v = math.clamp(math.floor(v + 0.5), min, max)
        fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
        knob.Position = UDim2.new((v - min) / (max - min), 0, 0.5, 0)
        val.Text = fmt and fmt(v) or tostring(v)
        pcall(set, v)
        save()
    end

    TrackApply[track] = function(rel) setv(min + rel * (max - min)) end
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragTrack = track
            TrackApply[track]((i.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X)
        end
    end)
end

---------------------------------------------------------------------------
-- PAGES
---------------------------------------------------------------------------
tab("esp", "esp", 1)
local pEsp = pages.esp
section(pEsp, "esp")
for _, f in ipairs(FEATURES) do row(pEsp, f.id, f.label, true) end
row(pEsp, "labels", "labels", false)

tab("player", "player", 2)
local pPlayer = pages.player
section(pPlayer, "player")
row(pPlayer, "noslow", "no turn slow", false)
row(pPlayer, "snap", "snap turn", false)
sliderRow(pPlayer, "fov", "fov", 40, 120, function() return State.fov end, function(v)
    State.fov = v
    if State.enabled.fov then applyFov() end
end)

tab("look", "look", 3)
local pLook = pages.look
section(pLook, "look")
row(pLook, "headless", "headless", false)
row(pLook, "korblox", "korblox leg", false)
section(pLook, "menu")
row(pLook, "menu", "menu", false)

tab("sky", "sky", 4)
local pSky = pages.sky
section(pSky, "sky presets")
local skyGrid = Instance.new("Frame")
skyGrid.Size = UDim2.new(1, -6, 0, 0)
skyGrid.AutomaticSize = Enum.AutomaticSize.Y
skyGrid.BackgroundTransparency = 1
skyGrid.Parent = pSky
local sg = Instance.new("UIGridLayout")
sg.CellSize = UDim2.new(0.333, -4, 0, 26)
sg.CellPadding = UDim2.fromOffset(4, 4)
sg.Parent = skyGrid

local function chip(parent, text, cb)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = CHIP
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 9
    b.TextColor3 = TXT
    b.Text = text
    b.AutoButtonColor = false
    b.Parent = parent
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 7); bc.Parent = b
    b.MouseButton1Click:Connect(function()
        pcall(cb)
        TS:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = ACCENT, TextColor3 = BG}):Play()
        task.delay(0.2, function()
            TS:Create(b, TweenInfo.new(0.25), {BackgroundColor3 = CHIP, TextColor3 = TXT}):Play()
        end)
    end)
end

chip(skyGrid, "off", function() applySky("off") end)
for _, name in ipairs({"night", "space", "sunset", "dusk", "classic", "overcast", "void", "inferno", "ice", "matrix", "blood"}) do
    chip(skyGrid, name, function() applySky(name) end)
end

tab("fps", "fps", 5)
local pFps = pages.fps
section(pFps, "fps boost")
row(pFps, "boost", "fps boost", false)
row(pFps, "shadows", "shadows off", false)
row(pFps, "fx", "effects off", false)
row(pFps, "parts", "particles off", false)
sliderRow(pFps, "cap", "fps cap", 30, 360, function() return State.cap end, function(v)
    State.cap = v
    setCap()
end)

setTab("esp")

---------------------------------------------------------------------------
-- COLOR PICKER
---------------------------------------------------------------------------
local picker, pickerTarget

local function closePicker()
    if picker then picker:Destroy() end
    picker, pickerTarget = nil, nil
end

function openPicker(id, pos)
    if pickerTarget == id then closePicker() return end
    closePicker()
    pickerTarget = id

    local p = Instance.new("Frame")
    p.Size = UDim2.fromOffset(172, 116)
    p.Position = UDim2.fromOffset(pos.X, pos.Y)
    p.BackgroundColor3 = BG
    p.BorderSizePixel = 0
    p.ZIndex = 20
    p.Parent = gui
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 12); pc.Parent = p
    local ps = Instance.new("UIStroke"); ps.Color = LINE; ps.Thickness = 1.5; ps.Parent = p
    local psc = Instance.new("UIScale"); psc.Scale = 0.9; psc.Parent = p
    TS:Create(psc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    picker = p

    local head = Instance.new("TextLabel")
    head.Size = UDim2.new(1, -30, 0, 20)
    head.Position = UDim2.fromOffset(10, 6)
    head.BackgroundTransparency = 1
    head.Font = Enum.Font.GothamBold
    head.TextSize = 10
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.TextColor3 = SUB
    head.Text = id:lower()
    head.ZIndex = 21
    head.Parent = p

    local x = Instance.new("TextButton")
    x.Size = UDim2.fromOffset(16, 16)
    x.Position = UDim2.new(1, -24, 0, 8)
    x.BackgroundTransparency = 1
    x.Font = Enum.Font.GothamBold
    x.TextSize = 11
    x.TextColor3 = SUB
    x.Text = "x"
    x.ZIndex = 21
    x.Parent = p
    x.MouseButton1Click:Connect(closePicker)

    local prev = Instance.new("Frame")
    prev.Size = UDim2.fromOffset(30, 14)
    prev.Position = UDim2.new(1, -58, 0, 9)
    prev.BackgroundColor3 = State.colors[id]
    prev.BorderSizePixel = 0
    prev.ZIndex = 21
    prev.Parent = p
    local prc = Instance.new("UICorner"); prc.CornerRadius = UDim.new(1, 0); prc.Parent = prev

    local col = State.colors[id]
    local chans = {math.floor(col.R * 255), math.floor(col.G * 255), math.floor(col.B * 255)}

    local function push()
        local c = Color3.fromRGB(chans[1], chans[2], chans[3])
        State.colors[id] = c
        prev.BackgroundColor3 = c
        if Swatches[id] then Swatches[id].BackgroundColor3 = c end
        applyColor(id)
        save()
    end

    for i = 1, 3 do
        local y = 30 + (i - 1) * 25
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromOffset(12, 14)
        lbl.Position = UDim2.fromOffset(10, y - 4)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 9
        lbl.TextColor3 = SUB
        lbl.Text = ({"r", "g", "b"})[i]
        lbl.ZIndex = 21
        lbl.Parent = p

        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -52, 0, 6)
        track.Position = UDim2.fromOffset(26, y)
        track.BackgroundColor3 = CHIP
        track.BorderSizePixel = 0
        track.ZIndex = 21
        track.Parent = p
        local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(chans[i] / 255, 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(chans[1], chans[2], chans[3])
        fill.BorderSizePixel = 0
        fill.ZIndex = 21
        fill.Parent = track
        local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(10, 10)
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.Position = UDim2.new(chans[i] / 255, 0, 0.5, 0)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        knob.ZIndex = 22
        knob.Parent = track
        local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1, 0); kc.Parent = knob
        local ks = Instance.new("UIStroke"); ks.Color = LINE; ks.Parent = knob

        local num = Instance.new("TextLabel")
        num.Size = UDim2.fromOffset(20, 14)
        num.Position = UDim2.new(1, -24, 0, y - 4)
        num.BackgroundTransparency = 1
        num.Font = Enum.Font.GothamBold
        num.TextSize = 9
        num.TextColor3 = SUB
        num.Text = tostring(chans[i])
        num.ZIndex = 21
        num.Parent = p

        local function setc(v)
            v = math.clamp(math.floor(v + 0.5), 0, 255)
            chans[i] = v
            fill.Size = UDim2.new(v / 255, 0, 1, 0)
            knob.Position = UDim2.new(v / 255, 0, 0.5, 0)
            num.Text = tostring(v)
            fill.BackgroundColor3 = Color3.fromRGB(chans[1], chans[2], chans[3])
            push()
        end

        TrackApply[track] = function(rel) setc(rel * 255) end
        track.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                dragTrack = track
                setc((inp.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X * 255)
            end
        end)
    end
end

UIS.InputChanged:Connect(function(i)
    if not dragTrack or i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local f = TrackApply[dragTrack]
    if f then f((i.Position.X - dragTrack.AbsolutePosition.X) / dragTrack.AbsoluteSize.X) end
end)

UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then dragTrack = nil end
end)

---------------------------------------------------------------------------
-- DRAG + CLAMP
---------------------------------------------------------------------------
local dragStart, startPos

local function clampPos(x, y)
    local vp = viewport()
    return math.clamp(x, 0, math.max(vp.X - main.AbsoluteSize.X, 0)),
           math.clamp(y, 0, math.max(vp.Y - main.AbsoluteSize.Y, 0))
end

top.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragStart = i.Position
        startPos = main.Position
    end
end)

UIS.InputChanged:Connect(function(i)
    if not dragStart or i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
    local d = i.Position - dragStart
    local x, y = clampPos(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
    main.Position = UDim2.fromOffset(x, y)
end)

UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then dragStart = nil end
end)

---------------------------------------------------------------------------
-- BINDS
---------------------------------------------------------------------------
UIS.InputBegan:Connect(function(i, gpe)
    if gpe then return end
    if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if listening then
        State.binds[listening] = i.KeyCode
        local id = listening
        listening = nil
        refresh(id)
        save()
        return
    end
    for id, k in pairs(State.binds) do
        if k == i.KeyCode then
            if id == "menu" then
                main.Visible = not main.Visible
                if main.Visible then
                    mscale.Scale = 0.94
                    TS:Create(mscale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
                else
                    closePicker()
                end
            else
                setEnabled(id, not State.enabled[id])
            end
        end
    end
end)

---------------------------------------------------------------------------
-- LOOPS
---------------------------------------------------------------------------
local conn = RS.RenderStepped:Connect(function(dt)
    pcall(updateESP, dt)
    if State.enabled.fov then pcall(applyFov) end
end)

local stepped = RS.Stepped:Connect(function()
    if State.enabled.snap then pcall(snapStep) end
    if State.enabled.noslow then pcall(turnAssist) end
end)

local objAcc = 0
local scanConn = RS.Heartbeat:Connect(function(dt)
    objAcc = objAcc + dt
    if objAcc < 1.5 then return end
    objAcc = 0
    if State.enabled.Pallets or State.enabled.Windows or State.enabled.Generators or State.enabled.Exits then
        pcall(scanObjects)
    end
end)

local slowAcc = 0
local slowConn = RS.Heartbeat:Connect(function(dt)
    slowAcc = slowAcc + dt
    if slowAcc < 0.5 then return end
    slowAcc = 0
    if State.enabled.korblox then pcall(korTick) end
end)

local skyAcc = 0
local skyConn = RS.Heartbeat:Connect(function(dt)
    if SkyMode == "off" then return end
    skyAcc = skyAcc + dt
    if skyAcc < 1 then return end
    skyAcc = 0
    pcall(skySync)
end)

LP.CharacterAdded:Connect(function(char)
    task.spawn(function()
        char:WaitForChild("Humanoid", 6)
        task.wait(0.5)
        Turn.base = nil
        if State.enabled.headless then pcall(applyHeadless, true) end
        if State.enabled.korblox then pcall(applyKorblox, true) end
        if State.enabled.snap then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum.AutoRotate = false end
        end
    end)
end)

for _, f in ipairs(FEATURES) do refresh(f.id) end
for _, id in ipairs({"fov", "cap", "noslow", "snap", "headless", "korblox", "boost", "shadows", "fx", "parts", "labels", "menu"}) do refresh(id) end

if State.enabled.boost then pcall(syncBoost) end
if State.enabled.headless then pcall(applyHeadless, true) end
if State.enabled.korblox then pcall(applyKorblox, true) end

mscale.Scale = 0.94
TS:Create(mscale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

---------------------------------------------------------------------------
-- UNLOAD
---------------------------------------------------------------------------
getgenv().sleepvd_unload = function()
    conn:Disconnect(); stepped:Disconnect(); scanConn:Disconnect(); slowConn:Disconnect(); skyConn:Disconnect()
    local hum = localHumanoid()
    if hum then hum.AutoRotate = true end
    local char = LP.Character
    if char then pcall(clearKorblox, char) end
    pcall(applyHeadless, false)
    State.enabled.boost = false
    pcall(syncBoost)
    pcall(applySky, "off")
    for _, recs in pairs(Store) do
        for _, rec in pairs(recs) do dropRec(rec) end
    end
    for _, hl in pairs(pool) do pcall(function() hl:Destroy() end) end
    pcall(function() gui:Destroy() end)
    getgenv().sleepvd_unload = nil
end
