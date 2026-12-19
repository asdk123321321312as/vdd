local function showFatal(msg)
    pcall(function() warn("[SVD] " .. tostring(msg)) end)
    pcall(function()
        local plr = game:GetService("Players").LocalPlayer
        local parent = (gethui and gethui()) or (plr and plr:FindFirstChild("PlayerGui")) or game:GetService("CoreGui")
        local old = parent:FindFirstChild("SVDFatal")
        if old then old:Destroy() end
        local g = Instance.new("ScreenGui")
        g.Name = "SVDFatal"
        g.ResetOnSpawn = false
        g.DisplayOrder = 1000001
        local f = Instance.new("Frame")
        f.Size = UDim2.new(0, 520, 0, 170)
        f.Position = UDim2.fromOffset(20, 20)
        f.BackgroundColor3 = Color3.fromRGB(20, 23, 28)
        f.BorderSizePixel = 0
        f.Parent = g
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -16, 1, -16)
        t.Position = UDim2.fromOffset(8, 8)
        t.BackgroundTransparency = 1
        t.Font = Enum.Font.Code
        t.TextSize = 11
        t.TextWrapped = true
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.TextYAlignment = Enum.TextYAlignment.Top
        t.TextColor3 = Color3.fromRGB(170, 190, 210)
        t.Text = "SLEEPVD ERROR\n\n" .. tostring(msg)
        t.Parent = f
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(70, 20)
        b.Position = UDim2.new(1, -78, 1, -26)
        b.BackgroundColor3 = Color3.fromRGB(44, 52, 62)
        b.TextColor3 = Color3.fromRGB(200, 210, 220)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 10
        b.Text = "закрыть"
        b.Parent = f
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
        b.MouseButton1Click:Connect(function() g:Destroy() end)
        g.Parent = parent
    end)
end

