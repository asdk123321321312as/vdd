local VERSION = "3.2.0"

--===================== фатал =====================
local function showFatal(msg)
    pcall(function() warn("[Sleep] " .. tostring(msg)) end)
    pcall(function()
        local plr = game:GetService("Players").LocalPlayer
        local parent = (gethui and gethui()) or (plr and plr:FindFirstChild("PlayerGui")) or game:GetService("CoreGui")
        local old = parent:FindFirstChild("SleepFatal")
        if old then old:Destroy() end
        local g = Instance.new("ScreenGui")
        g.Name, g.ResetOnSpawn, g.DisplayOrder = "SleepFatal", false, 1000000
        local f = Instance.new("Frame")
        f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel = UDim2.new(0, 540, 0, 200), UDim2.fromOffset(20, 20), Color3.fromRGB(10, 16, 26), 0
        f.Parent = g
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
        local t = Instance.new("TextLabel")
        t.Size, t.Position, t.BackgroundTransparency = UDim2.new(1, -16, 1, -16), UDim2.fromOffset(8, 8), 1
        t.Font, t.TextSize, t.TextWrapped, t.TextXAlignment, t.TextYAlignment = Enum.Font.Code, 11, true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
        t.TextColor3 = Color3.fromRGB(170, 215, 255)
        t.Text = "SLEEPSCRIPT ERROR\n\n" .. tostring(msg)
        t.Parent = f
        local b = Instance.new("TextButton")
        b.Size, b.Position, b.BackgroundColor3, b.TextColor3 = UDim2.fromOffset(70, 20), UDim2.new(1, -78, 1, -26), Color3.fromRGB(28, 52, 84), Color3.fromRGB(220, 240, 255)
        b.Font, b.TextSize, b.Text = Enum.Font.GothamBold, 10, "закрыть"
        b.Parent = f
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(function() g:Destroy() end)
        g.Parent = parent
    end)
end

local okTop, errTop = xpcall(function()

--===================== env =====================
local genvFn = (type(getgenv) == "function" and getgenv) or function() return _G end
local ENV = genvFn()
if type(ENV) ~= "table" then ENV = _G end
local ref = (type(cloneref) == "function" and cloneref) or function(s) return s end

if ENV.SleepVD then pcall(function() ENV.SleepVD:Destroy() end) end
if ENV.SleepConns then for _, c in ipairs(ENV.SleepConns) do pcall(function() c:Disconnect() end) end end
ENV.SleepConns = {}

local Players = ref(game:GetService("Players"))
local UIS = ref(game:GetService("UserInputService"))
local TweenS = ref(game:GetService("TweenService"))
local Lighting = ref(game:GetService("Lighting"))
local RunS = ref(game:GetService("RunService"))
local CAS = ref(game:GetService("ContextActionService"))
local Stats = ref(game:GetService("Stats"))
local RS = ref(game:GetService("ReplicatedStorage"))
local VIM = ref(game:GetService("VirtualInputManager"))
local WS = ref(workspace)
local LP = Players.LocalPlayer
local t0 = 0
while not LP and t0 < 20 do task.wait(0.1) t0 = t0 + 0.1 LP = Players.LocalPlayer end
if not LP then error("LocalPlayer не найден") end
if setthreadidentity then pcall(setthreadidentity, 7) end

local function track(c) table.insert(ENV.SleepConns, c) return c end
local function stealthGui(g)
    local h = nil
    if gethui then pcall(function() h = gethui() end) end
    local prot = protectgui or protect_gui or (syn and syn.protect_gui)
    if prot then pcall(prot, g) end
    if h and pcall(function() g.Parent = h end) then return true end
    return pcall(function() g.Parent = game:GetService("CoreGui") end)
end

--===================== палитра =====================
local ACCENT = Color3.fromRGB(56, 160, 255)
local ACCENT2 = Color3.fromRGB(178, 224, 255)
local WHITE = Color3.fromRGB(245, 250, 255)
local BG = Color3.fromRGB(8, 10, 16)
local BG2 = Color3.fromRGB(13, 18, 28)
local ROW = Color3.fromRGB(21, 27, 38)
local OFF = Color3.fromRGB(47, 57, 74)
local STROKE = Color3.fromRGB(50, 68, 96)
local TEXT = Color3.fromRGB(238, 246, 255)
local SUB = Color3.fromRGB(138, 158, 184)
local OKC = Color3.fromRGB(128, 226, 176)
local WARN = Color3.fromRGB(240, 202, 96)
local BAD = Color3.fromRGB(236, 104, 116)

local CYCLE = {
    Color3.fromRGB(90, 170, 255), Color3.fromRGB(150, 225, 255), Color3.fromRGB(255, 120, 170),
    Color3.fromRGB(255, 96, 96), Color3.fromRGB(120, 240, 160), Color3.fromRGB(255, 214, 96),
    Color3.fromRGB(255, 255, 255),
}

local CONFIG = { korbloxRight = false, headless = false, force = true, turnFix = true }

local S = {
    gui = nil, shell = nil, shellScale = nil, open = false, pages = {}, tabBtns = {}, activeTab = nil,
    panel = nil, categoryLabel = nil, statusLabel = nil, statusToken = 0,

    hidingNow = false, origT = "SleepOrigT", partsFolder = nil, touchAttr = "SleepOrigTouch",

    baseSpeed = nil, gameSpeed = nil, lastWrite = nil, lowSince = nil, holdUntil = nil,
    turnWrite = false, yawPrev = nil, yawRate = 0,

    dashOn = false, dashKey = Enum.KeyCode.Q, dashDist = 12, dashCool = 0.6, dashCd = 0,
    dashActive = false, dashT = 0, dashDur = 0.14, dashSpeed = 0, dashLeft = 0, dashDir = nil,
    dashCapturing = false,

    lastHp = nil,

    espOn = false, espCat = { player = true, killer = true, pallet = true, window = true },
    espColor = { player = CYCLE[1], killer = CYCLE[4], pallet = CYCLE[6], window = CYCLE[2] },
    espFill = 0.45, espOutline = true, espMap = { player = {}, killer = {}, pallet = {}, window = {} },
    espCount = {}, espLast = 0, espQueue = {}, espScanning = false, espFolder = nil, espKillerAt = 0,

    skyMode = "off", skyStars = 0, skyFog = 600, skyFogStart = 0, skyClock = 1, skyTint = Color3.fromRGB(0, 0, 0),
    skyAmbient = Color3.fromRGB(0, 0, 0), skyOutdoor = Color3.fromRGB(0, 0, 0), skyBrightness = 1,
    skySaved = nil, ourSky = nil, fbOn = false, fbSaved = nil,

    boost = false, shadowsOff = false, fxOff = false, partsOff = false, texOff = false, cap = 240, capOn = false,
    orig = {}, killedFx = {}, killedParts = {}, killedShadow = {}, killedTex = {},
    matSaved = setmetatable({}, { __mode = "k" }),

    parryOn = false, parryHeld = false, parryInZone = false, parryKey = Enum.KeyCode.E,
    parryRange = 14, parryDelay = 0.02, parryCool = 0.1, parryCd = 0, parrySpam = false,
    parryAggro = true, parryLmb = false, parryRing = true, parryCapturing = false,
    ringAt = 0, ringY = nil,

    windOn = true, windSound = true, windRange = 30, windScreen = nil, windDist = nil,
    windUntil = 0, beepAt = 0,

    healBusy = false, autoHeal = false,

    hudOn = false, hudFrame = nil, hudFps = nil, hudPing = nil, hudPos = nil,
    protectParts = false, godHealth = false, healthGuard = false,

    msCells = {}, msGen = false, msOver = nil, msFlags = 0, msInfo = nil, msBoard = nil,

    fovOffset = 0, fovBase = nil, fovWritten = nil,

    scanCache = {}, scanAt = 0, tmpList = {}, tmpSeen = {},
    enfAcc = 0, enfList = nil, enfAt = 0, bound = false, cfg = nil,
    killerCache = nil, killerAt = 0,
    remCache = {}, remAt = 0, guiCache = {}, guiAt = 0,
}
S.watched = setmetatable({}, { __mode = "k" })
S.hooked = setmetatable({}, { __mode = "k" })
S.charMode = setmetatable({}, { __mode = "k" })
S.cmTries = setmetatable({}, { __mode = "k" })
S.savedCharMesh = setmetatable({}, { __mode = "k" })

--===================== общие хелперы =====================
local function tween(o, props, t, style, dir)
    TweenS:Create(o, TweenInfo.new(t or 0.16, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out), props):Play()
end
local function status(text, color)
    if not S.statusLabel then return end
    S.statusToken = S.statusToken + 1
    local token = S.statusToken
    S.statusLabel.Text = text
    S.statusLabel.TextColor3 = color or ACCENT2
    tween(S.statusLabel, { TextTransparency = 0 }, 0.1)
    task.delay(1.8, function() if S.statusToken == token then tween(S.statusLabel, { TextTransparency = 1 }, 0.4) end end)
end
local doParry = function() end
local doHeal = function() end

local function hasKey(n, keys)
    if not n or not keys then return false end
    n = n:lower()
    for i = 1, #keys do if n:find(keys[i], 1, true) then return true end end
    return false
end

local HAZ = { "kill", "damage", "dmg", "hurt", "lava", "spike", "saw", "trap", "hazard", "death", "die",
    "void", "poison", "acid", "burn", "crush", "checkpoint", "respawn", "reset", "teleport", "killbrick" }

local TABS = {
    { id = "look", label = "Внеш" }, { id = "esp", label = "ESP" }, { id = "move", label = "Движ" },
    { id = "fov", label = "FOV" }, { id = "sky", label = "Небо" }, { id = "fps", label = "FPS" },
    { id = "parry", label = "Парри" }, { id = "mines", label = "Сапёр" }, { id = "misc", label = "Проч" },
}

--===================== сохранение =====================
local CFG_DIR, CFG_FILE = "SleepVD", "SleepVD/config.json"
local function canFs() return type(writefile) == "function" and type(readfile) == "function" end
local function saveNow()
    if not canFs() then return false end
    local c = {
        headless = CONFIG.headless, korblox = CONFIG.korbloxRight, force = CONFIG.force, turnFix = CONFIG.turnFix,
        dashOn = S.dashOn, dashKey = S.dashKey.Name, dashDist = S.dashDist, dashCool = S.dashCool,
        espOn = S.espOn, espFill = S.espFill, espOutline = S.espOutline,
        sky = S.skyMode, skyFog = S.skyFog, skyFogStart = S.skyFogStart, skyBrightness = S.skyBrightness,
        skyClock = S.skyClock, skyAmbR = S.skyAmbient.R * 255, skyTintR = S.skyTint.R * 255,
        skyTintG = S.skyTint.G * 255, skyTintB = S.skyTint.B * 255,
        boost = S.boost, shadowsOff = S.shadowsOff, fxOff = S.fxOff,
        partsOff = S.partsOff, texOff = S.texOff, cap = S.cap, fov = S.fovOffset,
        hudOn = S.hudOn, hudX = S.hudPos and S.hudPos.X or nil, hudY = S.hudPos and S.hudPos.Y or nil,
        protect = S.protectParts, godHealth = S.godHealth, fb = S.fbOn,
        parryOn = S.parryOn, parryAggro = S.parryAggro, parrySpam = S.parrySpam, parryLmb = S.parryLmb,
        parryKey = S.parryKey.Name, parryRing = S.parryRing,
        parryRange = S.parryRange, parryDelay = S.parryDelay, parryCool = S.parryCool,
        windOn = S.windOn, windSound = S.windSound, windRange = S.windRange,
        autoHeal = S.autoHeal,
    }
    local ok, data = pcall(function() return game:GetService("HttpService"):JSONEncode(c) end)
    if not ok or not data then return false end
    return pcall(function()
        if isfolder and makefolder and not isfolder(CFG_DIR) then makefolder(CFG_DIR) end
        writefile(CFG_FILE, data)
    end)
end
if canFs() then
    local ok, raw = pcall(readfile, CFG_FILE)
    if ok and type(raw) == "string" and raw ~= "" then
        local ok2, t = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if ok2 and type(t) == "table" then S.cfg = t end
    end
end

--===================== поиск целей =====================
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
    if os.clock() - S.scanAt > 0.6 then refreshScan() end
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
    if os.clock() - S.scanAt > 0.6 then refreshScan() end
    for _, m in ipairs(S.scanCache) do if m.Parent and m:FindFirstChild("Head") then return m end end
    return nil
end

--===================== свойства / голова =====================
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
        local o = inst:GetAttribute(S.origT)
        if o == nil then o = 0 end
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
local function headAccessories(char, parts)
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
        hookPart(p)
        if not (on and p:GetAttribute(S.origT) ~= nil and p.Transparency == 1) then setHidden(p, on) end
        for _, d in ipairs(p:GetDescendants()) do
            if d:IsA("Decal") and d.Transparency ~= 1 then setHidden(d, on) end
        end
    end
    for _, acc in ipairs(headAccessories(char, parts)) do
        for _, d in ipairs(acc:GetDescendants()) do
            if d:IsA("BasePart") then
                hookPart(d)
                if not (on and d:GetAttribute(S.origT) ~= nil and d.Transparency == 1) then setHidden(d, on) end
            elseif d:IsA("Decal") and d.Transparency ~= 1 then
                setHidden(d, on)
            end
        end
    end
end

--===================== папка частей =====================
local function getFolder()
    if S.partsFolder and S.partsFolder.Parent then return S.partsFolder end
    local f = WS:FindFirstChild("SleepParts")
    if not f or not f:IsA("Folder") then
        f = Instance.new("Folder") f.Name = "SleepParts" f.Archivable = true f.Parent = WS
    end
    S.partsFolder = f
    return f
end

--===================== коробокс =====================
local LEG_R_MESH, LEG_R_TEX = 101851696, 101851254
local function findRightLeg(char)
    local upper = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg") or char:FindFirstChild("RightLeg")
    local lower = char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Lower Leg")
    local foot = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Foot")
    return upper, lower, foot
end
local function findKorbloxPart(char)
    if not S.partsFolder or not S.partsFolder.Parent then return nil end
    for _, p in ipairs(S.partsFolder:GetChildren()) do
        if p:IsA("BasePart") and p.Name == "SleepKorbloxLegR" then
            local w = p:FindFirstChildWhichIsA("WeldConstraint")
            if w and w.Part1 and w.Part1:IsDescendantOf(char) then return p end
        end
    end
end
local function korbloxOk(char)
    if not char then return false end
    if char:FindFirstChild("SleepKorbloxR") then return true end
    return findKorbloxPart(char) ~= nil
end
local function clearKorblox(char)
    if not char then return end
    local cm = char:FindFirstChild("SleepKorbloxR")
    if cm then pcall(function() cm:Destroy() end) end
    local p = findKorbloxPart(char)
    if p then pcall(function() p:Destroy() end) end
    local upper, lower, foot = findRightLeg(char)
    setHidden(upper, false) setHidden(lower, false) setHidden(foot, false)
    local saved = S.savedCharMesh[char]
    if saved then
        S.savedCharMesh[char] = nil
        local m = Instance.new("CharacterMesh")
        m.Name, m.BodyPart, m.MeshId, m.OverlayTextureId = "SleepKorbloxRestore", Enum.BodyPart.RightLeg, saved.mesh, saved.tex
        m.Parent = char
    end
    S.charMode[char], S.cmTries[char] = nil, nil
end
local function buildKorbloxLeg(char, upper, lower, foot)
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
    part.Name = "SleepKorbloxLegR"
    local sm = Instance.new("SpecialMesh", part)
    sm.MeshType, sm.MeshId, sm.TextureId = Enum.MeshType.FileMesh, LEG_R_MESH, LEG_R_TEX
    part.Size = Vector3.new(w, len, w)
    part.CFrame = CFrame.lookAt(mid, mid + upper.CFrame.RightVector, up)
    part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false, true
    pcall(function() part.Massless = true end)
    part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    part.Parent = getFolder()
    local weld = Instance.new("WeldConstraint") weld.Part0 = part weld.Part1 = upper weld.Parent = part
    setHidden(upper, true) setHidden(lower, true) setHidden(foot, true)
end
local function applyKorbloxRight(char, on)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if not on then clearKorblox(char) return end
    if korbloxOk(char) then return end
    local mode = S.charMode[char]
    if hum.RigType == Enum.HumanoidRigType.R6 and mode ~= "weld" then
        S.cmTries[char] = (S.cmTries[char] or 0) + 1
        if S.cmTries[char] > 5 then S.charMode[char] = "weld"
        else
            for _, d in ipairs(char:GetChildren()) do
                if d:IsA("CharacterMesh") and d.BodyPart == Enum.BodyPart.RightLeg and not d.Name:match("^SleepKorblox") then
                    S.savedCharMesh[char] = { mesh = d.MeshId, tex = d.OverlayTextureId }
                    pcall(function() d:Destroy() end)
                    break
                end
            end
            local m = Instance.new("CharacterMesh")
            m.Name, m.BodyPart, m.MeshId, m.OverlayTextureId = "SleepKorbloxR", Enum.BodyPart.RightLeg, LEG_R_MESH, LEG_R_TEX
            m.Parent = char
            return
        end
    end
    local upper, lower, foot = findRightLeg(char)
    if upper then buildKorbloxLeg(char, upper, lower, foot) end
end
local function cleanupParts(list)
    if not S.partsFolder or not S.partsFolder.Parent then return end
    for _, p in ipairs(S.partsFolder:GetChildren()) do
        local alive = false
        local function check(w)
            if not w then return end
            for i = 1, #list do
                local c = list[i]
                if (w.Part0 and w.Part0:IsDescendantOf(c)) or (w.Part1 and w.Part1:IsDescendantOf(c)) then alive = true return end
            end
        end
        if p:IsA("BasePart") then check(p:FindFirstChildWhichIsA("WeldConstraint")) end
        if not alive then
            for _, d in ipairs(p:GetDescendants()) do
                if d:IsA("WeldConstraint") then check(d) end
                if alive then break end
            end
        end
        if not alive then pcall(function() p:Destroy() end) end
    end
end

--===================== движение =====================
local function speedHum()
    local c = LP.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or not hum.RootPart then return nil end
    return hum, hum.RootPart
end

local function tickYaw(dt)
    local cam = WS.CurrentCamera
    if not cam then S.yawRate = 0 return end
    local l = cam.CFrame.LookVector
    local y = math.atan2(l.X, l.Z)
    local prev = S.yawPrev
    S.yawPrev = y
    if not prev then return end
    local d = y - prev
    if d > math.pi then d = d - 2 * math.pi elseif d < -math.pi then d = d + 2 * math.pi end
    local r = math.abs(d) / math.max(dt, 1e-4)
    S.yawRate = S.yawRate + (r - S.yawRate) * 0.5
end

local function watchSpeed(hum)
    if not hum then return end
    S.gameSpeed, S.lastWrite = hum.WalkSpeed, nil
    S.lowSince = nil
end

local function setTurnFix(on)
    CONFIG.turnFix = on
    local hum = speedHum()
    if on then
        if hum then
            S.baseSpeed, S.gameSpeed = hum.WalkSpeed, hum.WalkSpeed
            S.lowSince, S.lastWrite = nil, nil
        end
    else
        if hum and S.baseSpeed then pcall(function() hum.WalkSpeed = S.baseSpeed end) end
        S.baseSpeed, S.gameSpeed, S.lastWrite = nil, nil, nil
    end
end

local function moveStep(dt)
    local hum, root = speedHum()
    if not hum then return end
    if not hum.AutoRotate then pcall(function() hum.AutoRotate = true end) end
    if not CONFIG.turnFix then return end
    tickYaw(dt)

    local cur = hum.WalkSpeed
    -- всё, что записано не нами, считаем намерением игры
    if S.lastWrite == nil or math.abs(cur - S.lastWrite) > 0.02 then
        S.gameSpeed = cur
        S.lastWrite = nil
    end
    local g = S.gameSpeed or cur
    if S.baseSpeed == nil then S.baseSpeed = g end

    local moving = hum.MoveDirection.Magnitude > 0.1
    local turning = S.yawRate > 0.45 and moving
    -- реальный стоп/рывок вниз: палета, ваулт, конец перка
    local realDrop = g <= 1 or (g < S.baseSpeed * 0.4 and S.baseSpeed - g > 6)

    if g > S.baseSpeed + 0.2 then
        S.baseSpeed = g
        S.lowSince = nil
    elseif g < S.baseSpeed - 0.2 then
        S.lowSince = S.lowSince or os.clock()
        if realDrop or not turning then
            S.baseSpeed = g
            S.lowSince = nil
        end
    else
        S.lowSince = nil
    end

    local bs = S.baseSpeed or g
    if bs < 0 then bs = 0 end
    if math.abs(cur - bs) > 0.05 then
        S.turnWrite = true
        pcall(function() hum.WalkSpeed = bs end)
        S.turnWrite = false
        S.lastWrite = bs
    end
end
if not pcall(function() RunS:BindToRenderStep("SleepMove", Enum.RenderPriority.Last.Value - 3, moveStep) end) then
    track(RunS.RenderStepped:Connect(moveStep))
end

--===================== дэш =====================
local function dashDir()
    local cam = WS.CurrentCamera
    if not cam then return nil end
    local l = cam.CFrame.LookVector
    local flat = Vector3.new(l.X, 0, l.Z)
    if flat.Magnitude < 0.05 then return nil end
    return flat.Unit
end
local function dashStep(dt)
    if not S.dashActive then return end
    local hum, root = speedHum()
    if not hum or not root then S.dashActive = false return end
    if S.dashT >= S.dashDur or S.dashLeft <= 0 then
        S.dashActive = false
        local v = root.AssemblyLinearVelocity
        local keep = math.max(S.baseSpeed or hum.WalkSpeed, 8)
        local d = S.dashDir or Vector3.zero
        pcall(function() root.AssemblyLinearVelocity = Vector3.new(d.X * keep, v.Y, d.Z * keep) end)
        return
    end
    S.dashT = S.dashT + dt
    local step = math.min(S.dashLeft, S.dashSpeed * dt)
    S.dashLeft = S.dashLeft - step
    pcall(function()
        root.CFrame = CFrame.new(root.Position + S.dashDir * step) * (root.CFrame - root.CFrame.Position)
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
    end)
end
if not pcall(function() RunS:BindToRenderStep("SleepDash", Enum.RenderPriority.Last.Value - 2, dashStep) end) then
    track(RunS.RenderStepped:Connect(dashStep))
end
local function doDash()
    if not S.dashOn or S.dashActive or S.dashCapturing or os.clock() < S.dashCd then return end
    local hum, root = speedHum()
    if not hum or not root then return end
    local dir = dashDir()
    if not dir then return end
    local dist = S.dashDist
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LP.Character }
    local hit = WS:Raycast(root.Position, dir * (dist + 1.2), params)
    if hit then dist = math.clamp((hit.Position - root.Position).Magnitude - 0.7, 2, dist) end
    if dist < 1 then return end
    S.dashActive, S.dashT, S.dashLeft, S.dashDir = true, 0, dist, dir
    S.dashDur = math.clamp(dist / 95, 0.08, 0.2)
    S.dashSpeed = dist / S.dashDur
    S.dashCd = os.clock() + S.dashCool
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
end
local function bindDash()
    pcall(function() CAS:UnbindAction("SleepDash") end)
    if not S.dashOn then return end
    pcall(function()
        CAS:BindActionAtPriority("SleepDash", function(_, state, input)
            if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
            if S.dashCapturing or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            if input and input.KeyCode ~= S.dashKey then return Enum.ContextActionResult.Pass end
            doDash()
            return Enum.ContextActionResult.Pass
        end, false, Enum.ContextActionPriority.High.Value, S.dashKey)
    end)
