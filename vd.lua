print("[SVD] старт")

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

local CONFIG = { headless = false, korblox = false, force = false, esp = false, espNpc = false }

local DASH = { dist = 10, cool = 0.9, mul = 1.9 }

local MODES = { "tp", "tpburst", "cframe", "velocity", "walkspeed", "anchor", "hybrid" }
local MODE_LABEL = {
    tp = "Телепорт",
    tpburst = "ТП + импульс",
    cframe = "CFrame шаг",
    velocity = "Импульс",
    walkspeed = "Скорость",
    anchor = "Якорь",
    hybrid = "Гибрид",
}

local KILLER_WORDS = { "killer", "murder", "monster", "maniac", "hunter", "boss", "entity",
                       "stalker", "slasher", "nemesis", "beast", "enemy", "zombie" }

local status

local S = {
    origT = "VDOrigT", hidingNow = false, partsFolder = nil, hooked = setmetatable({}, { __mode = "k" }),
    scanCache = {}, scanAt = 0, tmpList = {}, tmpSeen = {},
    charMode = setmetatable({}, { __mode = "k" }), cmTries = setmetatable({}, { __mode = "k" }),
    savedMesh = setmetatable({}, { __mode = "k" }), watched = setmetatable({}, { __mode = "k" }),
    enfAcc = 0, bound = false,

    dashOn = false, dashKey = Enum.KeyCode.Q, dashMode = 1, modeFails = 0,
    dashCd = 0, dashActive = false, dashT = 0, dashDur = 0.2, dashDir = nil, dashTarget = nil,
    dashBase = 16, dashPeakNow = 18, dashDistNow = 0, dashStartPos = nil,
    dashSavedAuto = true, dashCapturing = false, diagRunning = false,

    healOn = false, healKey = Enum.KeyCode.H, healCd = 0, hpHoldUntil = 0,
    healGuardUntil = 0, healGuardTarget = 0, healInjured = 50,
    menuKey = Enum.KeyCode.Z, camKey = Enum.KeyCode.X,

    espColor = Color3.fromRGB(150, 180, 205), espFill = 0.55, npcColor = Color3.fromRGB(235, 85, 85),
    npcCache = nil, npcAt = 0,

    fovTarget = 70, fovWriting = false,
    third = false, camMode = nil, camMin = nil, camMax = nil,

    skyMode = "off", skyStars = 0, skyFog = 700, skyClock = 1, skyTint = Color3.fromRGB(0,0,0),
    skyAmbient = Color3.fromRGB(0,0,0), skyOutdoor = Color3.fromRGB(0,0,0), skyBright = 1,
    skySaved = nil, ourSky = nil,

    boost = false, shadowsOff = false, fxOff = false, partsOff = false, lightsOff = false,
    cap = 1000, orig = {}, killedFx = {}, killedParts = {}, killedLights = {},

    protect = false, holdHp = false, hpGuard = false, touchAttr = "VDOrigTouch",

    gui = nil, shell = nil, panel = nil, pages = {}, tabBtns = {}, activeTab = nil, pageTitle = nil,
    statusLabel = nil, statusToken = 0, open = false,
    setHeadless = nil, setKor = nil, setForce = nil, setDash = nil, setThird = nil,
    setBoost = nil, setProtect = nil, setHoldHp = nil, setHeal = nil, setEsp = nil, setEspNpc = nil, setMode = nil,
}

local HAZ = { "kill","damage","dmg","hurt","lava","spike","saw","trap","hazard","death","die",
              "void","poison","acid","burn","crush","squash","checkpoint","check_point","respawn","reset","teleport","killbrick" }

