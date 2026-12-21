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
for _, id in ipairs({"headless", "korblox", "speed", "fov", "jump", "noclip", "menu"}) do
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

local function hideInst(d, on)
    if not d then return end
    if on then
        if d:GetAttribute("svd_t") == nil then d:SetAttribute("svd_t", d.Transparency) end
        d.Transparency = 1
    else
        local o = d:GetAttribute("svd_t")
        d.Transparency = o or 0
        d:SetAttribute("svd_t", nil)
    end
end

---------------------------------------------------------------------------
-- HEADLESS
---------------------------------------------------------------------------
local SHOULDER = {Head = true, Neck = true, Torso = true, UpperTorso = true}

local function isShoulder(name)
    return SHOULDER[name] == true or name:find("UpperArm") ~= nil
end

local function accOnShoulders(acc)
    local w = acc:FindFirstChildWhichIsA("Weld", true)
    local other = w and (w.Part0 or w.Part1)
    if other and isShoulder(other.Name) then return true end
    return acc:GetAttribute("svd_acc") == true
end

local function applyHeadless(on)
    local char = localChar()
    if not char then return end
    for _, acc in ipairs(char:GetChildren()) do
        if (acc:IsA("Accessory") or acc:IsA("Hat")) and accOnShoulders(acc) then
            if on then acc:SetAttribute("svd_acc", true) end
            for _, d in ipairs(acc:GetDescendants()) do
                if d:IsA("BasePart") or d:IsA("Decal") then hideInst(d, on) end
            end
            if not on then acc:SetAttribute("svd_acc", nil) end
        end
    end
end

---------------------------------------------------------------------------
-- KORBLOX
---------------------------------------------------------------------------
local KOR_MESH, KOR_TEX = 101851696, 101851254
local KOR_FOLDER

local function korFolder()
    if KOR_FOLDER and KOR_FOLDER.Parent then return KOR_FOLDER end
    local f = WS:FindFirstChild("svd_korblox")
    if not f then
        f = Instance.new("Folder")
        f.Name = "svd_korblox"
        f.Parent = WS
    end
    KOR_FOLDER = f
    return f
end

local function rightLeg(char)
    return char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg"),
           char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Lower Leg"),
           char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Foot")
end

local function korbloxBusy(char)
    local up = select(1, rightLeg(char))
    if not up or not KOR_FOLDER or not KOR_FOLDER.Parent then return false end
    for _, p in ipairs(KOR_FOLDER:GetChildren()) do
        local w = p:FindFirstChildWhichIsA("Weld")
        if w and w.Part0 == up then return true end
    end
    return false
end

local function clearKorblox(char)
    if not char then return end
    local m = char:FindFirstChild("svd_kor_mesh")
    if m then m:Destroy() end

    local saved = char:GetAttribute("svd_mesh")
    if saved then
        local mesh, tex = string.match(saved, "^(.-)|(.*)$")
        if mesh then
            local cm = Instance.new("CharacterMesh")
            cm.Name = "svd_kor_restore"
            cm.BodyPart = Enum.BodyPart.RightLeg
            cm.MeshId = mesh
            cm.OverlayTextureId = tex or ""
            cm.Parent = char
        end
        char:SetAttribute("svd_mesh", nil)
    end

    if KOR_FOLDER and KOR_FOLDER.Parent then
        for _, p in ipairs(KOR_FOLDER:GetChildren()) do
            local w = p:FindFirstChildWhichIsA("Weld")
            if w and w.Part0 and w.Part0:IsDescendantOf(char) then p:Destroy() end
        end
    end

    local up, lo, ft = rightLeg(char)
    for _, p in ipairs({up, lo, ft}) do
        if p then
            local o = p:GetAttribute("svd_kor")
            if o ~= nil then
                p.Transparency = o
                p:SetAttribute("svd_kor", nil)
            end
        end
    end
end

