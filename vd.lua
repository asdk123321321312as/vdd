--[[ sleepvd ]]
if getgenv and getgenv().sleepvd_unload then pcall(getgenv().sleepvd_unload) end

local Players = game:GetService("Players")
local RS      = game:GetService("RunService")
local UIS     = game:GetService("UserInputService")
local WS      = game:GetService("Workspace")
local HS      = game:GetService("HttpService")
local CS      = game:GetService("CollectionService")

local LP     = Players.LocalPlayer
local Camera = WS.CurrentCamera
WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = WS.CurrentCamera end)

local Drawing = rawget(getfenv(0), "Drawing") or Drawing

---------------------------------------------------------------------------
-- FEATURES
---------------------------------------------------------------------------
local FEATURES = {
    {id = "Players",    label = "esp players",    kind = "player", def = Color3.fromRGB(0, 255, 140)},
    {id = "Killers",    label = "esp killers",    kind = "killer", def = Color3.fromRGB(255, 70, 70)},
    {id = "Pallets",    label = "esp pallets",    kind = "obj", pats = {"pallet"},           def = Color3.fromRGB(255, 190, 60)},
    {id = "Windows",    label = "esp windows",    kind = "obj", pats = {"window", "vault"},  def = Color3.fromRGB(90, 200, 255)},
    {id = "Generators", label = "esp generators", kind = "obj", pats = {"generator", "gen"}, def = Color3.fromRGB(120, 140, 255)},
    {id = "Exits",      label = "esp exits",      kind = "obj", pats = {"exit", "gate"},     def = Color3.fromRGB(200, 120, 255)},
}

local State = {
    enabled = {}, binds = {}, colors = {},
    speed = 24, fov = 70, jumpPower = 50, speedMode = "safe",
}
for _, f in ipairs(FEATURES) do
    State.enabled[f.id] = false
    State.colors[f.id]  = f.def
end
for _, id in ipairs({"speed", "fov", "jump", "noclip", "menu"}) do
    State.enabled[id] = false
end
State.binds.menu = Enum.KeyCode.RightShift

---------------------------------------------------------------------------
-- CONFIG
---------------------------------------------------------------------------
local PATH = "sleepvd.json"

local function save()
    local d = {enabled = {}, binds = {}, colors = {}, speed = State.speed, fov = State.fov, jump = State.jumpPower, mode = State.speedMode}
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
    if type(d.fov) == "number"   then State.fov   = math.clamp(d.fov, 40, 120) end
    if type(d.jump) == "number"  then State.jumpPower = math.clamp(d.jump, 0, 200) end
    if type(d.mode) == "string"  then State.speedMode = d.mode end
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

local function localChar()
    if not LP then return nil end
    return LP.Character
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

local function syncMirrors()
    local char = localChar()
    if not char then return end
    for _, d in ipairs(char:GetChildren()) do
        if d:IsA("NumberValue") and d.Name:lower():find("speed") then
            pcall(function() d.Value = State.speed end)
        end
    end
end

local function speedStep(dt)
    if not State.enabled.speed then return end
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
WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if State.enabled.fov then applyFov() end
end)

---------------------------------------------------------------------------
-- JUMP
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

---------------------------------------------------------------------------
-- NOCLIP
---------------------------------------------------------------------------
local noSaved = {}

local function noclipTick()
    if not State.enabled.noclip then return end
    local char = localChar()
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
-- HIGHLIGHT POOL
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
    hl.Adornee = nil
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

local function mkText(col)
    if not Drawing then return nil, nil end
    local ok, name = pcall(function() return Drawing.new("Text") end)
    local ok2, dist = pcall(function() return Drawing.new("Text") end)
    if not ok or not ok2 then return nil, nil end
    for _, t in ipairs({name, dist}) do
        t.Size, t.Center, t.Outline, t.Color, t.Visible = 13, true, true, col, false
    end
    dist.Size = 11
    return name, dist
end

local function dropRec(rec)
    if not rec then return end
    if rec.name then pcall(function() rec.name:Remove() end) end
    if rec.dist then pcall(function() rec.dist:Remove() end) end
end

local function hideRec(rec)
    if rec.name then rec.name.Visible = false end
    if rec.dist then rec.dist.Visible = false end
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