local TABS = {
    { id = "look", label = "Внешка" },
    { id = "sky",  label = "Небо" },
    { id = "move", label = "Движение" },
    { id = "cam",  label = "Камера" },
    { id = "fps",  label = "FPS" },
    { id = "misc", label = "Прочее" },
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

-- ================= поиск целей =================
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

local function nameIsKiller(name)
    local n = name:lower()
    for i = 1, #KILLER_WORDS do
        if n:find(KILLER_WORDS[i], 1, true) then return true end
    end
    return false
end

local function isPlayerChar(m)
    return Players:GetPlayerFromCharacter(m) ~= nil
end

local function npcTargets()
    if S.npcCache and os.clock() - S.npcAt < 0.6 then return S.npcCache end
    local out, seen = {}, {}
    local n = 0
    local queue, qi = { { WS, 0 } }, 1

    while qi <= #queue and n < 150 do
        local item = queue[qi]
        qi = qi + 1
        local inst, depth = item[1], item[2]
        for _, c in ipairs(inst:GetChildren()) do
            if n >= 150 then break end
            if c ~= LP.Character and c ~= S.partsFolder and not seen[c] then
                local isModel = c:IsA("Model")
                local isPart = c:IsA("BasePart")
                if isPart then
                    if nameIsKiller(c.Name) then
                        seen[c] = true
                        table.insert(out, c)
                        n = n + 1
                    end
                elseif isModel then
                    local plrOwned = isPlayerChar(c)
                    if not plrOwned and (nameIsKiller(c.Name) or c:FindFirstChildOfClass("Humanoid")) then
                        seen[c] = true
                        table.insert(out, c)
                        n = n + 1
                    elseif depth < 4 then
                        queue[#queue + 1] = { c, depth + 1 }
                    end
                elseif c:IsA("Folder") and depth < 4 then
                    queue[#queue + 1] = { c, depth + 1 }
                end
            end
        end
    end

    S.npcCache = out
    S.npcAt = os.clock()
    return out
end

local function myChar()
    local c = LP.Character
    if c and c:FindFirstChild("Head") then return c end
    if os.clock() - S.scanAt > 0.3 then refreshScan() end
    for _, m in ipairs(S.scanCache) do if m.Parent and m:FindFirstChild("Head") then return m end end
    return nil
end

-- ================= прозрачность =================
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

-- ================= голова =================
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

-- ================= ESP сквозь стены =================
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
            if c and c:FindFirstChild("Head") then pcall(applyEsp, c, true, nil) end
        end
    end
    if CONFIG.espNpc then
        S.npcCache = nil
        for _, m in ipairs(npcTargets()) do pcall(applyEsp, m, true, S.npcColor) end
    end
end

-- ================= папка =================
local function getFolder()
    if S.partsFolder and S.partsFolder.Parent then return S.partsFolder end
    local f = WS:FindFirstChild("SVDParts")
    if not f or not f:IsA("Folder") then
        f = Instance.new("Folder") f.Name = "SVDParts" f.Parent = WS
    end
    S.partsFolder = f
    return f
end

-- ================= коробокс =================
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

-- ================= дэш =================
local function speedHum()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil, nil end
    local root = hum.RootPart
    if not root then return nil, nil end
    return hum, root
end

local function playerMoving()
    return UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.A)
        or UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.D)
        or UIS:IsKeyDown(Enum.KeyCode.ButtonL2) or UIS:IsKeyDown(Enum.KeyCode.ButtonR2)
end

local function dashDir()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    local mv = hum.MoveDirection
    local flat = Vector3.new(mv.X, 0, mv.Z)
    if flat.Magnitude > 0.1 then return flat.Unit end
    local cam = WS.CurrentCamera
    if not cam then return nil end
    local look = cam.CFrame.LookVector
    flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then return nil end
    return flat.Unit
end

local function rayParams()
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    p.FilterDescendantsInstances = { LP.Character }
    return p
end

local function dashClamp(root, dir, dist)
    local hit = WS:Raycast(root.Position, dir * (dist + 1.5), rayParams())
    if hit then return math.clamp((hit.Position - root.Position).Magnitude - 0.8, 1, dist) end
    return dist
end

local function groundY(root, pos)
    local hit = WS:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), rayParams())
    if hit then return hit.Position.Y + root.Size.Y / 2 + 0.15 end
    return nil
end

local function smoothStep(p)
    if p <= 0 then return 0 end
    if p >= 1 then return 1 end
    return p * p * (3 - 2 * p)
end

local function dashPeak(base)
    local p = base * DASH.mul
    if p < base + 5 then p = base + 5 end
    if p > 90 then p = 90 end
    return p
end

local function dampVelocity(root)
    if not root then return end
    task.spawn(function()
        for i = 1, 6 do
            if not root.Parent then return end
            local v = root.AssemblyLinearVelocity
            pcall(function()
                root.AssemblyLinearVelocity = Vector3.new(v.X * 0.5, v.Y, v.Z * 0.5)
            end)
            task.wait(0.02)
        end
    end)
end