end
local function captureKey(cb, flagName)
    if S[flagName] then return end
    S[flagName] = true
    local conn
    local function stop() S[flagName] = false if conn then pcall(function() conn:Disconnect() end) end end
    conn = UIS.InputBegan:Connect(function(input)
        if not S[flagName] or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Enum.KeyCode.Unknown then return end
        stop()
        if input.KeyCode == Enum.KeyCode.Escape then return end
        cb(input.KeyCode)
    end)
    task.delay(6, function() if S[flagName] then stop() end end)
end

--===================== защита =====================
local function isHazName(n)
    n = n:lower()
    for i = 1, #HAZ do if n:find(HAZ[i], 1, true) then return true end end
    return false
end
local function protectPart(d, on)
    if not d:IsA("BasePart") then return end
    local c = LP.Character
    if c and d:IsDescendantOf(c) then return end
    if on then
        if not isHazName(d.Name) then return end
        if d:GetAttribute(S.touchAttr) == nil then pcall(function() d:SetAttribute(S.touchAttr, d.CanTouch) end) end
        if d.CanTouch then pcall(function() d.CanTouch = false end) end
    else
        local o = d:GetAttribute(S.touchAttr)
        if o ~= nil then pcall(function() d.CanTouch = o end) pcall(function() d:SetAttribute(S.touchAttr, nil) end) end
    end
end
local function protectSweep(on)
    task.spawn(function()
        local list = WS:GetDescendants()
        for i = 1, #list do
            if S.protectParts ~= on then return end
            local d = list[i]
            if d:IsA("BasePart") and (on and isHazName(d.Name) or (not on and d:GetAttribute(S.touchAttr) ~= nil)) then
                pcall(protectPart, d, on)
            end
            if i % 700 == 0 then task.wait() end
        end
    end)
end
local function setProtect(on)
    S.protectParts = on
    protectSweep(on)
end
task.spawn(function()
    while true do
        task.wait(14)
        if S.protectParts then protectSweep(true) end
    end
end)
track(WS.DescendantAdded:Connect(function(d)
    if S.protectParts and d:IsA("BasePart") then pcall(protectPart, d, true) end
end))

--===================== fov =====================
local function fovStep()
    if S.fovOffset == 0 and S.fovWritten == nil then return end
    local cam = WS.CurrentCamera
    if not cam then return end
    local cur = cam.FieldOfView
    if S.fovWritten and math.abs(cur - S.fovWritten) > 0.08 then S.fovBase = cur end
    if not S.fovBase then S.fovBase = cur end
    local want = math.clamp(S.fovBase + S.fovOffset, 20, 140)
    if math.abs(cur - want) > 0.05 then pcall(function() cam.FieldOfView = want end) end
    S.fovWritten = want
end
if not pcall(function() RunS:BindToRenderStep("SleepFov", Enum.RenderPriority.Camera.Value + 2, fovStep) end) then
    track(RunS.RenderStepped:Connect(fovStep))
end

--===================== небо / свет =====================
local NIGHT = { Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296", Ft = "rbxassetid://159454293",
    Lf = "rbxassetid://159454290", Rt = "rbxassetid://159454287", Up = "rbxassetid://159454284" }
local CLASSIC = { Bk = "rbxasset://textures/sky/sky512_bk.tex", Dn = "rbxasset://textures/sky/sky512_dn.tex",
    Ft = "rbxasset://textures/sky/sky512_ft.tex", Lf = "rbxasset://textures/sky/sky512_lf.tex",
    Rt = "rbxasset://textures/sky/sky512_rt.tex", Up = "rbxasset://textures/sky/sky512_up.tex" }