local function buildKorbloxLeg(char)
    local up, lo, ft = rightLeg(char)
    if not up then return end

    local top = up.CFrame * CFrame.new(0, up.Size.Y / 2, 0)
    local bottom
    if ft then
        bottom = ft.CFrame * CFrame.new(0, -ft.Size.Y / 2, 0)
    elseif lo then
        bottom = lo.CFrame * CFrame.new(0, -lo.Size.Y / 2, 0)
    else
        bottom = up.CFrame * CFrame.new(0, -up.Size.Y, 0)
    end

    local delta = top.Position - bottom.Position
    local len = math.clamp(delta.Magnitude, 0.5, 9)
    local mid = (top.Position + bottom.Position) / 2
    local w = math.clamp(math.max(up.Size.X, up.Size.Z), 0.3, 1.2)

    local part = Instance.new("Part")
    part.Name = "svd_korblox_leg"
    part.Size = Vector3.new(w, len, w)
    part.Massless = true
    part.Anchored = false
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = true
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth

    local sm = Instance.new("SpecialMesh", part)
    sm.MeshType = Enum.MeshType.FileMesh
    sm.MeshId = "rbxassetid://" .. KOR_MESH
    sm.TextureId = "rbxassetid://" .. KOR_TEX

    local c0 = up.CFrame:Inverse() * CFrame.lookAt(mid, mid + up.CFrame.RightVector, Vector3.new(0, 1, 0))
    part.CFrame = up.CFrame * c0
    part.Parent = korFolder()

    local weld = Instance.new("Weld")
    weld.Part0 = up
    weld.Part1 = part
    weld.C0 = c0
    weld.C1 = CFrame.new()
    weld.Parent = part

    for _, p in ipairs({up, lo, ft}) do
        if p then
            if p:GetAttribute("svd_kor") == nil then p:SetAttribute("svd_kor", p.Transparency) end
            p.Transparency = 1
        end
    end
end

local function applyKorblox(on)
    local char = localChar()
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    if not on then
        clearKorblox(char)
        return
    end
    if char:FindFirstChild("svd_kor_mesh") or korbloxBusy(char) then return end

    if hum.RigType == Enum.HumanoidRigType.R6 then
        for _, d in ipairs(char:GetChildren()) do
            if d:IsA("CharacterMesh") and d.BodyPart == Enum.BodyPart.RightLeg and not d.Name:find("^svd_") then
                char:SetAttribute("svd_mesh", tostring(d.MeshId) .. "|" .. tostring(d.OverlayTextureId))
                d:Destroy()
            end
        end
        local m = Instance.new("CharacterMesh")
        m.Name = "svd_kor_mesh"
        m.BodyPart = Enum.BodyPart.RightLeg
        m.MeshId = "rbxassetid://" .. KOR_MESH
        m.OverlayTextureId = "rbxassetid://" .. KOR_TEX
        m.Parent = char
    else
        buildKorbloxLeg(char)
    end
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
    for _, d in ipairs(LP:GetChildren()) do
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
-- DRAWING
---------------------------------------------------------------------------
local Store, ObjCache, KillerHL = {}, {}, {}
for _, f in ipairs(FEATURES) do Store[f.id] = {} end

local FACES = {
    {n = Vector3.new(1, 0, 0)}, {n = Vector3.new(-1, 0, 0)},
    {n = Vector3.new(0, 1, 0)}, {n = Vector3.new(0, -1, 0)},
    {n = Vector3.new(0, 0, 1)}, {n = Vector3.new(0, 0, -1)},
}

local function mk(class)
    if not Drawing then return nil end
    local ok, o = pcall(function() return Drawing.new(class) end)
    return ok and o or nil
end

local function destroyRec(rec)
    if rec.lines then for _, l in ipairs(rec.lines) do pcall(function() l:Remove() end) end end
    if rec.quad then pcall(function() rec.quad:Remove() end) end
    if rec.name then pcall(function() rec.name:Remove() end) end
    if rec.dist then pcall(function() rec.dist:Remove() end) end
