--[[ sleepvd ]]
if getgenv and getgenv().sleepvd_unload then pcall(getgenv().sleepvd_unload) end

local Players = game:GetService("Players")
local RS      = game:GetService("RunService")
local UIS     = game:GetService("UserInputService")
local WS      = game:GetService("Workspace")
local HS      = game:GetService("HttpService")
local CS      = game:GetService("CollectionService")
local TS      = game:GetService("TweenService")
local RSS     = game:GetService("ReplicatedStorage")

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
    speed = 21, fov = 70, speedMode = "stealth",
    labels = true,
    vacuumRadius = 45, vacuumMode = "teleport",
}
for _, f in ipairs(FEATURES) do
    State.enabled[f.id] = false
    State.colors[f.id]  = f.def
end
for _, id in ipairs({"speed", "fov", "noslow", "snap", "labels", "menu", "vacuum", "vacuumMode", "vacuumRadius", "vacuumAuto"}) do
    State.enabled[id] = false
end
State.enabled.labels = true
State.binds.menu   = Enum.KeyCode.RightShift
State.binds.vacuum = Enum.KeyCode.X

---------------------------------------------------------------------------
-- CONFIG
---------------------------------------------------------------------------
local PATH = "sleepvd.json"

local function save()
    local d = {
        enabled = {}, binds = {}, colors = {},
        speed = State.speed, fov = State.fov, mode = State.speedMode,
        vRad = State.vacuumRadius, vMode = State.vacuumMode,
    }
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
    if type(d.speed) == "number" then State.speed = math.clamp(d.speed, 8, 200) end
    if type(d.fov) == "number"   then State.fov = math.clamp(d.fov, 40, 120) end
    if type(d.mode) == "string"  then State.speedMode = d.mode end
    if type(d.vRad) == "number"  then State.vacuumRadius = math.clamp(d.vRad, 8, 120) end
    if type(d.vMode) == "string" then State.vacuumMode = d.vMode end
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

local function nearestKiller(maxDist)
    local hum = localHumanoid()
    local root = hum and hum.RootPart
    if not root then return nil end
    local best, bestD
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp and isKiller(plr, plr.Character) then
                local d = (hrp.Position - root.Position).Magnitude
                if d <= maxDist and (not bestD or d < bestD) then best, bestD = hrp, d end
            end
        end
    end
    return best, bestD
end

---------------------------------------------------------------------------
-- SPEED (stealth)
---------------------------------------------------------------------------
local SpeedBase = {}
local speedCur

local function restoreSpeed()
    for hum, base in pairs(SpeedBase) do
        if hum and hum.Parent then hum.WalkSpeed = base end
    end
    speedCur = nil
end

local function speedStep(dt)
    if not State.enabled.speed then return end
    local hum = localHumanoid()
    if not hum or hum.Health <= 0 then return end
    local root = hum.RootPart
    if not root then return end

    if SpeedBase[hum] == nil then SpeedBase[hum] = hum.WalkSpeed end
    if speedCur == nil then speedCur = hum.WalkSpeed end

    local target = State.speed
    local moving = hum.MoveDirection.Magnitude > 0.1

    -- снятие штрафа за поворот: мгновенный возврат скорости
    if State.enabled.noslow and moving and hum.WalkSpeed < target - 0.3 then
        hum.WalkSpeed = target
        speedCur = target
    end

    if State.speedMode == "stealth" then
        local jit = target + math.sin(tick() * 2.3) * 0.11
        if hum.WalkSpeed < jit - 0.15 then
            speedCur = jit
            hum.WalkSpeed = jit
        elseif math.abs(hum.WalkSpeed - speedCur) > 0.05 then
            speedCur = speedCur + (jit - speedCur) * math.clamp(dt * 4, 0, 1)
            hum.WalkSpeed = speedCur
        end
        return
    end

    speedCur = speedCur + (target - speedCur) * math.clamp(dt * 9, 0, 1)
    if math.abs(hum.WalkSpeed - speedCur) > 0.05 then hum.WalkSpeed = speedCur end

    if State.speedMode == "safe" or not moving then return end

    local v = root.AssemblyLinearVelocity
    local mv = hum.MoveDirection
    if State.speedMode == "velocity" then
        local want = mv.Unit * State.speed
        local a = math.clamp(dt * 16, 0, 1)
        root.AssemblyLinearVelocity = Vector3.new(
            v.X + (want.X - v.X) * a,
            v.Y,
            v.Z + (want.Z - v.Z) * a
        )
    elseif State.speedMode == "cframe" then
        root.CFrame = root.CFrame + mv.Unit * (State.speed * dt)
        root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
    end