local okTop, errTop = xpcall(function()

local genv = (type(getgenv) == "function" and getgenv) or function() return _G end
local ref  = (type(cloneref) == "function" and cloneref) or function(s) return s end

if genv().SleepVD then pcall(function() genv().SleepVD:Destroy() end) end
if genv().SVDConns then
    for _, c in ipairs(genv().SVDConns) do pcall(function() c:Disconnect() end) end
end
genv().SVDConns = {}

local Players  = ref(game:GetService("Players"))
local UIS      = ref(game:GetService("UserInputService"))
local TweenS   = ref(game:GetService("TweenService"))
local Lighting = ref(game:GetService("Lighting"))
local RunS     = ref(game:GetService("RunService"))
local CAS      = ref(game:GetService("ContextActionService"))
local WS       = ref(workspace)
local LP       = Players.LocalPlayer

local waited = 0
while not LP and waited < 20 do task.wait(0.1) waited = waited + 0.1 LP = Players.LocalPlayer end
if not LP then error("LocalPlayer не найден") end

local BG    = Color3.fromRGB(21, 24, 29)
local SIDE  = Color3.fromRGB(26, 30, 36)
local CARD  = Color3.fromRGB(32, 37, 44)
local CARD2 = Color3.fromRGB(38, 44, 52)
local LINE  = Color3.fromRGB(46, 53, 62)
local ACC   = Color3.fromRGB(104, 136, 164)
local ACC2  = Color3.fromRGB(140, 168, 192)
local TXT   = Color3.fromRGB(204, 212, 221)
local SUB   = Color3.fromRGB(122, 132, 144)
local OK    = Color3.fromRGB(122, 172, 146)
local WARN  = Color3.fromRGB(198, 162, 108)
local BAD   = Color3.fromRGB(212, 108, 108)

local PASSWORD = "3986111"

local CONFIG = {
    headless = false, korblox = false, force = false,
    esp = false, espKiller = false, noTurnSlow = false, speedUp = false,
    oldLight = false,
}

local KILLER_WORDS = { "killer", "murder", "monster", "maniac", "hunter", "boss", "entity",
                       "stalker", "slasher", "nemesis", "beast", "assassin", "brute",
                       "psycho", "butcher", "fiend", "demon", "creature", "mutant" }

local status

local S = {
    origT = "VDOrigT", hidingNow = false, partsFolder = nil, hooked = setmetatable({}, { __mode = "k" }),
    scanCache = {}, scanAt = 0, tmpList = {}, tmpSeen = {},
    charMode = setmetatable({}, { __mode = "k" }), cmTries = setmetatable({}, { __mode = "k" }),
    savedMesh = setmetatable({}, { __mode = "k" }), watched = setmetatable({}, { __mode = "k" }),
    enfAcc = 0, bound = false, unlocked = false,

    keys = {
        menu = Enum.KeyCode.Z, cam = Enum.KeyCode.X, dash = Enum.KeyCode.V,
        speed = Enum.KeyCode.B, esp = Enum.KeyCode.N, killer = Enum.KeyCode.M,
    },
    keyRefresh = {}, capture = nil,

    espColor = Color3.fromRGB(150, 180, 205), espFill = 0.55,
    npcColor = Color3.fromRGB(235, 85, 85),
    killerSet = setmetatable({}, { __mode = "k" }), killerAt = 0,

    ntsInstant = false, ntsMul = 1, ntsMulSet = nil,
    spdMul = 1.12, spdSet = nil,
    eff = 1, autoDrop = 0, lastDrop = 0,
    catchMul = 0, catchUntil = 0,
    lastPos = nil, lastT = 0, snapAt = 0, snapTotal = 0, holdUntil = 0,
    measAcc = 0, measT = 0, meterLabel = nil,

    baseSpeed = nil, lastWrite = nil, ctrl = false,

    dashDir = Vector3.new(0, 0, -1), dashStart = 0, dashUntil = 0, dashCdUntil = 0,
    dashMul = 2.5, dashDur = 0.2, dashCd = 1.2,

    bright = 0, gamma = 0, setBright = nil, setGamma = nil,
    oldSaved = nil,

    fovTarget = 70, fovWriting = false,
    third = false, camMode = nil, camMin = nil, camMax = nil,

    skyMode = "off", skyStars = 0, skyFog = 700, skyClock = 1, skyTint = Color3.fromRGB(0,0,0),
    skyAmbient = Color3.fromRGB(0,0,0), skyOutdoor = Color3.fromRGB(0,0,0), skyBright = 1,
    skySaved = nil, ourSky = nil,

    boost = false, shadowsOff = false, fxOff = false, partsOff = false, lightsOff = false,
    cap = 1000, orig = {}, killedFx = {}, killedParts = {}, killedLights = {},

    gui = nil, shell = nil, panel = nil, pages = {}, tabBtns = {}, activeTab = nil, pageTitle = nil,
    statusLabel = nil, statusToken = 0, open = false,
    setHeadless = nil, setKor = nil, setForce = nil, setThird = nil, setBoost = nil,
    setEsp = nil, setEspKiller = nil, setNts = nil, setNtsInstant = nil,
    setSpeedUp = nil, setOldLight = nil,
}

local TABS = {
    { id = "look", label = "Внешка" },
    { id = "sky",  label = "Небо" },
    { id = "move", label = "Мувмент" },
    { id = "cam",  label = "Камера" },
    { id = "gfx",  label = "Графика" },
    { id = "fps",  label = "FPS" },
    { id = "keys", label = "Клавиши" },
    { id = "old",  label = "olddbd" },
}

if setthreadidentity then pcall(setthreadidentity, 7) end
local function track(c) table.insert(genv().SVDConns, c) return c end

local function stealthGui(g)
    local h = nil
    if gethui then pcall(function() h = gethui() end) end
    local prot = protectgui or protect_gui or (syn and syn.protect_gui)
    if prot then pcall(prot, g) end
    if h then if pcall(function() g.Parent = h end) then return true end end
    return pcall(function() g.Parent = game:GetService("CoreGui") end)
end

local function addModel(list, seen, m)
    if not m or seen[m] or not m:IsA("Model") then return end
    if not m:FindFirstChildOfClass("Humanoid") or not m:FindFirstChild("Head") then return end
    seen[m] = true
    table.insert(list, m)
end

local function scanName(list, seen, name)
    if not name or name == "" then return end
    for _, m in ipairs(WS:GetChildren()) do
        if m.Name == name then addModel(list, seen, m)
        elseif m:IsA("Folder") or m:IsA("Model") then
            for _, c in ipairs(m:GetChildren()) do if c.Name == name then addModel(list, seen, c) end end
        end
    end
end

local function refreshScan()
    S.scanAt = os.clock()
    local list, seen = {}, {}
    scanName(list, seen, LP.Name)
    if LP.DisplayName ~= LP.Name then scanName(list, seen, LP.DisplayName) end
    S.scanCache = list
end

local function targets()
    if os.clock() - S.scanAt > 0.3 then refreshScan() end
    table.clear(S.tmpList) table.clear(S.tmpSeen)
    addModel(S.tmpList, S.tmpSeen, LP.Character)
    local cam = WS.CurrentCamera
    if cam and cam.CameraSubject then addModel(S.tmpList, S.tmpSeen, cam.CameraSubject.Parent) end
    for i = 1, #S.scanCache do addModel(S.tmpList, S.tmpSeen, S.scanCache[i]) end
    return S.tmpList
end

local function nameHas(name, words)
    local n = name:lower()
    for i = 1, #words do
        if n:find(words[i], 1, true) then return true end
    end
    return false
end

local function isPlayerChar(m)
    return Players:GetPlayerFromCharacter(m) ~= nil
end

local function autoFindKillers()
    if os.clock() - S.killerAt < 2 then return end
    S.killerAt = os.clock()
    local n = 0
    for _, d in ipairs(WS:GetDescendants()) do
        n = n + 1
        if n > 5000 then break end
        if d:IsA("Model") and d ~= LP.Character and not isPlayerChar(d) and nameHas(d.Name, KILLER_WORDS) then
            S.killerSet[d] = true
        end
    end
end

local function killerTargets()
    autoFindKillers()
    local out = {}
    for m in pairs(S.killerSet) do
        if m.Parent and m:FindFirstChildOfClass("Humanoid") then
            table.insert(out, m)
        else
            S.killerSet[m] = nil
        end
    end
    return out
end

local function myChar()
    local c = LP.Character
    if c and c:FindFirstChild("Head") then return c end
    if os.clock() - S.scanAt > 0.3 then refreshScan() end
    for _, m in ipairs(S.scanCache) do if m.Parent and m:FindFirstChild("Head") then return m end end
    return nil
end

local function hookPart(p)
    if S.hooked[p] then return end
    S.hooked[p] = true
    track(p:GetPropertyChangedSignal("Transparency"):Connect(function()
        if S.hidingNow then return end
        if CONFIG.headless and p.Transparency ~= 1 then
            S.hidingNow = true pcall(function() p.Transparency = 1 end) S.hidingNow = false
        end
    end))
end

local function setHidden(inst, on)
    if not inst then return end
    if on then
        if inst:GetAttribute(S.origT) == nil then pcall(function() inst:SetAttribute(S.origT, inst.Transparency) end) end
        if inst.Transparency ~= 1 then
            S.hidingNow = true pcall(function() inst.Transparency = 1 end) S.hidingNow = false
        end
    else
        local o = inst:GetAttribute(S.origT) or 0
        S.hidingNow = true pcall(function() inst.Transparency = o end) S.hidingNow = false
        pcall(function() inst:SetAttribute(S.origT, nil) end)
    end
end

local function headParts(char)
    local head = char:FindFirstChild("Head")
    if not head then return {} end
    if head:IsA("BasePart") then return { head } end
    local out = {}
    for _, d in ipairs(head:GetDescendants()) do if d:IsA("BasePart") then table.insert(out, d) end end
    return out
end

local function headAccs(char, parts)
    local set = {}
    for _, p in ipairs(parts) do set[p] = true end
    local out = {}
    for _, d in ipairs(char:GetChildren()) do
        if d:IsA("Accessory") or d:IsA("Hat") then
            local w = d:FindFirstChildWhichIsA("Weld", true)
            if w and (set[w.Part0] or set[w.Part1]) then table.insert(out, d) end
        end
    end
    return out
end

local function applyHeadless(char, on)
    if not char then return end
    local parts = headParts(char)
    if #parts == 0 then return end
    for _, p in ipairs(parts) do
        hookPart(p) setHidden(p, on)
        for _, d in ipairs(p:GetDescendants()) do if d:IsA("Decal") then setHidden(d, on) end end
    end
    for _, acc in ipairs(headAccs(char, parts)) do
        for _, d in ipairs(acc:GetDescendants()) do
            if d:IsA("BasePart") then hookPart(d) end
            if d:IsA("BasePart") or d:IsA("Decal") then setHidden(d, on) end
        end
    end
end

local function applyEsp(obj, on, color)
    if not obj then return end
    local hl = obj:FindFirstChild("SVDESP")
    if not on then
        if hl then pcall(function() hl:Destroy() end) end
        return
    end
    if not hl then
        hl = Instance.new("Highlight")
        hl.Name = "SVDESP"
        hl.Adornee = obj
        hl.Parent = obj
    end
    local c = color or S.espColor
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillColor = c
    hl.OutlineColor = c
    hl.FillTransparency = color and 0.28 or S.espFill
    hl.OutlineTransparency = 0
end

local function clearEsp()
    for _, d in ipairs(WS:GetDescendants()) do
        if d:IsA("Highlight") and d.Name == "SVDESP" then pcall(function() d:Destroy() end) end
    end
end

local function refreshEsp()
    clearEsp()
    if CONFIG.esp then
        for _, p in ipairs(Players:GetPlayers()) do
            local c = p.Character
            if c and c:FindFirstChild("Head") and not S.killerSet[c] then
                pcall(applyEsp, c, true, nil)
            end
        end
    end
    if CONFIG.espKiller then
        for _, m in ipairs(killerTargets()) do pcall(applyEsp, m, true, S.npcColor) end
    end
end

local function getFolder()
    if S.partsFolder and S.partsFolder.Parent then return S.partsFolder end
    local f = WS:FindFirstChild("SVDParts")
    if not f or not f:IsA("Folder") then
        f = Instance.new("Folder") f.Name = "SVDParts" f.Parent = WS
    end
    S.partsFolder = f
    return f
end

local LEG_MESH = 101851696
local LEG_TEX  = 101851254

local function findRightLeg(char)
    local upper = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg") or char:FindFirstChild("RightLeg")
    if not upper then
        for _, d in ipairs(char:GetChildren()) do
            if d:IsA("BasePart") and d.Name:match("^Right.*[Uu]pper.*Leg$") then upper = d break end
        end
    end
    if not upper then
        for _, d in ipairs(char:GetChildren()) do
            if d:IsA("BasePart") and d.Name:match("^Right.*Leg$") then upper = d break end
        end
    end
    local lower = char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Lower Leg")
    local foot  = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Foot")
    return upper, lower, foot
end

local function findKorPart(char)
    if not S.partsFolder or not S.partsFolder.Parent then return nil end
    for _, p in ipairs(S.partsFolder:GetChildren()) do
        if p:IsA("BasePart") and p.Name == "SVDKorR" then
            local w = p:FindFirstChildWhichIsA("WeldConstraint")
            if w and w.Part1 and w.Part1:IsDescendantOf(char) then return p end
        end
    end
end

local function korOk(char)
    if not char then return false end
    if char:FindFirstChild("SVDKorR") then return true end
    return findKorPart(char) ~= nil
end

local function clearKor(char)
    if not char then return end
    local cm = char:FindFirstChild("SVDKorR")
    if cm then pcall(function() cm:Destroy() end) end
    local p = findKorPart(char)
    if p then pcall(function() p:Destroy() end) end
    local upper, lower, foot = findRightLeg(char)
    setHidden(upper, false) setHidden(lower, false) setHidden(foot, false)
    local saved = S.savedMesh[char]
    if saved then
        S.savedMesh[char] = nil
        local m = Instance.new("CharacterMesh")
        m.Name = "SVDKorRestore"
        m.BodyPart = Enum.BodyPart.RightLeg
        m.MeshId = saved.mesh
        m.OverlayTextureId = saved.tex
        m.Parent = char
    end
    S.charMode[char] = nil
    S.cmTries[char] = nil
end

local function buildKor(char, upper, lower, foot)
    local top = upper.CFrame * CFrame.new(0, upper.Size.Y / 2, 0)
    local bottom
    if foot and foot:IsA("BasePart") then bottom = foot.CFrame * CFrame.new(0, -foot.Size.Y / 2, 0)
    elseif lower and lower:IsA("BasePart") then bottom = lower.CFrame * CFrame.new(0, -lower.Size.Y / 2, 0)
    else bottom = upper.CFrame * CFrame.new(0, -upper.Size.Y, 0) end
    local a, b = top.Position, bottom.Position
    local delta = a - b
    local len = math.clamp(delta.Magnitude, 0.5, 9)
    local up = delta.Magnitude > 1e-3 and delta.Unit or Vector3.new(0, 1, 0)
    local mid = (a + b) / 2
    local w = math.clamp(math.max(upper.Size.X, upper.Size.Z) * 1.05, 0.3, 1.2)

    local part = Instance.new("Part")
    part.Name = "SVDKorR"
    local sm = Instance.new("SpecialMesh", part)
    sm.MeshType = Enum.MeshType.FileMesh
    sm.MeshId = LEG_MESH
    sm.TextureId = LEG_TEX
    part.Size = Vector3.new(w, len, w)
    part.CFrame = CFrame.lookAt(mid, mid + upper.CFrame.RightVector, up)
    part.Anchored = false
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = true
    part.Transparency = 0
    pcall(function() part.Massless = true end)
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = getFolder()
    if not part.Parent then part.Parent = char end

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = part
    weld.Part1 = upper
    weld.Parent = part

    setHidden(upper, true) setHidden(lower, true) setHidden(foot, true)
end

local function applyKor(char, on)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if not on then clearKor(char) return end
    if korOk(char) then return end

    local mode = S.charMode[char]
    if hum.RigType == Enum.HumanoidRigType.R6 and mode ~= "weld" then
        S.cmTries[char] = (S.cmTries[char] or 0) + 1
        if S.cmTries[char] > 5 then
            S.charMode[char] = "weld"
        else
            for _, d in ipairs(char:GetChildren()) do
                if d:IsA("CharacterMesh") and d.BodyPart == Enum.BodyPart.RightLeg and not d.Name:match("^SVDKor") then
                    S.savedMesh[char] = { mesh = d.MeshId, tex = d.OverlayTextureId }
                    pcall(function() d:Destroy() end)
                    break
                end
            end
            local m = Instance.new("CharacterMesh")
            m.Name = "SVDKorR"
            m.BodyPart = Enum.BodyPart.RightLeg
            m.MeshId = LEG_MESH
            m.OverlayTextureId = LEG_TEX
            m.Parent = char
            return
        end
    end
    local upper, lower, foot = findRightLeg(char)
    if not upper then return end
    buildKor(char, upper, lower, foot)
end

local function cleanupParts(list)
    if not S.partsFolder or not S.partsFolder.Parent then return end
    for _, p in ipairs(S.partsFolder:GetChildren()) do
        local alive = false
        local w = p:IsA("BasePart") and p:FindFirstChildWhichIsA("WeldConstraint")
        if w then
            for i = 1, #list do
                local c = list[i]
                if (w.Part0 and w.Part0:IsDescendantOf(c)) or (w.Part1 and w.Part1:IsDescendantOf(c)) then alive = true break end
            end
        end
        if not alive then pcall(function() p:Destroy() end) end
    end
end

local function moveHum()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or hum.Sit then return nil, nil end
    local st = hum:GetState()
    if st == Enum.HumanoidStateType.Swimming or st == Enum.HumanoidStateType.Climbing
        or st == Enum.HumanoidStateType.Seated or st == Enum.HumanoidStateType.FallingDown then
        return nil, nil
    end
    local root = hum.RootPart
    if not root then return nil, nil end
    return hum, root
end

local function snapDetect(root)
    if not CONFIG.speedUp then return end
    local now = os.clock()
    local p = root.Position
    if S.lastPos and now - S.lastT > 0.0005 and now > S.holdUntil then
        local moved = Vector3.new(p.X - S.lastPos.X, 0, p.Z - S.lastPos.Z)
        local v = root.AssemblyLinearVelocity
        local vel = Vector3.new(v.X, 0, v.Z)
        if moved.Magnitude > 0.08 and vel.Magnitude > 2 and moved.Unit:Dot(vel.Unit) < -0.5 then
            S.snapTotal = S.snapTotal + 1
            S.snapAt = now
            S.holdUntil = now + 0.12
            S.catchUntil = now + 0.45
            S.catchMul = math.min(S.catchMul + 0.07, 0.45)
        end
    end
    S.lastPos = p
    S.lastT = now
end

local function restoreSpeed()
    local c = LP.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h and S.baseSpeed then pcall(function() h.WalkSpeed = S.baseSpeed end) end
    S.ctrl = false
    S.lastWrite = nil
    S.eff = 1
end

local function setSpeedUp(on)
    CONFIG.speedUp = on
    S.eff = 1
    S.autoDrop = 0
    S.catchMul = 0
    S.catchUntil = 0
    S.holdUntil = 0
    S.snapTotal = 0
    S.lastPos = nil
    S.lastDrop = os.clock()
    if not on then pcall(restoreSpeed) end
end

local function flatDir(v)
    local f = Vector3.new(v.X, 0, v.Z)
    if f.Magnitude < 0.01 then return nil end
    return f.Unit
end

local function doDash()
    if not S.unlocked then return end
    local now = os.clock()
    if now < S.dashCdUntil then return end
    local hum, root = moveHum()
    if not hum or not root then return end
    local dir = flatDir(hum.MoveDirection)
    if not dir then
        local cam = WS.CurrentCamera
        dir = cam and flatDir(cam.CFrame.LookVector) or flatDir(root.CFrame.LookVector)
    end
    if not dir then return end
    if S.baseSpeed == nil then S.baseSpeed = hum.WalkSpeed end
    S.dashDir = dir
    S.dashStart = now
    S.dashUntil = now + S.dashDur
    S.dashCdUntil = now + S.dashDur + S.dashCd
    status(string.format("дэш · %.1f c кд", S.dashCd), ACC2)
end

local function driveStep(dt)
    if not S.unlocked then return end
    local hum, root = moveHum()
    if not hum or not root then return end

    local now = os.clock()

    if S.lastPos then
        S.measAcc = S.measAcc + (root.Position - S.lastPos).Magnitude
        S.measT = S.measT + dt
    end
    pcall(snapDetect, root)

    local cur = hum.WalkSpeed
    if not S.ctrl then
        S.baseSpeed = cur
        S.lastWrite = cur
    elseif S.lastWrite and math.abs(cur - S.lastWrite) > 0.25 then
        S.baseSpeed = cur
    end
    if not S.baseSpeed then S.baseSpeed = cur end

    local dir = flatDir(hum.MoveDirection)
    local dashing = now < S.dashUntil
    local dashE = 0
    if dashing then
        local p = math.clamp((now - S.dashStart) / math.max(S.dashDur, 0.01), 0, 1)
        dashE = math.sin(p * math.pi)
    end

    if CONFIG.speedUp then
        if S.catchUntil <= now and S.catchMul > 0 then
            S.catchMul = math.max(0, S.catchMul - 0.35 * dt)
        end
        if dir then
            local goal = S.spdMul + S.catchMul
            local rate = math.max(1.4, (goal - 1) * 6)
            if S.eff < goal then
                S.eff = math.min(goal, S.eff + rate * dt)
            elseif S.eff > goal + 0.02 then
                S.eff = math.max(goal, S.eff - rate * 1.6 * dt)
            else
                S.eff = goal
            end
        else
            S.eff = 1
            S.catchMul = 0
        end
    else
        S.eff = 1
    end

    local mul = 0
    local want = false
    if dashing then
        want = true
        mul = 1 + (S.dashMul - 1) * dashE
    end
    if CONFIG.speedUp then
        want = true
        mul = math.max(mul, S.eff)
    end
    if CONFIG.noTurnSlow then
        want = true
        mul = math.max(mul, S.ntsMul)
    end

    if want then
        local target = (S.baseSpeed or 16) * math.max(mul, 1)
        if math.abs(cur - target) > 0.02 then
            pcall(function() hum.WalkSpeed = target end)
        end
        S.ctrl = true
        S.lastWrite = target
    elseif S.ctrl then
        pcall(function() hum.WalkSpeed = S.baseSpeed end)
        S.ctrl = false
        S.lastWrite = S.baseSpeed
    end

    if dashing and not dir then
        local step = (S.baseSpeed or 16) * S.dashMul * dashE * dt
        pcall(function() root.CFrame = root.CFrame + S.dashDir * step end)
    end

    if CONFIG.noTurnSlow and S.ntsInstant and hum.AutoRotate and dir then
        local p = root.Position
        pcall(function() root.CFrame = CFrame.lookAt(p, p + dir) end)
    end
end

local driveBound = pcall(function()
    RunS:BindToRenderStep("SVDDrive", Enum.RenderPriority.Last.Value - 2, driveStep)
end)
if not driveBound then track(RunS.RenderStepped:Connect(driveStep)) end

local function applyFov()
    local cam = WS.CurrentCamera
    if not cam then return end
    if math.abs(cam.FieldOfView - S.fovTarget) > 0.2 then
        S.fovWriting = true pcall(function() cam.FieldOfView = S.fovTarget end) S.fovWriting = false
    end
end

local function bindCam(cam)
    if not cam then return end
    track(cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
        if S.fovWriting then return end
        applyFov()
    end))
