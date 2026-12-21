--[[ sleepvd ]]
if getgenv and getgenv().sleepvd_unload then pcall(getgenv().sleepvd_unload) end

local Players  = game:GetService("Players")
local RS       = game:GetService("RunService")
local UIS      = game:GetService("UserInputService")
local WS       = game:GetService("Workspace")
local HS       = game:GetService("HttpService")
local CS       = game:GetService("CollectionService")

local LP     = Players.LocalPlayer
local Camera = WS.CurrentCamera
WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = WS.CurrentCamera end)

local Drawing = rawget(getfenv(0), "Drawing") or Drawing

---------------------------------------------------------------------------
-- FEATURES
---------------------------------------------------------------------------
local FEATURES = {
    {id = "Players",    label = "esp players",    kind = "player", def = Color3.fromRGB(0, 255, 140)},
    {id = "Killers",    label = "esp killers",    kind = "player", def = Color3.fromRGB(255, 70, 70)},
    {id = "Pallets",    label = "esp pallets",    kind = "obj", pats = {"pallet"},             def = Color3.fromRGB(255, 190, 60)},
    {id = "Windows",    label = "esp windows",    kind = "obj", pats = {"window", "vault"},    def = Color3.fromRGB(90, 200, 255)},
    {id = "Generators", label = "esp generators", kind = "obj", pats = {"generator", "gen"},   def = Color3.fromRGB(120, 140, 255)},
    {id = "Exits",      label = "esp exits",      kind = "obj", pats = {"exit", "gate"},       def = Color3.fromRGB(200, 120, 255)},
}

local FBY = {}
for _, f in ipairs(FEATURES) do FBY[f.id] = f end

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

