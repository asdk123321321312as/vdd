--[[ sleepvd ]]
if getgenv and getgenv().sleepvd_unload then pcall(getgenv().sleepvd_unload) end

local Players = game:GetService("Players")
local RS      = game:GetService("RunService")
local UIS     = game:GetService("UserInputService")
local WS      = game:GetService("Workspace")
local HS      = game:GetService("HttpService")
local CS      = game:GetService("CollectionService")
local TS      = game:GetService("TweenService")

local LP     = Players.LocalPlayer
local Camera = WS.CurrentCamera
WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = WS.CurrentCamera end)

local Drawing = rawget(getfenv(0), "Drawing") or Drawing

---------------------------------------------------------------------------
-- FEATURES
---------------------------------------------------------------------------
local FEATURES = {
    {id = "Players",    label = "players",    tag = "player",  kind = "player", def = Color3.fromRGB(0, 220, 130)},
    {id = "Killers",    label = "killers",    tag = "killer",  kind = "killer", def = Color3.fromRGB(255, 76, 76)},
    {id = "Pallets",    label = "pallets",    tag = "pallet",  kind = "obj", pats = {"pallet"},           def = Color3.fromRGB(255, 176, 46)},
    {id = "Windows",    label = "windows",    tag = "window",  kind = "obj", pats = {"window", "vault"},  def = Color3.fromRGB(76, 178, 255)},
    {id = "Generators", label = "generators", tag = "gen",     kind = "obj", pats = {"generator", "gen"}, def = Color3.fromRGB(126, 140, 255)},
    {id = "Exits",      label = "exits",      tag = "exit",    kind = "obj", pats = {"exit", "gate"},     def = Color3.fromRGB(206, 118, 255)},
}

local State = {
    enabled = {}, binds = {}, colors = {},
    speed = 24, fov = 70, jumpPower = 50, speedMode = "safe",
    spinDur = 0.55, spinRad = 3, spinDir = "auto", spinAuto = false, spinPulse = true,
    labels = true,
}
for _, f in ipairs(FEATURES) do
    State.enabled[f.id] = false
    State.colors[f.id]  = f.def
end
for _, id in ipairs({"speed", "fov", "jump", "noclip", "spin", "labels", "menu"}) do
    State.enabled[id] = false
end
State.enabled.labels = true
State.binds.menu = Enum.KeyCode.RightShift
State.binds.spin = Enum.KeyCode.Q

---------------------------------------------------------------------------
-- CONFIG
---------------------------------------------------------------------------
local PATH = "sleepvd.json"