end

bindCam(WS.CurrentCamera)
track(WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    bindCam(WS.CurrentCamera) applyFov()
end))

local THIRD_ZOOM = 12
local function applyThird(on)
    if on then
        if S.camMode == nil then
            S.camMode = LP.CameraMode
            S.camMin = LP.CameraMinZoomDistance
            S.camMax = LP.CameraMaxZoomDistance
        end
        pcall(function() LP.CameraMode = Enum.CameraMode.Classic end)
        pcall(function()
            LP.CameraMinZoomDistance = THIRD_ZOOM
            if LP.CameraMaxZoomDistance < THIRD_ZOOM + 2 then LP.CameraMaxZoomDistance = THIRD_ZOOM + 2 end
        end)
    else
        if S.camMode ~= nil then
            pcall(function()
                LP.CameraMode = S.camMode
                LP.CameraMinZoomDistance = S.camMin
                LP.CameraMaxZoomDistance = S.camMax
            end)
        end
        S.camMode, S.camMin, S.camMax = nil, nil, nil
    end
    S.third = on
end

local NIGHT = {
    Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296",
    Ft = "rbxassetid://159454293", Lf = "rbxassetid://159454290",
    Rt = "rbxassetid://159454287", Up = "rbxassetid://159454284",
}

local PRESETS = {
    night   = { set = NIGHT, clock = 1,    stars = 700,  fog = 700,  tint = Color3.fromRGB(0,0,0),       ambient = Color3.fromRGB(12,12,20), outdoor = Color3.fromRGB(20,20,32), bright = 1.0 },
    space   = { set = NIGHT, clock = 0,    stars = 2600, fog = 6000, tint = Color3.fromRGB(0,0,0),       ambient = Color3.fromRGB(0,0,0),    outdoor = Color3.fromRGB(10,10,18), bright = 0.4 },
    sunset  = { clock = 18.2, stars = 0, fog = 1500, tint = Color3.fromRGB(60,30,24),   ambient = Color3.fromRGB(42,22,26), outdoor = Color3.fromRGB(84,46,40),  bright = 1.2 },
    void    = { clock = 1,    stars = 0, fog = 600,  tint = Color3.fromRGB(0,0,0),       ambient = Color3.fromRGB(0,0,0),    outdoor = Color3.fromRGB(0,0,0),    bright = 0.6 },
    inferno = { clock = 17,   stars = 0, fog = 420,  tint = Color3.fromRGB(72,14,8),     ambient = Color3.fromRGB(44,12,8),  outdoor = Color3.fromRGB(62,20,12), bright = 1.2 },
    ice     = { clock = 10,   stars = 0, fog = 520,  tint = Color3.fromRGB(150,180,205), ambient = Color3.fromRGB(32,42,52), outdoor = Color3.fromRGB(46,62,78), bright = 1.4 },
}

local function saveLighting()
    if S.skySaved then return end
    S.skySaved = {
        sky = Lighting:FindFirstChildOfClass("Sky"),
        ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, brightness = Lighting.Brightness,
        fogColor = Lighting.FogColor, fogStart = Lighting.FogStart, fogEnd = Lighting.FogEnd, clock = Lighting.ClockTime,
    }
end