local PRESETS = {
    night = { set = NIGHT, clock = 1, stars = 800, fog = 700, tint = Color3.fromRGB(0, 0, 0), ambient = Color3.fromRGB(12, 12, 20), outdoor = Color3.fromRGB(20, 20, 32), brightness = 1.0 },
    space = { set = NIGHT, clock = 0, stars = 3000, fog = 6000, tint = Color3.fromRGB(0, 0, 0), ambient = Color3.fromRGB(0, 0, 0), outdoor = Color3.fromRGB(10, 10, 18), brightness = 0.4 },
    sunset = { set = NIGHT, clock = 18.2, stars = 150, fog = 1500, tint = Color3.fromRGB(60, 30, 24), ambient = Color3.fromRGB(42, 22, 26), outdoor = Color3.fromRGB(84, 46, 40), brightness = 1.2 },
    classic = { set = CLASSIC, clock = 14, stars = 0, fog = 6000, tint = Color3.fromRGB(140, 170, 200), brightness = 2.0 },
    overcast = { set = CLASSIC, clock = 13, stars = 0, fog = 800, tint = Color3.fromRGB(118, 122, 130), ambient = Color3.fromRGB(70, 72, 78), outdoor = Color3.fromRGB(92, 94, 100), brightness = 1.4 },
    dusk = { set = CLASSIC, clock = 17.6, stars = 60, fog = 1800, tint = Color3.fromRGB(70, 55, 80), ambient = Color3.fromRGB(45, 38, 55), outdoor = Color3.fromRGB(70, 55, 80), brightness = 1.1 },
    void = { set = nil, clock = 1, stars = 0, fog = 600, tint = Color3.fromRGB(0, 0, 0), ambient = Color3.fromRGB(0, 0, 0), outdoor = Color3.fromRGB(0, 0, 0), brightness = 0.6 },
    inferno = { set = nil, clock = 17, stars = 0, fog = 420, tint = Color3.fromRGB(72, 14, 8), ambient = Color3.fromRGB(44, 12, 8), outdoor = Color3.fromRGB(62, 20, 12), brightness = 1.2 },
    ice = { set = nil, clock = 10, stars = 0, fog = 520, tint = Color3.fromRGB(150, 180, 205), ambient = Color3.fromRGB(32, 42, 52), outdoor = Color3.fromRGB(46, 62, 78), brightness = 1.4 },
    matrix = { set = nil, clock = 2, stars = 0, fog = 460, tint = Color3.fromRGB(6, 42, 12), ambient = Color3.fromRGB(4, 18, 6), outdoor = Color3.fromRGB(8, 30, 10), brightness = 0.9 },
    blood = { set = nil, clock = 0, stars = 0, fog = 340, tint = Color3.fromRGB(58, 6, 6), ambient = Color3.fromRGB(30, 4, 4), outdoor = Color3.fromRGB(44, 8, 8), brightness = 0.8 },
}
local function saveLighting()
    if S.skySaved then return end
    S.skySaved = { sky = Lighting:FindFirstChildOfClass("Sky"), ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient,
        brightness = Lighting.Brightness, fogColor = Lighting.FogColor, fogStart = Lighting.FogStart,
        fogEnd = Lighting.FogEnd, clock = Lighting.ClockTime }
end
local function restoreLighting()
    if S.ourSky then pcall(function() S.ourSky:Destroy() end) S.ourSky = nil end
    if not S.skySaved then return end
    local s = S.skySaved
    S.skySaved = nil
    if s.sky and s.sky.Parent == nil then pcall(function() s.sky.Parent = Lighting end) end
    pcall(function()
        Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = s.ambient, s.outdoor, s.brightness
        Lighting.FogColor, Lighting.FogStart, Lighting.FogEnd, Lighting.ClockTime = s.fogColor, s.fogStart, s.fogEnd, s.clock
    end)
end
local function pushLive()
    pcall(function()
        Lighting.FogStart = S.skyFogStart
        Lighting.FogEnd = S.skyFog
        Lighting.FogColor = S.skyTint
        Lighting.Brightness = S.skyBrightness
        Lighting.Ambient = S.skyAmbient
        Lighting.OutdoorAmbient = S.skyOutdoor
        Lighting.ClockTime = S.skyClock
    end)
end
local function liveEdit()
    if S.skyMode == "off" then saveLighting() end
    pushLive()
end
local function pushSky()
    if not PRESETS[S.skyMode] then return end
    if S.ourSky then
        S.ourSky.Parent = Lighting
        S.ourSky.StarCount = S.skyStars
    end
    pushLive()
end
local function applySky(mode)
    local p = PRESETS[mode]
    S.skyMode = mode
    if not p then restoreLighting() return end
    saveLighting()
    if S.ourSky then pcall(function() S.ourSky:Destroy() end) S.ourSky = nil end
    local gs = Lighting:FindFirstChildOfClass("Sky")
    if gs and gs ~= S.skySaved.sky then pcall(function() gs.Parent = nil end) end
    if S.skySaved.sky then pcall(function() S.skySaved.sky.Parent = nil end) end
    S.skyStars, S.skyFog, S.skyFogStart, S.skyClock, S.skyTint = p.stars, p.fog, 0, p.clock, p.tint
    S.skyAmbient, S.skyOutdoor = p.ambient or S.skySaved.ambient, p.outdoor or S.skySaved.outdoor
    S.skyBrightness = p.brightness or S.skySaved.brightness
    if p.set then
        S.ourSky = Instance.new("Sky")
        S.ourSky.SkyboxBk, S.ourSky.SkyboxDn, S.ourSky.SkyboxFt = p.set.Bk, p.set.Dn, p.set.Ft
        S.ourSky.SkyboxLf, S.ourSky.SkyboxRt, S.ourSky.SkyboxUp = p.set.Lf, p.set.Rt, p.set.Up
        S.ourSky.StarCount = S.skyStars
        S.ourSky.CelestialBodiesShown = true
        S.ourSky.SunAngularSize, S.ourSky.MoonAngularSize = 11, 14
        S.ourSky.Parent = Lighting
    end
    pushSky()
end
track(Lighting.ChildAdded:Connect(function(d)
    if S.skyMode ~= "off" and d:IsA("Sky") and d ~= S.ourSky then
        task.defer(function() if S.skyMode ~= "off" and d.Parent then pcall(function() d.Parent = nil end) end end)
    end
end))
local function setFullbright(on)
    S.fbOn = on
    if on then
        saveLighting()
        S.fbSaved = { amb = Lighting.Ambient, out = Lighting.OutdoorAmbient, br = Lighting.Brightness,
            shadows = Lighting.GlobalShadows, fogE = Lighting.FogEnd, clock = Lighting.ClockTime }
        Lighting.Ambient = Color3.fromRGB(190, 190, 190)
        Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
        Lighting.Brightness = 3
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e5
        local at = Lighting:FindFirstChildOfClass("Atmosphere")
        if at then at.Density = 0 at.Haze = 0 end
    else
        local s = S.fbSaved
        S.fbSaved = nil
        if s then
            pcall(function()
                Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = s.amb, s.out, s.br
                Lighting.GlobalShadows, Lighting.FogEnd, Lighting.ClockTime = s.shadows, s.fogE, s.clock
            end)
        end
    end
end

--===================== fps =====================
local function isEmitter(d)
    return d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
end
local function capture()
    if S.orig.done then return end
    S.orig.done = true
    pcall(function() S.orig.quality = settings().Rendering.QualityLevel end)
    pcall(function() S.orig.mesh = settings().Rendering.MeshPartDetailLevel end)
    S.orig.shadows, S.orig.diffuse, S.orig.spec = Lighting.GlobalShadows, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale
    local t = WS:FindFirstChildOfClass("Terrain")
    if t then S.orig.wave, S.orig.refl, S.orig.deco = t.WaterWaveSize, t.WaterReflectance, t.Decoration end
    local at = Lighting:FindFirstChildOfClass("Atmosphere")
    if at then S.orig.atmDensity, S.orig.atmHaze = at.Density, at.Haze end
end
local function killFx(d)
    if not d.Enabled then return end
    d.Enabled = false
    table.insert(S.killedFx, d)
end
local function setQuality(off)
    if off then
        capture()
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        pcall(function() if Enum.MeshPartDetailLevel.Level01 then settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end end)
    elseif S.orig.done then
        pcall(function() settings().Rendering.QualityLevel = S.orig.quality or Enum.QualityLevel.Automatic end)
        pcall(function() if S.orig.mesh then settings().Rendering.MeshPartDetailLevel = S.orig.mesh end end)
    end
end
local function setShadows(off)
    if off then
        capture()
        Lighting.GlobalShadows, Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = false, 0, 0
        local at = Lighting:FindFirstChildOfClass("Atmosphere")
        if at then at.Density = 0 at.Haze = 0 end
    elseif S.orig.done then
        Lighting.GlobalShadows = S.orig.shadows ~= false
        Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = S.orig.diffuse or 1, S.orig.spec or 1
        local at = Lighting:FindFirstChildOfClass("Atmosphere")
        if at then at.Density = S.orig.atmDensity or 0.3 at.Haze = S.orig.atmHaze or 0 end
    end
end
local function setPostFx(off)
    if off then
        for _, d in ipairs(Lighting:GetChildren()) do if d:IsA("PostEffect") then killFx(d) end end
    else
        for i = 1, #S.killedFx do local d = S.killedFx[i] if d.Parent then pcall(function() d.Enabled = true end) end end
        table.clear(S.killedFx)
    end
end
local function setParticles(off)
    if off then
        capture()
        local n = 0
        for _, d in ipairs(WS:GetDescendants()) do
            if isEmitter(d) and d.Enabled then
                d.Enabled = false table.insert(S.killedParts, d) n = n + 1
                if n > 12000 then break end
            end
        end
        local t = WS:FindFirstChildOfClass("Terrain")
        if t then pcall(function() t.WaterWaveSize = 0 t.WaterReflectance = 0 t.Decoration = false end) end
    else
        for i = 1, #S.killedParts do local d = S.killedParts[i] if d.Parent then pcall(function() d.Enabled = true end) end end
        table.clear(S.killedParts)
        local t = WS:FindFirstChildOfClass("Terrain")
        if t and S.orig.done then pcall(function()
            if S.orig.wave then t.WaterWaveSize = S.orig.wave end
            if S.orig.refl then t.WaterReflectance = S.orig.refl end
            if S.orig.deco ~= nil then t.Decoration = S.orig.deco end
        end) end
    end
end
local KEEP_MAT = { [Enum.Material.Neon] = true, [Enum.Material.Glass] = true, [Enum.Material.ForceField] = true }
local function flatPart(d)
    if not d:IsA("BasePart") then return end
    if d.CastShadow then d.CastShadow = false table.insert(S.killedShadow, d) end
    if not KEEP_MAT[d.Material] and S.matSaved[d] == nil then
        S.matSaved[d] = d.Material
        pcall(function() d.Material = Enum.Material.SmoothPlastic end)
    end
end
local function flatTex(d)
    if d:GetAttribute("SleepTex") == nil then pcall(function() d:SetAttribute("SleepTex", d.Texture) end) end
    if d.Texture ~= "" then pcall(function() d.Texture = "" end) end
    table.insert(S.killedTex, d)
end
local function setTextures(off)
    if off then
        capture()
        local list = WS:GetDescendants()
        for i = 1, #list do
            local d = list[i]
            if d:IsA("Decal") or d:IsA("Texture") then flatTex(d) end
            if i % 800 == 0 then task.wait() end
        end
    else
        for i = 1, #S.killedTex do
            local d = S.killedTex[i]
            if d.Parent then
                local t = d:GetAttribute("SleepTex")
                if t then pcall(function() d.Texture = t end) end
            end
        end
        table.clear(S.killedTex)
    end
end
local function setCast(off)
    if off then
        capture()
        task.spawn(function()
            local t0s, n = os.clock(), 0
            for _, d in ipairs(WS:GetDescendants()) do
                if not S.boost then return end
                if d:IsA("BasePart") then flatPart(d) end
                n = n + 1
                if n % 500 == 0 and os.clock() - t0s > 0.012 then task.wait() t0s = os.clock() end
            end
        end)
    else
        for i = 1, #S.killedShadow do local d = S.killedShadow[i] if d.Parent then pcall(function() d.CastShadow = true end) end end
        table.clear(S.killedShadow)
        for d, m in pairs(S.matSaved) do if d.Parent then pcall(function() d.Material = m end) end end
        table.clear(S.matSaved)
    end
end
local lastFrameT = os.clock()
local function capStep()
    if not S.capOn then return end
    local target = 1 / math.max(S.cap, 1)
    local now = os.clock()
    local remain = target - (now - lastFrameT)
    if remain > 0.0008 then local stop = now + remain while os.clock() < stop do end end
    lastFrameT = os.clock()
end
pcall(function() RunS:BindToRenderStep("SleepCap", Enum.RenderPriority.Last.Value, capStep) end)
local function setCap(v)
    S.cap = v
    if setfpscap then pcall(setfpscap, S.capOn and v or 9999) else lastFrameT = os.clock() end
end
local function syncFps()
    S.capOn = S.boost
    setQuality(S.boost) setShadows(S.boost and S.shadowsOff) setCast(S.boost)
    setPostFx(S.boost and S.fxOff) setParticles(S.boost and S.partsOff) setTextures(S.boost and S.texOff)
    setCap(S.cap)
end
track(WS.DescendantAdded:Connect(function(d)
    if not S.boost then return end
    if d:IsA("BasePart") then pcall(flatPart, d)
    elseif d:IsA("Decal") or d:IsA("Texture") then if S.texOff then pcall(flatTex, d) end
    elseif S.partsOff and isEmitter(d) then pcall(killFx, d) end
end))

--===================== фиксация =====================
local function enforce()
    local needSky = S.skyMode ~= "off"
    if not CONFIG.headless and not CONFIG.korbloxRight and not needSky then return end
    local now = os.clock()
    if not S.enfList or now - S.enfAt > 0.4 then
        S.enfAt = now
        S.enfList = targets()
    end
    local list = S.enfList
    for i = 1, #list do
        if CONFIG.headless then pcall(applyHeadless, list[i], true) end
        if CONFIG.korbloxRight then pcall(applyKorbloxRight, list[i], true) end
    end
    if CONFIG.korbloxRight or CONFIG.headless then pcall(cleanupParts, list) end
    if needSky then pcall(pushSky) end
end
if not pcall(function()
    RunS:BindToRenderStep("SleepEnforce", Enum.RenderPriority.Last.Value - 1, function(dt)
        S.enfAcc = S.enfAcc + dt
        if S.enfAcc >= (CONFIG.force and 0.1 or 0.3) then S.enfAcc = 0 enforce() end
    end)
    S.bound = true
end) then
    track(RunS.Heartbeat:Connect(function(dt) S.enfAcc = S.enfAcc + dt if S.enfAcc >= 0.15 then S.enfAcc = 0 enforce() end end))
end

--===================== роли / убийца =====================
local ROLE_ATTRS = { "Role", "role", "Killer", "IsKiller", "Team", "Class", "Type", "RoleName" }
local function roleScore(plr)
    if plr == LP then return 0 end
    local c = plr.Character
    if not c then return 0 end
    local sc = 0
    for _, a in ipairs(ROLE_ATTRS) do
        local v = plr:GetAttribute(a) or c:GetAttribute(a)
        if type(v) == "string" then
            local l = v:lower()
            if l:find("kill") or l:find("убий") or l:find("hunter") or l:find("monster") then return 100 end
        elseif v == true then sc = sc + 20 end
    end
    if plr.Team and (plr.Team.Name:lower():find("kill") or plr.Team.Name:lower():find("убий")) then return 100 end
    for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then sc = sc + 8 end end
    local bp = plr:FindFirstChildOfClass("Backpack")
    if bp and bp:FindFirstChildOfClass("Tool") then sc = sc + 4 end
    if c:FindFirstChildWhichIsA("Highlight") then sc = sc + 2 end
    return sc