local function calibrate()
    local startPos = S.dashStartPos
    local want = S.dashDistNow or 0
    S.dashStartPos = nil
    if not startPos or want < 3 then return end
    task.delay(0.36, function()
        if playerMoving() then return end
        local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        local root = hum and hum.RootPart
        if not root then return end
        local d = root.Position - startPos
        local got = Vector3.new(d.X, 0, d.Z).Magnitude

        if got < want * 0.55 then
            S.modeFails = (S.modeFails or 0) + 1
            if S.modeFails >= 2 then
                S.modeFails = 0
                S.dashMode = (S.dashMode % #MODES) + 1
                if S.setMode then S.setMode(S.dashMode) end
                status("возврат: режим -> " .. MODE_LABEL[MODES[S.dashMode]], WARN)
            else
                DASH.mul = math.max(1.15, DASH.mul * 0.85)
                status(string.format("возврат: сила x%.2f", DASH.mul), WARN)
            end
        else
            S.modeFails = 0
            if got > want * 0.9 and DASH.mul < 3.4 then
                DASH.mul = math.min(3.4, DASH.mul + 0.05)
            end
        end
    end)
end

local function endDash()
    S.dashActive = false
    S.dashTarget = nil
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local root = hum.RootPart
    pcall(function() hum.WalkSpeed = S.dashBase or 16 end)
    pcall(function() hum.AutoRotate = S.dashSavedAuto ~= false end)
    if root then
        if root.Anchored then
            pcall(function() root.Anchored = false end)
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
        end
        dampVelocity(root)
    end
    if not playerMoving() then
        task.delay(0.05, function()
            local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if h and not S.dashActive then pcall(function() h:Move(Vector3.zero, false) end) end
        end)
    end
    calibrate()
end

local function doDash()
    if not S.dashOn or S.dashActive or S.dashCapturing then return end
    if os.clock() < S.dashCd then return end
    local hum, root = speedHum()
    if not hum or not root then return end
    if hum.FloorMaterial == Enum.Material.Air then status("дэш только с земли", WARN) return end
    local dir = dashDir()
    if not dir then return end
    local dist = dashClamp(root, dir, DASH.dist)
    if dist < 1 then return end

    local base = hum.WalkSpeed
    if base < 1 then base = 16 end
    local peak = dashPeak(base)
    local mode = MODES[S.dashMode] or "tp"

    S.dashBase = base
    S.dashPeakNow = peak
    S.dashDir = dir
    S.dashDistNow = dist
    S.dashStartPos = root.Position
    S.dashT = 0
    S.dashCd = os.clock() + DASH.cool
    S.dashSavedAuto = hum.AutoRotate
    S.dashActive = true

    pcall(function() hum.AutoRotate = true end)
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)

    if mode == "tp" or mode == "tpburst" then
        local target = root.Position + dir * dist
        local gy = groundY(root, target)
        if gy then target = Vector3.new(target.X, gy, target.Z) end
        S.dashTarget = target
        S.dashDur = mode == "tp" and 0.26 or 0.2
        pcall(function()
            root.CFrame = CFrame.new(target) * (root.CFrame - root.CFrame.Position)
            hum:Move(dir, false)
            if mode == "tpburst" then root.AssemblyLinearVelocity = dir * peak end
        end)
    elseif mode == "cframe" then
        S.dashDur = math.clamp(dist / ((base + peak) * 0.5), 0.24, 0.8)
        pcall(function() hum.WalkSpeed = 0 end)
        pcall(function() hum:Move(Vector3.zero, false) end)
    elseif mode == "anchor" then
        S.dashDur = math.clamp(dist / ((base + peak) * 0.5), 0.24, 0.8)
        pcall(function() hum.WalkSpeed = 0 end)
        pcall(function() root.Anchored = true end)
    elseif mode == "velocity" then
        S.dashDur = math.clamp(dist / ((base + peak) * 0.5), 0.24, 0.8)
        pcall(function() root.AssemblyLinearVelocity = dir * peak end)
    elseif mode == "hybrid" then
        S.dashDur = math.clamp(dist / ((base + peak) * 0.5), 0.24, 0.8)
        pcall(function()
            root.AssemblyLinearVelocity = dir * peak
            hum:Move(dir, false)
        end)
    else
        S.dashDur = math.clamp(dist / ((base + peak) * 0.5), 0.24, 0.8)
        pcall(function() hum:Move(dir, false) end)
    end
end