local function restoreLighting()
    if S.ourSky then pcall(function() S.ourSky:Destroy() end) S.ourSky = nil end
    if not S.skySaved then return end
    local s = S.skySaved
    S.skySaved = nil
    if s.sky and s.sky.Parent == nil then pcall(function() s.sky.Parent = Lighting end) end
    pcall(function()
        Lighting.Ambient = s.ambient Lighting.OutdoorAmbient = s.outdoor Lighting.Brightness = s.brightness
        Lighting.FogColor = s.fogColor Lighting.FogStart = s.fogStart Lighting.FogEnd = s.fogEnd Lighting.ClockTime = s.clock
    end)
end

local function applySky(mode)
    local p = PRESETS[mode]
    S.skyMode = mode
    if not p then restoreLighting() return end
    saveLighting()
    if S.ourSky then pcall(function() S.ourSky:Destroy() end) S.ourSky = nil end
    local gameSky = Lighting:FindFirstChildOfClass("Sky")
    if gameSky and gameSky ~= S.skySaved.sky then pcall(function() gameSky.Parent = nil end) end
    if S.skySaved.sky then pcall(function() S.skySaved.sky.Parent = nil end) end

    S.skyStars = p.stars S.skyFog = p.fog S.skyClock = p.clock S.skyTint = p.tint
    S.skyAmbient = p.ambient or S.skySaved.ambient
    S.skyOutdoor = p.outdoor or S.skySaved.outdoor
    S.skyBright = p.bright or S.skySaved.brightness

    if p.set then
        S.ourSky = Instance.new("Sky")
        S.ourSky.SkyboxBk = p.set.Bk S.ourSky.SkyboxDn = p.set.Dn S.ourSky.SkyboxFt = p.set.Ft
        S.ourSky.SkyboxLf = p.set.Lf S.ourSky.SkyboxRt = p.set.Rt S.ourSky.SkyboxUp = p.set.Up
        S.ourSky.StarCount = S.skyStars
        S.ourSky.CelestialBodiesShown = true
        S.ourSky.Parent = Lighting
    end
    Lighting.ClockTime = S.skyClock
    Lighting.Ambient = S.skyAmbient
    Lighting.OutdoorAmbient = S.skyOutdoor
    Lighting.Brightness = S.skyBright
    Lighting.FogColor = S.skyTint
    Lighting.FogStart = 0
    Lighting.FogEnd = S.skyFog
end

local function syncSky()
    if not PRESETS[S.skyMode] then return end
    if not S.ourSky or not S.ourSky.Parent then if PRESETS[S.skyMode].set then applySky(S.skyMode) return end end
    if S.ourSky and S.ourSky.StarCount ~= S.skyStars then S.ourSky.StarCount = S.skyStars end
    if Lighting.FogEnd ~= S.skyFog then Lighting.FogEnd = S.skyFog end
    if Lighting.FogColor ~= S.skyTint then Lighting.FogColor = S.skyTint end
end

track(Lighting.ChildAdded:Connect(function(d)
    if S.skyMode == "off" then return end
    if d:IsA("Sky") and d ~= S.ourSky then
        task.defer(function() if S.skyMode ~= "off" and d.Parent then pcall(function() d.Parent = nil end) end end)
    end
end))

local function isEmitter(d)
    return d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
end
local function isLight(d) return d:IsA("Light") end

local function capture()
    if S.orig.done then return end
    S.orig.done = true
    pcall(function() S.orig.quality = settings().Rendering.QualityLevel end)
    S.orig.shadows = Lighting.GlobalShadows
    S.orig.diffuse = Lighting.EnvironmentDiffuseScale
    S.orig.spec = Lighting.EnvironmentSpecularScale
    local t = WS:FindFirstChildOfClass("Terrain")
    if t then S.orig.wave = t.WaterWaveSize S.orig.refl = t.WaterReflectance S.orig.deco = t.Decoration end
end

local function killFx(d)
    if not d.Enabled then return end
    d.Enabled = false
    table.insert(S.killedFx, d)
end
local function killPart(d)
    if not d.Enabled then return end
    d.Enabled = false
    table.insert(S.killedParts, d)
end
local function killLight(d)
    if not d.Enabled then return end
    d.Enabled = false
    table.insert(S.killedLights, d)
end

local function setQuality(off)
    if off then capture() pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    elseif S.orig.done then pcall(function() settings().Rendering.QualityLevel = S.orig.quality or Enum.QualityLevel.Automatic end) end
end

local function setShadows(off)
    if off then
        capture()
        Lighting.GlobalShadows = false
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
    elseif S.orig.done then
        Lighting.GlobalShadows = S.orig.shadows ~= false
        Lighting.EnvironmentDiffuseScale = S.orig.diffuse or 1
        Lighting.EnvironmentSpecularScale = S.orig.spec or 1
    end
end

local function setPostFx(off)
    if off then
        for _, d in ipairs(Lighting:GetChildren()) do if d:IsA("PostEffect") then killFx(d) end end
    else
        for i = 1, #S.killedFx do
            local d = S.killedFx[i]
            if d.Parent then pcall(function() d.Enabled = true end) end
        end
        table.clear(S.killedFx)
    end
end

local function setParticles(off)
    if off then
        capture()
        local n = 0
        for _, d in ipairs(WS:GetDescendants()) do
            if isEmitter(d) and d.Enabled then
                d.Enabled = false
                table.insert(S.killedParts, d)
                n = n + 1
                if n > 9000 then break end
            end
        end
        pcall(function()
            local t = WS:FindFirstChildOfClass("Terrain")
            if t then t.WaterWaveSize = 0 t.WaterReflectance = 0 t.Decoration = false end
        end)
    else
        for i = 1, #S.killedParts do
            local d = S.killedParts[i]
            if d.Parent then pcall(function() d.Enabled = true end) end
        end
        table.clear(S.killedParts)
        pcall(function()
            local t = WS:FindFirstChildOfClass("Terrain")
            if t then
                if S.orig.wave ~= nil then t.WaterWaveSize = S.orig.wave end
                if S.orig.refl ~= nil then t.WaterReflectance = S.orig.refl end
                if S.orig.deco ~= nil then t.Decoration = S.orig.deco end
            end
        end)
    end
end

local function setLights(off)
    if off then
        local n = 0
        for _, d in ipairs(WS:GetDescendants()) do
            if isLight(d) and d.Enabled then
                d.Enabled = false
                table.insert(S.killedLights, d)
                n = n + 1
                if n > 4000 then break end
            end
        end
    else
        for i = 1, #S.killedLights do
            local d = S.killedLights[i]
            if d.Parent then pcall(function() d.Enabled = true end) end
        end
        table.clear(S.killedLights)
    end
end

local function setCap(v)
    if setfpscap then pcall(setfpscap, S.boost and v or 9999) end
end

local function syncFps()
    setQuality(S.boost)
    setShadows(S.boost and S.shadowsOff)
    setPostFx(S.boost and S.fxOff)
    setParticles(S.boost and S.partsOff)
    setLights(S.boost and S.lightsOff)
    setCap(S.cap)
end

track(WS.DescendantAdded:Connect(function(d)
    if not S.boost then return end
    if S.partsOff and isEmitter(d) then pcall(killPart, d) end
    if S.lightsOff and isLight(d) then pcall(killLight, d) end
end))

track(Lighting.ChildAdded:Connect(function(d)
    if not S.boost then return end
    if S.fxOff and d:IsA("PostEffect") then pcall(killFx, d) end
end))

task.spawn(function()
    while true do
        task.wait(1.5)
        if S.boost then
            for i = 1, #S.killedParts do
                local d = S.killedParts[i]
                if d.Parent and d.Enabled then pcall(function() d.Enabled = false end) end
            end
            for i = 1, #S.killedLights do
                local d = S.killedLights[i]
                if d.Parent and d.Enabled then pcall(function() d.Enabled = false end) end
            end
        end
    end
end)

local OLD_LIGHT = {
    ambient = Color3.fromRGB(58, 62, 72),
    outdoor = Color3.fromRGB(70, 76, 88),
    bright = 1.1,
    fogColor = Color3.fromRGB(28, 32, 42),
    fogStart = 20,
    fogEnd = 260,
    clock = 15.5,
}

local function applyOldLight(on)
    if on then
        if not S.oldSaved then
            S.oldSaved = {
                ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, bright = Lighting.Brightness,
                fogColor = Lighting.FogColor, fogStart = Lighting.FogStart, fogEnd = Lighting.FogEnd,
                clock = Lighting.ClockTime,
            }
        end
        Lighting.Ambient = OLD_LIGHT.ambient
        Lighting.OutdoorAmbient = OLD_LIGHT.outdoor
        Lighting.Brightness = OLD_LIGHT.bright
        Lighting.FogColor = OLD_LIGHT.fogColor
        Lighting.FogStart = OLD_LIGHT.fogStart
        Lighting.FogEnd = OLD_LIGHT.fogEnd
        Lighting.ClockTime = OLD_LIGHT.clock
        local cc = Lighting:FindFirstChild("SVDOLD")
        if not cc then
            cc = Instance.new("ColorCorrectionEffect")
            cc.Name = "SVDOLD"
            cc.Saturation = -0.35
            cc.Contrast = 0.12
            cc.Brightness = -0.02
            cc.TintColor = Color3.fromRGB(235, 238, 245)
            cc.Parent = Lighting
        end
    else
        local cc = Lighting:FindFirstChild("SVDOLD")
        if cc then pcall(function() cc:Destroy() end) end
        local s = S.oldSaved
        S.oldSaved = nil
        if s then
            pcall(function()
                Lighting.Ambient = s.ambient Lighting.OutdoorAmbient = s.outdoor Lighting.Brightness = s.bright
                Lighting.FogColor = s.fogColor Lighting.FogStart = s.fogStart Lighting.FogEnd = s.fogEnd
                Lighting.ClockTime = s.clock
            end)
        end
    end