end
local function killerPlr()
    if S.killerCache and S.killerCache.Parent and S.killerCache.Character and os.clock() - S.killerAt < 2 then
        return S.killerCache
    end
    S.killerAt = os.clock()
    local best, bs = nil, 0
    for _, p in ipairs(Players:GetPlayers()) do
        local sc = roleScore(p)
        if sc > bs then best, bs = p, sc end
    end
    S.killerCache = best
    return best
end

--===================== ESP =====================
local OBJ_KEYS = {
    pallet = { "pallet", "palet", "palette", "board", "plank", "wood", "доск", "дерев" },
    window = { "window", "окн", "vault", "ledge", "climb", "sill", "перел", "прыж", "стекл" },
}
local ESP_CAP = { pallet = 140, window = 220 }
local function espFolder()
    if S.espFolder and S.espFolder.Parent then return S.espFolder end
    local f = Instance.new("Folder")
    f.Name = "SleepESP"
    f.Parent = S.gui or WS.CurrentCamera or WS
    S.espFolder = f
    return f
end
local function espMake(inst, cat)
    local h = Instance.new("Highlight")
    h.Name = "SleepHL"
    h.Adornee = inst
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.FillColor = S.espColor[cat] or ACCENT
    h.OutlineColor = Color3.fromRGB(255, 255, 255)
    h.FillTransparency = S.espFill
    h.OutlineTransparency = S.espOutline and 0.1 or 1
    h.Parent = espFolder()
    return h
end
local function espAdd(inst, cat)
    local map = S.espMap[cat]
    if not map or map[inst] then return end
    local cap = ESP_CAP[cat]
    if cap and (S.espCount[cat] or 0) >= cap then return end
    local own = LP.Character
    if own and inst:IsDescendantOf(own) then return end
    map[inst] = { hl = espMake(inst, cat) }
    S.espCount[cat] = (S.espCount[cat] or 0) + 1
end
local function espRemove(inst, cat)
    local map = S.espMap[cat]
    local e = map and map[inst]
    if not e then return end
    if e.hl then pcall(function() e.hl:Destroy() end) end
    map[inst] = nil
    S.espCount[cat] = math.max((S.espCount[cat] or 1) - 1, 0)
end
local function espClear()
    for cat, map in pairs(S.espMap) do
        for inst in pairs(map) do espRemove(inst, cat) end
    end
    table.clear(S.espQueue)
end
local function espClearCat(cat)
    local map = S.espMap[cat]
    if not map then return end
    for inst in pairs(map) do espRemove(inst, cat) end
end
local function espRefreshColors()
    for cat, map in pairs(S.espMap) do
        for _, e in pairs(map) do
            if e.hl then
                pcall(function()
                    e.hl.FillColor = S.espColor[cat]
                    e.hl.FillTransparency = S.espFill
                    e.hl.OutlineTransparency = S.espOutline and 0.1 or 1
                end)
            end
        end
    end
end
local function espPromptMatch(d)
    local pp = d:FindFirstChildOfClass("ProximityPrompt")
    if not pp then return false end
    local t = ((pp.ActionText or "") .. " " .. (pp.ObjectText or "")):lower()
    return t:find("vault") ~= nil or t:find("перел") ~= nil or t:find("climb") ~= nil or t:find("прыг") ~= nil