end

---------------------------------------------------------------------------
-- SNAP TURN
---------------------------------------------------------------------------
local function snapStep()
    if not State.enabled.snap then return end
    local hum = localHumanoid()
    local root = hum and hum.RootPart
    if not root or hum.Health <= 0 then return end
    local cam = WS.CurrentCamera
    if not cam then return end
    local look = cam.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then return end
    hum.AutoRotate = false
    root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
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
-- ESP
---------------------------------------------------------------------------
local HL_MAX = 30
local pool, Store = {}, {}
for _, f in ipairs(FEATURES) do Store[f.id] = {} end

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

---------------------------------------------------------------------------
-- OBJECT SCAN
---------------------------------------------------------------------------
local ObjCache = {}

local function scanObjects()
    for _, f in ipairs(FEATURES) do
        if f.kind == "obj" and State.enabled[f.id] then
            local map = {}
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
                        local key = (hit:IsA("Model") and hit) or d
                        local cur = map[key]
                        if not cur or d.Size.Magnitude > cur.Size.Magnitude then map[key] = d end
                    end
                end
            end
            ObjCache[f.id] = map
        end
    end
end

---------------------------------------------------------------------------
-- UPDATE
---------------------------------------------------------------------------
local list = {}

local function add(adornee, pos, dist, id, ent, text)
    list[#list + 1] = {a = adornee, p = pos, d = dist, id = id, e = ent, t = text}
end

local function updateESP()
    if not Camera then return end
    table.clear(list)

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
            local map = ObjCache[f.id]
            if map then
                for key, part in pairs(map) do
                    if part.Parent then
                        add(key, part.Position, (camPos - part.Position).Magnitude, f.id, key, f.tag)
                    end
                end
            end
        end
    end

    table.sort(list, function(a, b) return a.d < b.d end)

    local used = 0
    for i = 1, math.min(#list, HL_MAX) do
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

    for i = 1, #list do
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
                    rec.name.Text = it.t
                    rec.name.Position = Vector2.new(x, y - 18)
                    rec.name.Visible = true
                    rec.dist.Text = math.floor(it.d) .. "m"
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
                local gone
                if ent:IsA("Player") then
                    gone = not (ent.Character and ent.Character.Parent)
                else
                    gone = not ent.Parent
                end
                if gone or not on then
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
-- VACUUM 1.9.3
---------------------------------------------------------------------------
local Vacuum = {cd = 0, used = {}}
local PalletT, PalletL = 0, {}
local RemoteT, RemoteL = 0, {}

local function palletRemotes()
    if tick() - RemoteT < 8 and #RemoteL > 0 then return RemoteL end
    RemoteT = tick()
    local t = {}
    for _, d in ipairs(RSS:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") then
            local n = d.Name:lower()
            if n:find("pallet") or n:find("drop") or n:find("stun") then t[#t + 1] = d end
        end
    end
    RemoteL = t
    return t
end

local function hasPalletAncestor(d)
    local node = d
    for _ = 1, 4 do
        if not node or node == WS then return false end
        if node.Name:lower():find("pallet", 1, true) then return true end
        node = node.Parent
    end
    return false
end

local function pallets()
    if tick() - PalletT < 4 then return PalletL end
    PalletT = tick()
    local t = {}
    for _, d in ipairs(WS:GetDescendants()) do
        if d:IsA("BasePart") and hasPalletAncestor(d) then t[#t + 1] = d end
    end
    PalletL = t
    return t
end

local function nearestPallet(maxDist)
    local hum = localHumanoid()
    local root = hum and hum.RootPart
    if not root then return nil end
    local origin = root.Position
    local best, bestModel, bestD, fb, fbModel, fbD
    for _, part in ipairs(pallets()) do
        if part.Parent then
            local d = (part.Position - origin).Magnitude
            if d <= maxDist then
                local model = part:FindFirstAncestorOfClass("Model") or part
                local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt and prompt.Enabled then
                    if not bestD or d < bestD then best, bestModel, bestD = part, model, d end
                else
                    if not fbD or d < fbD then fb, fbModel, fbD = part, model, d end
                end
            end
        end
    end
    if best then return best, bestModel, bestD end
    return fb, fbModel, fbD
end

local function firePallet(model, part)
    local targets = {model}
    if part and part ~= model then targets[#targets + 1] = part end
    for _, t in ipairs(targets) do
        for _, d in ipairs(t:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                pcall(function() d:InputHoldBegin() end)
                task.delay(math.max(d.HoldDuration or 0, 0.02) + 0.02, function()
                    pcall(function() d:InputHoldEnd() end)
                end)
            end
        end
    end
    for _, r in ipairs(palletRemotes()) do
        pcall(function() r:FireServer(model) end)
        if part and part ~= model then pcall(function() r:FireServer(part) end) end
    end
    if keypress then
        pcall(function()
            keypress(0x45)
            task.wait(0.04)
            keyrelease(0x45)
        end)
    end
end

local function isCarried()
    local hum = localHumanoid()
    if not hum then return false end
    if hum.PlatformStand then return true end
    local _, d = nearestKiller(9)
    return d ~= nil
end

local function vacuumDrop()
    if not State.enabled.vacuum then return end
    local now = tick()
    if now < Vacuum.cd then return end
    local hum = localHumanoid()
    local root = hum and hum.RootPart
    if not root or hum.Health <= 0 then return end

    local part, model = nearestPallet(State.vacuumRadius)
    if not part or not model then return end
    if Vacuum.used[model] and now - Vacuum.used[model] < 3 then return end
    Vacuum.used[model] = now
    Vacuum.cd = now + 0.5

    if State.vacuumMode == "teleport" then
        local back, vel = root.CFrame, root.AssemblyLinearVelocity
        root.CFrame = CFrame.new(Vector3.new(part.Position.X, part.Position.Y - 1.2, part.Position.Z))
        task.delay(0.05, function() firePallet(model, part) end)
        task.delay(0.18, function()
            if root and root.Parent then
                root.CFrame = back
                root.AssemblyLinearVelocity = vel
            end
        end)
    else
        firePallet(model, part)
    end
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local BG     = Color3.fromRGB(8, 12, 16)
local ROW    = Color3.fromRGB(14, 21, 27)
local CHIP   = Color3.fromRGB(23, 35, 44)
local LINE   = Color3.fromRGB(32, 60, 74)
local TXT    = Color3.fromRGB(214, 240, 248)
local SUB    = Color3.fromRGB(104, 140, 156)
local ACCENT = Color3.fromRGB(0, 220, 240)
local COLW   = 200

local gui = Instance.new("ScreenGui")
gui.Name = "sleepvd"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5000
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local function viewport()
    local cam = WS.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(640, 0)
main.AutomaticSize = Enum.AutomaticSize.Y
main.Position = UDim2.fromOffset(18, 60)
main.BackgroundColor3 = BG
main.BorderSizePixel = 0
main.Parent = gui

local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(640, 700)
limit.Parent = main

local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 14); mc.Parent = main
local ms = Instance.new("UIStroke");  ms.Color = LINE; ms.Thickness = 1.5; ms.Parent = main
local mscale = Instance.new("UIScale"); mscale.Parent = main

local mlay = Instance.new("UIListLayout")
mlay.SortOrder = Enum.SortOrder.LayoutOrder
mlay.Padding = UDim.new(0, 8)
mlay.Parent = main

local mpad = Instance.new("UIPadding")
mpad.PaddingLeft, mpad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
mpad.PaddingTop, mpad.PaddingBottom = UDim.new(0, 14), UDim.new(0, 14)
mpad.Parent = main

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 30)
top.BackgroundTransparency = 1
top.LayoutOrder = 1
top.Parent = main

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(8, 8)
dot.Position = UDim2.fromOffset(0, 5)
dot.BackgroundColor3 = ACCENT
dot.BorderSizePixel = 0
dot.Parent = top
local dotc = Instance.new("UICorner"); dotc.CornerRadius = UDim.new(1, 0); dotc.Parent = dot

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 16)
title.Position = UDim2.fromOffset(14, 1)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = TXT
title.Text = "sleepvd"
title.Parent = top

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -40, 0, 12)
subtitle.Position = UDim2.fromOffset(14, 16)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 9
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.TextColor3 = SUB
subtitle.Text = "violence district"
subtitle.Parent = top

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(20, 20)
close.Position = UDim2.new(1, -20, 0, 5)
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
body.Size = UDim2.new(1, 0, 0, 0)
body.AutomaticSize = Enum.AutomaticSize.Y
body.BackgroundTransparency = 1
body.LayoutOrder = 2
body.Parent = main

local blay = Instance.new("UIListLayout")
blay.FillDirection = Enum.FillDirection.Horizontal
blay.Padding = UDim.new(0, 6)
blay.SortOrder = Enum.SortOrder.LayoutOrder
blay.Parent = body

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
        if id == "speed" then v.Text = tostring(math.floor(State.speed))
        elseif id == "fov" then v.Text = tostring(math.floor(State.fov))
        elseif id == "vacuumRadius" then v.Text = tostring(math.floor(State.vacuumRadius))
        elseif id == "vacuumMode" then v.Text = State.vacuumMode end
    end
end

local handlers = {
    speed  = function(v) if not v then restoreSpeed() end end,
    fov    = function(v) if v then applyFov() end end,
    snap   = function(v) if not v then local h = localHumanoid(); if h then h.AutoRotate = true end end end,
    labels = function() end,
    vacuum = function(v) if v then Vacuum.cd = 0 end end,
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

local function column(order)
    local c = Instance.new("Frame")
    c.Size = UDim2.fromOffset(COLW, 0)
    c.AutomaticSize = Enum.AutomaticSize.Y
    c.BackgroundTransparency = 1
    c.LayoutOrder = order
    c.Parent = body
    local l = Instance.new("UIListLayout")
    l.Padding = UDim.new(0, 4)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Parent = c
    return c
end

local function section(col, label)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 16)
    f.BackgroundTransparency = 1
    f.Parent = col

    local t = Instance.new("TextLabel")
    t.Size = UDim2.fromOffset(90, 16)
    t.BackgroundTransparency = 1
    t.Font = Enum.Font.GothamBold
    t.TextSize = 9
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextColor3 = ACCENT
    t.Text = label
    t.Parent = f

    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, -96, 0, 1)
    line.Position = UDim2.fromOffset(96, 8)
    line.BackgroundColor3 = LINE
    line.BorderSizePixel = 0
    line.Parent = f
end

local function baseRow(col, id, label, height, variant)
    local h = height or 28
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, 0, 0, h)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.Parent = col
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = r
    local rs = Instance.new("UIStroke"); rs.Color = LINE; rs.Thickness = 1; rs.Parent = r
    local sc = Instance.new("UIScale"); sc.Parent = r

    local txt = Instance.new("TextLabel")
    if variant == "slider" then
        txt.Size = UDim2.new(1, -116, 0, 16)
        txt.Position = UDim2.fromOffset(10, 6)
    elseif variant == "swatch" then
        txt.Size = UDim2.new(1, -138, 1, 0)
        txt.Position = UDim2.fromOffset(30, 0)
    else
        txt.Size = UDim2.new(1, -104, 1, 0)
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
        TS:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.015}):Play()
    end)
    r.MouseLeave:Connect(function()
        TS:Create(sc, TweenInfo.new(0.18), {Scale = 1}):Play()
    end)
    return r