end

local function applyGamma()
    local cc = Lighting:FindFirstChild("SVDGAMMA")
    if S.bright <= 0 and S.gamma <= 0 then
        if cc then pcall(function() cc:Destroy() end) end
        return
    end
    if not cc then
        cc = Instance.new("ColorCorrectionEffect")
        cc.Name = "SVDGAMMA"
        cc.TintColor = Color3.fromRGB(255, 255, 255)
        cc.Parent = Lighting
    end
    local g = S.gamma / 100
    cc.Brightness = (S.bright / 100) * 0.9
    cc.Contrast = -g * 0.45
    cc.Saturation = g * 0.18
end

local function enforce()
    if not S.unlocked then return end
    if not S.partsFolder or not S.partsFolder.Parent then pcall(getFolder) end
    local list = targets()
    local n = #list
    if n > 0 and (CONFIG.headless or CONFIG.korblox) then
        for i = 1, n do
            local c = list[i]
            if CONFIG.headless then pcall(applyHeadless, c, true) end
            if CONFIG.korblox then pcall(applyKor, c, true) end
        end
    end
    if n > 0 then pcall(cleanupParts, list) end
    if CONFIG.esp then
        for _, p in ipairs(Players:GetPlayers()) do
            local c = p.Character
            if c and c:FindFirstChild("Head") and not S.killerSet[c] then
                pcall(applyEsp, c, true, nil)
            end
        end
    end
    if CONFIG.espKiller then
        for _, m in ipairs(killerTargets()) do pcall(applyEsp, m, true, S.npcColor) end
    end
    if S.third then
        if LP.CameraMode ~= Enum.CameraMode.Classic then pcall(function() LP.CameraMode = Enum.CameraMode.Classic end) end
        if LP.CameraMinZoomDistance < THIRD_ZOOM - 0.5 then pcall(function() LP.CameraMinZoomDistance = THIRD_ZOOM end) end
    end
    pcall(applyFov)
    if S.skyMode ~= "off" then pcall(syncSky) end
    if CONFIG.oldLight then pcall(applyOldLight, true) end
    if S.bright > 0 or S.gamma > 0 then pcall(applyGamma) end
end

pcall(function()
    RunS:BindToRenderStep("SVDEnforce", Enum.RenderPriority.Last.Value - 1, function(dt)
        if not S.unlocked then return end
        if CONFIG.force then enforce()
        else
            S.enfAcc = S.enfAcc + dt
            if S.enfAcc >= 0.1 then S.enfAcc = 0 enforce() end
        end
    end)
    S.bound = true
end)

if not S.bound then
    track(RunS.Heartbeat:Connect(function(dt)
        if not S.unlocked then return end
        S.enfAcc = S.enfAcc + dt
        if S.enfAcc >= 0.1 then S.enfAcc = 0 enforce() end
    end))
end

local function watchChar(char)
    if not char or S.watched[char] then return end
    S.watched[char] = true
    S.cmTries[char] = nil
    S.charMode[char] = nil
    S.lastPos = nil
    S.holdUntil = 0
    S.catchUntil = 0
    S.catchMul = 0
    S.eff = 1
    S.dashUntil = 0
    S.ctrl = false
    S.lastWrite = nil
    local h0 = char:FindFirstChildOfClass("Humanoid")
    S.baseSpeed = h0 and h0.WalkSpeed or nil
    enforce()
    for _, d in ipairs({ 0.2, 0.5, 0.9, 1.5, 2.5 }) do task.delay(d, enforce) end

    track(char.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then hookPart(d) end
        if d:IsA("BasePart") or d:IsA("Accessory") or d:IsA("Decal") or d:IsA("CharacterMesh") then task.defer(enforce) end
    end))

    track(char.ChildAdded:Connect(function(d)
        if not d:IsA("CharacterMesh") or d.BodyPart ~= Enum.BodyPart.RightLeg then return end
        if not CONFIG.korblox or d.Name:match("^SVDKor") then return end
        pcall(function() d:Destroy() end)
        task.defer(enforce)
    end))

    track(char.AncestryChanged:Connect(function() task.defer(enforce) end))

    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        track(hum:GetPropertyChangedSignal("RigType"):Connect(function() task.defer(enforce) end))
        track(hum.Died:Connect(function()
            S.lastPos = nil
            S.eff = 1
            S.catchMul = 0
            S.dashUntil = 0
            S.ctrl = false
            S.lastWrite = nil
            for _, d in ipairs({ 0.3, 0.8 }) do task.delay(d, enforce) end
        end))
    end
end

if LP.Character then watchChar(LP.Character) end
track(LP.CharacterAdded:Connect(watchChar))
track(LP.CharacterAppearanceLoaded:Connect(enforce))

task.spawn(function()
    while true do
        task.wait(0.4)
        local c = myChar()
        if c and not S.watched[c] then watchChar(c) end
        if LP.Character and not S.watched[LP.Character] then watchChar(LP.Character) end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.3)
        if S.meterLabel then
            if CONFIG.speedUp then
                local m = 0
                if S.measT > 0 then m = S.measAcc / S.measT end
                S.measAcc, S.measT = 0, 0
                S.meterLabel.Text = string.format("факт %.1f st/s · цель %d%% · база %.1f · откатов %d",
                    m, math.floor(S.spdMul * 100), S.baseSpeed or 0, S.snapTotal)
            else
                S.meterLabel.Text = "выкл"
            end
        end
    end
end)

local function tw(o, t, p) TweenS:Create(o, TweenInfo.new(t), p):Play() end

status = function(text, color)
    if not S.statusLabel then return end
    S.statusToken = S.statusToken + 1
    local token = S.statusToken
    S.statusLabel.Text = text
    S.statusLabel.TextColor3 = color or SUB
    tw(S.statusLabel, 0.12, { TextTransparency = 0 })
    task.delay(1.8, function() if S.statusToken == token then tw(S.statusLabel, 0.5, { TextTransparency = 1 }) end end)
end

local function section(text)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -16, 0, 20)
    f.BackgroundTransparency = 1
    f.Parent = S.panel
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0, 0, 1, 0)
    l.AutomaticSize = Enum.AutomaticSize.X
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextSize = 9
    l.TextColor3 = SUB
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = string.upper(text)
    l.Parent = f
    local ln = Instance.new("Frame")
    ln.Size = UDim2.new(1, 0, 0, 1)
    ln.Position = UDim2.new(0, 0, 1, -1)
    ln.BackgroundColor3 = LINE
    ln.BorderSizePixel = 0
    ln.Parent = f
end

local function card(h)
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, -16, 0, h or 28)
    r.BackgroundColor3 = CARD
    r.BorderSizePixel = 0
    r.ClipsDescendants = true
    r.Parent = S.panel
    Instance.new("UICorner", r).CornerRadius = UDim.new(0, 5)
    return r
end

local function row(text, default, cb, h)
    local r = card(h)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -58, 1, 0)
    l.Position = UDim2.fromOffset(10, 0)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamMedium
    l.TextSize = 11
    l.TextColor3 = TXT
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = r

    local t = Instance.new("Frame")
    t.Size = UDim2.fromOffset(28, 14)
    t.Position = UDim2.new(1, -38, 0.5, -7)
    t.BackgroundColor3 = default and ACC or CARD2
    t.BorderSizePixel = 0
    t.Parent = r
    Instance.new("UICorner", t).CornerRadius = UDim.new(0, 7)

    local k = Instance.new("Frame")
    k.Size = UDim2.fromOffset(10, 10)
    k.Position = default and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2)
    k.BackgroundColor3 = default and Color3.fromRGB(235, 240, 246) or SUB
    k.BorderSizePixel = 0
    k.Parent = t
    Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)

    local state = default
    local function paint(v)
        tw(t, 0.14, { BackgroundColor3 = v and ACC or CARD2 })
        tw(k, 0.14, { Position = v and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2), BackgroundColor3 = v and Color3.fromRGB(235, 240, 246) or SUB })
    end

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromScale(1, 1)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = r
    btn.MouseButton1Click:Connect(function()
        state = not state
        paint(state)
        task.spawn(function() pcall(cb, state) end)
    end)
    return function(v) state = v paint(v) task.spawn(function() pcall(cb, v) end) end
end

local function button(text, cb, highlight)
    local r = card(24)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamMedium
    l.TextSize = 11
    l.TextColor3 = highlight and ACC2 or TXT
    l.Text = text
    l.Parent = r
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromScale(1, 1)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = r
    btn.MouseEnter:Connect(function() tw(r, 0.12, { BackgroundColor3 = CARD2 }) end)
    btn.MouseLeave:Connect(function() tw(r, 0.12, { BackgroundColor3 = CARD }) end)
    btn.MouseButton1Click:Connect(function() task.spawn(function() pcall(cb) end) end)
    return l
end

local function hint(text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -16, 0, 12)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.Gotham
    l.TextSize = 9
    l.TextColor3 = SUB
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = S.panel
    return l
end

