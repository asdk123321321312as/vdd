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
        f.BackgroundColor3 = Color3.fromRGB(10, 16, 28)
        f.BorderSizePixel = 0
        f.Parent = g
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -16, 1, -16)
        t.Position = UDim2.fromOffset(8, 8)
        t.BackgroundTransparency = 1
        t.Font = Enum.Font.Code
        t.TextSize = 11
        t.TextWrapped = true
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.TextYAlignment = Enum.TextYAlignment.Top
        t.TextColor3 = Color3.fromRGB(150, 205, 255)
        t.Text = "SLEEPVD ERROR\n\n" .. tostring(msg)
        t.Parent = f
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(70, 20)
        b.Position = UDim2.new(1, -78, 1, -26)
        b.BackgroundColor3 = Color3.fromRGB(28, 46, 74)
        b.TextColor3 = Color3.fromRGB(180, 220, 255)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 10
        b.Text = "закрыть"
        b.Parent = f
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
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

local ACCENT  = Color3.fromRGB(88, 168, 255)
local ACCENT2 = Color3.fromRGB(120, 220, 255)
local ACCENT3 = Color3.fromRGB(58, 118, 200)
local BG      = Color3.fromRGB(8, 11, 19)
local ROW     = Color3.fromRGB(17, 24, 38)
local OFF     = Color3.fromRGB(36, 47, 66)
local STROKE  = Color3.fromRGB(42, 60, 88)
local TEXT    = Color3.fromRGB(230, 240, 252)
local SUB     = Color3.fromRGB(118, 138, 164)
local OKC     = Color3.fromRGB(105, 220, 175)
local WARNC   = Color3.fromRGB(255, 186, 96)

local DASH_SPEED = 45

local CONFIG = { headless = false, korblox = false, force = false }

local status

local S = {
    origT = "VDOrigT", hidingNow = false, partsFolder = nil, hooked = setmetatable({}, { __mode = "k" }),
    scanCache = {}, scanAt = 0, tmpList = {}, tmpSeen = {},
    charMode = setmetatable({}, { __mode = "k" }), cmTries = setmetatable({}, { __mode = "k" }),
    savedMesh = setmetatable({}, { __mode = "k" }), watched = setmetatable({}, { __mode = "k" }),
    enfAcc = 0, bound = false,

    dashOn = false, dashKey = Enum.KeyCode.Q, dashDist = 10, dashCool = 0.8,
    dashCd = 0, dashActive = false, dashT = 0, dashDur = 0.2, dashDir = nil,
    dashSavedWS = 16, dashSavedAuto = true, dashCapturing = false, diagRunning = false,
    dashPeak = 34, dashSmooth = 1, dashSafe = true, dashPeakNow = nil,

    healOn = false, healKey = Enum.KeyCode.H, healCd = 0, hpHoldUntil = 0,

    fovTarget = 70, fovWriting = false,
    third = false, camMode = nil, camMin = nil, camMax = nil,

    skyMode = "off", skyStars = 0, skyFog = 700, skyClock = 1, skyTint = Color3.fromRGB(0,0,0),
    skyAmbient = Color3.fromRGB(0,0,0), skyOutdoor = Color3.fromRGB(0,0,0), skyBright = 1,
    skySaved = nil, ourSky = nil,

    boost = false, shadowsOff = false, fxOff = false, partsOff = false, lightsOff = false,
    cap = 1000, orig = {}, killedFx = {}, killedParts = {}, killedLights = {},

    protect = false, holdHp = false, hpGuard = false, touchAttr = "VDOrigTouch",

    gui = nil, shell = nil, panel = nil, pages = {}, tabBtns = {}, activeTab = nil,
    statusLabel = nil, statusToken = 0, open = false,
    setHeadless = nil, setKor = nil, setForce = nil, setDash = nil, setThird = nil,
    setBoost = nil, setProtect = nil, setHoldHp = nil, setHeal = nil, setDashSafe = nil,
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

-- ================= дэш через Humanoid (плавный) =================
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

local function dashClamp(root, dir, dist)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LP.Character }
    local hit = WS:Raycast(root.Position, dir * (dist + 1.5), params)
    if hit then return math.clamp((hit.Position - root.Position).Magnitude - 0.8, 1, dist) end
    return dist