local function pushItem(adornee, dist, id, ent)
    list[#list + 1] = {a = adornee, d = dist, id = id, e = ent}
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
                    pushItem(char, (camPos - hrp.Position).Magnitude, "Killers", plr)
                elseif not kill and State.enabled.Players then
                    pushItem(char, (camPos - hrp.Position).Magnitude, "Players", plr)
                end
            end
        end
    end

    if State.enabled.Killers then
        for _, obj in ipairs(CS:GetTagged("Killer")) do
            if not Players:GetPlayerFromCharacter(obj) then
                local part = obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")) or obj
                if part and part.Parent then
                    pushItem(obj, (camPos - part.Position).Magnitude, "Killers", obj)
                end
            end
        end
    end

    for _, id in ipairs({"Pallets", "Windows", "Generators", "Exits"}) do
        if State.enabled[id] then
            local map = ObjCache[id]
            if map then
                for key, part in pairs(map) do
                    if part.Parent then
                        pushItem(key, (camPos - part.Position).Magnitude, id, key)
                    end
                end
            end
        end
    end

    table.sort(list, function(a, b) return a.d < b.d end)

    local used = 0
    for i = 1, math.min(#list, HL_MAX) do
        local it = list[i]
        local hl = getHL(i)
        hl.Adornee = it.a
        hl.FillColor = State.colors[it.id]
        used = i
    end
    clearHL(used + 1)

    -- тексты для игроков и убийц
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

    for i = 1, math.min(#list, HL_MAX) do
        local it = list[i]
        if it.e then
            local char = it.e:IsA("Player") and it.e.Character or it.e
            local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart"))
            if hrp then
                local sp = Camera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.4, 0))
                if sp.Z > 0 then
                    local recs = Store[it.id]
                    local rec = recs[it.e]
                    if not rec then
                        local name, dist = mkText(State.colors[it.id])
                        if name then
                            rec = {name = name, dist = dist}
                            recs[it.e] = rec
                        end
                    end
                    if rec then
                        rec.seen = frame
                        local label = it.e:IsA("Player") and (it.e.DisplayName or it.e.Name) or "killer"
                        rec.name.Text = label
                        rec.name.Position = Vector2.new(sp.X, sp.Y - 18)
                        rec.name.Visible = true
                        rec.dist.Text = math.floor(it.d) .. "m"
                        rec.dist.Position = Vector2.new(sp.X, sp.Y + 2)
                        rec.dist.Visible = true
                    end
                end
            end
        end
    end
end

local function applyColor(id)
    local col = State.colors[id]
    for _, rec in pairs(Store[id]) do
        if rec.name then rec.name.Color = col end
        if rec.dist then rec.dist.Color = col end
    end
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local BG, ROW, TXT, SUB = Color3.fromRGB(24, 24, 24), Color3.fromRGB(32, 32, 32), Color3.fromRGB(226, 226, 226), Color3.fromRGB(148, 148, 148)
local COLW = 186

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
limit.MaxSize = Vector2.new(592, 620)
limit.Parent = main

local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 8); mc.Parent = main
local ms = Instance.new("UIStroke");  ms.Color = Color3.fromRGB(50, 50, 50); ms.Parent = main

local mlay = Instance.new("UIListLayout")
mlay.SortOrder = Enum.SortOrder.LayoutOrder
mlay.Parent = main

local mpad = Instance.new("UIPadding")
mpad.PaddingLeft, mpad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
mpad.PaddingTop, mpad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
mpad.Parent = main

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 18)
top.BackgroundTransparency = 1
top.LayoutOrder = 1
top.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 1, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamMedium
title.TextSize = 12
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = TXT
title.Text = "sleepvd"
title.Parent = top

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(16, 16)
close.Position = UDim2.new(1, -16, 0, 1)
close.BackgroundTransparency = 1
close.Font = Enum.Font.Gotham
close.TextSize = 12
close.TextColor3 = SUB
close.Text = "x"
close.Parent = top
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

local Swatches, Binds, Toggles, Labels, Dots, Values, TrackApply = {}, {}, {}, {}, {}, {}, {}
local listening, dragTrack

local function refresh(id)
    local sw, b, tg, lb, dt = Swatches[id], Binds[id], Toggles[id], Labels[id], Dots[id]
    local on = State.enabled[id]
    if sw then sw.BackgroundColor3 = State.colors[id] end
    if lb then lb.TextColor3 = on and TXT or SUB end
    if tg then tg.BackgroundColor3 = on and Color3.fromRGB(58, 58, 58) or Color3.fromRGB(36, 36, 36) end
    if dt then dt.BackgroundColor3 = on and Color3.fromRGB(234, 234, 234) or Color3.fromRGB(94, 94, 94) end
    if b then
        local k = State.binds[id]
        b.Text = listening == id and "..." or (k and k.Name or "-")
        b.TextColor3 = k and Color3.fromRGB(206, 206, 206) or Color3.fromRGB(104, 104, 104)
    end
    if Values[id] then
        if id == "speed" then Values[id].Text = tostring(math.floor(State.speed))
        elseif id == "fov" then Values[id].Text = tostring(math.floor(State.fov))
        elseif id == "speedmode" then Values[id].Text = State.speedMode end
    end