local function slider(text, min, max, default, cb, step, fmt)
    local r = card(38)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -50, 0, 15)
    l.Position = UDim2.fromOffset(10, 5)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamMedium
    l.TextSize = 11
    l.TextColor3 = TXT
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = r

    local v = Instance.new("TextLabel")
    v.Size = UDim2.fromOffset(44, 15)
    v.Position = UDim2.new(1, -52, 0, 5)
    v.BackgroundTransparency = 1
    v.Font = Enum.Font.GothamBold
    v.TextSize = 11
    v.TextColor3 = ACC2
    v.TextXAlignment = Enum.TextXAlignment.Right
    v.Text = fmt and fmt(default) or tostring(default)
    v.Parent = r

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 3)
    bar.Position = UDim2.fromOffset(10, 26)
    bar.BackgroundColor3 = CARD2
    bar.BorderSizePixel = 0
    bar.Parent = r
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale((default - min) / (max - min), 1)
    fill.BackgroundColor3 = ACC
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local drag = false
    local function setX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local raw = min + (max - min) * rel
        local val = step and (math.floor(raw / step + 0.5) * step) or math.floor(raw + 0.5)
        v.Text = fmt and fmt(val) or tostring(val)
        fill.Size = UDim2.fromScale(rel, 1)
        pcall(cb, val)
    end
    track(bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true setX(i.Position.X)
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then setX(i.Position.X) end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end))
    return function(v2)
        local rel = math.clamp((v2 - min) / (max - min), 0, 1)
        v.Text = fmt and fmt(v2) or tostring(v2)
        fill.Size = UDim2.fromScale(rel, 1)
    end
end

local function setOpen(force)
    if not S.shell then return end
    S.open = (force ~= nil) and force or (not S.open)
    if S.open then
        S.shell.Visible = true
        S.shell.Position = UDim2.fromOffset(60, 90)
        TweenS:Create(S.shell, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(40, 70),
        }):Play()
    else
        task.delay(0.1, function() if not S.open and S.shell then S.shell.Visible = false end end)
    end
end

local function setTab(id)
    S.activeTab = id
    for k, p in pairs(S.pages) do p.Visible = (k == id) end
    for k, b in pairs(S.tabBtns) do
        if k == id then
            b.BackgroundColor3 = CARD
            b.TextColor3 = TXT
        else
            b.BackgroundColor3 = SIDE
            b.TextColor3 = SUB
        end
    end
    for _, t in ipairs(TABS) do
        if t.id == id and S.pageTitle then S.pageTitle.Text = string.upper(t.label) end
    end
end

local function bindAction(name, keyRef, handler)
    pcall(function() CAS:UnbindAction(name) end)
    pcall(function()
        CAS:BindActionAtPriority(name, function(_, state, input)
            if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
            if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            if input.KeyCode ~= keyRef() then return Enum.ContextActionResult.Pass end
            handler()
            return Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value, keyRef())
    end)
end

local ACTIONS = {
    menu   = { name = "SVDMenu",   label = "Меню",         run = function() setOpen() end },
    cam    = { name = "SVDCam",    label = "Третье лицо",  run = function()
        if S.setThird then S.setThird(not S.third) else applyThird(not S.third) end
    end },
    dash   = { name = "SVDDash",   label = "Дэш",          run = function() doDash() end },
    speed  = { name = "SVDSpeed",  label = "Скорость",     run = function()
        if S.setSpeedUp then S.setSpeedUp(not CONFIG.speedUp) else setSpeedUp(not CONFIG.speedUp) end
    end },
    esp    = { name = "SVDESP",    label = "ESP игроки",   run = function()
        if S.setEsp then S.setEsp(not CONFIG.esp) else CONFIG.esp = not CONFIG.esp refreshEsp() end
    end },
    killer = { name = "SVDKiller", label = "ESP киллер",   run = function()
        if S.setEspKiller then S.setEspKiller(not CONFIG.espKiller) else CONFIG.espKiller = not CONFIG.espKiller refreshEsp() end
    end },
}

local function bindKey(id)
    local a = ACTIONS[id]
    if not a then return end
    bindAction(a.name, function() return S.keys[id] end, a.run)
end

local function bindAllKeys()
    for id in pairs(ACTIONS) do bindKey(id) end
end