end

local function bindButton(r, id, pos)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(42, 17)
    b.Position = pos or UDim2.new(1, -50, 0.5, -8.5)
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
    tg.Position = pos or UDim2.new(1, -92, 0.5, -10)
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
    local r = baseRow(col, id, label, 28, swatch and "swatch" or nil)
    toggleButton(r, id)
    bindButton(r, id)
    if swatch then
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(14, 14)
        sw.Position = UDim2.fromOffset(10, 7)
        sw.BackgroundColor3 = State.colors[id]
        sw.BorderSizePixel = 0
        sw.Text = ""
        sw.AutoButtonColor = false
        sw.Parent = r
        local sc2 = Instance.new("UICorner"); sc2.CornerRadius = UDim.new(1, 0); sc2.Parent = sw
        local ss = Instance.new("UIStroke"); ss.Color = LINE; ss.Parent = sw
        Swatches[id] = sw
        sw.MouseButton1Click:Connect(function()
            local ap = sw.AbsolutePosition
            openPicker(id, Vector2.new(math.clamp(ap.X - 70, 4, viewport().X - 190), ap.Y + 20))
        end)
    end
end

local function sliderRow(col, id, label, min, max, get, set, fmt)
    local r = baseRow(col, id, label, 48, "slider")
    toggleButton(r, id)
    bindButton(r, id, UDim2.new(1, -50, 0, 30))

    local val = Instance.new("TextLabel")
    val.Size = UDim2.fromOffset(46, 16)
    val.Position = UDim2.new(1, -50, 0, 6)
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
    track.Size = UDim2.new(1, -64, 0, 6)
    track.Position = UDim2.fromOffset(10, 34)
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