local function dashStep(dt)
    if not S.dashActive then return end
    if not S.dashOn then endDash() return end
    local hum, root = speedHum()
    if not hum or not root then S.dashActive = false return end

    S.dashT = S.dashT + dt
    local dur = S.dashDur
    if S.dashT >= dur then endDash() return end

    local base = S.dashBase or 16
    local peak = S.dashPeakNow or (base + 6)
    local dir = S.dashDir
    local mode = MODES[S.dashMode] or "tp"

    if mode == "tp" or mode == "tpburst" then
        if S.dashTarget then
            pcall(function()
                root.CFrame = CFrame.new(S.dashTarget) * (root.CFrame - root.CFrame.Position)
            end)
        end
        pcall(function() hum:Move(dir, false) end)
        if mode == "tpburst" then
            pcall(function()
                local v = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity = Vector3.new(dir.X * peak, v.Y, dir.Z * peak)
            end)
        end
        return
    end

    local t = S.dashT
    local accel = dur * 0.42
    local decel = dur * 0.42

    local prof
    if t < accel then prof = smoothStep(t / accel)
    elseif t > dur - decel then prof = smoothStep((dur - t) / decel)
    else prof = 1 end

    local speed = base + (peak - base) * prof

    if mode == "cframe" or mode == "anchor" then
        local delta = dir * (speed * dt)
        pcall(function()
            root.CFrame = CFrame.new(root.Position + delta) * (root.CFrame - root.CFrame.Position)
        end)
    elseif mode == "velocity" then
        pcall(function()
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, v.Y, dir.Z * speed)
        end)
    elseif mode == "hybrid" then
        pcall(function()
            hum.WalkSpeed = speed
            hum:Move(dir, false)
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(dir.X * (speed - base), v.Y, dir.Z * (speed - base))
        end)
    else
        pcall(function()
            hum.WalkSpeed = speed
            hum:Move(dir, false)
        end)
    end
end

local dashBound = pcall(function()
    RunS:BindToRenderStep("SVDDash", Enum.RenderPriority.Last.Value - 2, dashStep)
end)
if not dashBound then track(RunS.RenderStepped:Connect(dashStep)) end

local function captureKey(cb)
    if S.dashCapturing then return end
    S.dashCapturing = true
    local conn
    local function stop()
        S.dashCapturing = false
        if conn then pcall(function() conn:Disconnect() end) end
    end
    conn = UIS.InputBegan:Connect(function(input)
        if not S.dashCapturing then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Enum.KeyCode.Unknown then return end
        stop()
        if input.KeyCode ~= Enum.KeyCode.Escape then cb(input.KeyCode) end
    end)
    task.delay(6, function() if S.dashCapturing then stop() end end)
end

-- ================= авто-подбор режима =================
local function diagnose()
    if S.diagRunning then status("подбор уже идёт") return end
    local hum, root = speedHum()
    if not hum or not root then status("нет персонажа") return end
    S.diagRunning = true
    status("авто-подбор, стой и не двигайся")

    task.spawn(function()
        print("[SVD] ===== АВТО-ПОДБОР РЕЖИМА ДЭША =====")
        local wasOn = S.dashOn
        S.dashOn = true
        local savedMul = DASH.mul
        DASH.mul = 2.0

        local best, bestRatio = S.dashMode, -1

        for i = 1, #MODES do
            if playerMoving() then
                status("отойди, ты двигаешься")
                task.wait(0.8)
            end
            S.dashMode = i
            if S.setMode then S.setMode(i) end
            S.dashCd = 0
            task.wait(0.15)

            local h, r = speedHum()
            if h and r and h.FloorMaterial ~= Enum.Material.Air then
                local p0 = r.Position
                doDash()
                local t0 = os.clock()
                while S.dashActive and os.clock() - t0 < 2 do task.wait(0.03) end
                task.wait(0.4)
                local rr = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                local got = 0
                if rr then
                    local d = rr.Position - p0
                    got = Vector3.new(d.X, 0, d.Z).Magnitude
                end
                local ratio = got / math.max(DASH.dist, 1)
                print(string.format("[SVD] %-12s %.1f / %d studs  (%.0f%%)", MODES[i], got, DASH.dist, ratio * 100))
                if ratio > bestRatio then bestRatio, best = ratio, i end
            else
                print("[SVD] " .. MODES[i] .. ": нет опоры, пропуск")
            end
            task.wait(0.25)
        end

        S.dashMode = best
        if S.setMode then S.setMode(best) end
        DASH.mul = savedMul
        if not wasOn then S.dashOn = false end

        local msg
        if bestRatio >= 0.85 then
            msg = "режим " .. MODE_LABEL[MODES[best]] .. ": проходит"
            DASH.mul = math.min(3.4, DASH.mul + 0.4)
        elseif bestRatio >= 0.6 then
            msg = "режим " .. MODE_LABEL[MODES[best]] .. ": частично"
        elseif bestRatio >= 0.3 then
            msg = "режим " .. MODE_LABEL[MODES[best]] .. ": слабо, снизь дистанцию"
            DASH.mul = math.max(1.2, DASH.mul * 0.8)
        else
            msg = "все режимы режутся, дистанция 5-6"
            DASH.dist = 6
            DASH.mul = 1.3
        end
        print("[SVD] ИТОГ:", msg)
        status(msg, bestRatio >= 0.6 and OK or WARN)
        S.diagRunning = false
    end)