---------------------------------------------------------------------------
-- GAME SCAN
---------------------------------------------------------------------------
local function scanGame()
    print("[sleepvd] сканирую игру")

    local hits = {}
    local function probe(container, tag)
        if not container then return end
        for _, d in ipairs(container:GetChildren()) do
            local n = d.Name:lower()
            if n:find("move") or n:find("speed") or n:find("sprint") or n:find("control")
                or n:find("char") or n:find("anti") or n:find("state") or n:find("stamina") then
                hits[#hits + 1] = tag .. ":" .. d.Name .. " (" .. d.ClassName .. ")"
            end
        end
    end

    probe(LP:FindFirstChild("PlayerScripts"), "ps")
    probe(LP:FindFirstChild("PlayerGui"), "gui")
    probe(LP, "plr")

    local char = localChar()
    if char then
        probe(char, "char")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            print("[sleepvd] walkspeed базы:", hum.WalkSpeed, "| jumppower:", hum.JumpPower, "| rig:", hum.RigType.Name)
            for _, s in ipairs(Enum.HumanoidStateType:GetEnumItems()) do
                if hum:GetStateEnabled(s) and s ~= Enum.HumanoidStateType.Running then end
            end
        end
    end

    for _, n in ipairs(WS:GetChildren()) do
        local l = n.Name:lower()
        if l:find("remot") or l:find("server") or l:find("anti") or l:find("movement") then
            hits[#hits + 1] = "ws:" .. n.Name .. " (" .. n.ClassName .. ")"
        end
    end

    if #hits == 0 then
        print("[sleepvd] контроллер движения не найден — режим safe")
    else
        for i = 1, math.min(#hits, 25) do print("[sleepvd] " .. hits[i]) end
    end
    print("[sleepvd] скан закончен")
end

---------------------------------------------------------------------------
-- HEADLESS
---------------------------------------------------------------------------
local function headParts(char)
    local h = char and char:FindFirstChild("Head")
    if not h then return {} end
    if h:IsA("BasePart") then return {h} end
    local out = {}
    for _, d in ipairs(h:GetDescendants()) do
        if d:IsA("BasePart") then out[#out + 1] = d end
    end
    return out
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

local function applyHeadless(on)
    local char = localChar()
    if not char then return end
    local parts = headParts(char)
    for _, p in ipairs(parts) do
        hideInst(p, on)
        for _, d in ipairs(p:GetDescendants()) do
            if d:IsA("Decal") then hideInst(d, on) end
        end
    end
    if not on then
        for _, acc in ipairs(char:GetChildren()) do
            if acc:IsA("Accessory") or acc:IsA("Hat") then
                local w = acc:FindFirstChildWhichIsA("Weld", true)
                local hp = w and (w.Part0 or w.Part1)
                for _, p in ipairs(parts) do
                    if hp == p then
                        for _, d in ipairs(acc:GetDescendants()) do
                            if d:IsA("BasePart") or d:IsA("Decal") then hideInst(d, false) end
                        end
                    end
                end
            end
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
    local up = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg")
    local lo = char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Lower Leg")
    local ft = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Foot")
    return up, lo, ft
end

local function clearKorblox(char)
    if not char then return end
    local up = rightLeg(char)
    local f = KOR_FOLDER
    if f then
        for _, p in ipairs(f:GetChildren()) do
            local w = p:FindFirstChildWhichIsA("WeldConstraint")
            if w and w.Part1 and w.Part1:IsDescendantOf(char) then p:Destroy() end
        end
    end
    local a, b, c = rightLeg(char)
    for _, p in ipairs({a, b, c}) do
        if p then
            local o = p:GetAttribute("svd_kor")
            if o ~= nil then
                p.Transparency = o
                p:SetAttribute("svd_kor", nil)
            end
        end
    end
end

local function korbloxBusy(char)
    if not KOR_FOLDER or not KOR_FOLDER.Parent then return false end
    local up = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg")
    if not up then return false end
    for _, p in ipairs(KOR_FOLDER:GetChildren()) do
        local w = p:FindFirstChildWhichIsA("WeldConstraint")
        if w and w.Part1 == up then return true end
    end
    return false
end

local function buildKorblox(char)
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
    local w = math.clamp(math.max(up.Size.X, up.Size.Z) * 1.05, 0.3, 1.2)

    local part = Instance.new("Part")
    part.Name = "svd_korblox_leg"
    part.Size = Vector3.new(w, len, w)
    part.CFrame = CFrame.lookAt(mid, mid + up.CFrame.RightVector, Vector3.new(0, 1, 0))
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
    part.Parent = korFolder()

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = part
    weld.Part1 = up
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
    if not on then
        clearKorblox(char)
        return
    end
    if korbloxBusy(char) then return end
    buildKorblox(char)
end

---------------------------------------------------------------------------
-- SPEED
---------------------------------------------------------------------------
local SpeedBase = {}

local function restoreSpeed()
    for hum, base in pairs(SpeedBase) do
        if hum and hum.Parent then hum.WalkSpeed = base end
    end
end

-- safe: только WalkSpeed (сервер не ругается)
-- velocity: WalkSpeed + мягкая подкачка горизонтальной скорости
-- cframe: WalkSpeed + сдвиг корня (ломается на серверной валидации)
local function speedStep(dt)
    if not State.enabled.speed then return end
    local hum = localHumanoid()
    if not hum or hum.Health <= 0 then return end
    local root = hum.RootPart
    if not root then return end

    if SpeedBase[hum] == nil then SpeedBase[hum] = hum.WalkSpeed end
    if math.abs(hum.WalkSpeed - State.speed) > 0.05 then hum.WalkSpeed = State.speed end

    if State.speedMode == "safe" then return end

    local mv = hum.MoveDirection
    if mv.Magnitude < 0.1 then return end
    local dir = mv.Unit
    local v = root.AssemblyLinearVelocity

    if State.speedMode == "velocity" then
        local want = dir * State.speed
        local horiz = Vector3.new(v.X, 0, v.Z)
        local a = math.clamp(dt * 14, 0, 1)
        local nx = horiz.X + (want.X - horiz.X) * a
        local nz = horiz.Z + (want.Z - horiz.Z) * a
        root.AssemblyLinearVelocity = Vector3.new(nx, v.Y, nz)
    elseif State.speedMode == "cframe" then
        root.CFrame = root.CFrame + dir * (State.speed * dt)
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
-- DRAWING CORE
---------------------------------------------------------------------------
local Store, ObjCache = {}, {}
for _, f in ipairs(FEATURES) do Store[f.id] = {} end

local FACES = {
    Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0),
    Vector3.new(0, 1, 0), Vector3.new(0, -1, 0),
    Vector3.new(0, 0, 1), Vector3.new(0, 0, -1),
}

local function mk(class)
    if not Drawing then return nil end
    local ok, o = pcall(function() return Drawing.new(class) end)
    return ok and o or nil
end

local function alive(ent, f)
    if f.kind == "player" then
        local c = ent.Character
        return c ~= nil and c.Parent ~= nil
    end
    return ent.Parent ~= nil
end

local function destroyRec(rec)
    for _, l in ipairs(rec.lines) do pcall(function() l:Remove() end) end
    if rec.quad then pcall(function() rec.quad:Remove() end) end
    if rec.name then pcall(function() rec.name:Remove() end) end
    if rec.dist then pcall(function() rec.dist:Remove() end) end
end

local function hideRec(rec)
    for _, l in ipairs(rec.lines) do l.Visible = false end
    if rec.quad then rec.quad.Visible = false end
    if rec.name then rec.name.Visible = false end
    if rec.dist then rec.dist.Visible = false end
end

local function newPlayerRec(id)
    local col = State.colors[id]
    local rec = {lines = {}}
    for i = 1, 4 do
        local l = mk("Line")
        if not l then return nil end
        l.Color, l.Thickness, l.Transparency, l.Visible = col, 1, 1, false
        rec.lines[i] = l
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
    q.Color, q.Thickness, q.Filled, q.Transparency, q.Visible = State.colors[id], 1, true, 0.45, false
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
    if n < 3 or maxX - minX < 1 or maxY - minY < 1 then return nil end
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

local function drawQuad(rec, part)
    if not Camera then return end
    local toCam = Camera.CFrame.Position - part.Position
    if toCam.Magnitude < 0.01 then return end
    toCam = toCam.Unit

    local best, bestDot = nil, -2
    for _, n in ipairs(FACES) do
        local d = part.CFrame:VectorToWorldSpace(n):Dot(toCam)
        if d > bestDot then best, bestDot = n, d end
    end
    if not best then return end

    local pts, minX, minY, maxX, maxY = {}, math.huge, math.huge, -math.huge, -math.huge
    for _, c in ipairs(faceCorners(best)) do
        local sp = Camera:WorldToViewportPoint(part.CFrame * (c * part.Size))
        if sp.Z <= 0 then return end
        pts[#pts + 1] = Vector2.new(sp.X, sp.Y)
        minX = math.min(minX, sp.X); minY = math.min(minY, sp.Y)
        maxX = math.max(maxX, sp.X); maxY = math.max(maxY, sp.Y)
    end
    if maxX - minX < 2 or maxY - minY < 2 then return end

    local q = rec.quad
    q.PointA, q.PointB, q.PointC, q.PointD = pts[1], pts[2], pts[3], pts[4]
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

local function renderPlayer(id, plr, frame)
    local char = plr.Character
    if not char or not char.Parent then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end

    local cf, size = char:GetBoundingBox()
    local a, b, c, d = rect(cf, size)
    if not a then return end

    local recs = Store[id]
    local rec = recs[plr]
    if not rec then
        rec = newPlayerRec(id)
        if not rec then return end
        recs[plr] = rec
    end
    rec.seen = frame

    drawBox(rec, a, b, c, d)
    local dist = math.floor((Camera.CFrame.Position - hrp.Position).Magnitude)
    rec.name.Text     = plr.DisplayName or plr.Name
    rec.name.Position = Vector2.new((a + c) / 2, b - 16)
    rec.name.Visible  = true
    rec.dist.Text     = dist .. "m"
    rec.dist.Position = Vector2.new((a + c) / 2, d + 2)
    rec.dist.Visible  = true
end

local function renderKillerNPCs(id, frame)
    for _, obj in ipairs(CS:GetTagged("Killer")) do
        if not Players:GetPlayerFromCharacter(obj) then
            local part
            if obj:IsA("Model") then part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
            elseif obj:IsA("BasePart") then part = obj end
            if part and part.Parent then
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
        end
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
    for _, f in ipairs(FEATURES) do
        local recs = Store[f.id]
        if State.enabled[f.id] then
            if f.kind == "player" then
                local wantKiller = (f.id == "Killers")
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LP and plr.Character then
                        if isKiller(plr, plr.Character) == wantKiller then
                            renderPlayer(f.id, plr, frame)
                        end
                    end
                end
                if wantKiller then renderKillerNPCs(f.id, frame) end
            else
                renderObjects(f.id, ObjCache[f.id], frame)
            end
        end
        for ent, rec in pairs(recs) do
            if rec.seen ~= frame then
                if not alive(ent, f) then
                    destroyRec(rec); recs[ent] = nil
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
        for _, l in ipairs(rec.lines) do l.Color = col end
        if rec.quad then rec.quad.Color = col end
        if rec.name then rec.name.Color = col end
        if rec.dist then rec.dist.Color = col end
    end
end

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "sleepvd"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5000
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(404, 0)
main.AutomaticSize = Enum.AutomaticSize.Y
main.Position = UDim2.new(0.5, -202, 0.28, 0)
main.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
main.BorderSizePixel = 0
main.Parent = gui

local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 6); mc.Parent = main
local ms = Instance.new("UIStroke");  ms.Color = Color3.fromRGB(48, 48, 48); ms.Thickness = 1; ms.Parent = main

local mlay = Instance.new("UIListLayout")
mlay.SortOrder = Enum.SortOrder.LayoutOrder
mlay.HorizontalAlignment = Enum.HorizontalAlignment.Center
mlay.Parent = main

local mpad = Instance.new("UIPadding")
mpad.PaddingLeft, mpad.PaddingRight, mpad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 8)
mpad.Parent = main

local top = Instance.new("Frame")
top.Size = UDim2.new(1, 16, 0, 30)
top.BackgroundTransparency = 1
top.LayoutOrder = 1
top.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -14, 1, 0)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamMedium
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(215, 215, 215)
title.Text = "sleepvd"
title.Parent = top

local div = Instance.new("Frame")
div.Size = UDim2.new(1, 0, 0, 1)
div.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
div.BorderSizePixel = 0
div.LayoutOrder = 2
div.Parent = main

local list = Instance.new("Frame")
list.Size = UDim2.new(1, 0, 0, 0)
list.AutomaticSize = Enum.AutomaticSize.Y
list.BackgroundTransparency = 1
list.LayoutOrder = 3
list.Parent = main

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(190, 23)
grid.CellPadding = UDim2.fromOffset(4, 3)
grid.FillDirection = Enum.FillDirection.Horizontal
grid.FillDirectionMaxCells = 2
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 6)
listPad.Parent = list