end
-- склеиваем имена себя и трёх родителей один раз, потом одно сравнение
local function espCheckInst(d)
    if not S.espOn or not d or not d.Parent then return end
    if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") then return end
    local p = d.Parent
    if p and p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then return end
    local needPallet = S.espCat.pallet and not S.espMap.pallet[d]
    local needWindow = S.espCat.window and not S.espMap.window[d]
    if not needPallet and not needWindow then return end

    local parts = {}
    local node, depth = d, 0
    while node and node ~= WS and node ~= game and depth < 4 do
        parts[#parts + 1] = node.Name
        node = node.Parent
        depth = depth + 1
    end
    local blob = table.concat(parts, "|"):lower()

    if needPallet then
        for i = 1, #OBJ_KEYS.pallet do
            if blob:find(OBJ_KEYS.pallet[i], 1, true) then espAdd(d, "pallet") break end
        end
    end
    if needWindow and not S.espMap.window[d] then
        for i = 1, #OBJ_KEYS.window do
            if blob:find(OBJ_KEYS.window[i], 1, true) then espAdd(d, "window") break end
        end
        if not S.espMap.window[d] and d:IsA("BasePart") and espPromptMatch(d) then espAdd(d, "window") end
    end
end
local function espScan()
    if not S.espOn or S.espScanning then return end
    S.espScanning = true
    task.spawn(function()
        pcall(function()
            local killer = killerPlr()
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                    if S.espCat.killer and plr == killer then espAdd(plr.Character, "killer")
                    elseif S.espCat.player then espAdd(plr.Character, "player") end
                end
            end
            local list = WS:GetDescendants()
            for i = 1, #list do
                if not S.espOn then break end
                espCheckInst(list[i])
                if i % 400 == 0 then task.wait() end
            end
        end)
        S.espScanning = false
    end)
end
-- мгновенный путь для новых объектов
track(WS.DescendantAdded:Connect(function(d)
    if not S.espOn then return end
    if not (d:IsA("BasePart") or d:IsA("Model")) then return end
    local q = S.espQueue
    if #q > 1200 then table.remove(q, 1) end
    q[#q + 1] = d
end))
task.spawn(function()
    while true do
        task.wait(S.espOn and 0.2 or 0.6)
        if S.espOn and #S.espQueue > 0 then
            local n = math.min(#S.espQueue, 260)
            for _ = 1, n do
                local d = table.remove(S.espQueue, 1)
                pcall(espCheckInst, d)
            end
        end
    end
end)
-- постоянный досканирующий проход: закрывает то, что не попало в разовый скан
task.spawn(function()
    local cursor, list, at = 1, {}, 0
    while true do
        task.wait(S.espOn and 0.1 or 0.5)
        if S.espOn then
            local now = os.clock()
            if cursor >= #list or now - at > 4 then
                at = now
                list = WS:GetDescendants()
                cursor = 1
            end
            local stop = math.min(cursor + 450, #list)
            for i = cursor, stop do pcall(espCheckInst, list[i]) end
            cursor = stop + 1
        end
    end
end)
-- живость + пересчёт категории убийцы
track(RunS.Heartbeat:Connect(function()
    if not S.espOn then return end
    local now = os.clock()
    if now - S.espLast < 0.7 then return end
    S.espLast = now
    for cat, map in pairs(S.espMap) do
        for inst in pairs(map) do if not inst.Parent then espRemove(inst, cat) end end
    end
    if now - S.espKillerAt > 3 then
        S.espKillerAt = now
        local k = killerPlr()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local c = plr.Character
                if plr == k then
                    if S.espCat.killer and not S.espMap.killer[c] then
                        espRemove(c, "player")
                        espAdd(c, "killer")
                    end
                elseif S.espMap.killer[c] then
                    espRemove(c, "killer")
                    if S.espCat.player then espAdd(c, "player") end
                end
            end
        end
    end
end))
local function setEsp(on)
    S.espOn = on
    if on then espScan() else espClear() end
end
local function setEspCat(cat, on)
    S.espCat[cat] = on
    if not on then espClearCat(cat)
    elseif S.espOn then espScan() end
end

--===================== ремоуты / кнопки =====================
local PARRY_REM = { "parry", "block", "guard", "counter", "deflect", "парир" }
local PARRY_ATK = { "attack", "swing", "slash", "stab", "hit", "lunge" }
local WEAPON_KEYS = { "dagger", "knife", "blade", "sword", "кинжал", "нож", "меч", "клинок", "weapon", "оружие", "bat", "бита", "axe", "топор", "spear", "копь" }
local HEAL_KEYS = { "medkit", "med", "bandage", "heal", "health", "firstaid", "first aid", "аптеч", "бинт", "леч", "syringe", "шприц", "injection", "pills", "таблет" }
local HEAL_REM = { "heal", "med", "bandage", "consume", "аптеч", "бинт" }

local function refreshRemotes()
    S.remAt = os.clock()
    local parry, atk, heal = {}, {}, {}
    for _, d in ipairs(RS:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") or d:IsA("RemoteFunction") then
            local nl = d.Name:lower()
            if hasKey(nl, PARRY_REM) then parry[#parry + 1] = d end
            if hasKey(nl, PARRY_ATK) then atk[#atk + 1] = d end
            if hasKey(nl, HEAL_REM) then heal[#heal + 1] = d end
        end
    end
    S.remCache = { parry = parry, atk = atk, heal = heal }
end
local function remotes(name)
    if os.clock() - S.remAt > 20 or not S.remCache[name] then pcall(refreshRemotes) end
    return S.remCache[name] or {}
end
local function guiButtons(keys)
    local now = os.clock()
    if now - S.guiAt > 2 then
        S.guiAt = now
        local all = {}
        local pg = LP:FindFirstChild("PlayerGui")
        if pg then
            for _, d in ipairs(pg:GetDescendants()) do
                if d:IsA("TextButton") or d:IsA("ImageButton") then all[#all + 1] = d end
            end
        end
        S.guiCache = all
    end
    local out = {}
    for i = 1, #S.guiCache do
        local d = S.guiCache[i]
        if d.Parent and hasKey(d.Name, keys) then out[#out + 1] = d end
    end
    return out
end
local function clickBtn(b)
    if not b then return false end
    if firesignal then pcall(firesignal, b.MouseButton1Click) return true end
    if getconnections then
        for _, c in ipairs(getconnections(b.MouseButton1Click) or {}) do pcall(function() c:Fire() end) end
        return true
    end
    return false
end
local function fireList(list)
    local c = LP.Character
    for i = 1, #list do
        local r = list[i]
        if r.Parent then
            if r:IsA("RemoteFunction") then
                pcall(function() return r:InvokeServer(c) end)
            else
                pcall(function() r:FireServer() end)
                pcall(function() r:FireServer(c) end)
            end
        end
    end
end
local function rightClick()
    local cam = WS.CurrentCamera
    local vp = cam and cam.ViewportSize
    if not vp then return end
    local x, y = math.floor(vp.X / 2), math.floor(vp.Y / 2)
    pcall(function() VIM:SendMouseMoveEvent(x, y, game) end)
    pcall(function() VIM:SendMouseButtonEvent(x, y, 1, true, game, 0) end)
    pcall(function() VIM:SendMouseButtonEvent(x, y, 1, false, game, 0) end)
end

--===================== парри =====================
local function weaponTool()
    local c = LP.Character
    if not c then return nil, false end
    for _, t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") and hasKey(t.Name, WEAPON_KEYS) then return t, true end
    end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and hasKey(t.Name, WEAPON_KEYS) then return t, false end
        end
    end
    return nil, false
end
local function rootOf(p)
    local c = p and p.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then return h.RootPart, h end
    return nil
end
local function armedPlr(p)
    local c = p and p.Character
    if not c then return false end
    for _, t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") and hasKey(t.Name, WEAPON_KEYS) then return true end
    end
    return false
end
local function distToRoot(r)
    local _, mine = speedHum()
    if not r or not mine then return math.huge end
    return (r.Position - mine.Position).Magnitude
end
local function zoneTarget()
    local _, mine = speedHum()
    if not mine then return nil, math.huge end
    local k = killerPlr()
    if k then
        local r = rootOf(k)
        if r then return k, (r.Position - mine.Position).Magnitude end
    end
    local best, bd, bsc = nil, math.huge, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local r = rootOf(p)
            if r then
                local d = (r.Position - mine.Position).Magnitude
                local sc = d - (armedPlr(p) and 4 or 0)
                if sc < bsc then best, bd, bsc = p, d, sc end
            end
        end
    end
    return best, bd
end

--===================== индикатор замаха =====================
local windData = setmetatable({}, { __mode = "k" })

local function windShow(plr, dur)
    local c = plr.Character
    local head = c and (c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart"))
    if not head then return end
    local e = windData[plr]
    if not e or not e.bb or not e.bb.Parent then
        local bb = Instance.new("BillboardGui")
        bb.Name = "SleepWind"
        bb.Size = UDim2.fromOffset(92, 30)
        bb.StudsOffset = Vector3.new(0, 2.7, 0)
        bb.AlwaysOnTop = true
        bb.MaxDistance = 140
        bb.LightInfluence = 0
        bb.Adornee = head
        bb.Parent = head
        local box = Instance.new("Frame", bb)
        box.Size = UDim2.fromScale(1, 1)
        box.BackgroundColor3 = Color3.fromRGB(14, 8, 10)
        box.BackgroundTransparency = 0.25
        box.BorderSizePixel = 0
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
        local st = Instance.new("UIStroke", box)
        st.Color = BAD
        st.Thickness = 1.5
        st.Transparency = 0.1
        local t = Instance.new("TextLabel", box)
        t.Size = UDim2.new(1, 0, 0, 16)
        t.Position = UDim2.fromOffset(0, 2)
        t.BackgroundTransparency = 1
        t.Font = Enum.Font.GothamBlack
        t.TextSize = 11
        t.TextColor3 = BAD
        t.Text = "ЗАМАХ"
        local bar = Instance.new("Frame", box)
        bar.Size = UDim2.new(1, -12, 0, 4)
        bar.Position = UDim2.new(0, 6, 1, -7)
        bar.BackgroundColor3 = OFF
        bar.BorderSizePixel = 0
        Instance.new("UICorner", bar).CornerRadius = UDim.new(999, 0)
        local fill = Instance.new("Frame", bar)
        fill.Size = UDim2.fromScale(0, 1)
        fill.BackgroundColor3 = BAD
        fill.BorderSizePixel = 0
        Instance.new("UICorner", fill).CornerRadius = UDim.new(999, 0)
        e = { bb = bb, fill = fill, box = box }
        windData[plr] = e
    else
        if e.bb.Parent ~= head then e.bb.Parent = head end
        e.bb.Adornee = head
    end
    local d = math.clamp(dur or 0.45, 0.2, 1.4)
    e.untilT = os.clock() + d
    e.total = d
    e.bb.Enabled = true
end

local function windBeep()
    if not S.windSound or not S.gui then return end
    local s = Instance.new("Sound")
    s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
    s.Volume = 0.5
    s.PlaybackSpeed = 1.35
    s.Parent = S.gui
    pcall(function() s:Play() end)
    task.delay(1.2, function() pcall(function() s:Destroy() end) end)
end

local function windScreenShow(d)
    if not S.gui then return end
    if not S.windScreen then
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 1)
        f.Position = UDim2.new(0.5, 0, 1, -108)
        f.Size = UDim2.fromOffset(148, 32)
        f.BackgroundColor3 = Color3.fromRGB(14, 8, 10)
        f.BackgroundTransparency = 0.25
        f.BorderSizePixel = 0
        f.ZIndex = 40
        f.Visible = false
        f.Parent = S.gui
        local cr = Instance.new("UICorner", f) cr.CornerRadius = UDim.new(0, 8)
        local st = Instance.new("UIStroke", f)
        st.Color = BAD
        st.Thickness = 1.5
        st.Transparency = 0.15
        local t = Instance.new("TextLabel", f)
        t.Size = UDim2.new(1, -8, 0, 16)
        t.Position = UDim2.fromOffset(4, 2)
        t.BackgroundTransparency = 1
        t.Font = Enum.Font.GothamBlack
        t.TextSize = 12
        t.TextColor3 = BAD
        t.Text = "ЗАМАХ"
        local t2 = Instance.new("TextLabel", f)
        t2.Size = UDim2.new(1, -8, 0, 12)
        t2.Position = UDim2.new(0, 4, 1, -14)
        t2.BackgroundTransparency = 1
        t2.Font = Enum.Font.GothamBold
        t2.TextSize = 9
        t2.TextColor3 = SUB
        t2.Text = ""
        S.windDist = t2
        S.windScreen = f
    end
    S.windDist.Text = string.format("%d м", math.floor((d or 0) + 0.5))
    S.windScreen.Visible = true
    S.windUntil = os.clock() + 0.55
end

local function windupAlert(plr, dur)
    if not S.windOn or not plr or plr == LP then return end
    local r = rootOf(plr)
    if not r then return end
    local d = distToRoot(r)
    if d > S.windRange then return end
    windShow(plr, dur)
    windScreenShow(d)
    local now = os.clock()
    if now - S.beepAt > 0.25 then
        S.beepAt = now
        windBeep()
    end
end

local function windTick()
    if S.windScreen and S.windScreen.Visible and os.clock() > S.windUntil then
        S.windScreen.Visible = false
    end
    if not S.windOn then return end
    local now = os.clock()
    for _, e in pairs(windData) do
        local bb = e.bb
        if bb and bb.Parent then
            if not e.untilT or now > e.untilT then
                if bb.Enabled then bb.Enabled = false end
            else
                local p = 1 - (e.untilT - now) / e.total
                e.fill.Size = UDim2.fromScale(math.clamp(p, 0, 1), 1)
                e.box.BackgroundTransparency = 0.3 + 0.15 * math.sin(now * 24)
            end
        end
    end
end
track(RunS.RenderStepped:Connect(windTick))

--===================== круг радиуса =====================
local RING_N = 30
local ringSegs, ringFill, ringFolder = {}, nil, nil
local function ringEnsure()
    if ringFolder and ringFolder.Parent then return end
    local f = Instance.new("Folder")
    f.Name = "SleepRing"
    f.Parent = WS
    ringFolder = f
    table.clear(ringSegs)
    local fill = Instance.new("Part")
    fill.Name = "SleepRingFill"
    fill.Shape = Enum.PartType.Cylinder
    fill.Anchored, fill.CanCollide, fill.CanQuery, fill.CanTouch, fill.CastShadow = true, false, false, false, false
    fill.Material = Enum.Material.Neon
    fill.Color = ACCENT
    fill.Transparency = 0.93
    fill.Size = Vector3.new(0.06, 28, 28)
    fill.Parent = f
    ringFill = fill
    for i = 1, RING_N do
        local p = Instance.new("Part")
        p.Name = "SleepRingSeg"
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.Material = Enum.Material.Neon
        p.Color = ACCENT
        p.Transparency = 0.2
        p.Size = Vector3.new(0.4, 0.08, 0.16)
        p.Parent = f
        ringSegs[i] = p
    end
end
local function ringUpdate()
    if not (S.parryOn and S.parryHeld and S.parryRing) then
        if ringFolder and ringFolder.Parent then ringFolder.Parent = nil end
        return
    end
    ringEnsure()
    if ringFolder.Parent ~= WS then ringFolder.Parent = WS end
    local hum, root = speedHum()
    if not root then return end
    local now = os.clock()
    if now - S.ringAt > 0.12 then
        S.ringAt = now
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LP.Character, ringFolder }
        local hit = WS:Raycast(root.Position, Vector3.new(0, -14, 0), params)
        S.ringY = hit and (hit.Position.Y + 0.08) or (root.Position.Y - 3)
    end
    local center = Vector3.new(root.Position.X, S.ringY or (root.Position.Y - 3), root.Position.Z)
    local r = math.max(S.parryRange, 1)
    local col = S.parryInZone and BAD or ACCENT
    if ringFill then
        ringFill.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
        ringFill.Size = Vector3.new(0.06, r * 2, r * 2)
        ringFill.Color = col
    end
    local arc = (2 * math.pi * r) / RING_N * 1.25
    for i = 1, RING_N do
        local p = ringSegs[i]
        local a = ((i - 1) / RING_N) * math.pi * 2
        local pos = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r
        p.Size = Vector3.new(arc, 0.08, 0.16)
        p.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
        p.Color = col
    end
end
if not pcall(function() RunS:BindToRenderStep("SleepRing", Enum.RenderPriority.Camera.Value - 1, ringUpdate) end) then
    track(RunS.RenderStepped:Connect(ringUpdate))
end

function doParry(force)
    if not force and os.clock() < S.parryCd then return end
    S.parryCd = os.clock() + S.parryCool
    local c = LP.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    local tool = c:FindFirstChildWhichIsA("Tool")
    if not tool or hasKey(tool.Name, HEAL_KEYS) then
        local wt, equipped = weaponTool()
        if wt and not equipped then
            pcall(function() hum:EquipTool(wt) end)
            task.wait(0.03)
            tool = wt
        elseif wt then
            tool = wt
        end
    end
    if tool and tool.Parent and tool.Enabled then
        pcall(function() tool:Activate() end)
        task.delay(0.03, function()
            if tool.Parent and tool.Enabled then pcall(function() tool:Activate() end) end
        end)
    end
    rightClick()
    task.delay(0.03, rightClick)
    fireList(remotes("parry"))
    if S.parryAggro then fireList(remotes("atk")) end
    for _, b in ipairs(guiButtons(PARRY_REM)) do clickBtn(b) end
end

local function fireParry(force)
    task.spawn(function() pcall(doParry, force) end)
end

local ATTACK_KEYS = { "slash", "attack", "stab", "swing", "swipe", "lunge", "hit", "chop", "cut", "punch", "удар", "атак", "замах" }
local ATTACK_SKIP = { "toolnone", "toolidle", "idle", "equip", "unequip", "walk", "run", "sprint", "jump", "fall", "land", "climb", "sit", "crouch", "swim" }
local function isAttackAnim(name, id)
    local s = ((name or "") .. " " .. (id or "")):lower()
    for i = 1, #ATTACK_SKIP do
        if s:find(ATTACK_SKIP[i], 1, true) then
            for k = 1, #ATTACK_KEYS do
                if s:find(ATTACK_KEYS[k], 1, true) then return true end
            end
            return false
        end
    end
    for i = 1, #ATTACK_KEYS do
        if s:find(ATTACK_KEYS[i], 1, true) then return true end
    end
    return false
end
local function isSkipAnim(name)
    local s = (name or ""):lower()
    for i = 1, #ATTACK_SKIP do if s:find(ATTACK_SKIP[i], 1, true) then return true end end
    return false
end

local parryAnims = setmetatable({}, { __mode = "k" })
local function attachAnim(p)
    local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
    local anim = hum and hum:FindFirstChildOfClass("Animator")
    if not anim or parryAnims[p] == anim then return end
    parryAnims[p] = anim
    track(anim.AnimationPlayed:Connect(function(tr)
        local len = tr.Length
        if len and len > 3 then return end
        local nm = tr.Name or ""
        local id = tr.Animation and tr.Animation.AnimationId or ""
        local hit = isAttackAnim(nm, id)
        -- неизвестное имя, но это убийца и анимация короткая — тоже считаем ударом
        if not hit then
            if p ~= killerPlr() then return end
            if isSkipAnim(nm) then return end
            if not len or len > 2.5 then return end
        end
        local r = rootOf(p)
        if not r then return end
        local d = distToRoot(r)
        windupAlert(p, len)
        if not S.parryOn or not S.parryHeld then return end
        if d > S.parryRange + 2 then return end
        task.delay(S.parryDelay, function() pcall(doParry) end)
    end))
end
local function hookAnims(p)
    p.CharacterAdded:Connect(function()
        task.wait(0.8)
        pcall(attachAnim, p)
    end)
    task.spawn(function()
        task.wait(0.8)
        pcall(attachAnim, p)
    end)
end
for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then hookAnims(p) end end
track(Players.PlayerAdded:Connect(hookAnims))

-- любой новый звук в чужом персонаже рядом
local SWING_SND = { "swing", "slash", "stab", "whoosh", "attack", "удар", "замах", "cut", "hit" }
track(WS.DescendantAdded:Connect(function(d)
    if not d:IsA("Sound") then return end
    local c = d:FindFirstAncestorOfClass("Model")
    if not c or c == LP.Character then return end
    if not c:FindFirstChildOfClass("Humanoid") then return end
    local p = Players:GetPlayerFromCharacter(c)
    if not p then return end
    if not hasKey(d.Name, SWING_SND) and p ~= killerPlr() then return end
    windupAlert(p, 0.4)
    if not S.parryOn or not S.parryHeld or not S.parryInZone then return end
    task.delay(S.parryDelay, function() pcall(doParry) end)
end))

track(UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    if not S.parryOn or not S.parryLmb then return end
    if UIS:GetFocusedTextBox() then return end
    local _, d = zoneTarget()
    if d <= S.parryRange then fireParry() end
end))

local function bindParry()
    pcall(function() CAS:UnbindAction("SleepParry") end)
    S.parryHeld = false
    if not S.parryOn then return end
    pcall(function()
        CAS:BindActionAtPriority("SleepParry", function(_, state)
            if S.parryCapturing or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            if state == Enum.UserInputState.Begin then
                S.parryHeld = true
                S.parryCd = 0
                S.ringAt = 0
            elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                S.parryHeld = false
            end
            return Enum.ContextActionResult.Pass
        end, false, Enum.ContextActionPriority.High.Value, S.parryKey)
    end)
end

task.spawn(function()
    local lastAttach = 0
    while true do
        task.wait(S.parryOn and 0.05 or 0.3)
        if S.parryOn then
            local now = os.clock()
            if now - lastAttach > 2 then
                lastAttach = now
                for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then pcall(attachAnim, p) end end
            end
            if S.parryHeld then
                local target, d = zoneTarget()
                S.parryInZone = target ~= nil and d <= S.parryRange
                if S.parryInZone then
                    local r = rootOf(target)
                    local _, mine = speedHum()
                    if r and mine then
                        local toward = (mine.Position - r.Position).Unit
                        local closing = (r.AssemblyLinearVelocity - mine.AssemblyLinearVelocity):Dot(toward)
                        if closing > 14 then
                            windupAlert(target, 0.35)
                            fireParry()
                        end
                    end
                    if S.parrySpam then fireParry() end
                end
            else
                S.parryInZone = false
            end
        else
            S.parryHeld, S.parryInZone = false, false
        end
    end
end)

--===================== лечение =====================
local function findHealTool()
    local c = LP.Character
    if c then
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") and hasKey(t.Name, HEAL_KEYS) then return t, true end
        end
    end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and hasKey(t.Name, HEAL_KEYS) then return t, false end
        end
    end
    return nil, false
end
local function fireShapes(r)
    local c = LP.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    local sets = { {}, { c }, { hum }, { c, hum }, { LP }, { hum, c } }
    for i = 1, #sets do
        local a = sets[i]
        pcall(function()
            if r:IsA("RemoteFunction") then
                r:InvokeServer(table.unpack(a))
            else
                r:FireServer(table.unpack(a))
            end
        end)
    end
end
function doHeal()
    if S.healBusy then return end
    local c = LP.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    S.healBusy = true
    status("лечение")

    local tool, equipped = findHealTool()
    if tool and not equipped then
        local cur = c:FindFirstChildWhichIsA("Tool")
        if cur and cur ~= tool then pcall(function() hum:UnequipTools() end) task.wait(0.08) end
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.15)
    end
    local target = tool or c:FindFirstChildWhichIsA("Tool")

    task.spawn(function()
        for _ = 1, 12 do
            if LP.Character ~= c then break end
            if target and target.Parent and target.Enabled then pcall(function() target:Activate() end) end
            if target then
                for _, d in ipairs(target:GetDescendants()) do
                    if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then fireShapes(d) end
                end
                local pp = target:FindFirstChildWhichIsA("ProximityPrompt", true)
                if pp and fireproximityprompt then pcall(fireproximityprompt, pp) end
            end
            for _, r in ipairs(remotes("heal")) do fireShapes(r) end
            rightClick()
            task.wait(0.1)
        end
        for _, b in ipairs(guiButtons(HEAL_REM)) do clickBtn(b) end
        S.healBusy = false
    end)
end

--===================== слежение за персонажем =====================
local function watchChar(char)
    if not char or S.watched[char] then return end
    S.watched[char] = true
    S.cmTries[char], S.charMode[char] = nil, nil
    S.baseSpeed, S.lowSince, S.lastWrite = nil, nil, nil
    enforce()
    for _, d in ipairs({ 0.3, 0.8, 1.6 }) do task.delay(d, enforce) end
    track(char.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then
            hookPart(d)
            if S.boost then pcall(flatPart, d) end
        end
    end))
    track(char.ChildAdded:Connect(function(d)
        if d:IsA("CharacterMesh") and d.BodyPart == Enum.BodyPart.RightLeg and CONFIG.korbloxRight and not d.Name:match("^SleepKorblox") then
            pcall(function() d:Destroy() end)
        end
    end))
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        if CONFIG.turnFix then S.baseSpeed = hum.WalkSpeed watchSpeed(hum) end
        pcall(function() hum.AutoRotate = true end)
        S.lastHp = hum.Health
        track(hum:GetPropertyChangedSignal("Health"):Connect(function()
            local hp = hum.Health
            if hp > 0 and S.lastHp and hp < S.lastHp then
                windupAlert(killerPlr(), 0.3)
                if S.parryOn then fireParry() end
            end
            if S.autoHeal and hp > 0 and hp < hum.MaxHealth * 0.5 then task.spawn(doHeal) end
            S.lastHp = hp
            if hp <= 0 then return end
            if not S.godHealth or S.healthGuard then return end
            if hp < hum.MaxHealth then
                S.healthGuard = true pcall(function() hum.Health = hum.MaxHealth end) S.healthGuard = false
            end
        end))
        track(hum.Died:Connect(function() task.delay(0.6, enforce) end))
    end
end
if LP.Character then watchChar(LP.Character) end
track(LP.CharacterAdded:Connect(watchChar))
task.spawn(function()
    while true do
        task.wait(0.7)
        local c = myChar()
        if c and not S.watched[c] then watchChar(c) end
        if LP.Character and not S.watched[LP.Character] then watchChar(LP.Character) end
    end
end)

--===================== GUI утилиты =====================
local W_SHELL, H_SHELL = 500, 340
local H_SHELL_BIG = 620
local function create(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r)
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = o
end
local function stroke(o, a, b, thick)
    local s = Instance.new("UIStroke", o)
    s.Thickness, s.Transparency = thick or 1, 0.3
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, a) })
    g.Parent = s
    return s, g
end
local function ripple(parent)
    local r = create("Frame", { Size = UDim2.fromOffset(5, 5), Position = UDim2.new(0.5, -2, 0.5, -2),
        BackgroundColor3 = ACCENT, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 20 }, parent)
    corner(r, 999)
    tween(r, { Size = UDim2.fromOffset(170, 170), Position = UDim2.new(0.5, -85, 0.5, -85), BackgroundTransparency = 1 }, 0.42)
    task.delay(0.46, function() pcall(function() r:Destroy() end) end)
end
local function section(text)
    local f = create("Frame", { Size = UDim2.new(1, -2, 0, 14), BackgroundTransparency = 1, ZIndex = 7 }, S.panel)
    local l = create("TextLabel", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = SUB,
        TextXAlignment = Enum.TextXAlignment.Left, Text = text }, f)
    local line = create("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = STROKE, BorderSizePixel = 0 }, f)
    task.defer(function()
        local w = l.AbsoluteSize.X
        if w > 0 then line.Size = UDim2.new(1, -(w + 8), 0, 1) line.Position = UDim2.new(0, w + 5, 0.5, 0) end
    end)
end
local function row(text, default, cb, h)
    local r = create("Frame", { Size = UDim2.new(1, -2, 0, h or 32), BackgroundColor3 = ROW,
        BackgroundTransparency = 0.14, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 7 }, S.panel)
    corner(r, 9)
    local sc = Instance.new("UIScale", r)
    local sheen = create("Frame", { Size = UDim2.fromScale(0.32, 1), Position = UDim2.fromScale(-0.45, 0),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0 }, r)
    create("TextLabel", { Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(11, 0), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, r)
    local t = create("Frame", { Size = UDim2.fromOffset(42, 22), Position = UDim2.new(1, -52, 0.5, -11),
        BackgroundColor3 = default and ACCENT or OFF, BorderSizePixel = 0 }, r)
    corner(t, 999)
    local k = create("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(default and 23 or 3, 3),
        BackgroundColor3 = WHITE, BorderSizePixel = 0 }, t)
    corner(k, 999)
    local state = default
    local function paint(v)
        tween(t, { BackgroundColor3 = v and ACCENT or OFF }, 0.13)
        tween(k, { Position = UDim2.fromOffset(v and 23 or 3, 3) }, 0.22, Enum.EasingStyle.Back)
    end
    local btn = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
    btn.MouseButton1Click:Connect(function()
        state = not state paint(state)
        task.spawn(function() pcall(cb, state) end)
    end)
    btn.MouseButton1Down:Connect(function() ripple(r) tween(sc, { Scale = 0.98 }, 0.08) end)
    btn.MouseButton1Up:Connect(function() tween(sc, { Scale = 1.015 }, 0.15) end)
    btn.MouseEnter:Connect(function()
        tween(r, { BackgroundColor3 = ROW:Lerp(WHITE, 0.09), BackgroundTransparency = 0 }, 0.12)
        tween(sc, { Scale = 1.012 }, 0.15)
        sheen.Position = UDim2.fromScale(-0.45, 0)
        tween(sheen, { Position = UDim2.fromScale(1.15, 0) }, 0.55, Enum.EasingStyle.Sine)
    end)
    btn.MouseLeave:Connect(function()
        tween(r, { BackgroundColor3 = ROW, BackgroundTransparency = 0.14 }, 0.14)
        tween(sc, { Scale = 1 }, 0.14)
    end)
    return function(v) state = v paint(v) task.spawn(function() pcall(cb, v) end) end
end
local function button(text, cb, hl)
    local r = create("Frame", { Size = UDim2.new(1, -2, 0, 27), BackgroundColor3 = ROW, BackgroundTransparency = 0.14,
        BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 7 }, S.panel)
    corner(r, 9)
    local sc = Instance.new("UIScale", r)
    local col = hl and ACCENT2 or TEXT
    local l = create("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = col, Text = text }, r)
    local btn = create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
    btn.MouseButton1Click:Connect(function()
        tween(l, { TextColor3 = OKC }, 0.09)
        task.delay(0.22, function() tween(l, { TextColor3 = col }, 0.18) end)
        task.spawn(function() pcall(cb) end)
    end)
    btn.MouseButton1Down:Connect(function() ripple(r) tween(sc, { Scale = 0.98 }, 0.08) end)
    btn.MouseButton1Up:Connect(function() tween(sc, { Scale = 1.015 }, 0.15) end)
    btn.MouseEnter:Connect(function() tween(r, { BackgroundColor3 = ROW:Lerp(WHITE, 0.09), BackgroundTransparency = 0 }, 0.12) end)
    btn.MouseLeave:Connect(function() tween(r, { BackgroundColor3 = ROW, BackgroundTransparency = 0.14 }, 0.14) end)
    return l
end
local function chip(parent, text, cb)
    local b = create("TextButton", { BackgroundColor3 = ROW, BackgroundTransparency = 0.06, BorderSizePixel = 0,
        AutoButtonColor = false, ClipsDescendants = true, Font = Enum.Font.GothamBold, TextSize = 10,
        TextColor3 = TEXT, Text = text, ZIndex = 7 }, parent)
    corner(b, 7)
    local sc = Instance.new("UIScale", b)
    b.MouseButton1Click:Connect(function()
        tween(b, { BackgroundColor3 = ACCENT, TextColor3 = BG }, 0.09)
        task.delay(0.18, function() tween(b, { BackgroundColor3 = ROW, TextColor3 = TEXT }, 0.2) end)
        task.spawn(function() pcall(cb) end)
    end)
    b.MouseButton1Down:Connect(function() tween(sc, { Scale = 0.95 }, 0.07) end)
    b.MouseButton1Up:Connect(function() tween(sc, { Scale = 1.04 }, 0.13) end)
    b.MouseEnter:Connect(function() tween(sc, { Scale = 1.04 }, 0.13) end)
    b.MouseLeave:Connect(function() tween(sc, { Scale = 1 }, 0.13) end)
    return b
end
local function chipGrid(rows, cols)
    local f = create("Frame", { Size = UDim2.new(1, -2, 0, rows * 26), BackgroundTransparency = 1, ZIndex = 7 }, S.panel)
    local g = Instance.new("UIGridLayout", f)
    g.CellSize = UDim2.new(1 / cols, -3, 0, 22)
    g.CellPadding = UDim2.fromOffset(3, 3)
    return f
end
local function slider(text, min, max, default, cb, step, fmt)
    local r = create("Frame", { Size = UDim2.new(1, -2, 0, 38), BackgroundColor3 = ROW,
        BackgroundTransparency = 0.14, BorderSizePixel = 0, ZIndex = 7 }, S.panel)
    corner(r, 9)
    create("TextLabel", { Size = UDim2.new(1, -58, 0, 14), Position = UDim2.fromOffset(11, 5), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, r)
    local v = create("TextLabel", { Size = UDim2.fromOffset(46, 14), Position = UDim2.new(1, -53, 0, 5),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = ACCENT2,
        TextXAlignment = Enum.TextXAlignment.Right, Text = fmt and fmt(default) or tostring(default) }, r)
    local bar = create("Frame", { Size = UDim2.new(1, -22, 0, 4), Position = UDim2.fromOffset(11, 26),
        BackgroundColor3 = OFF, BorderSizePixel = 0 }, r)
    corner(bar, 999)
    local rel0 = (default - min) / (max - min)
    local fill = create("Frame", { Size = UDim2.fromScale(rel0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, bar)
    corner(fill, 999)
    local knob = create("Frame", { Size = UDim2.fromOffset(9, 9), Position = UDim2.new(rel0, -4, 0.5, -4),
        BackgroundColor3 = WHITE, BorderSizePixel = 0 }, bar)
    corner(knob, 999)
    local drag = false
    local function setX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local raw = min + (max - min) * rel
        local val = step and math.floor(raw / step + 0.5) * step or math.floor(raw + 0.5)
        v.Text = fmt and fmt(val) or tostring(val)
        fill.Size = UDim2.fromScale(rel, 1)
        knob.Position = UDim2.new(rel, -4, 0.5, -4)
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
        knob.Position = UDim2.new(rel, -4, 0.5, -4)
    end
end

--===================== сапёр =====================
local MS_COLS, MS_ROWS, MS_MINES = 16, 12, 34
local MS_NUM = {
    Color3.fromRGB(120, 190, 255), Color3.fromRGB(120, 240, 160), Color3.fromRGB(255, 214, 96),
    Color3.fromRGB(205, 160, 255), Color3.fromRGB(255, 150, 110), Color3.fromRGB(110, 225, 225),
    Color3.fromRGB(240, 240, 255), Color3.fromRGB(170, 180, 200),
}
local function msNeighbors(cell)
    local out = {}
    for dx = -1, 1 do
        for dy = -1, 1 do
            if dx ~= 0 or dy ~= 0 then
                local r = S.msCells[cell.y + dy]
                local c = r and r[cell.x + dx]
                if c then table.insert(out, c) end
            end
        end
    end
    return out
end
local function msInfo()
    if not S.msInfo then return end
    if S.msOver == "win" then S.msInfo.Text = "победа"
    elseif S.msOver == "lose" then S.msInfo.Text = "мина"
    else S.msInfo.Text = "мин: " .. (MS_MINES - S.msFlags) end
end
local function msPaintIdle(c)
    c.btn.BackgroundColor3 = ROW
    c.btn.BackgroundTransparency = 0.05
end
local function msReset()
    S.msGen, S.msOver, S.msFlags = false, nil, 0
    for y = 1, MS_ROWS do
        local rowc = S.msCells[y]
        if rowc then
            for x = 1, MS_COLS do
                local c = rowc[x]
                c.mine, c.num, c.revealed, c.flagged = false, 0, false, false
                c.btn.Text = ""
                c.btn.TextColor3 = TEXT
                msPaintIdle(c)
                c.dot.Visible = false
            end
        end
    end
    msInfo()
end
local function msBuild(fx, fy)
    local safe = {}
    for dx = -1, 1 do for dy = -1, 1 do safe[(fx + dx) .. ":" .. (fy + dy)] = true end end
    local pool = {}
    for y = 1, MS_ROWS do
        for x = 1, MS_COLS do
            if not safe[x .. ":" .. y] then table.insert(pool, S.msCells[y][x]) end
        end
    end
    for i = #pool, 2, -1 do
        local j = math.random(i)
        pool[i], pool[j] = pool[j], pool[i]
    end
    for i = 1, math.min(MS_MINES, #pool) do pool[i].mine = true end
    for y = 1, MS_ROWS do
        for x = 1, MS_COLS do
            local c = S.msCells[y][x]
            if not c.mine then
                local n = 0
                for _, nb in ipairs(msNeighbors(c)) do if nb.mine then n = n + 1 end end
                c.num = n
            end
        end
    end
    S.msGen = true
end
local function msCheck()
    local left = 0
    for y = 1, MS_ROWS do
        for x = 1, MS_COLS do
            local c = S.msCells[y][x]
            if not c.mine and not c.revealed then left = left + 1 end
        end
    end
    if left > 0 then return end
    S.msOver = "win"
    for y = 1, MS_ROWS do
        for x = 1, MS_COLS do
            local c = S.msCells[y][x]
            if c.mine and not c.flagged then c.flagged = true c.dot.Visible = true end
        end
    end
    S.msFlags = MS_MINES
    msInfo()
end
local function msLose()
    S.msOver = "lose"
    for y = 1, MS_ROWS do
        for x = 1, MS_COLS do
            local c = S.msCells[y][x]
            if c.mine and not c.flagged then
                c.revealed = true
                c.btn.BackgroundColor3 = Color3.fromRGB(58, 26, 32)
                c.btn.BackgroundTransparency = 0
                c.btn.Text = "*"
                c.btn.TextColor3 = BAD
            elseif c.flagged and not c.mine then
                c.btn.BackgroundColor3 = Color3.fromRGB(42, 34, 24)
                c.btn.BackgroundTransparency = 0
            end
        end
    end
    msInfo()
end
local function msReveal(c)
    if not c or c.flagged or c.revealed or S.msOver then return end
    if not S.msGen then msBuild(c.x, c.y) end
    if c.mine then
        c.revealed = true
        c.btn.BackgroundColor3 = BAD
        c.btn.BackgroundTransparency = 0
        c.btn.Text = ""
        msLose()
        return
    end
    local stack = { c }
    while #stack > 0 do
        local cur = table.remove(stack)
        if not cur.revealed and not cur.flagged then
            cur.revealed = true
            cur.btn.BackgroundColor3 = BG
            cur.btn.BackgroundTransparency = 0
            if cur.num > 0 then
                cur.btn.Text = tostring(cur.num)
                cur.btn.TextColor3 = MS_NUM[cur.num]
            else
                for _, nb in ipairs(msNeighbors(cur)) do
                    if not nb.revealed and not nb.mine and not nb.flagged then table.insert(stack, nb) end
                end
            end
        end
    end
    msCheck()
end
local function msFlag(c)
    if not c or c.revealed or S.msOver then return end
    c.flagged = not c.flagged
    S.msFlags = S.msFlags + (c.flagged and 1 or -1)
    c.dot.Visible = c.flagged
    msInfo()
end

--===================== меню =====================
local function setOpen(force)
    if not S.shell then return end
    S.open = force ~= nil and force or not S.open
    if S.open then
        S.shell.Visible = true
        S.shellScale.Scale = 0.9
        tween(S.shellScale, { Scale = 1 }, 0.32, Enum.EasingStyle.Back)
    else
        tween(S.shellScale, { Scale = 0.94 }, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        task.delay(0.16, function()
            if not S.open and S.shell then S.shell.Visible = false end
        end)
    end
end
local function setTab(id)
    S.activeTab = id
    if S.shell then
        local big = (id == "mines")
        tween(S.shell, { Size = UDim2.fromOffset(W_SHELL, big and H_SHELL_BIG or H_SHELL) }, 0.24)
    end
    for k, p in pairs(S.pages) do
        if k == id then
            p.Visible = true
            p.Position = UDim2.fromOffset(8, 108)
            tween(p, { Position = UDim2.fromOffset(8, 102) }, 0.18)
        else p.Visible = false end
    end
    for k, b in pairs(S.tabBtns) do
        if k == id then
            tween(b, { BackgroundColor3 = ACCENT, TextColor3 = BG, BackgroundTransparency = 0 }, 0.13)
        else
            tween(b, { BackgroundColor3 = ROW, TextColor3 = Color3.fromRGB(200, 214, 232), BackgroundTransparency = 0.08 }, 0.13)
        end
    end
    for _, t in ipairs(TABS) do if t.id == id and S.categoryLabel then S.categoryLabel.Text = string.upper(t.label) end end
end
local function setHud(on)
    S.hudOn = on
    if not S.hudFrame then return end
    if on then
        S.hudFrame.Visible = true
        tween(S.hudFrame, { BackgroundTransparency = 0.12 }, 0.2)
    else
        tween(S.hudFrame, { BackgroundTransparency = 1 }, 0.14)
        task.delay(0.15, function() if not S.hudOn and S.hudFrame then S.hudFrame.Visible = false end end)
    end
end
local function hudTone(v, g, m)
    if v == nil then return SUB end
    if v >= g then return OKC end
    if v >= m then return WARN end
    return BAD
end
local function buildHud()
    local cam = WS.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    S.hudFrame = create("Frame", { Size = UDim2.fromOffset(104, 46), BackgroundColor3 = BG, BackgroundTransparency = 0.12,
        BorderSizePixel = 0, Visible = false, ZIndex = 5,
        Position = S.hudPos and UDim2.fromOffset(S.hudPos.X, S.hudPos.Y) or UDim2.fromOffset(vp.X - 124, 66) }, S.gui)
    corner(S.hudFrame, 8)
    stroke(S.hudFrame, ACCENT, ACCENT2, 1)
    create("TextLabel", { Size = UDim2.new(1, -10, 0, 10), Position = UDim2.fromOffset(6, 3), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 7, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, Text = "SLEEP STATS" }, S.hudFrame)
    local function line(y, label)
        create("TextLabel", { Size = UDim2.fromOffset(38, 13), Position = UDim2.fromOffset(7, y), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 8, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, Text = label }, S.hudFrame)
        return create("TextLabel", { Size = UDim2.fromOffset(46, 13), Position = UDim2.new(1, -52, 0, y), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBlack, TextSize = 10, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Right, Text = "--" }, S.hudFrame)
    end
    S.hudFps = line(14, "FPS")
    S.hudPing = line(27, "PING")
    local drag, st, sp = false, nil, nil
    S.hudFrame.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then drag, st, sp = true, i.Position, S.hudFrame.Position end
    end)
    track(UIS.InputChanged:Connect(function(i)
        if not drag or i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d = i.Position - st
        local cam2 = WS.CurrentCamera
        local sz = cam2 and cam2.ViewportSize or Vector2.new(1280, 720)
        S.hudFrame.Position = UDim2.fromOffset(
            math.clamp(sp.X.Offset + d.X, 0, math.max(sz.X - 104, 0)),
            math.clamp(sp.Y.Offset + d.Y, 0, math.max(sz.Y - 46, 0)))
    end))
    track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 and drag then
            drag = false
            S.hudPos = Vector2.new(S.hudFrame.Position.X.Offset, S.hudFrame.Position.Y.Offset)
        end
    end))
end
task.spawn(function()
    local frames = 0
    track(RunS.RenderStepped:Connect(function() frames = frames + 1 end))
    local lastT = os.clock()
    while true do
        task.wait(0.5)
        local now = os.clock()
        local span = now - lastT
        lastT = now
        if S.hudOn and S.hudFps and S.hudPing then
            local fps = span > 0 and math.floor(frames / span + 0.5) or 0
            frames = 0
            S.hudFps.Text = tostring(fps)
            S.hudFps.TextColor3 = hudTone(fps, 50, 28)
            local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            if ok and type(v) == "number" then
                S.hudPing.Text = tostring(math.floor(v + 0.5))
                if v <= 80 then S.hudPing.TextColor3 = OKC elseif v <= 160 then S.hudPing.TextColor3 = WARN else S.hudPing.TextColor3 = BAD end
            else S.hudPing.Text = "--" S.hudPing.TextColor3 = SUB end
        else frames = 0 end
    end
end)

--===================== сборка меню =====================
local function build()
    S.gui = create("ScreenGui", { Name = "SleepVD", ResetOnSpawn = false, IgnoreGuiInset = true,
        DisplayOrder = 1000000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
    ENV.SleepVD = S.gui
    if not stealthGui(S.gui) then S.gui.Parent = LP:WaitForChild("PlayerGui") end

    local shell = create("Frame", { Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(W_SHELL, H_SHELL),
        BackgroundColor3 = BG, BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 1 }, S.gui)
    corner(shell, 12)
    S.shell = shell
    S.shellScale = Instance.new("UIScale", shell)

    local bg = Instance.new("UIGradient")
    bg.Rotation = 120
    bg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, BG2), ColorSequenceKeypoint.new(0.55, BG), ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 24, 40)) })
    bg.Parent = shell

    local st, stg = stroke(shell, ACCENT, WHITE, 1.1)
    task.spawn(function()
        local dir = 1
        while st.Parent do
            tween(stg, { Offset = Vector2.new(dir * 0.4, 0) }, 2.6, Enum.EasingStyle.Sine)
            task.wait(2.7)
            dir = -dir
        end
    end)

    local head = create("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 8 }, shell)
    local dot = create("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(16, 18), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 9 }, head)
    corner(dot, 999)
    local glow = Instance.new("UIStroke", dot) glow.Color = ACCENT2 glow.Thickness = 2 glow.Transparency = 0.5
    task.spawn(function()
        while dot.Parent do
            tween(glow, { Transparency = 0.85, Thickness = 5 }, 1.05, Enum.EasingStyle.Sine) task.wait(1.1)
            tween(glow, { Transparency = 0.35, Thickness = 1.5 }, 1.05, Enum.EasingStyle.Sine) task.wait(1.1)
        end
    end)
    create("TextLabel", { Position = UDim2.fromOffset(30, 11), Size = UDim2.fromOffset(300, 24), BackgroundTransparency = 1,
        Text = "SLEEPSCRIPT", TextColor3 = TEXT, TextSize = 15, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 }, head)
    create("TextLabel", { Position = UDim2.fromOffset(133, 15), Size = UDim2.fromOffset(60, 16), BackgroundTransparency = 1,
        Text = "v" .. VERSION, TextColor3 = SUB, TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 }, head)
    local close = create("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -36, 0, 9), BackgroundColor3 = ROW,
        BackgroundTransparency = 0.1, Text = "×", TextColor3 = TEXT, TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 9 }, head)
    corner(close, 8)
    close.MouseButton1Click:Connect(function() setOpen(false) end)
    close.MouseEnter:Connect(function() tween(close, { BackgroundColor3 = Color3.fromRGB(34, 84, 140), BackgroundTransparency = 0 }, 0.12) end)
    close.MouseLeave:Connect(function() tween(close, { BackgroundColor3 = ROW, BackgroundTransparency = 0.1 }, 0.12) end)

    local tabBar = create("Frame", { Position = UDim2.fromOffset(8, 46), Size = UDim2.new(1, -16, 0, 26), BackgroundTransparency = 1, ZIndex = 8 }, shell)
    local tl = Instance.new("UIListLayout")
    tl.FillDirection, tl.Padding, tl.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 3), Enum.SortOrder.LayoutOrder
    tl.Parent = tabBar
    create("Frame", { Position = UDim2.fromOffset(8, 76), Size = UDim2.new(1, -16, 0, 1), BackgroundColor3 = STROKE,
        BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 7 }, shell)
    S.categoryLabel = create("TextLabel", { Position = UDim2.fromOffset(9, 80), Size = UDim2.new(1, -18, 0, 16), BackgroundTransparency = 1,
        Text = "ВНЕШНОСТЬ", TextColor3 = SUB, TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, shell)

    for i, t in ipairs(TABS) do
        local b = create("TextButton", { Name = t.id, Size = UDim2.new(1 / #TABS, -3, 1, 0), LayoutOrder = i, BackgroundColor3 = ROW,
            BackgroundTransparency = 0.08, Text = t.label, TextColor3 = Color3.fromRGB(200, 214, 232), TextSize = 8,
            Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 8 }, tabBar)
        corner(b, 7)
        S.tabBtns[t.id] = b
        b.MouseButton1Click:Connect(function()
            setTab(t.id)
            if t.id == "mines" and S.msOver then msReset() end
        end)
        b.MouseEnter:Connect(function() if S.activeTab ~= t.id then tween(b, { BackgroundTransparency = 0 }, 0.12) end end)
        b.MouseLeave:Connect(function() if S.activeTab ~= t.id then tween(b, { BackgroundTransparency = 0.08 }, 0.13) end end)
        local p = create("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -164), Position = UDim2.fromOffset(8, 102),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = ACCENT,
            ScrollBarImageTransparency = 0.35, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 7 }, shell)
        if t.id == "mines" then
            p.ScrollingEnabled = false
            p.ScrollBarThickness = 0
        end
        local lay = Instance.new("UIListLayout") lay.Padding = UDim.new(0, 5) lay.Parent = p
        S.pages[t.id] = p
    end

    local foot = create("Frame", { Size = UDim2.new(1, -16, 0, 12), Position = UDim2.new(0, 8, 1, -16), BackgroundTransparency = 1, ZIndex = 8 }, shell)
    S.statusLabel = create("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 8, TextColor3 = ACCENT2, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, Text = "" }, foot)

    -- Внеш
    S.panel = S.pages.look
    section("ВНЕШКА")
    row("Headless", CONFIG.headless, function(v)
        CONFIG.headless = v
        local list = targets()
        for i = 1, #list do pcall(applyHeadless, list[i], v) end
        status(v and "headless вкл" or "headless выкл")
    end)
    row("Korblox правая нога", CONFIG.korbloxRight, function(v)
        CONFIG.korbloxRight = v
        local list = targets()
        for i = 1, #list do pcall(applyKorbloxRight, list[i], v) end
        status(v and "korblox вкл" or "korblox выкл")
    end)
    row("Жёсткая фиксация", CONFIG.force, function(v) CONFIG.force = v enforce() end, 28)

    -- ESP
    S.panel = S.pages.esp
    section("ПОДСВЕТКА СКВОЗЬ СТЕНЫ")
    row("ESP вкл", S.espOn, function(v) setEsp(v) status(v and "esp вкл" or "esp выкл") end)
    row("Игроки", S.espCat.player, function(v) setEspCat("player", v) end, 28)
    row("Убийца", S.espCat.killer, function(v) setEspCat("killer", v) end, 28)
    row("Палеты", S.espCat.pallet, function(v) setEspCat("pallet", v) end, 28)
    row("Окна", S.espCat.window, function(v) setEspCat("window", v) end, 28)
    row("Обводка", S.espOutline, function(v) S.espOutline = v espRefreshColors() end, 28)
    slider("Заливка", 0.15, 1, S.espFill, function(v) S.espFill = v espRefreshColors() end, 0.05,
        function(v) return math.floor((1 - v) * 100) .. "%" end)
    section("ЦВЕТА")
    local cg = chipGrid(2, 2)
    for _, item in ipairs({ { "player", "Игроки" }, { "killer", "Убийца" }, { "pallet", "Палеты" }, { "window", "Окна" } }) do
        local idx = 1
        for i, c in ipairs(CYCLE) do if c == S.espColor[item[1]] then idx = i break end end
        local b = chip(cg, item[2], function()
            idx = idx % #CYCLE + 1
            S.espColor[item[1]] = CYCLE[idx]
            b.BackgroundColor3 = CYCLE[idx]
            espRefreshColors()
        end)
        b.BackgroundColor3 = S.espColor[item[1]]
    end
    button("Пересканировать", function() espClear() espScan() status("скан") end)

    -- Движение
    S.panel = S.pages.move
    section("ДЭШ")
    row("Дэш", S.dashOn, function(v) S.dashOn = v S.dashActive = false bindDash() status(v and "дэш вкл" or "дэш выкл") end)
    slider("Дистанция", 6, 40, S.dashDist, function(v) S.dashDist = v end, 1)
    slider("Перезарядка", 0.2, 1.5, S.dashCool, function(v) S.dashCool = v end, 0.1, function(v) return string.format("%.1f", v) .. "с" end)
    local dkBtn = button("Клавиша дэша: " .. S.dashKey.Name, function()
        status("нажми клавишу")
        captureKey(function(k) S.dashKey = k dkBtn.Text = "Клавиша дэша: " .. k.Name bindDash() end, "dashCapturing")
    end)
    section("ПОВОРОТЫ")
    row("Убрать замедление в поворотах", CONFIG.turnFix, function(v) setTurnFix(v) status(v and "штраф поворота снят" or "штраф поворота обычный") end)

    -- FOV
    S.panel = S.pages.fov
    section("ПОЛЕ ЗРЕНИЯ")
    slider("FOV (смещение)", -30, 40, S.fovOffset, function(v) S.fovOffset = v end, 1,
        function(v) return (v > 0 and "+" or "") .. v end)

    -- Небо
    S.panel = S.pages.sky
    section("ПРЕСЕТЫ")
    local skyBox = chipGrid(6, 2)
    local SKY_LIST = { { "Выкл", "off" }, { "Ночь", "night" }, { "Космос", "space" }, { "Закат", "sunset" },
        { "Сумерки", "dusk" }, { "Классика", "classic" }, { "Пасмурно", "overcast" }, { "Пустота", "void" },
        { "Инферно", "inferno" }, { "Лёд", "ice" }, { "Матрица", "matrix" }, { "Кровь", "blood" } }
    for _, sk in ipairs(SKY_LIST) do
        chip(skyBox, sk[1], function() applySky(sk[2]) status("небо: " .. sk[1]) end)
    end
    section("ТУМАН / СВЕТ")
    slider("Туман начало", 0, 2000, S.skyFogStart, function(v) S.skyFogStart = v liveEdit() end, 10)
    slider("Туман конец", 100, 6000, S.skyFog, function(v) S.skyFog = v liveEdit() end, 50)
    slider("Туман R", 0, 255, S.skyTint.R * 255, function(v) S.skyTint = Color3.fromRGB(v, S.skyTint.G * 255, S.skyTint.B * 255) liveEdit() end, 1)
    slider("Туман G", 0, 255, S.skyTint.G * 255, function(v) S.skyTint = Color3.fromRGB(S.skyTint.R * 255, v, S.skyTint.B * 255) liveEdit() end, 1)
    slider("Туман B", 0, 255, S.skyTint.B * 255, function(v) S.skyTint = Color3.fromRGB(S.skyTint.R * 255, S.skyTint.G * 255, v) liveEdit() end, 1)
    slider("Яркость", 0.2, 4, S.skyBrightness, function(v) S.skyBrightness = v liveEdit() end, 0.1,
        function(v) return string.format("%.1f", v) end)
    slider("Свет окружения", 0, 255, S.skyAmbient.R * 255, function(v)
        S.skyAmbient = Color3.fromRGB(v, v, v)
        S.skyOutdoor = Color3.fromRGB(v, v, v)
        liveEdit()
    end, 1)
    slider("Время", 0, 24, S.skyClock, function(v) S.skyClock = v liveEdit() end, 0.1,
        function(v) return string.format("%.1f", v) end)
    section("FULLBRIGHT")
    row("Fullbright", S.fbOn, function(v) setFullbright(v) status(v and "fullbright вкл" or "fullbright выкл") end)

    -- FPS
    S.panel = S.pages.fps
    section("FPS BOOST")
    row("FPS Boost", S.boost, function(v)
        S.boost = v
        if v then S.shadowsOff, S.fxOff, S.partsOff, S.texOff = true, true, true, true end
        syncFps()
        status(v and "boost вкл" or "boost выкл")
    end, 30)
    row("Тени off", S.shadowsOff, function(v) S.shadowsOff = v setShadows(S.boost and v) end, 28)
    row("Постэффекты off", S.fxOff, function(v) S.fxOff = v setPostFx(S.boost and v) end, 28)
    row("Частицы off", S.partsOff, function(v) S.partsOff = v setParticles(S.boost and v) end, 28)
    row("Текстуры off", S.texOff, function(v) S.texOff = v setTextures(S.boost and v) end, 28)
    slider("Лимит FPS", 60, 360, S.cap, function(v) setCap(v) end, 10)

    -- Парри
    S.panel = S.pages.parry
    section("AUTO PARRY DAGGER")
    row("Авто-парри (удержание)", S.parryOn, function(v)
        S.parryOn = v
        bindParry()
        status(v and "парри вкл" or "парри выкл")
    end)
    local pkBtn = button("Клавиша: " .. S.parryKey.Name, function()
        status("нажми клавишу")
        captureKey(function(k) S.parryKey = k pkBtn.Text = "Клавиша: " .. k.Name bindParry() end, "parryCapturing")
    end)
    slider("Радиус зоны", 4, 40, S.parryRange, function(v) S.parryRange = v end, 1)
    row("Показывать круг", S.parryRing, function(v) S.parryRing = v end, 28)
    row("Спам в зоне", S.parrySpam, function(v) S.parrySpam = v end, 28)
    row("Агрессия (атака тоже)", S.parryAggro, function(v) S.parryAggro = v end, 28)
    row("Парри по ЛКМ в зоне", S.parryLmb, function(v) S.parryLmb = v end, 28)
    slider("Задержка по замаху", 0, 0.4, S.parryDelay, function(v) S.parryDelay = v end, 0.01,
        function(v) return string.format("%.2f", v) .. "с" end)
    slider("Перезарядка", 0.08, 0.6, S.parryCool, function(v) S.parryCool = v end, 0.01,
        function(v) return string.format("%.2f", v) .. "с" end)
    button("Парри сейчас", function() doParry(true) status("парри") end, true)
    section("ИНДИКАТОР ЗАМАХА")
    row("Показывать замах", S.windOn, function(v) S.windOn = v status(v and "индикатор вкл" or "индикатор выкл") end, 28)
    row("Звук замаха", S.windSound, function(v) S.windSound = v end, 28)
    slider("Радиус индикатора", 6, 60, S.windRange, function(v) S.windRange = v end, 1)
    section("ЛЕЧЕНИЕ")
    button("Лечить (H)", function() doHeal() end, true)
    row("Авто-лечение (50%)", S.autoHeal, function(v) S.autoHeal = v status(v and "авто-лечение вкл" or "авто-лечение выкл") end, 28)

    -- Сапёр
    S.panel = S.pages.mines
    local msTop = create("Frame", { Size = UDim2.new(1, -2, 0, 20), BackgroundTransparency = 1, ZIndex = 7 }, S.panel)
    S.msInfo = create("TextLabel", { Size = UDim2.new(1, -70, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 10, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, Text = "мин: " .. MS_MINES }, msTop)
    local msRb = create("TextButton", { Size = UDim2.fromOffset(64, 18), Position = UDim2.new(1, -64, 0, 1), BackgroundColor3 = ROW,
        BackgroundTransparency = 0.06, BorderSizePixel = 0, AutoButtonColor = false, Font = Enum.Font.GothamBold,
        TextSize = 9, TextColor3 = TEXT, Text = "заново", ZIndex = 7 }, msTop)
    corner(msRb, 6)
    msRb.MouseButton1Click:Connect(function() msReset() end)
    msRb.MouseEnter:Connect(function() tween(msRb, { BackgroundColor3 = ACCENT, TextColor3 = BG }, 0.1) end)
    msRb.MouseLeave:Connect(function() tween(msRb, { BackgroundColor3 = ROW, TextColor3 = TEXT }, 0.12) end)

    S.msBoard = create("Frame", { Size = UDim2.new(1, -2, 1, -26), BackgroundColor3 = BG2, BackgroundTransparency = 0.2,
        BorderSizePixel = 0, ZIndex = 7 }, S.panel)
    corner(S.msBoard, 8)
    local msp = Instance.new("UIPadding", S.msBoard)
    msp.PaddingTop, msp.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
    msp.PaddingLeft, msp.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
    local msg = Instance.new("UIGridLayout", S.msBoard)
    msg.CellSize = UDim2.new(1 / MS_COLS, -3, 1 / MS_ROWS, -3)
    msg.CellPadding = UDim2.fromOffset(3, 3)

    for y = 1, MS_ROWS do
        S.msCells[y] = {}
        for x = 1, MS_COLS do
            local b = create("TextButton", { BackgroundColor3 = ROW, BackgroundTransparency = 0.05, BorderSizePixel = 0,
                AutoButtonColor = false, Active = true, Font = Enum.Font.GothamBlack, TextSize = 14, Text = "",
                TextColor3 = TEXT, ZIndex = 8 }, S.msBoard)
            corner(b, 5)
            local d = create("Frame", { Size = UDim2.fromScale(0.34, 0.34), Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = BAD, BorderSizePixel = 0, Visible = false, ZIndex = 9 }, b)
            corner(d, 999)
            local c = { btn = b, dot = d, x = x, y = y, mine = false, num = 0, revealed = false, flagged = false }
            S.msCells[y][x] = c
            b.InputBegan:Connect(function(i)
                if S.msOver then return end
                if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                    msReveal(c)
                elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
                    msFlag(c)
                end
            end)
            b.MouseEnter:Connect(function()
                if not c.revealed and not S.msOver then
                    b.BackgroundColor3 = ROW:Lerp(WHITE, 0.12)
                    b.BackgroundTransparency = 0
                end
            end)
            b.MouseLeave:Connect(function()
                if not c.revealed and not S.msOver then msPaintIdle(c) end
            end)
        end
    end
    msReset()

    -- Прочее
    S.panel = S.pages.misc
    section("ЗДОРОВЬЕ")
    row("Бессмертие (локально)", S.godHealth, function(v) S.godHealth = v status(v and "бессмертие вкл" or "бессмертие выкл") end, 28)
    section("ЗАЩИТА")
    row("Не трогают kill-блоки", S.protectParts, function(v) setProtect(v) status(v and "защита вкл" or "защита выкл") end, 28)
    section("HUD")
    row("FPS / пинг", S.hudOn, function(v) setHud(v) end)
    section("СОХРАНЕНИЕ")
    button("Сохранить настройки", function()
        if saveNow() then status("сохранено") else status("файлы недоступны", WARN) end
    end, true)
    button("Сбросить сохранение", function()
        if delfile then pcall(delfile, CFG_FILE) end
        S.cfg = nil
        status("сохранение удалено")
    end)

    setTab("look")
    buildHud()

    local drag, ds, sp = false, nil, nil
    head.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then drag, ds, sp = true, i.Position, shell.Position end
    end)
    track(UIS.InputChanged:Connect(function(i)
        if drag and i.UserInputType == Enum.UserInputType.MouseMovement then
            local d = i.Position - ds
            shell.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
    end))

    S.gui.Destroying:Connect(function()
        for _, n in ipairs({ "SleepEnforce", "SleepMove", "SleepDash", "SleepCap", "SleepFov", "SleepRing" }) do
            pcall(function() RunS:UnbindFromRenderStep(n) end)
        end
        for _, n in ipairs({ "SleepMenu", "SleepDash", "SleepHeal", "SleepParry" }) do pcall(function() CAS:UnbindAction(n) end) end
        pcall(espClear)
        if S.ourSky then pcall(function() S.ourSky:Destroy() end) end
        if ringFolder then pcall(function() ringFolder:Destroy() end) end
        for _, e in pairs(windData) do if e.bb then pcall(function() e.bb:Destroy() end) end end
        if S.partsFolder then for _, o in ipairs(S.partsFolder:GetChildren()) do pcall(function() o:Destroy() end) end end
    end)
end

local okB, errB = pcall(build)
if not okB then
    print("[Sleep] ошибка сборки:", tostring(errB))
    showFatal("сборка меню:\n" .. tostring(errB))
end

--===================== клавиши =====================
pcall(function()
    CAS:BindActionAtPriority("SleepMenu", function(_, state)
        if state ~= Enum.UserInputState.Begin or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        setOpen() return Enum.ContextActionResult.Sink
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Z)
end)
pcall(function()
    CAS:BindActionAtPriority("SleepHeal", function(_, state)
        if state ~= Enum.UserInputState.Begin or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        doHeal() return Enum.ContextActionResult.Sink
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.H)
end)

--===================== применение сохранения =====================
if S.cfg then
    task.defer(function()
        local c = S.cfg
        pcall(function()
            if type(c.dashKey) == "string" and Enum.KeyCode[c.dashKey] then S.dashKey = Enum.KeyCode[c.dashKey] end
            if type(c.parryKey) == "string" and Enum.KeyCode[c.parryKey] then S.parryKey = Enum.KeyCode[c.parryKey] end
            if type(c.dashDist) == "number" then S.dashDist = c.dashDist end
            if type(c.dashCool) == "number" then S.dashCool = c.dashCool end
            if type(c.parryRange) == "number" then S.parryRange = c.parryRange end
            if type(c.parryDelay) == "number" then S.parryDelay = c.parryDelay end
            if type(c.parryCool) == "number" then S.parryCool = c.parryCool end
            if c.parryRing == false then S.parryRing = false end
            if c.windOn == false then S.windOn = false end
            if c.windSound == false then S.windSound = false end
            if type(c.windRange) == "number" then S.windRange = c.windRange end
            if type(c.espFill) == "number" then S.espFill = c.espFill end
            if type(c.espOutline) == "boolean" then S.espOutline = c.espOutline end
            if type(c.fov) == "number" then S.fovOffset = c.fov end
            if type(c.cap) == "number" then setCap(c.cap) end
            if type(c.skyFog) == "number" then S.skyFog = c.skyFog end
            if type(c.skyFogStart) == "number" then S.skyFogStart = c.skyFogStart end
            if type(c.skyBrightness) == "number" then S.skyBrightness = c.skyBrightness end
            if type(c.skyClock) == "number" then S.skyClock = c.skyClock end
            if type(c.skyTintR) == "number" and type(c.skyTintG) == "number" and type(c.skyTintB) == "number" then
                S.skyTint = Color3.fromRGB(c.skyTintR, c.skyTintG, c.skyTintB)
            end
            if type(c.skyAmbR) == "number" then
                S.skyAmbient = Color3.fromRGB(c.skyAmbR, c.skyAmbR, c.skyAmbR)
                S.skyOutdoor = S.skyAmbient
            end
            if c.parryAggro == false then S.parryAggro = false end
            if c.parrySpam then S.parrySpam = true end
            if c.parryLmb then S.parryLmb = true end
            if c.autoHeal then S.autoHeal = true end
            if type(c.hudX) == "number" and type(c.hudY) == "number" then
                S.hudPos = Vector2.new(c.hudX, c.hudY)
                if S.hudFrame then S.hudFrame.Position = UDim2.fromOffset(c.hudX, c.hudY) end
            end
            if c.turnFix == false then setTurnFix(false) end
            if c.headless then CONFIG.headless = true enforce() end
            if c.korblox then CONFIG.korbloxRight = true enforce() end
            if c.protect then setProtect(true) end
            if c.godHealth then S.godHealth = true end
            if c.hudOn then setHud(true) end
            if c.dashOn then S.dashOn = true bindDash() end
            if c.espOn then setEsp(true) end
            if c.boost then S.boost = true syncFps() end
            if c.fb then setFullbright(true) end
            if type(c.sky) == "string" and c.sky ~= "off" then applySky(c.sky) end
        end)
    end)
end

pcall(getFolder)
task.wait(1.2)
pcall(enforce)
print("[Sleep] готово v" .. VERSION)

end, function(e)
    local tb = ""
    if debug and debug.traceback then pcall(function() tb = "\n" .. tostring(debug.traceback("", 2)) end) end
    return tostring(e) .. tb
end)

if not okTop then
    print("[Sleep] ОШИБКА:", errTop)
    pcall(showFatal, errTop)
end