end

-- ================= камера =================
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

-- ================= небо =================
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

-- ================= FPS =================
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

-- ================= здоровье =================
local function isHaz(name)
    local n = name:lower()
    for i = 1, #HAZ do if n:find(HAZ[i], 1, true) then return true end end
    return false
end

local function protectPart(d, on)
    if not d:IsA("BasePart") then return end
    local char = LP.Character
    if char and d:IsDescendantOf(char) then return end
    if on then
        if not isHaz(d.Name) then return end
        if d:GetAttribute(S.touchAttr) == nil then pcall(function() d:SetAttribute(S.touchAttr, d.CanTouch) end) end
        if d.CanTouch then pcall(function() d.CanTouch = false end) end
    else
        local o = d:GetAttribute(S.touchAttr)
        if o ~= nil then
            pcall(function() d.CanTouch = o end)
            pcall(function() d:SetAttribute(S.touchAttr, nil) end)
        end
    end
end

local function scanHazards()
    if not S.protect then return end
    local n = 0
    for _, d in ipairs(WS:GetDescendants()) do
        if d:IsA("BasePart") and isHaz(d.Name) then
            protectPart(d, true)
            n = n + 1
            if n > 9000 then break end
        end
    end
    print("[SVD] защищено частей:", n)
end

local function clearHazards()
    for _, d in ipairs(WS:GetDescendants()) do
        if d:IsA("BasePart") and d:GetAttribute(S.touchAttr) ~= nil then protectPart(d, false) end
    end
end

local function heal()
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then pcall(function() hum.Health = hum.MaxHealth end) end
end

local DOWN_FLAGS = { "downed", "isdowned", "knocked", "ragdoll", "isragdoll", "incapacitated",
                     "dead", "reviving", "unconscious", "lying", "knockdown" }

local function flagIsDown(name)
    local n = name:lower():gsub("%s", ""):gsub("_", "")
    for i = 1, #DOWN_FLAGS do
        if n == DOWN_FLAGS[i] or n:find(DOWN_FLAGS[i], 1, true) then return true end
    end
    return false
end

local function clearDownFlags(char)
    if not char then return end
    for _, a in ipairs(char:GetAttributes()) do
        if type(a) == "string" and flagIsDown(a) and char:GetAttribute(a) == true then
            pcall(function() char:SetAttribute(a, false) end)
        end
    end
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("BoolValue") and c.Value and flagIsDown(c.Name) then
            pcall(function() c.Value = false end)
        end
    end
end

local function downedNow(char, hum)
    if not hum then return false end
    if hum.PlatformStand then return true end
    if hum.Health <= 0 then return true end
    if hum.MaxHealth > 0 and hum.Health <= hum.MaxHealth * 0.08 then return true end
    for _, inst in ipairs({ char, hum }) do
        for _, a in ipairs(inst:GetAttributes()) do
            if type(a) == "string" and flagIsDown(a) then
                if inst:GetAttribute(a) == true then return true end
            end
        end
        for _, c in ipairs(inst:GetChildren()) do
            if c:IsA("BoolValue") and c.Value and flagIsDown(c.Name) then return true end
        end
    end
    local st = hum:GetState()
    if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.FallingDown then return true end
    return false
end

local function tryGetUp(char, hum, root)
    clearDownFlags(char)
    for _, a in ipairs(hum:GetAttributes()) do
        if type(a) == "string" and flagIsDown(a) then pcall(function() hum:SetAttribute(a, false) end) end
    end
    pcall(function() hum.PlatformStand = false end)
    if root then pcall(function() root.Anchored = false end) end
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    task.delay(0.14, function()
        local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if h then pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end) end
    end)
end

local function rampHealth(hum, target)
    if not hum or not hum.Parent then return end
    task.spawn(function()
        local cur = hum.Health
        if cur <= 0 then
            cur = 1
            pcall(function() hum.Health = 1 end)
            task.wait(0.06)
        end
        if target <= cur then
            pcall(function() hum.Health = target end)
            return
        end
        for i = 1, 10 do
            if not hum.Parent then return end
            pcall(function() hum.Health = cur + (target - cur) * (i / 10) end)
            task.wait(0.025)
        end
        pcall(function() hum.Health = target end)
    end)