local function cycleRow(col, id, label, options, get, set)
    local r = baseRow(col, id, label)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(70, 17)
    btn.Position = UDim2.new(1, -78, 0.5, -8.5)
    btn.BackgroundColor3 = CHIP
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9
    btn.TextColor3 = TXT
    btn.Text = get()
    btn.AutoButtonColor = false
    btn.Parent = r
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = btn
    Values[id] = btn
    btn.MouseButton1Click:Connect(function()
        local cur, idx = get(), 1
        for i, o in ipairs(options) do if o == cur then idx = i end end
        local nxt = options[(idx % #options) + 1]
        set(nxt)
        btn.Text = nxt
        save()
    end)
end

local colEsp = column(1)
section(colEsp, "esp")
for _, f in ipairs(FEATURES) do row(colEsp, f.id, f.label, true) end
row(colEsp, "labels", "labels", false)

local colPlayer = column(2)
section(colPlayer, "player")
sliderRow(colPlayer, "speed", "speed", 8, 200, function() return State.speed end, function(v) State.speed = v end)
cycleRow(colPlayer, "speedmode", "mode", {"stealth", "safe", "velocity", "cframe"},
    function() return State.speedMode end,
    function(v) State.speedMode = v end)
row(colPlayer, "noslow", "no turn slow", false)
row(colPlayer, "snap", "snap turn", false)
sliderRow(colPlayer, "fov", "fov", 40, 120, function() return State.fov end, function(v)
    State.fov = v
    if State.enabled.fov then applyFov() end
end)

local colVac = column(3)
section(colVac, "vacuum 1.9.3")
row(colVac, "vacuum", "vacuum", false)
cycleRow(colVac, "vacuumMode", "mode", {"teleport", "remote"},
    function() return State.vacuumMode end,
    function(v) State.vacuumMode = v end)
sliderRow(colVac, "vacuumRadius", "radius", 8, 120, function() return State.vacuumRadius end, function(v) State.vacuumRadius = v end)
row(colVac, "vacuumAuto", "auto on carry", false)
row(colVac, "menu", "menu", false)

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
                    mscale.Scale = 0.92
                    TS:Create(mscale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
                else
                    closePicker()
                end
            elseif id == "vacuum" then
                pcall(vacuumDrop)
            else
                setEnabled(id, not State.enabled[id])
            end
        end
    end
end)

---------------------------------------------------------------------------
-- LOOPS
---------------------------------------------------------------------------
local conn = RS.RenderStepped:Connect(function()
    pcall(updateESP)
    if State.enabled.fov then pcall(applyFov) end
end)

local stepped = RS.Stepped:Connect(function(_, dt)
    pcall(speedStep, dt)
    pcall(snapStep)
end)

local autoAcc = 0
local autoConn = RS.Heartbeat:Connect(function(dt)
    if not State.enabled.vacuum or not State.enabled.vacuumAuto then return end
    autoAcc = autoAcc + dt
    if autoAcc < 0.1 then return end
    autoAcc = 0
    if tick() < Vacuum.cd then return end
    if isCarried() then pcall(vacuumDrop) end
end)

local objAcc = 0
local scanConn = RS.Heartbeat:Connect(function(dt)
    objAcc = objAcc + dt
    if objAcc < 3 then return end
    objAcc = 0
    if State.enabled.Pallets or State.enabled.Windows or State.enabled.Generators or State.enabled.Exits then
        pcall(scanObjects)
    end
end)

LP.CharacterAdded:Connect(function(char)
    task.spawn(function()
        local hum = char:WaitForChild("Humanoid", 6)
        if not hum then return end
        task.wait(0.25)
        SpeedBase[hum] = hum.WalkSpeed
        speedCur = nil
        if State.enabled.speed then hum.WalkSpeed = State.speed end
        if State.enabled.snap then hum.AutoRotate = false end
    end)
end)

for _, f in ipairs(FEATURES) do refresh(f.id) end
for _, id in ipairs({"speed", "fov", "speedmode", "noslow", "snap", "labels", "menu", "vacuum", "vacuumMode", "vacuumRadius", "vacuumAuto"}) do refresh(id) end

mscale.Scale = 0.92
TS:Create(mscale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

---------------------------------------------------------------------------
-- UNLOAD
---------------------------------------------------------------------------
getgenv().sleepvd_unload = function()
    conn:Disconnect(); stepped:Disconnect(); scanConn:Disconnect(); autoConn:Disconnect()
    pcall(restoreSpeed)
    local hum = localHumanoid()
    if hum then hum.AutoRotate = true end
    for _, recs in pairs(Store) do
        for _, rec in pairs(recs) do dropRec(rec) end
    end
    for _, hl in pairs(pool) do pcall(function() hl:Destroy() end) end
    pcall(function() gui:Destroy() end)
    getgenv().sleepvd_unload = nil
end