end

local function hideRec(rec)
    if rec.lines then for _, l in ipairs(rec.lines) do l.Visible = false end end
    if rec.quad then rec.quad.Visible = false end
    if rec.name then rec.name.Visible = false end
    if rec.dist then rec.dist.Visible = false end
end

local function newRec(id, box)
    local col = State.colors[id]
    local rec = {lines = {}}
    if box then
        for i = 1, 4 do
            local l = mk("Line")
            if not l then return nil end
            l.Color, l.Thickness, l.Transparency, l.Visible = col, 1, 1, false
            rec.lines[i] = l
        end
    end
    rec.name = mk("Text")
    rec.dist = mk("Text")
    for _, t in ipairs({rec.name, rec.dist}) do
        t.Size, t.Center, t.Outline, t.Color, t.Visible = 13, true, true, col, false
    end
    rec.dist.Size = 11
    return rec
end

local function newObjRec(id)
    local q = mk("Quad")
    if not q then return nil end
    q.Color, q.Filled, q.Transparency, q.Visible = State.colors[id], true, 0.5, false
    return {lines = {}, quad = q}
end

local function rect(cf, size)
    if not Camera then return nil end
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    local n = 0
    for _, x in ipairs({-0.5, 0.5}) do
        for _, y in ipairs({-0.5, 0.5}) do
            for _, z in ipairs({-0.5, 0.5}) do
                local sp, on = Camera:WorldToViewportPoint(cf * Vector3.new(x * size.X, y * size.Y, z * size.Z))
                if on and sp.Z > 0 then
                    n = n + 1
                    minX = math.min(minX, sp.X); minY = math.min(minY, sp.Y)
                    maxX = math.max(maxX, sp.X); maxY = math.max(maxY, sp.Y)
                end
            end
        end
    end
    if n < 3 then return nil end
    return minX, minY, maxX, maxY
end

local function drawBox(rec, a, b, c, d)
    local L = rec.lines
    L[1].From = Vector2.new(a, b); L[1].To = Vector2.new(c, b)
    L[2].From = Vector2.new(c, b); L[2].To = Vector2.new(c, d)
    L[3].From = Vector2.new(c, d); L[3].To = Vector2.new(a, d)
    L[4].From = Vector2.new(a, d); L[4].To = Vector2.new(a, b)
    for i = 1, 4 do L[i].Visible = true end
end

local function faceCorners(n)
    if math.abs(n.X) > 0 then
        local x = n.X * 0.5
        return {Vector3.new(x, 0.5, 0.5), Vector3.new(x, 0.5, -0.5), Vector3.new(x, -0.5, -0.5), Vector3.new(x, -0.5, 0.5)}
    elseif math.abs(n.Y) > 0 then
        local y = n.Y * 0.5
        return {Vector3.new(0.5, y, 0.5), Vector3.new(0.5, y, -0.5), Vector3.new(-0.5, y, -0.5), Vector3.new(-0.5, y, 0.5)}
    else
        local z = n.Z * 0.5
        return {Vector3.new(0.5, 0.5, z), Vector3.new(-0.5, 0.5, z), Vector3.new(-0.5, -0.5, z), Vector3.new(0.5, -0.5, z)}
    end
end

local function bestFace(part)
    local s = part.Size
    local area = {s.Y * s.Z, s.Y * s.Z, s.X * s.Z, s.X * s.Z, s.X * s.Y, s.X * s.Y}
    local maxA = 0
    for i = 1, 6 do if area[i] > maxA then maxA = area[i] end end
    if maxA <= 0 then return nil end

    local toCam = Camera.CFrame.Position - part.Position
    if toCam.Magnitude < 0.01 then return nil end
    toCam = toCam.Unit

    local best, bestScore = nil, -math.huge
    for i, f in ipairs(FACES) do
        local score = part.CFrame:VectorToWorldSpace(f.n):Dot(toCam) + (area[i] / maxA) * 2.5
        if score > bestScore then best, bestScore = f.n, score end
    end
    return best