end

local function smoothStep(p)
    if p <= 0 then return 0 end
    if p >= 1 then return 1 end
    return p * p * (3 - 2 * p)
end

local function restoreDash(hum)
    if not hum or not hum.Parent then return end
    pcall(function()
        hum.WalkSpeed = S.dashSavedWS or 16
        hum.AutoRotate = S.dashSavedAuto ~= false
    end)
end

local function endDash()
    S.dashActive = false
    S.dashPeakNow = nil
    local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    restoreDash(hum)
    if not playerMoving() then
        task.delay(0.06, function()
            local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
            if h and not S.dashActive then pcall(function() h:Move(Vector3.zero, false) end) end
        end)
    end
end

local function doDash()
    if not S.dashOn or S.dashActive or S.dashCapturing then return end
    if os.clock() < S.dashCd then return end
    local hum, root = speedHum()
    if not hum or not root then return end
    if hum.FloorMaterial == Enum.Material.Air then
        status("дэш только с земли", WARNC)
        return
    end
    local dir = dashDir()
    if not dir then return end
    local dist = dashClamp(root, dir, S.dashDist)
    if dist < 1 then return end

    local base = hum.WalkSpeed
    if base < 1 then base = 16 end
    local peak = S.dashPeak or (base + 18)
    if peak <= base then peak = base + 18 end
    if S.dashSafe then
        local capSafe = base + 14
        if peak > capSafe then peak = capSafe end
    end
    if peak > 80 then peak = 80 end

    S.dashSavedWS = base
    S.dashSavedAuto = hum.AutoRotate
    S.dashDir = dir
    S.dashPeakNow = peak
    S.dashT = 0
    S.dashDur = math.clamp(dist / peak * 1.8 * (S.dashSmooth or 1), 0.28, 0.9)
    S.dashActive = true
    S.dashCd = os.clock() + S.dashCool

    pcall(function()
        hum.AutoRotate = true
        hum:ChangeState(Enum.HumanoidStateType.Running)
        hum:Move(dir, false)
    end)
end

local function dashStep(dt)
    if not S.dashActive then return end
    if not S.dashOn then endDash() return end
    local hum, root = speedHum()
    if not hum or not root then endDash() return end

    S.dashT = S.dashT + dt
    local dur = S.dashDur
    if S.dashT >= dur then endDash() return end

    local base = S.dashSavedWS or 16
    local peak = S.dashPeakNow or (base + 18)
    local t = S.dashT
    local accel = math.clamp(dur * 0.32, 0.1, 0.32)
    local decel = math.clamp(dur * 0.36, 0.12, 0.36)

    local target
    if t < accel then
        target = base + (peak - base) * smoothStep(t / accel)
    elseif t > dur - decel then
        target = base + (peak - base) * smoothStep((dur - t) / decel)
    else
        target = peak
    end
    if target < base then target = base end
    if target > 0.98 * peak and t < accel * 0.5 then target = math.min(target, base + 0.5) end

    pcall(function()
        hum.WalkSpeed = target
        hum:Move(S.dashDir, false)
    end)
end

local dashBound = pcall(function()
    RunS:BindToRenderStep("SVDDash", Enum.RenderPriority.Last.Value - 2, dashStep)
end)
if not dashBound then track(RunS.RenderStepped:Connect(dashStep)) end

local function bindDash()
    pcall(function() CAS:UnbindAction("SVDDash") end)
    if not S.dashOn then return end
    pcall(function()
        CAS:BindActionAtPriority("SVDDash", function(_, state)
            if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
            if S.dashCapturing then return Enum.ContextActionResult.Pass end
            if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            doDash()
            return Enum.ContextActionResult.Pass
        end, false, Enum.ContextActionPriority.High.Value, S.dashKey)
    end)
end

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