end

local handlers = {
    noclip = function(v) if not v then restoreNoclip() end end,
    speed  = function(v) if not v then restoreSpeed() else syncMirrors() end end,
    fov    = function(v) if v then applyFov() end end,
    jump   = function(v) if v then doJump() end end,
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
    l.Padding = UDim.new(0, 2)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Parent = c
    return c
end

local function section(col, label)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 15)
    f.BackgroundTransparency = 1
    f.Parent = col

    local t = Instance.new("TextLabel")
    t.Size = UDim2.fromOffset(70, 15)
    t.BackgroundTransparency = 1
    t.Font = Enum.Font.GothamBold
    t.TextSize = 9
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextColor3 = Color3.fromRGB(110, 110, 110)
    t.Text = label
    t.Parent = f

    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, -76, 0, 1)
    line.Position = UDim2.fromOffset(76, 7)
    line.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
    line.BorderSizePixel = 0
    line.Parent = f
end

local function baseRow(col, id, label, height)
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, 0, 0, height or 24)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.Parent = col
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = r

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, -80, 0, height or 24)
    txt.Position = UDim2.fromOffset(9, 0)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.Gotham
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
    return r
end

local function bindButton(r, id)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(40, 16)
    b.Position = UDim2.new(1, -46, 0.5, -8)
    b.BackgroundColor3 = Color3.fromRGB(44, 44, 44)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.Gotham
    b.TextSize = 9
    b.TextColor3 = Color3.fromRGB(104, 104, 104)
    b.TextTruncate = Enum.TextTruncate.AtEnd
    b.Text = "-"
    b.AutoButtonColor = false
    b.Parent = r
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 4); bc.Parent = b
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
    tg.Size = UDim2.fromOffset(16, 16)
    tg.Position = UDim2.new(1, -66, 0.5, -8)
    tg.BackgroundColor3 = Color3.fromRGB(36, 36, 36)
    tg.BorderSizePixel = 0
    tg.Text = ""
    tg.AutoButtonColor = false
    tg.Parent = r
    local tgc = Instance.new("UICorner"); tgc.CornerRadius = UDim.new(0, 5); tgc.Parent = tg
    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(7, 7)
    dot.Position = UDim2.new(0.5, -3, 0.5, -3)
    dot.BackgroundColor3 = Color3.fromRGB(94, 94, 94)
    dot.BorderSizePixel = 0
    dot.Parent = tg
    local dotc = Instance.new("UICorner"); dotc.CornerRadius = UDim.new(1, 0); dotc.Parent = dot
    Dots[id] = dot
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
        sw.Size = UDim2.fromOffset(13, 13)
        sw.Position = UDim2.new(1, -85, 0.5, -6)
        sw.BackgroundColor3 = State.colors[id]
        sw.BorderSizePixel = 0
        sw.Text = ""
        sw.AutoButtonColor = false
        sw.Parent = r
        local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 4); sc.Parent = sw
        local ss = Instance.new("UIStroke"); ss.Color = Color3.fromRGB(58, 58, 58); ss.Parent = sw
        Swatches[id] = sw
        sw.MouseButton1Click:Connect(function()
            local ap = sw.AbsolutePosition
            openPicker(id, Vector2.new(math.clamp(ap.X - 70, 4, viewport().X - 180), ap.Y + 18))
        end)
    end
end

local function sliderRow(col, id, label, min, max, get, set, fmt)
    local r = baseRow(col, id, label, 42)
    toggleButton(r, id)
    bindButton(r, id)

    local val = Instance.new("TextLabel")
    val.Size = UDim2.fromOffset(30, 14)
    val.Position = UDim2.new(1, -98, 0, 5)
    val.BackgroundTransparency = 1
    val.Font = Enum.Font.Gotham
    val.TextSize = 10
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.TextColor3 = TXT
    val.Text = fmt and fmt(get()) or tostring(math.floor(get()))
    val.Parent = r
    Values[id] = val

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -18, 0, 5)
    track.Position = UDim2.fromOffset(9, 28)
    track.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    track.BorderSizePixel = 0
    track.Parent = r
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((get() - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(178, 178, 178)
    fill.BorderSizePixel = 0
    fill.Parent = track
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(9, 9)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new((get() - min) / (max - min), 0, 0.5, 0)
    knob.BackgroundColor3 = Color3.fromRGB(234, 234, 234)
    knob.BorderSizePixel = 0
    knob.Parent = track
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1, 0); kc.Parent = knob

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
    btn.Size = UDim2.fromOffset(70, 16)
    btn.Position = UDim2.new(1, -76, 0.5, -8)
    btn.BackgroundColor3 = Color3.fromRGB(44, 44, 44)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 9
    btn.TextColor3 = TXT
    btn.Text = get()
    btn.AutoButtonColor = false
    btn.Parent = r
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 4); bc.Parent = btn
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