end

local function drawQuad(rec, part)
    if not Camera then return end
    local n = bestFace(part)
    if not n then return end

    local pts, minX, minY, maxX, maxY = {}, math.huge, math.huge, -math.huge, -math.huge
    for _, c in ipairs(faceCorners(n)) do
        local sp = Camera:WorldToViewportPoint(part.CFrame * (c * part.Size))
        if sp.Z <= 0 then return end
        pts[#pts + 1] = Vector2.new(sp.X, sp.Y)
        minX = math.min(minX, sp.X); minY = math.min(minY, sp.Y)
        maxX = math.max(maxX, sp.X); maxY = math.max(maxY, sp.Y)
    end

    local w, h = maxX - minX, maxY - minY
    if w < 1 or h < 1 then return end
    if w < 5 then local cx = (minX + maxX) / 2; minX, maxX = cx - 2.5, cx + 2.5 end
    if h < 5 then local cy = (minY + maxY) / 2; minY, maxY = cy - 2.5, cy + 2.5 end

    local q = rec.quad
    q.PointA = Vector2.new(minX, minY)
    q.PointB = Vector2.new(maxX, minY)
    q.PointC = Vector2.new(maxX, maxY)
    q.PointD = Vector2.new(minX, maxY)
    q.Visible = true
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
-- KILLER HIGHLIGHT
---------------------------------------------------------------------------
local function killerHL(ent, adornee)
    local hl = KillerHL[ent]
    if hl and hl.Parent then return hl end
    hl = Instance.new("Highlight")
    hl.Name = "svd_killer"
    hl.Adornee = adornee
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillColor = State.colors.Killers
    hl.FillTransparency = 0.5
    hl.OutlineTransparency = 1
    hl.Parent = adornee
    KillerHL[ent] = hl
    return hl
end

local function dropKillerHL(ent)
    local hl = KillerHL[ent]
    if hl then pcall(function() hl:Destroy() end) end
    KillerHL[ent] = nil
end

---------------------------------------------------------------------------
-- RENDER
---------------------------------------------------------------------------
local function renderPlayer(id, plr, frame, box)
    local char = plr.Character
    if not char or not char.Parent then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end

    local a, b, c, d
    if box then
        local cf, size = char:GetBoundingBox()
        a, b, c, d = rect(cf, size)
        if not a then return end
    else
        local sp = Camera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.4, 0))
        if sp.Z <= 0 then return end
        a, b, c, d = sp.X, sp.Y, sp.X, sp.Y
    end

    local recs = Store[id]
    local rec = recs[plr]
    if not rec then
        rec = newRec(id, box)
        if not rec then return end
        recs[plr] = rec
    end
    rec.seen = frame

    if box then drawBox(rec, a, b, c, d) end

    local dist = math.floor((Camera.CFrame.Position - hrp.Position).Magnitude)
    rec.name.Text     = plr.DisplayName or plr.Name
    rec.name.Position = Vector2.new((a + c) / 2, b - 16)
    rec.name.Visible  = true
    rec.dist.Text     = dist .. "m"
    rec.dist.Position = Vector2.new((a + c) / 2, d + 2)
    rec.dist.Visible  = true
end

local function renderKillerNPC(id, obj, frame)
    local part
    if obj:IsA("Model") then part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
    elseif obj:IsA("BasePart") then part = obj end
    if not part or not part.Parent then return end

    local recs = Store[id]
    local rec = recs[obj]
    if not rec then
        rec = newObjRec(id)
        if rec then recs[obj] = rec end
    end
    if rec then
        rec.seen = frame
        drawQuad(rec, part)
    end
end