-- ================= проверка возврата =================
local function diagnose()
    if S.diagRunning then status("проверка уже идёт") return end
    local hum, root = speedHum()
    if not hum or not root then status("нет персонажа") return end
    S.diagRunning = true
    status("идёт проверка, стой на месте")

    task.spawn(function()
        print("[SVD] ===== ПРОВЕРКА ДЭША =====")

        local ws0 = hum.WalkSpeed
        hum.WalkSpeed = ws0 + 25
        task.wait(0.4)
        local stick = math.abs(hum.WalkSpeed - (ws0 + 25)) < 0.6
        hum.WalkSpeed = ws0
        print("[SVD] 1) WalkSpeed держится:", stick and "ДА" or "НЕТ — карта переписывает скорость")

        local p0 = root.Position
        root.CFrame = root.CFrame + Vector3.new(0, 0, -10)
        task.wait(0.7)
        local back = (root.Position - p0).Magnitude
        print("[SVD] 2) сдвиг на 10 studs, откат за 0.7с:", string.format("%.1f studs", back))

        local names = {}
        local function scan(container)
            for _, d in ipairs(container:GetDescendants()) do
                if d:IsA("Script") or d:IsA("LocalScript") then
                    local n = d.Name:lower()
                    if n:find("anticheat") or n:find("anti") or n:find("exploit") or n:find("guard")
                        or n:find("protect") or n:find("movement") or n:find("controller") or n:find("character") then
                        table.insert(names, d:GetFullName())
                        if #names > 20 then return end
                    end
                end
            end
        end
        pcall(scan, game:GetService("ServerScriptService"))
        pcall(scan, game:GetService("ReplicatedStorage"))
        pcall(scan, WS)
        print("[SVD] 3) скриптов контроля движения найдено:", #names)
        for i = 1, math.min(#names, 8) do print("      ", names[i]) end

        local verdict
        if not stick and back > 4 then
            verdict = "жёсткий контроль. Держи мягкий режим, пик 24, плавность 1.6"
        elseif not stick then
            verdict = "карта переписывает WalkSpeed. Мягкий режим обязателен, пик 26"
        elseif back > 4 then
            verdict = "сервер возвращает позицию. Дистанция 6-8, плавность 1.4"
        elseif back > 1.5 then
            verdict = "умеренный возврат. Пик 30, плавность 1.2"
        else
            verdict = "возврат слабый. Можно пик 45 и плавность 0.9"
        end
        print("[SVD] ВЕРДИКТ:", verdict)
        status(verdict, OKC)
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

-- адреналин: лежишь -> встаёшь раненым, ранен -> полный хил
local DOWN_FLAGS = { "downed", "isdowned", "knocked", "ragdoll", "isragdoll", "incapacitated",
                     "dead", "reviving", "unconscious", "lying", "knockdown" }

local function flagIsDown(name)
    local n = name:lower():gsub("%s", ""):gsub("_", "")
    for i = 1, #DOWN_FLAGS do
        if n == DOWN_FLAGS[i] or n:find(DOWN_FLAGS[i], 1, true) then return true end
    end
    return false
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
    for _, inst in ipairs({ char, hum }) do
        for _, a in ipairs(inst:GetAttributes()) do
            if type(a) == "string" and flagIsDown(a) then pcall(function() inst:SetAttribute(a, false) end) end
        end
        for _, c in ipairs(inst:GetChildren()) do
            if c:IsA("BoolValue") and flagIsDown(c.Name) then pcall(function() c.Value = false end) end
        end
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
        local steps = 10
        for i = 1, steps do
            if not hum.Parent then return end
            pcall(function() hum.Health = cur + (target - cur) * (i / steps) end)
            task.wait(0.025)
        end
        pcall(function() hum.Health = target end)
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
        rampHealth(hum, math.max(max * 0.5, 1))
        status("поднялся: ранен", ACCENT2)
    elseif hum.Health < max - 0.5 then
        rampHealth(hum, max)
        status("вылечен полностью", OKC)
    else
        status("здоровье уже полное")
    end
end

local function bindHeal()
    pcall(function() CAS:UnbindAction("SVDHeal") end)
    if not S.healOn then return end
    pcall(function()
        CAS:BindActionAtPriority("SVDHeal", function(_, state)
            if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
            if S.dashCapturing then return Enum.ContextActionResult.Pass end
            if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            healAction()
            return Enum.ContextActionResult.Pass
        end, false, Enum.ContextActionPriority.High.Value, S.healKey)
    end)
end

task.spawn(function()
    while true do
        task.wait(0.4)
        if S.holdHp and os.clock() >= (S.hpHoldUntil or 0) then pcall(heal) end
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
    S.statusLabel.TextColor3 = color or ACCENT
    tw(S.statusLabel, 0.12, { TextTransparency = 0 })
    task.delay(1.8, function() if S.statusToken == token then tw(S.statusLabel, 0.5, { TextTransparency = 1 }) end end)
end

local function section(text)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -8, 0, 18)
    f.BackgroundTransparency = 1
    f.Parent = S.panel
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0, 0, 1, 0)
    l.AutomaticSize = Enum.AutomaticSize.X
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextSize = 9
    l.TextColor3 = ACCENT3
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = f
end

local function row(text, default, cb, h)
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, -8, 0, h or 30)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.ClipsDescendants = true
    r.Parent = S.panel
    Instance.new("UICorner", r).CornerRadius = UDim.new(0, 8)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -56, 1, 0)
    l.Position = UDim2.fromOffset(10, 0)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamSemibold
    l.TextSize = 12
    l.TextColor3 = TEXT
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = r

    local t = Instance.new("Frame")
    t.Size = UDim2.fromOffset(32, 16)
    t.Position = UDim2.new(1, -42, 0.5, -8)
    t.BackgroundColor3 = default and ACCENT or OFF
    t.BorderSizePixel = 0
    t.Parent = r
    Instance.new("UICorner", t).CornerRadius = UDim.new(1, 0)

    local k = Instance.new("Frame")
    k.Size = UDim2.fromOffset(10, 10)
    k.Position = default and UDim2.fromOffset(19, 3) or UDim2.fromOffset(3, 3)
    k.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    k.BorderSizePixel = 0
    k.Parent = t
    Instance.new("UICorner", k).CornerRadius = UDim.new(1, 0)

    local state = default
    local function paint(v)
        tw(t, 0.16, { BackgroundColor3 = v and ACCENT or OFF })
        twe(k, 0.2, { Position = v and UDim2.fromOffset(19, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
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
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, -8, 0, 26)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.Parent = S.panel
    Instance.new("UICorner", r).CornerRadius = UDim.new(0, 8)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamSemibold
    l.TextSize = 11
    l.TextColor3 = highlight and ACCENT or TEXT
    l.Text = text
    l.Parent = r
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromScale(1, 1)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = r
    btn.MouseButton1Click:Connect(function()
        tw(l, 0.1, { TextColor3 = OKC })
        task.delay(0.25, function() tw(l, 0.2, { TextColor3 = highlight and ACCENT or TEXT }) end)
        task.spawn(function() pcall(cb) end)
    end)
    return l
end

local function slider(text, min, max, default, cb, step, fmt)
    local r = Instance.new("Frame")
    r.Size = UDim2.new(1, -8, 0, 40)
    r.BackgroundColor3 = ROW
    r.BorderSizePixel = 0
    r.Parent = S.panel
    Instance.new("UICorner", r).CornerRadius = UDim.new(0, 8)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -50, 0, 16)
    l.Position = UDim2.fromOffset(10, 5)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamSemibold
    l.TextSize = 11
    l.TextColor3 = TEXT
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = r

    local v = Instance.new("TextLabel")
    v.Size = UDim2.fromOffset(44, 16)
    v.Position = UDim2.new(1, -52, 0, 5)
    v.BackgroundTransparency = 1
    v.Font = Enum.Font.GothamBold
    v.TextSize = 11
    v.TextColor3 = ACCENT
    v.TextXAlignment = Enum.TextXAlignment.Right
    v.Text = fmt and fmt(default) or tostring(default)
    v.Parent = r

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 4)
    bar.Position = UDim2.fromOffset(10, 27)
    bar.BackgroundColor3 = OFF
    bar.BorderSizePixel = 0
    bar.Parent = r
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale((default - min) / (max - min), 1)
    fill.BackgroundColor3 = ACCENT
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
        S.shell.BackgroundTransparency = 1
        S.shell.Size = UDim2.fromOffset(432, 300)
        TweenS:Create(S.shell, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.05, Size = UDim2.fromOffset(470, 330),
        }):Play()
    else
        TweenS:Create(S.shell, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            BackgroundTransparency = 1, Size = UDim2.fromOffset(442, 310),
        }):Play()
        task.delay(0.18, function() if not S.open and S.shell then S.shell.Visible = false end end)
    end