local sect = Instance.new("Frame")
sect.Size = UDim2.new(1, 0, 0, 0)
sect.AutomaticSize = Enum.AutomaticSize.Y
sect.BackgroundTransparency = 1
sect.LayoutOrder = 4
sect.Parent = main

local slay = Instance.new("UIListLayout")
slay.Padding = UDim.new(0, 3)
slay.SortOrder = Enum.SortOrder.LayoutOrder
slay.Parent = sect

local sectPad = Instance.new("UIPadding")
sectPad.PaddingTop = UDim.new(0, 6)
sectPad.PaddingBottom = UDim.new(0, 2)
sectPad.Parent = sect

local Swatches, Binds, Toggles, Labels, Dots, Values = {}, {}, {}, {}, {}, {}
local TrackApply = {}
local listening, dragTrack

local function refresh(id)
    local sw, b, tg, lb, dt = Swatches[id], Binds[id], Toggles[id], Labels[id], Dots[id]
    local on = State.enabled[id]
    if sw then sw.BackgroundColor3 = State.colors[id] end
    if lb then lb.TextColor3 = on and Color3.fromRGB(228, 228, 228) or Color3.fromRGB(150, 150, 150) end
    if tg then tg.BackgroundColor3 = on and Color3.fromRGB(52, 52, 52) or Color3.fromRGB(34, 34, 34) end
    if dt then dt.BackgroundColor3 = on and Color3.fromRGB(232, 232, 232) or Color3.fromRGB(92, 92, 92) end
    if b then
        local k = State.binds[id]
        b.Text = listening == id and "..." or (k and k.Name or "-")
        b.TextColor3 = k and Color3.fromRGB(205, 205, 205) or Color3.fromRGB(105, 105, 105)
    end
    if Values[id] then
        if id == "speed" then Values[id].Text = tostring(math.floor(State.speed))
        elseif id == "fov" then Values[id].Text = tostring(math.floor(State.fov))
        elseif id == "speedmode" then Values[id].Text = State.speedMode end
    end