local function build()
    S.gui = Instance.new("ScreenGui")
    S.gui.Name = "SleepVD"
    S.gui.ResetOnSpawn = false
    S.gui.IgnoreGuiInset = true
    S.gui.DisplayOrder = 1000000
    S.gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    genv().SleepVD = S.gui
    if not stealthGui(S.gui) then S.gui.Parent = LP:WaitForChild("PlayerGui") end

    local shell = Instance.new("Frame")
    shell.Position = UDim2.fromOffset(40, 70)
    shell.Size = UDim2.fromOffset(566, 348)
    shell.BackgroundColor3 = BG
    shell.BorderSizePixel = 0
    shell.Visible = false
    shell.Parent = S.gui
    S.shell = shell
    Instance.new("UICorner", shell).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke", shell)
    st.Color = LINE
    st.Thickness = 1

    local side = Instance.new("Frame")
    side.Size = UDim2.new(0, 132, 1, 0)
    side.BackgroundColor3 = SIDE
    side.BorderSizePixel = 0
    side.Parent = shell
    Instance.new("UICorner", side).CornerRadius = UDim.new(0, 8)

    local sideCover = Instance.new("Frame")
    sideCover.Size = UDim2.new(0, 8, 1, 0)
    sideCover.Position = UDim2.new(1, -8, 0, 0)
    sideCover.BackgroundColor3 = SIDE
    sideCover.BorderSizePixel = 0
    sideCover.Parent = side

    local brand = Instance.new("TextLabel")
    brand.Size = UDim2.new(1, -20, 0, 14)
    brand.Position = UDim2.fromOffset(14, 14)
    brand.BackgroundTransparency = 1
    brand.Font = Enum.Font.GothamBold
    brand.TextSize = 12
    brand.TextColor3 = TXT
    brand.TextXAlignment = Enum.TextXAlignment.Left
    brand.Text = "SLEEPVD"
    brand.Parent = side

    local brandSub = Instance.new("TextLabel")
    brandSub.Size = UDim2.new(1, -20, 0, 11)
    brandSub.Position = UDim2.fromOffset(14, 28)
    brandSub.BackgroundTransparency = 1
    brandSub.Font = Enum.Font.Gotham
    brandSub.TextSize = 9
    brandSub.TextColor3 = SUB
    brandSub.TextXAlignment = Enum.TextXAlignment.Left
    brandSub.Text = "violence district"
    brandSub.Parent = side

    local sep = Instance.new("Frame")
    sep.Size = UDim2.new(1, -24, 0, 1)
    sep.Position = UDim2.fromOffset(12, 46)
    sep.BackgroundColor3 = LINE
    sep.BorderSizePixel = 0
    sep.Parent = side

    local nav = Instance.new("Frame")
    nav.Size = UDim2.new(1, -16, 1, -62)
    nav.Position = UDim2.fromOffset(8, 54)
    nav.BackgroundTransparency = 1
    nav.Parent = side
    local nl = Instance.new("UIListLayout", nav)
    nl.Padding = UDim.new(0, 2)
    nl.SortOrder = Enum.SortOrder.LayoutOrder

    for i, t in ipairs(TABS) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 25)
        b.LayoutOrder = i
        b.BackgroundColor3 = SIDE
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 11
        b.TextColor3 = SUB
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Text = "  " .. t.label
        b.Parent = nav
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
        S.tabBtns[t.id] = b
        b.MouseButton1Click:Connect(function() setTab(t.id) end)
        b.MouseEnter:Connect(function()
            if S.activeTab ~= t.id then tw(b, 0.12, { BackgroundColor3 = CARD, TextColor3 = TXT }) end
        end)
        b.MouseLeave:Connect(function()
            if S.activeTab ~= t.id then tw(b, 0.12, { BackgroundColor3 = SIDE, TextColor3 = SUB }) end
        end)
    end

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -132, 1, 0)
    content.Position = UDim2.fromOffset(132, 0)
    content.BackgroundTransparency = 1
    content.Parent = shell

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 34)
    header.BackgroundTransparency = 1
    header.Parent = content

    S.pageTitle = Instance.new("TextLabel")
    S.pageTitle.Size = UDim2.new(1, -80, 1, 0)
    S.pageTitle.Position = UDim2.fromOffset(16, 0)
    S.pageTitle.BackgroundTransparency = 1
    S.pageTitle.Font = Enum.Font.GothamBold
    S.pageTitle.TextSize = 10
    S.pageTitle.TextColor3 = SUB
    S.pageTitle.TextXAlignment = Enum.TextXAlignment.Left
    S.pageTitle.Text = "ВНЕШКА"
    S.pageTitle.Parent = header

    local hline = Instance.new("Frame")
    hline.Size = UDim2.new(1, -24, 0, 1)
    hline.Position = UDim2.new(0, 12, 1, -1)
    hline.BackgroundColor3 = LINE
    hline.BorderSizePixel = 0
    hline.Parent = header

    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(20, 20)
    close.Position = UDim2.new(1, -30, 0, 7)
    close.BackgroundColor3 = CARD
    close.BorderSizePixel = 0
    close.AutoButtonColor = false
    close.Font = Enum.Font.GothamBold
    close.TextSize = 12
    close.TextColor3 = SUB
    close.Text = "x"
    close.Parent = header
    Instance.new("UICorner", close).CornerRadius = UDim.new(0, 4)
    close.MouseButton1Click:Connect(function() setOpen(false) end)
    close.MouseEnter:Connect(function() tw(close, 0.12, { BackgroundColor3 = CARD2, TextColor3 = TXT }) end)
    close.MouseLeave:Connect(function() tw(close, 0.12, { BackgroundColor3 = CARD, TextColor3 = SUB }) end)

    for _, t in ipairs(TABS) do
        local p = Instance.new("ScrollingFrame")
        p.Size = UDim2.new(1, -8, 1, -62)
        p.Position = UDim2.fromOffset(8, 36)
        p.BackgroundTransparency = 1
        p.BorderSizePixel = 0
        p.ScrollBarThickness = 2
        p.ScrollBarImageColor3 = LINE
        p.ScrollingDirection = Enum.ScrollingDirection.Y
        p.CanvasSize = UDim2.new()
        p.AutomaticCanvasSize = Enum.AutomaticSize.Y
        p.Visible = false
        p.Parent = content
        local lay = Instance.new("UIListLayout", p)
        lay.Padding = UDim.new(0, 4)
        S.pages[t.id] = p
    end

    local foot = Instance.new("Frame")
    foot.Size = UDim2.new(1, -16, 0, 18)
    foot.Position = UDim2.new(0, 8, 1, -22)
    foot.BackgroundTransparency = 1
    foot.Parent = content

    S.statusLabel = Instance.new("TextLabel")
    S.statusLabel.Size = UDim2.new(1, -10, 1, 0)
    S.statusLabel.Position = UDim2.fromOffset(8, 0)
    S.statusLabel.BackgroundTransparency = 1
    S.statusLabel.Font = Enum.Font.GothamMedium
    S.statusLabel.TextSize = 9
    S.statusLabel.TextColor3 = SUB
    S.statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    S.statusLabel.TextTransparency = 1
    S.statusLabel.Parent = foot

    S.panel = S.pages.look
    section("внешка")
    S.setHeadless = row("Headless", CONFIG.headless, function(v)
        CONFIG.headless = v
        if v and not CONFIG.force and S.setForce then S.setForce(true) end
        for i = 1, #targets() do pcall(applyHeadless, S.tmpList[i], v) end
        status(v and "headless вкл" or "headless выкл")
    end)
    S.setKor = row("Korblox правая нога", CONFIG.korblox, function(v)
        CONFIG.korblox = v
        if v and not CONFIG.force and S.setForce then S.setForce(true) end
        for i = 1, #targets() do pcall(applyKor, S.tmpList[i], v) end
        status(v and "korblox вкл" or "korblox выкл")
    end)
    S.setForce = row("Жёсткая фиксация", CONFIG.force, function(v)
        CONFIG.force = v
        enforce()
        status(v and "фиксация: жёсткая" or "фиксация: мягкая")
    end, 26)

    section("esp игроки")
    S.setEsp = row("Все игроки", CONFIG.esp, function(v)
        CONFIG.esp = v
        refreshEsp()
        status(v and "esp игроков вкл" or "esp игроков выкл")
    end)

    local swWrap = Instance.new("Frame")
    swWrap.Size = UDim2.new(1, -16, 0, 52)
    swWrap.BackgroundTransparency = 1
    swWrap.Parent = S.panel
    local swGrid = Instance.new("UIGridLayout", swWrap)
    swGrid.CellSize = UDim2.new(0, 26, 0, 22)
    swGrid.CellPadding = UDim2.fromOffset(4, 4)
    swGrid.FillDirectionMaxCells = 8
    for _, sc in ipairs({
        { "сталь", Color3.fromRGB(150, 180, 205) },
        { "лёд",   Color3.fromRGB(140, 215, 235) },
        { "изумруд", Color3.fromRGB(110, 210, 150) },
        { "золото", Color3.fromRGB(235, 200, 110) },
        { "янтарь", Color3.fromRGB(240, 150, 80) },
        { "кровь",  Color3.fromRGB(220, 80, 85) },
        { "аметист", Color3.fromRGB(185, 130, 235) },
        { "белый",  Color3.fromRGB(240, 244, 250) },
    }) do
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = sc[2]
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Text = ""
        b.Parent = swWrap
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
        local bs = Instance.new("UIStroke", b)
        bs.Color = LINE
        bs.Thickness = 1
        b.MouseButton1Click:Connect(function()
            S.espColor = sc[2]
            refreshEsp()
            status(CONFIG.esp and ("цвет игроков: " .. sc[1]) or ("цвет игроков: " .. sc[1] .. " · тумблер выкл"), CONFIG.esp and nil or WARN)
        end)
        b.MouseEnter:Connect(function() bs.Color = ACC2 end)
        b.MouseLeave:Connect(function() bs.Color = LINE end)
    end
    slider("Прозрачность заливки", 0, 90, math.floor(S.espFill * 100), function(v)
        S.espFill = v / 100
        if CONFIG.esp then refreshEsp() end
    end, 5)

    section("esp киллер")
    S.setEspKiller = row("Киллер", CONFIG.espKiller, function(v)
        CONFIG.espKiller = v
        refreshEsp()
        status(v and "esp киллера вкл" or "esp киллера выкл")
    end)
    hint("киллер ищется автоматически по имени модели")

    local npcWrap = Instance.new("Frame")
    npcWrap.Size = UDim2.new(1, -16, 0, 26)
    npcWrap.BackgroundTransparency = 1
    npcWrap.Parent = S.panel
    local npcGrid = Instance.new("UIGridLayout", npcWrap)
    npcGrid.CellSize = UDim2.new(0, 26, 0, 22)
    npcGrid.CellPadding = UDim2.fromOffset(4, 4)
    npcGrid.FillDirectionMaxCells = 8
    for _, sc in ipairs({
        { "красный", Color3.fromRGB(235, 85, 85) },
        { "алый", Color3.fromRGB(255, 60, 60) },
        { "оранж", Color3.fromRGB(255, 150, 60) },
        { "малиновый", Color3.fromRGB(220, 50, 130) },
        { "белый", Color3.fromRGB(245, 245, 245) },
    }) do
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = sc[2]
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Text = ""
        b.Parent = npcWrap
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
        local bs = Instance.new("UIStroke", b)
        bs.Color = LINE
        bs.Thickness = 1
        b.MouseButton1Click:Connect(function()
            S.npcColor = sc[2]
            refreshEsp()
            status(CONFIG.espKiller and ("цвет киллера: " .. sc[1]) or ("цвет киллера: " .. sc[1] .. " · тумблер выкл"), CONFIG.espKiller and nil or WARN)
        end)
        b.MouseEnter:Connect(function() bs.Color = ACC2 end)
        b.MouseLeave:Connect(function() bs.Color = LINE end)
    end

    S.panel = S.pages.sky
    section("небо")
    local skyGrid = Instance.new("Frame")
    skyGrid.Size = UDim2.new(1, -16, 0, 100)
    skyGrid.BackgroundTransparency = 1
    skyGrid.Parent = S.panel
    local sgl = Instance.new("UIGridLayout", skyGrid)
    sgl.CellSize = UDim2.new(0.5, -3, 0, 24)
    sgl.CellPadding = UDim2.fromOffset(4, 4)
    for _, pr in ipairs({
        { "off", "Выкл" }, { "night", "Ночь" }, { "space", "Космос" },
        { "sunset", "Закат" }, { "void", "Пустота" }, { "inferno", "Инферно" }, { "ice", "Лёд" },
    }) do
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = CARD
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 10
        b.TextColor3 = TXT
        b.Text = pr[2]
        b.Parent = skyGrid
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
        b.MouseButton1Click:Connect(function()
            applySky(pr[1])
            status("небо: " .. pr[2])
        end)
        b.MouseEnter:Connect(function() tw(b, 0.12, { BackgroundColor3 = CARD2, TextColor3 = ACC2 }) end)
        b.MouseLeave:Connect(function() tw(b, 0.12, { BackgroundColor3 = CARD, TextColor3 = TXT }) end)
    end

    S.panel = S.pages.move
    section("скорость")
    S.setSpeedUp = row("Подкрутка скорости", CONFIG.speedUp, function(v)
        setSpeedUp(v)
        status(v and "подкрутка скорости вкл" or "подкрутка скорости выкл")
    end)
    S.spdSet = slider("Множитель", 105, 160, math.floor(S.spdMul * 100), function(v)
        S.spdMul = v / 100
    end, 5, function(v) return tostring(v) .. "%" end)

    S.meterLabel = Instance.new("TextLabel")
    S.meterLabel.Size = UDim2.new(1, -16, 0, 14)
    S.meterLabel.BackgroundTransparency = 1
    S.meterLabel.Font = Enum.Font.Code
    S.meterLabel.TextSize = 9
    S.meterLabel.TextColor3 = SUB
    S.meterLabel.TextXAlignment = Enum.TextXAlignment.Left
    S.meterLabel.Text = "выкл"
    S.meterLabel.Parent = S.panel
    hint("shift и спринт игры работают как обычно — множитель идёт от текущей скорости")

    button("Сбросить множитель", function()
        S.spdMul = 1.12
        S.autoDrop = 0
        S.catchMul = 0
        S.catchUntil = 0
        S.snapTotal = 0
        if S.spdSet then S.spdSet(112) end
        status("множитель сброшен")
    end)

    section("дэш")
    button("Дэш вперёд", function() doDash() end, true)
    hint("плавный разгон и торможение, без движения рывок идёт по камере")
    slider("Сила дэша", 150, 600, math.floor(S.dashMul * 100), function(v) S.dashMul = v / 100 end, 25, function(v) return tostring(v) .. "%" end)
    slider("Длительность", 10, 40, math.floor(S.dashDur * 100), function(v) S.dashDur = v / 100 end, 2, function(v) return string.format("%.2f c", v / 100) end)
    slider("Перезарядка", 30, 300, math.floor(S.dashCd * 100), function(v) S.dashCd = v / 100 end, 10, function(v) return string.format("%.1f c", v / 100) end)

    section("разворот")
    S.setNts = row("Отключить замедление на развороте", CONFIG.noTurnSlow, function(v)
        CONFIG.noTurnSlow = v
        status(v and "замедление на развороте отключено" or "замедление на развороте включено")
    end)
    S.setNtsInstant = row("Мгновенный доворот", S.ntsInstant, function(v)
        S.ntsInstant = v
        status(v and "мгновенный доворот вкл" or "мгновенный доворот выкл")
    end, 26)

    S.panel = S.pages.cam
    section("камера")
    slider("FOV", 40, 120, S.fovTarget, function(v) S.fovTarget = v applyFov() end, 1)
    section("третье лицо")
    S.setThird = row("Третье лицо", S.third, function(v)
        applyThird(v)
        status(v and "камера: третье лицо" or "камера: обычная")
    end)

    S.panel = S.pages.gfx
    section("яркость и гамма")
    S.setBright = slider("Яркость", 0, 100, math.floor(S.bright), function(v)
        S.bright = v
        applyGamma()
        status("яркость: " .. tostring(v) .. "%")
    end, 5)
    S.setGamma = slider("Гамма", 0, 100, math.floor(S.gamma), function(v)
        S.gamma = v
        applyGamma()
        status("гамма: " .. tostring(v) .. "%")
    end, 5)
    button("Сбросить свет", function()
        S.bright = 0
        S.gamma = 0
        if S.setBright then S.setBright(0) end
        if S.setGamma then S.setGamma(0) end
        applyGamma()
        status("яркость и гамма сброшены")
    end)

    S.panel = S.pages.fps
    section("fps boost")
    S.setBoost = row("Boost (ультра)", S.boost, function(v)
        S.boost = v
        if v then S.shadowsOff, S.fxOff, S.partsOff, S.lightsOff = true, true, true, true end
        syncFps()
        status(v and "boost вкл" or "boost выкл")
    end)
    row("Тени off", S.shadowsOff, function(v) S.shadowsOff = v setShadows(S.boost and v) end, 26)
    row("Пост-эффекты off", S.fxOff, function(v) S.fxOff = v setPostFx(S.boost and v) end, 26)
    row("Частицы off", S.partsOff, function(v) S.partsOff = v setParticles(S.boost and v) end, 26)
    row("Свет off", S.lightsOff, function(v) S.lightsOff = v setLights(S.boost and v) end, 26)
    slider("Цель FPS", 240, 2000, S.cap, function(v) S.cap = v setCap(v) end, 20)
    button("Переприменить boost", function()
        syncFps()
        status("boost переприменён")
    end)

    S.panel = S.pages.keys
    section("клавиши")
    hint("нажми на клавишу справа, затем нажми новую. Esc — отмена")
    for id in pairs(ACTIONS) do
        local a = ACTIONS[id]
        local r = card(26)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -100, 1, 0)
        l.Position = UDim2.fromOffset(10, 0)
        l.BackgroundTransparency = 1
        l.Font = Enum.Font.GothamMedium
        l.TextSize = 11
        l.TextColor3 = TXT
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Text = a.label
        l.Parent = r
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(78, 18)
        b.Position = UDim2.new(1, -88, 0.5, -9)
        b.BackgroundColor3 = CARD2
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Font = Enum.Font.Code
        b.TextSize = 11
        b.TextColor3 = ACC2
        b.Text = S.keys[id].Name
        b.Parent = r
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
        b.MouseButton1Click:Connect(function()
            S.capture = id
            b.Text = "нажми…"
        end)
        S.keyRefresh[id] = function()
            if b.Parent then b.Text = S.keys[id].Name end
        end
    end
    button("Сбросить клавиши", function()
        S.keys.menu = Enum.KeyCode.Z
        S.keys.cam = Enum.KeyCode.X
        S.keys.dash = Enum.KeyCode.V
        S.keys.speed = Enum.KeyCode.B
        S.keys.esp = Enum.KeyCode.N
        S.keys.killer = Enum.KeyCode.M
        for id in pairs(ACTIONS) do
            if S.keyRefresh[id] then S.keyRefresh[id]() end
            bindKey(id)
        end
        status("клавиши сброшены")
    end)

    track(UIS.InputBegan:Connect(function(input, gp)
        if not S.capture then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local id = S.capture
        S.capture = nil
        local kc = input.KeyCode
        if kc == Enum.KeyCode.Escape or kc == Enum.KeyCode.Unknown then
            if S.keyRefresh[id] then S.keyRefresh[id]() end
            status("смена клавиши отменена", WARN)
            return
        end
        for otherId, ok in pairs(S.keys) do
            if otherId ~= id and ok == kc then
                S.keys[otherId] = S.keys[id]
                if S.keyRefresh[otherId] then S.keyRefresh[otherId]() end
                bindKey(otherId)
            end
        end
        S.keys[id] = kc
        if S.keyRefresh[id] then S.keyRefresh[id]() end
        bindKey(id)
        status("клавиша " .. ACTIONS[id].label .. ": " .. kc.Name)
    end))

    S.panel = S.pages.old
    section("свет 2018")
    S.setOldLight = row("Старый свет", CONFIG.oldLight, function(v)
        CONFIG.oldLight = v
        if v then applySky("off") end
        applyOldLight(v)
        status(v and "старый свет вкл" or "старый свет выкл")
    end)

    setTab("look")

    local drag, ds, sp
    local function startDrag(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, ds, sp = true, i.Position, shell.Position
        end
    end
    brand.InputBegan:Connect(startDrag)
    brandSub.InputBegan:Connect(startDrag)
    header.InputBegan:Connect(startDrag)
    track(UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - ds
            shell.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end))

    S.gui.Destroying:Connect(function()
        pcall(function() RunS:UnbindFromRenderStep("SVDEnforce") end)
        pcall(function() RunS:UnbindFromRenderStep("SVDDrive") end)
        for _, a in pairs(ACTIONS) do pcall(function() CAS:UnbindAction(a.name) end) end
        pcall(function() if CONFIG.oldLight then applyOldLight(false) end end)
        pcall(applyGamma)
        pcall(restoreSpeed)
        if S.partsFolder then
            for _, o in ipairs(S.partsFolder:GetChildren()) do pcall(function() o:Destroy() end) end
        end
    end)