end

-- удержание результата, пока сервер не отстанет
local function guardHealth(hum, target, dur)
    S.healGuardUntil = os.clock() + dur
    S.healGuardTarget = target
    task.spawn(function()
        while os.clock() < S.healGuardUntil do
            if not hum.Parent then return end
            if hum.Health > 0 and hum.Health < target - 0.5 then
                pcall(function() hum.Health = math.min(target, hum.MaxHealth) end)
            end
            clearDownFlags(hum.Parent)
            pcall(function() hum.PlatformStand = false end)
            task.wait(0.08)
        end
    end)
end

local function healAction()
    if os.clock() < (S.healCd or 0) then return end
    local char = LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then status("нет персонажа") return end
    local max = hum.MaxHealth
    if max <= 0 then return end
    S.healCd = os.clock() + 0.6
    S.hpHoldUntil = os.clock() + 2.2

    if downedNow(char, hum) then
        tryGetUp(char, hum, hum.RootPart)
        local target = math.max(max * (S.healInjured / 100), 1)
        rampHealth(hum, target)
        guardHealth(hum, target, 2.5)
        status("поднялся: ранен", ACC2)
    elseif hum.Health < max - 0.5 then
        rampHealth(hum, max)
        guardHealth(hum, max, 2)
        status("вылечен полностью", OK)
    else
        status("здоровье уже полное")
    end
end

task.spawn(function()
    while true do
        task.wait(0.4)
        if S.holdHp
            and os.clock() >= (S.hpHoldUntil or 0)
            and os.clock() >= (S.healGuardUntil or 0) then
            pcall(heal)
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(4)
        if S.protect then pcall(scanHazards) end
    end
end)

track(WS.DescendantAdded:Connect(function(d)
    if not S.protect then return end
    if d:IsA("BasePart") and isHaz(d.Name) then pcall(protectPart, d, true) end
end))

-- ================= фиксация =================
local function enforce()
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
            if c and c:FindFirstChild("Head") then pcall(applyEsp, c, true, nil) end
        end
    end
    if CONFIG.espNpc then
        for _, m in ipairs(npcTargets()) do pcall(applyEsp, m, true, S.npcColor) end
    end
    if S.third then
        if LP.CameraMode ~= Enum.CameraMode.Classic then pcall(function() LP.CameraMode = Enum.CameraMode.Classic end) end
        if LP.CameraMinZoomDistance < THIRD_ZOOM - 0.5 then pcall(function() LP.CameraMinZoomDistance = THIRD_ZOOM end) end
    end
    pcall(applyFov)
    if S.skyMode ~= "off" then pcall(syncSky) end
end

pcall(function()
    RunS:BindToRenderStep("SVDEnforce", Enum.RenderPriority.Last.Value - 1, function(dt)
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
        S.enfAcc = S.enfAcc + dt
        if S.enfAcc >= 0.1 then S.enfAcc = 0 enforce() end
    end))
end