end

local handlers = {}

local function setEnabled(id, v)
    State.enabled[id] = v
    refresh(id)
    local h = handlers[id]
    if h then pcall(h, v) end
    save()
end

handlers.headless = function(v) applyHeadless(v) end
handlers.korblox  = function(v) applyKorblox(v) end
handlers.noclip   = function(v) if not v then restoreNoclip() end end
handlers.speed    = function(v) if not v then restoreSpeed() end end
handlers.fov      = function(v) if v then applyFov() end end
handlers.jump     = function(v) if v then doJump() end end
handlers.Pallets    = function(v) if v then scanObjects() end end
handlers.Windows    = function(v) if v then scanObjects() end end
handlers.Generators = function(v) if v then scanObjects() end end
handlers.Exits      = function(v) if v then scanObjects() end end

local function bindButton(r, id, xOff)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(38, 15)
    b.Position = UDim2.new(1, xOff or -46, 0.5, -7)
    b.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.Gotham
    b.TextSize = 10
    b.TextColor3 = Color3.fromRGB(105, 105, 105)
    b.Text = "-"
    b.AutoButtonColor = false
    b.Parent = r
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 3); bc.Parent = b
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

local function toggleButton(r, id, xOff)
    local tg = Instance.new("TextButton")
    tg.Size = UDim2.fromOffset(17, 17)
    tg.Position = UDim2.new(1, xOff or -70, 0.5, -8)
    tg.BackgroundColor3 = Color3.fromRGB(34, 34, 34)
    tg.BorderSizePixel = 0
    tg.Text = ""
    tg.AutoButtonColor = false
    tg.Parent = r
    local tgc = Instance.new("UICorner"); tgc.CornerRadius = UDim.new(0, 4); tgc.Parent = tg
    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(7, 7)
    dot.Position = UDim2.new(0.5, -3, 0.5, -3)
    dot.BackgroundColor3 = Color3.fromRGB(92, 92, 92)
    dot.BorderSizePixel = 0
    dot.Parent = tg
    local dotc = Instance.new("UICorner"); dotc.CornerRadius = UDim.new(1, 0); dotc.Parent = dot
    Dots[id] = dot
    Toggles[id] = tg
    tg.MouseButton1Click:Connect(function()
        setEnabled(id, not State.enabled[id])
    end)
    return tg