local colMove = column()
section(colMove, "movement")
sliderRow(colMove, "speed", "speed", 8, 200, function() return State.speed end, function(v) State.speed = v end)
cycleRow(colMove, "speedmode", "speed mode", {"safe", "velocity", "cframe"},
    function() return State.speedMode end,
    function(v) State.speedMode = v; syncMirrors() end)
row(colMove, "jump", "infinite jump", false)
row(colMove, "noclip", "noclip", false)

local colCam = column()
section(colCam, "camera")
sliderRow(colCam, "fov", "fov", 40, 120, function() return State.fov end, function(v)
    State.fov = v
    if State.enabled.fov then applyFov() end
end)
section(colCam, "menu")
row(colCam, "menu", "menu key", false)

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
    p.Size = UDim2.fromOffset(172, 112)
    p.Position = UDim2.fromOffset(pos.X, pos.Y)
    p.BackgroundColor3 = Color3.fromRGB(26, 26, 26)
    p.BorderSizePixel = 0
    p.ZIndex = 20
    p.Parent = gui
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 8); pc.Parent = p
    local ps = Instance.new("UIStroke"); ps.Color = Color3.fromRGB(58, 58, 58); ps.Parent = p
    picker = p

    local head = Instance.new("TextLabel")
    head.Size = UDim2.new(1, -30, 0, 20)
    head.Position = UDim2.fromOffset(10, 6)
    head.BackgroundTransparency = 1
    head.Font = Enum.Font.Gotham
    head.TextSize = 11
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.TextColor3 = SUB
    head.Text = id:lower()
    head.ZIndex = 21
    head.Parent = p

    local x = Instance.new("TextButton")
    x.Size = UDim2.fromOffset(16, 16)
    x.Position = UDim2.new(1, -24, 0, 8)
    x.BackgroundTransparency = 1
    x.Font = Enum.Font.Gotham
    x.TextSize = 12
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
    local prc = Instance.new("UICorner"); prc.CornerRadius = UDim.new(0, 4); prc.Parent = prev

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
        local y = 28 + (i - 1) * 24
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromOffset(12, 14)
        lbl.Position = UDim2.fromOffset(10, y - 4)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 10
        lbl.TextColor3 = SUB
        lbl.Text = ({"r", "g", "b"})[i]
        lbl.ZIndex = 21
        lbl.Parent = p

        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -52, 0, 5)
        track.Position = UDim2.fromOffset(26, y)
        track.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        track.BorderSizePixel = 0
        track.ZIndex = 21
        track.Parent = p
        local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(chans[i] / 255, 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(178, 178, 178)
        fill.BorderSizePixel = 0
        fill.ZIndex = 21
        fill.Parent = track
        local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(8, 8)
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.Position = UDim2.new(chans[i] / 255, 0, 0.5, 0)
        knob.BackgroundColor3 = Color3.fromRGB(234, 234, 234)
        knob.BorderSizePixel = 0
        knob.ZIndex = 22
        knob.Parent = track
        local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1, 0); kc.Parent = knob

        local num = Instance.new("TextLabel")
        num.Size = UDim2.fromOffset(20, 14)
        num.Position = UDim2.new(1, -24, 0, y - 4)
        num.BackgroundTransparency = 1
        num.Font = Enum.Font.Gotham
        num.TextSize = 10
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
                if not main.Visible then closePicker() end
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
    pcall(speedStep, dt)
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
for _, id in ipairs({"speed", "speedmode", "fov", "jump", "noclip", "menu"}) do refresh(id) end

---------------------------------------------------------------------------
-- UNLOAD
---------------------------------------------------------------------------
getgenv().sleepvd_unload = function()
    conn:Disconnect(); stepped:Disconnect(); scanConn:Disconnect()
    pcall(restoreSpeed)
    pcall(restoreNoclip)
    for _, recs in pairs(Store) do
        for _, rec in pairs(recs) do dropRec(rec) end
    end
    for _, hl in pairs(pool) do pcall(function() hl:Destroy() end) end
    pcall(function() gui:Destroy() end)
    getgenv().sleepvd_unload = nil
end