local function renderObjects(id, map, frame)
    if not map then return end
    for key, part in pairs(map) do
        if part.Parent then
            local recs = Store[id]
            local rec = recs[key]
            if not rec then
                rec = newObjRec(id)
                if rec then recs[key] = rec end
            end
            if rec then
                rec.seen = frame
                drawQuad(rec, part)
            end
        end
    end
end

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

local function updateESP()
    if not Drawing or not Camera then return end
    local frame = tick()

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local kill = isKiller(plr, plr.Character)
            if kill and State.enabled.Killers then
                renderPlayer("Killers", plr, frame, false)
                killerHL(plr, plr.Character)
            elseif not kill and State.enabled.Players then
                renderPlayer("Players", plr, frame, true)
            end
        end
    end

    if State.enabled.Killers then
        for _, obj in ipairs(CS:GetTagged("Killer")) do
            if not Players:GetPlayerFromCharacter(obj) then
                renderKillerNPC("Killers", obj, frame)
                killerHL(obj, obj)
            end
        end
    end

    if State.enabled.Pallets    then renderObjects("Pallets", ObjCache.Pallets, frame) end
    if State.enabled.Windows    then renderObjects("Windows", ObjCache.Windows, frame) end
    if State.enabled.Generators then renderObjects("Generators", ObjCache.Generators, frame) end
    if State.enabled.Exits      then renderObjects("Exits", ObjCache.Exits, frame) end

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
                    destroyRec(rec)
                    recs[ent] = nil
                    if id == "Killers" then dropKillerHL(ent) end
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
        if rec.lines then for _, l in ipairs(rec.lines) do l.Color = col end end
        if rec.quad then rec.quad.Color = col end
        if rec.name then rec.name.Color = col end
        if rec.dist then rec.dist.Color = col end
    end
    if id == "Killers" then
        for _, hl in pairs(KillerHL) do
            if hl and hl.Parent then hl.FillColor = col end
        end
    end
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local BG, ROW, TXT, SUB = Color3.fromRGB(24, 24, 24), Color3.fromRGB(32, 32, 32), Color3.fromRGB(226, 226, 226), Color3.fromRGB(148, 148, 148)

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

local WIDTH = 246

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(WIDTH, 0)
main.AutomaticSize = Enum.AutomaticSize.Y
main.Position = UDim2.fromOffset(18, 60)
main.BackgroundColor3 = BG
main.BorderSizePixel = 0
main.ClipsDescendants = false
main.Parent = gui

local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(WIDTH, 760)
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
blay.Padding = UDim.new(0, 2)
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
    headless = applyHeadless,
    korblox  = applyKorblox,
    noclip   = function(v) if not v then restoreNoclip() end end,
    speed    = function(v) if not v then restoreSpeed() else syncMirrors() end end,
    fov      = function(v) if v then applyFov() end end,
    jump     = function(v) if v then doJump() end end,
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

local function section(label)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 15)
    f.BackgroundTransparency = 1
    f.Parent = body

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

local function baseRow(id, label, height)
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, 0, 0, height or 24)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.Parent = body
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 5); rc.Parent = r

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, -112, 0, height or 24)
    txt.Position = UDim2.fromOffset(10, 0)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 11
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
    b.Size = UDim2.fromOffset(44, 16)
    b.Position = UDim2.new(1, -52, 0.5, -8)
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
    tg.Size = UDim2.fromOffset(18, 18)
    tg.Position = UDim2.new(1, -78, 0.5, -9)
    tg.BackgroundColor3 = Color3.fromRGB(36, 36, 36)
    tg.BorderSizePixel = 0
    tg.Text = ""
    tg.AutoButtonColor = false
    tg.Parent = r
    local tgc = Instance.new("UICorner"); tgc.CornerRadius = UDim.new(0, 5); tgc.Parent = tg
    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(8, 8)
    dot.Position = UDim2.new(0.5, -4, 0.5, -4)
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