end

local function baseRow(id, label, height, container)
    local r = Instance.new("Frame")
    r.Size = height and UDim2.new(1, 0, 0, height) or UDim2.fromOffset(190, 23)
    r.BackgroundColor3 = Color3.fromRGB(31, 31, 31)
    r.BorderSizePixel = 0
    r.Parent = container or list
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 4); rc.Parent = r

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, height and -160 or -94, 0, height or 23)
    txt.Position = UDim2.fromOffset(10, 0)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 11
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.TextColor3 = Color3.fromRGB(150, 150, 150)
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

local function row(id, label, withSwatch)
    local r = baseRow(id, label)
    toggleButton(r, id)

    if withSwatch then
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(13, 13)
        sw.Position = UDim2.new(1, -50, 0.5, -6)
        sw.BackgroundColor3 = State.colors[id]
        sw.BorderSizePixel = 0
        sw.Text = ""
        sw.AutoButtonColor = false
        sw.Parent = r
        local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 3); sc.Parent = sw
        local ss = Instance.new("UIStroke"); ss.Color = Color3.fromRGB(60, 60, 60); ss.Parent = sw
        Swatches[id] = sw
        sw.MouseButton1Click:Connect(function()
            local ap = sw.AbsolutePosition
            openPicker(id, Vector2.new(math.min(ap.X, gui.AbsoluteSize.X - 180), ap.Y + 18))
        end)
        bindButton(r, id, -24)
    else
        bindButton(r, id)
    end