local function save()
    local d = {
        enabled = {}, binds = {}, colors = {},
        speed = State.speed, fov = State.fov, jump = State.jumpPower, mode = State.speedMode,
        spinDur = State.spinDur, spinRad = State.spinRad, spinDir = State.spinDir,
        spinAuto = State.spinAuto, spinPulse = State.spinPulse,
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
    if type(d.speed) == "number"    then State.speed = math.clamp(d.speed, 8, 200) end
    if type(d.fov) == "number"      then State.fov = math.clamp(d.fov, 40, 120) end
    if type(d.jump) == "number"     then State.jumpPower = math.clamp(d.jump, 0, 200) end
    if type(d.mode) == "string"     then State.speedMode = d.mode end
    if type(d.spinDur) == "number"  then State.spinDur = math.clamp(d.spinDur, 0.25, 1.2) end
    if type(d.spinRad) == "number"  then State.spinRad = math.clamp(d.spinRad, 1, 7) end
    if type(d.spinDir) == "string"  then State.spinDir = d.spinDir end
    if type(d.spinAuto) == "boolean" then State.spinAuto = d.spinAuto end
    if type(d.spinPulse) == "boolean" then State.spinPulse = d.spinPulse end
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
-- SPEED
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
    if not State.enabled.speed or Spin.active then return end
    local hum = localHumanoid()
    if not hum or hum.Health <= 0 then return end
    local root = hum.RootPart
    if not root then return end

    if SpeedBase[hum] == nil then SpeedBase[hum] = hum.WalkSpeed end
    if speedCur == nil then speedCur = hum.WalkSpeed end

    speedCur = speedCur + (State.speed - speedCur) * math.clamp(dt * 9, 0, 1)
    if math.abs(hum.WalkSpeed - speedCur) > 0.05 then hum.WalkSpeed = speedCur end

    if State.speedMode == "safe" then return end
    local mv = hum.MoveDirection
    if mv.Magnitude < 0.1 then return end

    local v = root.AssemblyLinearVelocity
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
-- 360
---------------------------------------------------------------------------
local Spin = {active = false, t = 0, cd = 0, pivot = nil, radius = 3, start = 0, dir = 1, y = 0}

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

local function spinDirection(root)
    if State.spinDir == "left" then return -1 end
    if State.spinDir == "right" then return 1 end
    local hum = localHumanoid()
    local mv = hum and hum.MoveDirection
    if mv and mv.Magnitude > 0.1 then
        if mv:Dot(root.CFrame.RightVector) >= 0 then return 1 end
        return -1
    end
    local cam = WS.CurrentCamera
    if cam then
        local look = cam.CFrame.LookVector
        if look:Dot(root.CFrame.RightVector) >= 0 then return -1 end
        return 1
    end
    return 1
end

local function startSpin()
    if not State.enabled.spin then return end
    if Spin.active or os.clock() < Spin.cd then return end
    local hum = localHumanoid()
    local root = hum and hum.RootPart
    if not root or hum.Health <= 0 then return end

    local killer, dist = nearestKiller(16)
    local pivot
    if killer then
        pivot = killer.Position
        Spin.radius = math.clamp(dist, 1.1, State.spinRad)
    else
        pivot = root.Position + root.CFrame.LookVector * State.spinRad
        Spin.radius = State.spinRad
    end

    Spin.pivot = pivot
    Spin.y = root.Position.Y
    Spin.start = math.atan2(root.Position.Z - pivot.Z, root.Position.X - pivot.X)
    Spin.dir = spinDirection(root)
    Spin.active = true
    Spin.t = 0
    Spin.cd = os.clock() + State.spinDur + 0.22

    -- срыв хитбокса: короткий боковой сдвиг перед разворотом
    local side = root.CFrame.RightVector * (Spin.dir * 0.9)
    root.CFrame = root.CFrame + side

    hum.AutoRotate = false
    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
end

local function spinStep(dt)
    if not Spin.active then return end
    local hum = localHumanoid()
    local root = hum and hum.RootPart
    if not root or hum.Health <= 0 then
        Spin.active = false
        if hum then hum.AutoRotate = true end
        return
    end

    Spin.t = Spin.t + dt
    local k = math.clamp(Spin.t / State.spinDur, 0, 1)
    local e = k * k * (3 - 2 * k)

    -- спираль: радиус слегка уходит и возвращается, чтобы не крутиться по кругу
    local pulse = 1
    if State.spinPulse then
        pulse = 1 + math.sin(math.pi * e) * 0.22
    end

    local ang = Spin.start + Spin.dir * (math.pi * 2) * e
    local r = Spin.radius * pulse
    local p = Spin.pivot

    -- фиксируем высоту, чтобы не сползать по ступеням
    local ry = root.Position.Y
    Spin.y = Spin.y + (ry - Spin.y) * math.clamp(dt * 12, 0, 1)

    local pos = Vector3.new(p.X + math.cos(ang) * r, Spin.y, p.Z + math.sin(ang) * r)
    root.CFrame = CFrame.lookAt(pos, Vector3.new(p.X, pos.Y, p.Z))
    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)

    if k >= 1 then
        Spin.active = false
        hum.AutoRotate = true
        local fwd = root.CFrame.LookVector
        local sp = math.max(hum.WalkSpeed, 16)
        root.AssemblyLinearVelocity = Vector3.new(fwd.X * sp, 0, fwd.Z * sp)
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
-- JUMP / NOCLIP
---------------------------------------------------------------------------
local function doJump()
    local hum = localHumanoid()
    if not hum or hum.Health <= 0 then return end
    local root = hum.RootPart
    if not root then return end
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    local v = root.AssemblyLinearVelocity
    if v.Y < State.jumpPower * 0.95 then
        root.AssemblyLinearVelocity = Vector3.new(v.X, State.jumpPower, v.Z)
    end
end

UIS.JumpRequest:Connect(function()
    if State.enabled.jump then doJump() end
end)

local noSaved = {}

local function noclipTick()
    if not State.enabled.noclip then return end
    local char = LP.Character
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and d.CanCollide then
            noSaved[d] = true
            d.CanCollide = false
        end
    end
end

local function restoreNoclip()
    for d in pairs(noSaved) do
        if d.Parent then d.CanCollide = true end
    end
    noSaved = {}