end

local function showLock()
    local g = Instance.new("ScreenGui")
    g.Name = "SleepVDLock"
    g.ResetOnSpawn = false
    g.IgnoreGuiInset = true
    g.DisplayOrder = 1000002
    if not stealthGui(g) then g.Parent = LP:WaitForChild("PlayerGui") end

    local f = Instance.new("Frame")
    f.Size = UDim2.fromOffset(300, 152)
    f.Position = UDim2.new(0.5, -150, 0.5, -76)
    f.BackgroundColor3 = BG
    f.BorderSizePixel = 0
    f.Parent = g
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke", f)
    stroke.Color = LINE
    stroke.Thickness = 1

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 16)
    title.Position = UDim2.fromOffset(14, 16)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextColor3 = TXT
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "SLEEPVD"
    title.Parent = f

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -24, 0, 12)
    sub.Position = UDim2.fromOffset(14, 34)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 9
    sub.TextColor3 = SUB
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Text = "введите пароль"
    sub.Parent = f

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -28, 0, 30)
    box.Position = UDim2.fromOffset(14, 58)
    box.BackgroundColor3 = CARD
    box.BorderSizePixel = 0
    box.Font = Enum.Font.GothamMedium
    box.TextSize = 12
    box.TextColor3 = TXT
    box.PlaceholderText = "пароль"
    box.PlaceholderColor3 = SUB
    box.Text = ""
    box.ClearTextOnFocus = false
    box.Parent = f
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)

    local err = Instance.new("TextLabel")
    err.Size = UDim2.new(1, -28, 0, 12)
    err.Position = UDim2.fromOffset(14, 92)
    err.BackgroundTransparency = 1
    err.Font = Enum.Font.GothamMedium
    err.TextSize = 9
    err.TextColor3 = BAD
    err.TextXAlignment = Enum.TextXAlignment.Left
    err.Text = ""
    err.Parent = f

    local go = Instance.new("TextButton")
    go.Size = UDim2.new(1, -28, 0, 26)
    go.Position = UDim2.fromOffset(14, 110)
    go.BackgroundColor3 = ACC
    go.BorderSizePixel = 0
    go.AutoButtonColor = false
    go.Font = Enum.Font.GothamBold
    go.TextSize = 11
    go.TextColor3 = Color3.fromRGB(235, 240, 246)
    go.Text = "войти"
    go.Parent = f
    Instance.new("UICorner", go).CornerRadius = UDim.new(0, 5)
    go.MouseEnter:Connect(function() tw(go, 0.12, { BackgroundColor3 = ACC2 }) end)
    go.MouseLeave:Connect(function() tw(go, 0.12, { BackgroundColor3 = ACC }) end)

    local busy = false
    local function submit()
        if busy then return end
        local val = (box.Text or ""):gsub("%s", "")
        if val == PASSWORD then
            busy = true
            S.unlocked = true
            err.TextColor3 = OK
            err.Text = "доступ разрешён"
            task.delay(0.18, function()
                pcall(function() g:Destroy() end)
                setOpen(true)
                bindAllKeys()
                for _, d in ipairs({ 0.05, 0.3, 0.8 }) do task.delay(d, enforce) end
            end)
        else
            err.TextColor3 = BAD
            err.Text = "неверный пароль"
            box.Text = ""
            pcall(function() box:CaptureFocus() end)
        end
    end

    go.MouseButton1Click:Connect(submit)
    box.FocusLost:Connect(function(enter) if enter then submit() end end)
    task.delay(0.15, function() pcall(function() box:CaptureFocus() end) end)
end

local okBuild, buildErr = pcall(build)
if not okBuild then
    warn("[SVD] ОШИБКА СБОРКИ: " .. tostring(buildErr))
    showFatal("сборка меню:\n" .. tostring(buildErr))
end

pcall(getFolder)

if okBuild then
    local okLock = pcall(showLock)
    if not okLock then
        S.unlocked = true
        bindAllKeys()
    end
end

end, function(e)
    local tb = ""
    if debug and debug.traceback then pcall(function() tb = "\n" .. tostring(debug.traceback("", 2)) end) end
    return tostring(e) .. tb
end)

if not okTop then
    showFatal(errTop)
end