end

local function sliderRow(id, label, min, max, get, set, fmt)
    local r = baseRow(id, label, 44, sect)
    toggleButton(r, id, -70)
    bindButton(r, id, -46)

    local val = Instance.new("TextLabel")
    val.Size = UDim2.fromOffset(30, 16)
    val.Position = UDim2.new(1, -106, 0, 4)
    val.BackgroundTransparency = 1
    val.Font = Enum.Font.Gotham
    val.TextSize = 11
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.TextColor3 = Color3.fromRGB(200, 200, 200)
    val.Text = fmt and fmt(get()) or tostring(math.floor(get()))
    val.Parent = r
    Values[id] = val

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -20, 0, 5)
    track.Position = UDim2.fromOffset(10, 30)
    track.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
    track.BorderSizePixel = 0
    track.Parent = r
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((get() - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(170, 170, 170)
    fill.BorderSizePixel = 0
    fill.Parent = track
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(9, 9)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new((get() - min) / (max - min), 0, 0.5, 0)
    knob.BackgroundColor3 = Color3.fromRGB(232, 232, 232)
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

    TrackApply[track] = function(rel)
        setv(min + rel * (max - min))
    end

    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragTrack = track
            TrackApply[track]((i.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X)
        end
    end)
end

local function cycleRow(id, label, options, get, set)
    local r = baseRow(id, label, 23, sect)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(96, 15)
    btn.Position = UDim2.new(1, -104, 0.5, -7)
    btn.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 10
    btn.TextColor3 = Color3.fromRGB(200, 200, 200)
    btn.Text = get()
    btn.AutoButtonColor = false
    btn.Parent = r
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 3); bc.Parent = btn
    Values[id] = btn

    btn.MouseButton1Click:Connect(function()
        local cur = get()
        local idx = 1
        for i, o in ipairs(options) do if o == cur then idx = i end end
        local nxt = options[(idx % #options) + 1]
        set(nxt)
        btn.Text = nxt
        save()
    end)
end

for _, f in ipairs(FEATURES) do row(f.id, f.label, true) end
row("headless", "headless", false)
row("korblox", "korblox", false)
row("noclip", "noclip", false)
row("jump", "infinite jump", false)
row("menu", "menu", false)

sliderRow("speed", "speed", 8, 200, function() return State.speed end, function(v)
    State.speed = v
end)
cycleRow("speedmode", "speed mode", {"safe", "velocity", "cframe"},
    function() return State.speedMode end,
    function(v) State.speedMode = v end)
sliderRow("fov", "fov", 40, 120, function() return State.fov end, function(v)
    State.fov = v
    if State.enabled.fov then applyFov() end
end)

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
    p.BackgroundColor3 = Color3.fromRGB(24, 24, 24)
    p.BorderSizePixel = 0
    p.ZIndex = 20
    p.Parent = gui
    local pc = Instance.new("UICorner"); pc.CornerRadius = UDim.new(0, 6); pc.Parent = p
    local ps = Instance.new("UIStroke"); ps.Color = Color3.fromRGB(58, 58, 58); ps.Parent = p
    picker = p

    local head = Instance.new("TextLabel")
    head.Size = UDim2.new(1, -30, 0, 20)
    head.Position = UDim2.fromOffset(10, 6)
    head.BackgroundTransparency = 1
    head.Font = Enum.Font.Gotham
    head.TextSize = 11
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.TextColor3 = Color3.fromRGB(190, 190, 190)
    head.Text = id:lower()
    head.ZIndex = 21
    head.Parent = p

    local x = Instance.new("TextButton")
    x.Size = UDim2.fromOffset(16, 16)
    x.Position = UDim2.new(1, -24, 0, 8)
    x.BackgroundTransparency = 1
    x.Font = Enum.Font.Gotham
    x.TextSize = 12
    x.TextColor3 = Color3.fromRGB(140, 140, 140)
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
    local prc = Instance.new("UICorner"); prc.CornerRadius = UDim.new(0, 3); prc.Parent = prev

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
        local y = 26 + (i - 1) * 24
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.fromOffset(12, 14)
        lbl.Position = UDim2.fromOffset(10, y - 4)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 10
        lbl.TextColor3 = Color3.fromRGB(150, 150, 150)
        lbl.Text = ({"r", "g", "b"})[i]
        lbl.ZIndex = 21
        lbl.Parent = p

        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -52, 0, 5)
        track.Position = UDim2.fromOffset(26, y)
        track.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
        track.BorderSizePixel = 0
        track.ZIndex = 21
        track.Parent = p
        local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(chans[i] / 255, 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(175, 175, 175)
        fill.BorderSizePixel = 0
        fill.ZIndex = 21
        fill.Parent = track
        local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(8, 8)
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.Position = UDim2.new(chans[i] / 255, 0, 0.5, 0)
        knob.BackgroundColor3 = Color3.fromRGB(230, 230, 230)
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
        num.TextColor3 = Color3.fromRGB(150, 150, 150)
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
-- DRAG WINDOW
---------------------------------------------------------------------------
local dragStart, startPos
top.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragStart = i.Position
        startPos = main.Position
    end
end)

UIS.InputChanged:Connect(function(i)
    if dragStart and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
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

-- скорость отдельно, после физики: перебиваем контроллер игры без резинки
local hb = RS.Heartbeat:Connect(function(dt)
    pcall(speedStep, dt)
end)

task.spawn(function()
    while true do
        pcall(scanObjects)
        task.wait(2)
    end
end)

task.spawn(function()
    while true do
        if State.enabled.headless then pcall(applyHeadless, true) end
        if State.enabled.korblox then pcall(applyKorblox, true) end
        task.wait(0.3)
    end
end)

LP.CharacterAdded:Connect(function(char)
    task.spawn(function()
        local hum = char:WaitForChild("Humanoid", 6)
        if not hum then return end
        task.wait(0.25)
        SpeedBase[hum] = hum.WalkSpeed
        if State.enabled.speed then hum.WalkSpeed = State.speed end
        if State.enabled.headless then pcall(applyHeadless, true) end
        if State.enabled.korblox then pcall(applyKorblox, true) end
    end)
end)

for _, f in ipairs(FEATURES) do refresh(f.id) end
for _, id in ipairs({"headless", "korblox", "speed", "speedmode", "fov", "jump", "noclip", "menu"}) do refresh(id) end

task.spawn(scanGame)

---------------------------------------------------------------------------
-- UNLOAD
---------------------------------------------------------------------------
getgenv().sleepvd_unload = function()
    conn:Disconnect()
    hb:Disconnect()
    pcall(restoreSpeed)
    pcall(restoreNoclip)
    for id, recs in pairs(Store) do
        for _, rec in pairs(recs) do destroyRec(rec) end
        Store[id] = {}
    end
    pcall(function() gui:Destroy() end)
    getgenv().sleepvd_unload = nil
end