end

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

    -- подсветка модели: только ближайшие, движок режет больше 31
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

    -- маркеры и подписи: без ограничения, видны по всей карте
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
                if State.enabled.labels then
                    rec.name.Text = it.t
                    rec.name.Position = Vector2.new(x, y - 18)
                    rec.name.Visible = true
                    rec.dist.Text = math.floor(it.d) .. "m"
                    rec.dist.Position = Vector2.new(x, y + 6)
                    rec.dist.Visible = true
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
-- UI
---------------------------------------------------------------------------
local BG     = Color3.fromRGB(243, 239, 232)
local ROW    = Color3.fromRGB(252, 250, 246)
local CHIP   = Color3.fromRGB(232, 226, 216)
local LINE   = Color3.fromRGB(210, 201, 189)
local TXT    = Color3.fromRGB(43, 39, 36)
local SUB    = Color3.fromRGB(146, 136, 126)
local ACCENT = Color3.fromRGB(84, 196, 138)
local COLW   = 186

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
main.Size = UDim2.fromOffset(592, 0)
main.AutomaticSize = Enum.AutomaticSize.Y
main.Position = UDim2.fromOffset(18, 60)
main.BackgroundColor3 = BG
main.BorderSizePixel = 0
main.Parent = gui

local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(592, 660)
limit.Parent = main

local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 16); mc.Parent = main
local ms = Instance.new("UIStroke");  ms.Color = LINE; ms.Thickness = 2; ms.Parent = main
local mscale = Instance.new("UIScale"); mscale.Parent = main

local mlay = Instance.new("UIListLayout")
mlay.SortOrder = Enum.SortOrder.LayoutOrder
mlay.Parent = main

local mpad = Instance.new("UIPadding")
mpad.PaddingLeft, mpad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
mpad.PaddingTop, mpad.PaddingBottom = UDim.new(0, 12), UDim.new(0, 12)
mpad.Parent = main

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 22)
top.BackgroundTransparency = 1
top.LayoutOrder = 1
top.Parent = main

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(8, 8)
dot.Position = UDim2.fromOffset(0, 7)
dot.BackgroundColor3 = ACCENT
dot.BorderSizePixel = 0
dot.Parent = top
local dotc = Instance.new("UICorner"); dotc.CornerRadius = UDim.new(1, 0); dotc.Parent = dot

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.fromOffset(14, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = TXT
title.Text = "sleepvd"
title.Parent = top

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(20, 20)
close.Position = UDim2.new(1, -20, 0, 1)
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
    if Values[id] then
        if id == "speed" then Values[id].Text = tostring(math.floor(State.speed))
        elseif id == "fov" then Values[id].Text = tostring(math.floor(State.fov))
        elseif id == "spinDur" then Values[id].Text = string.format("%.2f", State.spinDur)
        elseif id == "spinRad" then Values[id].Text = tostring(math.floor(State.spinRad))
        elseif id == "spinDir" then Values[id].Text = State.spinDir end
    end
end

local handlers = {
    noclip = function(v) if not v then restoreNoclip() end end,
    speed  = function(v) if not v then restoreSpeed() end end,
    fov    = function(v) if v then applyFov() end end,
    jump   = function(v) if v then doJump() end end,
    spin   = function(v) if v then startSpin() end end,
    labels = function() end,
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

local function column()
    local c = Instance.new("Frame")
    c.Size = UDim2.fromOffset(COLW, 0)
    c.AutomaticSize = Enum.AutomaticSize.Y
    c.BackgroundTransparency = 1
    c.Parent = body
    local l = Instance.new("UIListLayout")
    l.Padding = UDim.new(0, 3)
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
    t.Size = UDim2.fromOffset(70, 16)
    t.BackgroundTransparency = 1
    t.Font = Enum.Font.GothamBold
    t.TextSize = 9
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextColor3 = SUB
    t.Text = label
    t.Parent = f

    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, -76, 0, 1)
    line.Position = UDim2.fromOffset(76, 8)
    line.BackgroundColor3 = LINE
    line.BorderSizePixel = 0
    line.Parent = f
end

local function baseRow(col, id, label, height)
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, 0, 0, height or 26)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.Parent = col
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 9); rc.Parent = r
    local rs = Instance.new("UIStroke"); rs.Color = LINE; rs.Parent = r
    local sc = Instance.new("UIScale"); sc.Parent = r

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, -82, 0, height or 26)
    txt.Position = UDim2.fromOffset(10, 0)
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
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            setEnabled(id, not State.enabled[id])
        end
    end)
    r.MouseEnter:Connect(function()
        TS:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.02}):Play()
    end)
    r.MouseLeave:Connect(function()
        TS:Create(sc, TweenInfo.new(0.18), {Scale = 1}):Play()
    end)
    return r
end

local function bindButton(r, id)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(38, 17)
    b.Position = UDim2.new(1, -44, 0.5, -8.5)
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
end

local function toggleButton(r, id)
    local tg = Instance.new("TextButton")
    tg.Size = UDim2.fromOffset(36, 20)
    tg.Position = UDim2.new(1, -84, 0.5, -10)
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
    local r = baseRow(col, id, label)
    toggleButton(r, id)
    bindButton(r, id)
    if swatch then
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(14, 14)
        sw.Position = UDim2.new(1, -104, 0.5, -7)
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
            openPicker(id, Vector2.new(math.clamp(ap.X - 70, 4, viewport().X - 180), ap.Y + 20))
        end)
    end