local function row(id, label, swatch)
    local r = baseRow(id, label)
    toggleButton(r, id)
    bindButton(r, id)
    if swatch then
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(14, 14)
        sw.Position = UDim2.new(1, -102, 0.5, -7)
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
            openPicker(id, Vector2.new(math.clamp(ap.X - 60, 4, viewport().X - 180), ap.Y + 18))
        end)
    end
end

local function sliderRow(id, label, min, max, get, set, fmt)
    local r = baseRow(id, label, 42)
    toggleButton(r, id)
    bindButton(r, id)

    local val = Instance.new("TextLabel")
    val.Size = UDim2.fromOffset(34, 14)
    val.Position = UDim2.new(1, -112, 0, 5)
    val.BackgroundTransparency = 1
    val.Font = Enum.Font.Gotham
    val.TextSize = 11
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.TextColor3 = TXT
    val.Text = fmt and fmt(get()) or tostring(math.floor(get()))
    val.Parent = r
    Values[id] = val

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -20, 0, 5)
    track.Position = UDim2.fromOffset(10, 28)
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

local function cycleRow(id, label, options, get, set)
    local r = baseRow(id, label)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(104, 16)
    btn.Position = UDim2.new(1, -112, 0.5, -8)
    btn.BackgroundColor3 = Color3.fromRGB(44, 44, 44)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 10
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

section("esp")
for _, f in ipairs(FEATURES) do row(f.id, f.label, true) end

section("player")
row("headless", "headless", false)
row("korblox", "korblox", false)

section("movement")
sliderRow("speed", "speed", 8, 200, function() return State.speed end, function(v) State.speed = v end)
cycleRow("speedmode", "speed mode", {"safe", "velocity", "cframe"},
    function() return State.speedMode end,
    function(v) State.speedMode = v; syncMirrors() end)
row("jump", "infinite jump", false)
row("noclip", "noclip", false)

section("camera")
sliderRow("fov", "fov", 40, 120, function() return State.fov end, function(v)
    State.fov = v
    if State.enabled.fov then applyFov() end
end)

row("menu", "menu", false)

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
    local w = main.AbsoluteSize.X
    local h = main.AbsoluteSize.Y
    return math.clamp(x, 0, math.max(vp.X - w, 0)), math.clamp(y, 0, math.max(vp.Y - h, 0))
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

WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    local x, y = clampPos(main.Position.X.Offset, main.Position.Y.Offset)
    main.Position = UDim2.fromOffset(x, y)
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
                    local x, y = clampPos(main.Position.X.Offset, main.Position.Y.Offset)
                    main.Position = UDim2.fromOffset(x, y)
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
    pcall(speedStep, dt)
end)

local mirrorAcc = 0
local hb = RS.Heartbeat:Connect(function(dt)
    mirrorAcc = mirrorAcc + dt
    if mirrorAcc > 0.4 then
        mirrorAcc = 0
        if State.enabled.speed then pcall(syncMirrors) end
    end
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
        if State.enabled.headless then pcall(applyHeadless, true) end
        if State.enabled.korblox then pcall(applyKorblox, true) end
    end)
end)

for _, f in ipairs(FEATURES) do refresh(f.id) end
for _, id in ipairs({"headless", "korblox", "speed", "speedmode", "fov", "jump", "noclip", "menu"}) do refresh(id) end

---------------------------------------------------------------------------
-- UNLOAD
---------------------------------------------------------------------------
getgenv().sleepvd_unload = function()
    conn:Disconnect(); stepped:Disconnect(); hb:Disconnect(); scanConn:Disconnect()
    pcall(restoreSpeed)
    pcall(restoreNoclip)
    for id, recs in pairs(Store) do
        for ent, rec in pairs(recs) do
            destroyRec(rec)
            dropKillerHL(ent)
        end
        Store[id] = {}
    end
    pcall(function() gui:Destroy() end)
    getgenv().sleepvd_unload = nil
end