end

local function setTab(id)
    S.activeTab = id
    for k, p in pairs(S.pages) do p.Visible = (k == id) end
    for k, b in pairs(S.tabBtns) do
        if k == id then tw(b, 0.16, { BackgroundColor3 = ACCENT, TextColor3 = BG })
        else tw(b, 0.16, { BackgroundColor3 = ROW, TextColor3 = SUB }) end
    end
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
    shell.Position = UDim2.fromOffset(20, 70)
    shell.Size = UDim2.fromOffset(470, 330)
    shell.BackgroundColor3 = BG
    shell.BackgroundTransparency = 0.05
    shell.BorderSizePixel = 0
    shell.Visible = false
    shell.Parent = S.gui
    S.shell = shell
    Instance.new("UICorner", shell).CornerRadius = UDim.new(0, 14)

    local bg = Instance.new("UIGradient")
    bg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 32, 54)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(10, 15, 25)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 9, 15)),
    })
    bg.Rotation = 90
    bg.Parent = shell

    local st = Instance.new("UIStroke", shell)
    st.Thickness = 1
    st.Transparency = 0.15
    local stg = Instance.new("UIGradient")
    stg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, ACCENT2),
        ColorSequenceKeypoint.new(0.5, ACCENT3),
        ColorSequenceKeypoint.new(1, ACCENT),
    })
    stg.Rotation = 45
    stg.Parent = st

    local head = Instance.new("Frame")
    head.Size = UDim2.new(1, 0, 0, 40)
    head.BackgroundTransparency = 1
    head.Parent = shell

    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(7, 7)
    dot.Position = UDim2.fromOffset(16, 17)
    dot.BackgroundColor3 = ACCENT2
    dot.BorderSizePixel = 0
    dot.Parent = head
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    task.spawn(function()
        while dot.Parent do
            twe(dot, 0.85, { BackgroundTransparency = 0.6 })
            task.wait(0.9)
            twe(dot, 0.85, { BackgroundTransparency = 0 })
            task.wait(0.9)
        end
    end)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -80, 0, 14)
    title.Position = UDim2.fromOffset(29, 9)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 13
    title.TextColor3 = TEXT
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "SLEEPVD"
    title.Parent = head
    local tg = Instance.new("UIGradient")
    tg.Color = ColorSequence.new(ACCENT2, ACCENT)
    tg.Parent = title

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -80, 0, 12)
    sub.Position = UDim2.fromOffset(30, 23)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.GothamMedium
    sub.TextSize = 9
    sub.TextColor3 = ACCENT3
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Text = "cosmetics / dash / cam / fps / hp"
    sub.Parent = head

    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(22, 22)
    close.Position = UDim2.new(1, -30, 0, 9)
    close.BackgroundColor3 = ROW
    close.BorderSizePixel = 0
    close.AutoButtonColor = false
    close.Font = Enum.Font.GothamBold
    close.TextSize = 13
    close.TextColor3 = SUB
    close.Text = "x"
    close.Parent = head
    Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
    close.MouseButton1Click:Connect(function() setOpen(false) end)
    close.MouseEnter:Connect(function() tw(close, 0.14, { BackgroundColor3 = ACCENT, TextColor3 = BG }) end)
    close.MouseLeave:Connect(function() tw(close, 0.14, { BackgroundColor3 = ROW, TextColor3 = SUB }) end)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -8, 0, 24)
    bar.Position = UDim2.fromOffset(4, 42)
    bar.BackgroundTransparency = 1
    bar.Parent = shell
    local bl = Instance.new("UIListLayout", bar)
    bl.FillDirection = Enum.FillDirection.Horizontal
    bl.Padding = UDim.new(0, 3)
    bl.SortOrder = Enum.SortOrder.LayoutOrder

    for i, t in ipairs(TABS) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(66, 22)
        b.LayoutOrder = i
        b.BackgroundColor3 = ROW
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamBold
        b.TextSize = 9
        b.TextColor3 = SUB
        b.Text = t.label
        b.Parent = bar
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        S.tabBtns[t.id] = b
        b.MouseButton1Click:Connect(function() setTab(t.id) end)
        b.MouseEnter:Connect(function()
            if S.activeTab ~= t.id then tw(b, 0.14, { TextColor3 = ACCENT2, BackgroundColor3 = OFF }) end
        end)
        b.MouseLeave:Connect(function()
            if S.activeTab ~= t.id then tw(b, 0.14, { TextColor3 = SUB, BackgroundColor3 = ROW }) end
        end)

        local p = Instance.new("ScrollingFrame")
        p.Size = UDim2.new(1, -8, 1, -90)
        p.Position = UDim2.fromOffset(4, 70)
        p.BackgroundTransparency = 1
        p.BorderSizePixel = 0
        p.ScrollBarThickness = 2
        p.ScrollBarImageColor3 = ACCENT
        p.ScrollingDirection = Enum.ScrollingDirection.Y
        p.CanvasSize = UDim2.new()
        p.AutomaticCanvasSize = Enum.AutomaticSize.Y
        p.Visible = false
        p.Parent = shell
        local lay = Instance.new("UIListLayout", p)
        lay.Padding = UDim.new(0, 5)
        S.pages[t.id] = p
    end

    local foot = Instance.new("Frame")
    foot.Size = UDim2.new(1, -8, 0, 14)
    foot.Position = UDim2.new(0, 4, 1, -18)
    foot.BackgroundTransparency = 1
    foot.Parent = shell

    S.statusLabel = Instance.new("TextLabel")
    S.statusLabel.Size = UDim2.new(1, -108, 1, 0)
    S.statusLabel.Position = UDim2.fromOffset(6, 0)
    S.statusLabel.BackgroundTransparency = 1
    S.statusLabel.Font = Enum.Font.GothamBold
    S.statusLabel.TextSize = 9
    S.statusLabel.TextColor3 = ACCENT
    S.statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    S.statusLabel.TextTransparency = 1
    S.statusLabel.Parent = foot

    local hint = Instance.new("TextLabel")
    hint.Size = UDim2.fromOffset(96, 14)
    hint.Position = UDim2.new(1, -102, 0, 0)
    hint.BackgroundTransparency = 1
    hint.Font = Enum.Font.GothamBold
    hint.TextSize = 9
    hint.TextColor3 = ACCENT3
    hint.TextXAlignment = Enum.TextXAlignment.Right
    hint.Text = "Z меню · X камера · H хил"
    hint.Parent = foot

    -- ВНЕШКА
    S.panel = S.pages.look
    section("ВНЕШКА")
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

    -- НЕБО
    S.panel = S.pages.sky
    section("НЕБО")
    local skyGrid = Instance.new("Frame")
    skyGrid.Size = UDim2.new(1, -8, 0, 120)
    skyGrid.BackgroundTransparency = 1
    skyGrid.Parent = S.panel
    local sgl = Instance.new("UIGridLayout", skyGrid)
    sgl.CellSize = UDim2.new(0.5, -4, 0, 26)
    sgl.CellPadding = UDim2.fromOffset(4, 4)
    for _, pr in ipairs({
        { "off", "Выкл" }, { "night", "Ночь" }, { "space", "Космос" },
        { "sunset", "Закат" }, { "void", "Пустота" }, { "inferno", "Инферно" }, { "ice", "Лёд" },
    }) do
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = ROW
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamBold
        b.TextSize = 10
        b.TextColor3 = TEXT
        b.Text = pr[2]
        b.Parent = skyGrid
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(function()
            applySky(pr[1])
            status("небо: " .. pr[2])
        end)
        b.MouseEnter:Connect(function() tw(b, 0.14, { BackgroundColor3 = OFF, TextColor3 = ACCENT2 }) end)
        b.MouseLeave:Connect(function() tw(b, 0.14, { BackgroundColor3 = ROW, TextColor3 = TEXT }) end)
    end

    -- ДВИЖЕНИЕ
    S.panel = S.pages.move
    section("РЫВОК ВПЕРЁД")
    S.setDash = row("Дэш", S.dashOn, function(v)
        S.dashOn = v
        if not v then endDash() end
        bindDash()
        status(v and "дэш вкл" or "дэш выкл")
    end)
    slider("Дистанция", 4, 30, S.dashDist, function(v) S.dashDist = v end, 1)
    slider("Пик скорости", 20, 70, S.dashPeak, function(v) S.dashPeak = v end, 1)
    slider("Плавность", 0.5, 2, S.dashSmooth, function(v) S.dashSmooth = v end, 0.05, function(v) return string.format("%.2f", v) end)
    slider("Перезарядка", 0.2, 2, S.dashCool, function(v) S.dashCool = v end, 0.05, function(v) return string.format("%.2f", v) end)
    S.setDashSafe = row("Мягкий режим", S.dashSafe, function(v)
        S.dashSafe = v
        status(v and "мягкий режим вкл" or "мягкий режим выкл")
    end, 26)
    local keyBtn = button("Клавиша дэша: " .. S.dashKey.Name, function()
        keyBtn.Text = "нажми клавишу..."
        captureKey(function(k)
            S.dashKey = k
            keyBtn.Text = "Клавиша дэша: " .. k.Name
            bindDash()
            status("дэш на " .. k.Name)
        end)
    end)

    section("ЛЕЧЕНИЕ")
    S.setHeal = row("Адреналин (лечение)", S.healOn, function(v)
        S.healOn = v
        bindHeal()
        status(v and "лечение по бинду вкл" or "лечение по бинду выкл")
    end)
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

    section("ДИАГНОСТИКА")
    button("Проверка дэша", function() diagnose() end, true)

    -- КАМЕРА
    S.panel = S.pages.cam
    section("КАМЕРА")
    slider("FOV", 40, 120, S.fovTarget, function(v) S.fovTarget = v applyFov() end, 1)
    section("ТРЕТЬЕ ЛИЦО")
    S.setThird = row("Третье лицо (X)", S.third, function(v)
        applyThird(v)
        status(v and "камера: третье лицо" or "камера: обычная")
    end)

    -- FPS
    S.panel = S.pages.fps
    section("FPS BOOST")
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
    section("ЗДОРОВЬЕ")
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

    section("СБРОС")
    button("Убрать всё", function()
        CONFIG.headless, CONFIG.korblox, CONFIG.force = false, false, false
        S.dashOn, S.protect, S.holdHp, S.healOn = false, false, false, false
        if S.setHeadless then S.setHeadless(false) end
        if S.setKor then S.setKor(false) end
        if S.setForce then S.setForce(false) end
        if S.setDash then S.setDash(false) end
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
        pcall(applySky, "off")
        S.fovTarget = 70
        pcall(applyFov)
        status("всё выключено", OKC)
    end, true)

    setTab("look")

    local drag, ds, sp
    head.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, ds, sp = true, i.Position, shell.Position
        end
    end)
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
        pcall(function() CAS:UnbindAction("SVDThird") end)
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

pcall(function()
    CAS:BindActionAtPriority("SVDMenu", function(_, state, input)
        if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
        if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        if input.KeyCode == Enum.KeyCode.Z then
            setOpen()
            return Enum.ContextActionResult.Sink
        end
        return Enum.ContextActionResult.Pass
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Z)
end)

pcall(function()
    CAS:BindActionAtPriority("SVDThird", function(_, state, input)
        if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
        if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        if input.KeyCode == Enum.KeyCode.X then
            if S.setThird then S.setThird(not S.third) else applyThird(not S.third) end
            return Enum.ContextActionResult.Sink
        end
        return Enum.ContextActionResult.Pass
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.X)
end)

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