end

local function sliderRow(col, id, label, min, max, get, set, fmt)
    local r = baseRow(col, id, label, 46)
    toggleButton(r, id)
    bindButton(r, id)

    local val = Instance.new("TextLabel")
    val.Size = UDim2.fromOffset(32, 14)
    val.Position = UDim2.new(1, -114, 0, 6)
    val.BackgroundTransparency = 1
    val.Font = Enum.Font.GothamBold
    val.TextSize = 10
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.TextColor3 = TXT
    val.Text = fmt and fmt(get()) or tostring(math.floor(get()))
    val.Parent = r
    Values[id] = val

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -20, 0, 6)
    track.Position = UDim2.fromOffset(10, 31)
    track.BackgroundColor3 = CHIP
    track.BorderSizePixel = 0
    track.Parent = r
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((get() - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = ACCENT
    fill.BorderSizePixel = 0
    fill.Parent = track
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

    local knob = Instance.new("Frame")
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
    btn.Size = UDim2.fromOffset(64, 17)
    btn.Position = UDim2.new(1, -70, 0.5, -8.5)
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

local colEsp = column()
section(colEsp, "esp")
for _, f in ipairs(FEATURES) do row(colEsp, f.id, f.label, true) end
row(colEsp, "labels", "labels", false)

local colPlayer = column()
section(colPlayer, "player")
sliderRow(colPlayer, "speed", "speed", 8, 200, function() return State.speed end, function(v) State.speed = v end)
sliderRow(colPlayer, "fov", "fov", 40, 120, function() return State.fov end, function(v)
    State.fov = v
    if State.enabled.fov then applyFov() end
end)
cycleRow(colPlayer, "speedmode", "mode", {"safe", "velocity", "cframe"},
    function() return State.speedMode end,
    function(v) State.speedMode = v end)
row(colPlayer, "jump", "jump", false)
row(colPlayer, "noclip", "noclip", false)

local colSpin = column()
section(colSpin, "360")
row(colSpin, "spin", "360 spin", false)
cycleRow(colSpin, "spinDir", "direction", {"auto", "left", "right"},
    function() return State.spinDir end,
    function(v) State.spinDir = v end)
sliderRow(colSpin, "spinDur", "duration", 25, 120, function() return State.spinDur * 100 end, function(v)
    State.spinDur = v / 100
end, function(v) return string.format("%.2f", v / 100) end)
sliderRow(colSpin, "spinRad", "radius", 1, 7, function() return State.spinRad end, function(v) State.spinRad = v end)
row(colSpin, "spinPulse", "spiral", false)
row(colSpin, "spinAuto", "auto on swing", false)
row(colSpin, "menu", "menu", false)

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
    local ps = Instance.new("UIStroke"); ps.Color = LINE; ps.Thickness = 2; ps.Parent = p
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
    pcall(noclipTick)
    if State.enabled.fov then pcall(applyFov) end
end)

local stepped = RS.Stepped:Connect(function(_, dt)
    pcall(spinStep, dt)
    pcall(speedStep, dt)
end)

local autoAcc = 0
local autoConn = RS.Heartbeat:Connect(function(dt)
    if not State.enabled.spin or not State.spinAuto or Spin.active then return end
    autoAcc = autoAcc + dt
    if autoAcc < 0.08 then return end
    autoAcc = 0
    if os.clock() < Spin.cd then return end
    local killer, dist = nearestKiller(9)
    if killer and dist then pcall(startSpin) end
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
    end)
end)

for _, f in ipairs(FEATURES) do refresh(f.id) end
for _, id in ipairs({"speed", "fov", "speedmode", "jump", "noclip", "spin", "spinDir", "spinDur", "spinRad", "spinPulse", "spinAuto", "labels", "menu"}) do refresh(id) end

mscale.Scale = 0.92
TS:Create(mscale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

---------------------------------------------------------------------------
-- UNLOAD
---------------------------------------------------------------------------
getgenv().sleepvd_unload = function()
    conn:Disconnect(); stepped:Disconnect(); scanConn:Disconnect(); autoConn:Disconnect()
    pcall(restoreSpeed)
    pcall(restoreNoclip)
    local hum = localHumanoid()
    if hum then hum.AutoRotate = true end
    for _, recs in pairs(Store) do
        for _, rec in pairs(recs) do dropRec(rec) end
    end
    for _, hl in pairs(pool) do pcall(function() hl:Destroy() end) end
    pcall(function() gui:Destroy() end)
    getgenv().sleepvd_unload = nil
end