local function watchChar(char)
    if not char or S.watched[char] then return end
    S.watched[char] = true
    S.cmTries[char] = nil
    S.charMode[char] = nil
    S.dashActive = false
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
        track(hum:GetPropertyChangedSignal("Health"):Connect(function()
            if not S.holdHp or S.hpGuard then return end
            if os.clock() < (S.hpHoldUntil or 0) then return end
            if os.clock() < (S.healGuardUntil or 0) then return end
            if hum.Health < hum.MaxHealth then
                S.hpGuard = true
                pcall(function() hum.Health = hum.MaxHealth end)
                S.hpGuard = false
            end
        end))
        track(hum.Died:Connect(function()
            S.dashActive = false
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

-- ================= UI =================
local function tw(o, t, p) TweenS:Create(o, TweenInfo.new(t), p):Play() end
local function twe(o, t, p, s, d) TweenS:Create(o, TweenInfo.new(t, s or Enum.EasingStyle.Quad, d or Enum.EasingDirection.Out), p):Play() end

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

-- ================= бинды =================
local function bindAction(name, keyRef, handler)
    pcall(function() CAS:UnbindAction(name) end)
    pcall(function()
        CAS:BindActionAtPriority(name, function(_, state, input)
            if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
            if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            if S.dashCapturing then return Enum.ContextActionResult.Pass end
            if input.KeyCode ~= keyRef() then return Enum.ContextActionResult.Pass end
            handler()
            return Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value, keyRef())
    end)
end

local function bindMenu()
    bindAction("SVDMenu", function() return S.menuKey end, function() setOpen() end)
end

local function bindCamKey()
    bindAction("SVDCam", function() return S.camKey end, function()
        if S.setThird then S.setThird(not S.third) else applyThird(not S.third) end
    end)
end

local function bindDash()
    pcall(function() CAS:UnbindAction("SVDDash") end)
    if not S.dashOn then return end
    bindAction("SVDDash", function() return S.dashKey end, function() doDash() end)
end

local function bindHeal()
    pcall(function() CAS:UnbindAction("SVDHeal") end)
    if not S.healOn then return end
    bindAction("SVDHeal", function() return S.healKey end, function() healAction() end)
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
        b.Size = UDim2.new(1, 0, 0, 26)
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

    -- ВНЕШКА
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

    section("esp сквозь стены")
    S.setEsp = row("Игроки", CONFIG.esp, function(v)
        CONFIG.esp = v
        refreshEsp()
        status(v and "esp игроков вкл" or "esp игроков выкл")
    end)
    S.setEspNpc = row("Киллер и NPC", CONFIG.espNpc, function(v)
        CONFIG.espNpc = v
        S.npcCache = nil
        refreshEsp()
        status(v and "esp киллера вкл" or "esp киллера выкл")
    end)
    button("Найти киллера (в консоль)", function()
        local found = 0
        for _, d in ipairs(WS:GetDescendants()) do
            if found > 60 then break end
            if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") and not isPlayerChar(d) then
                print("[SVD] кандидат:", d:GetFullName())
                found = found + 1
            end
        end
        print("[SVD] всего кандидатов:", found)
        status("кандидатов: " .. found .. " (F9)")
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
            CONFIG.esp = true
            if S.setEsp then S.setEsp(true) else refreshEsp() end
            refreshEsp()
            status("цвет esp игроков: " .. sc[1])
        end)
        b.MouseEnter:Connect(function() bs.Color = ACC2 end)
        b.MouseLeave:Connect(function() bs.Color = LINE end)
    end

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
            CONFIG.espNpc = true
            if S.setEspNpc then S.setEspNpc(true) else refreshEsp() end
            refreshEsp()
            status("цвет киллера: " .. sc[1])
        end)
        b.MouseEnter:Connect(function() bs.Color = ACC2 end)
        b.MouseLeave:Connect(function() bs.Color = LINE end)
    end

    slider("Прозрачность заливки", 0, 90, math.floor(S.espFill * 100), function(v)
        S.espFill = v / 100
        if CONFIG.esp then refreshEsp() end
    end, 5)

    -- НЕБО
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

    -- ДВИЖЕНИЕ
    S.panel = S.pages.move
    section("рывок")
    S.setDash = row("Дэш", S.dashOn, function(v)
        S.dashOn = v
        if not v then endDash() end
        bindDash()
        status(v and "дэш вкл" or "дэш выкл")
    end)
    slider("Дистанция", 4, 24, DASH.dist, function(v) DASH.dist = v end, 1)
    slider("Перезарядка", 0.2, 2, DASH.cool, function(v) DASH.cool = v end, 0.05, function(v) return string.format("%.2f", v) end)
    local keyBtn = button("Клавиша дэша: " .. S.dashKey.Name, function()
        keyBtn.Text = "нажми клавишу..."
        captureKey(function(k)
            S.dashKey = k
            keyBtn.Text = "Клавиша дэша: " .. k.Name
            bindDash()
            status("дэш на " .. k.Name)
        end)
    end)
    local modeBtn
    S.setMode = function(i)
        S.dashMode = i
        if modeBtn then modeBtn.Text = "Режим: " .. MODE_LABEL[MODES[i]] end
    end
    modeBtn = button("Режим: " .. MODE_LABEL[MODES[S.dashMode]], function()
        S.setMode((S.dashMode % #MODES) + 1)
        S.modeFails = 0
        status("режим: " .. MODE_LABEL[MODES[S.dashMode]])
    end)
    button("Авто-подбор режима", function() diagnose() end, true)

    section("лечение")
    S.setHeal = row("Адреналин (лечение)", S.healOn, function(v)
        S.healOn = v
        bindHeal()
        status(v and "лечение по бинду вкл" or "лечение по бинду выкл")
    end)
    slider("HP при подъёме", 20, 100, S.healInjured, function(v) S.healInjured = v end, 5, function(v) return v .. "%" end)
    local healBtn = button("Клавиша лечения: " .. S.healKey.Name, function()
        healBtn.Text = "нажми клавишу..."
        captureKey(function(k)
            S.healKey = k
            healBtn.Text = "Клавиша лечения: " .. k.Name
            bindHeal()
            status("лечение на " .. k.Name)
        end)
    end)
    button("Лечиться сейчас", function() healAction() end, true)

    -- КАМЕРА
    S.panel = S.pages.cam
    section("камера")
    slider("FOV", 40, 120, S.fovTarget, function(v) S.fovTarget = v applyFov() end, 1)
    section("третье лицо")
    S.setThird = row("Третье лицо", S.third, function(v)
        applyThird(v)
        status(v and "камера: третье лицо" or "камера: обычная")
    end)

    -- FPS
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

    -- ПРОЧЕЕ
    S.panel = S.pages.misc
    section("здоровье")
    S.setProtect = row("Иммунитет к урону", S.protect, function(v)
        S.protect = v
        if v then scanHazards() else clearHazards() end
        status(v and "иммунитет вкл" or "иммунитет выкл")
    end)
    S.setHoldHp = row("Держать здоровье", S.holdHp, function(v)
        S.holdHp = v
        if v then heal() end
        status(v and "здоровье зафиксировано" or "здоровье свободно")
    end)
    button("Просканировать опасные части", function() scanHazards() status("скан выполнен") end)

    section("бинды")
    local menuBtn = button("Меню: " .. S.menuKey.Name, function()
        menuBtn.Text = "нажми клавишу..."
        captureKey(function(k)
            S.menuKey = k
            menuBtn.Text = "Меню: " .. k.Name
            bindMenu()
            status("меню на " .. k.Name)
        end)
    end)
    local camBtn = button("Камера: " .. S.camKey.Name, function()
        camBtn.Text = "нажми клавишу..."
        captureKey(function(k)
            S.camKey = k
            camBtn.Text = "Камера: " .. k.Name
            bindCamKey()
            status("камера на " .. k.Name)
        end)
    end)

    section("сброс")
    button("Убрать всё", function()
        CONFIG.headless, CONFIG.korblox, CONFIG.force = false, false, false
        CONFIG.esp, CONFIG.espNpc = false, false
        S.dashOn, S.protect, S.holdHp, S.healOn = false, false, false, false
        if S.setHeadless then S.setHeadless(false) end
        if S.setKor then S.setKor(false) end
        if S.setForce then S.setForce(false) end
        if S.setDash then S.setDash(false) end
        if S.setEsp then S.setEsp(false) end
        if S.setEspNpc then S.setEspNpc(false) end
        if S.setHeal then S.setHeal(false) end
        if S.setProtect then S.setProtect(false) end
        if S.setHoldHp then S.setHoldHp(false) end
        if S.setThird then S.setThird(false) end
        if S.setBoost then S.setBoost(false) end
        pcall(function() CAS:UnbindAction("SVDHeal") end)
        syncFps()
        pcall(clearHazards)
        local list = targets()
        for i = 1, #list do
            pcall(applyHeadless, list[i], false)
            pcall(clearKor, list[i])
        end
        pcall(clearEsp)
        pcall(applySky, "off")
        S.fovTarget = 70
        DASH.mul = 1.9
        pcall(applyFov)
        status("всё выключено", OK)
    end, true)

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
        pcall(function() RunS:UnbindFromRenderStep("SVDDash") end)
        pcall(function() CAS:UnbindAction("SVDMenu") end)
        pcall(function() CAS:UnbindAction("SVDCam") end)
        pcall(function() CAS:UnbindAction("SVDDash") end)
        pcall(function() CAS:UnbindAction("SVDHeal") end)
        if S.partsFolder then
            for _, o in ipairs(S.partsFolder:GetChildren()) do pcall(function() o:Destroy() end) end
        end
    end)

    print("[SVD] меню собрано")
end

local okBuild, buildErr = pcall(build)
if not okBuild then
    print("[SVD] ОШИБКА СБОРКИ:", tostring(buildErr))
    showFatal("сборка меню:\n" .. tostring(buildErr))
end

bindMenu()
bindCamKey()

pcall(getFolder)

task.wait(1.0)
pcall(enforce)

print("[SVD] готово")

end, function(e)
    local tb = ""
    if debug and debug.traceback then pcall(function() tb = "\n" .. tostring(debug.traceback("", 2)) end) end
    return tostring(e) .. tb
end)

if not okTop then
    print("[SVD] ОШИБКА:", errTop)
    showFatal(errTop)
end
