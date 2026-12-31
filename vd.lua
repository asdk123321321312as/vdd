local VERSION = "4.5.1"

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
        f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel = UDim2.new(0, 540, 0, 200), UDim2.fromOffset(20, 20), Color3.fromRGB(14, 9, 22), 0
        f.Parent = g
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
        local t = Instance.new("TextLabel")
        t.Size, t.Position, t.BackgroundTransparency = UDim2.new(1, -16, 1, -16), UDim2.fromOffset(8, 8), 1
        t.Font, t.TextSize, t.TextWrapped, t.TextXAlignment, t.TextYAlignment = Enum.Font.Code, 11, true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
        t.TextColor3 = Color3.fromRGB(200, 170, 255)
        t.Text = "SLEEPSCRIPT ERROR\n\n" .. tostring(msg)
        t.Parent = f
        local b = Instance.new("TextButton")
        b.Size, b.Position, b.BackgroundColor3, b.TextColor3 = UDim2.fromOffset(70, 20), UDim2.new(1, -78, 1, -26), Color3.fromRGB(60, 34, 96), Color3.fromRGB(235, 220, 255)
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
local SndS = ref(game:GetService("SoundService"))
local WS = ref(workspace)
local LP = Players.LocalPlayer
local t0 = 0
while not LP and t0 < 20 do task.wait(0.1) t0 = t0 + 0.1 LP = Players.LocalPlayer end
if not LP then error("LocalPlayer не найден") end
if setthreadidentity then pcall(setthreadidentity, 7) end

local INF = math.huge
local VZERO = Vector3.zero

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
local ACCENT = Color3.fromRGB(158, 96, 255)
local ACCENT2 = Color3.fromRGB(212, 180, 255)
local WHITE = Color3.fromRGB(246, 242, 255)
local BG = Color3.fromRGB(9, 7, 14)
local ROW = Color3.fromRGB(28, 21, 41)
local ROW_HL = Color3.fromRGB(46, 33, 68)
local OFF = Color3.fromRGB(55, 46, 74)
local STROKE = Color3.fromRGB(84, 60, 124)
local TEXT = Color3.fromRGB(240, 235, 255)
local SUB = Color3.fromRGB(158, 144, 190)
local OKC = Color3.fromRGB(126, 232, 174)
local WARN = Color3.fromRGB(240, 200, 96)
local BAD = Color3.fromRGB(255, 84, 96)

local ESP_PLAYER = Color3.fromRGB(190, 110, 255)
local ESP_KILLER = Color3.fromRGB(255, 58, 70)
local ESP_PALLET = Color3.fromRGB(255, 172, 60)
local ESP_WINDOW = Color3.fromRGB(86, 216, 255)

local CONFIG = { korbloxRight = false, headless = false, force = true, turnFix = true }

local S = {
    gui = nil, shell = nil, shellScale = nil, open = false, pages = {}, tabBtns = {}, activeTab = nil,
    panel = nil, categoryLabel = nil, statusLabel = nil, statusToken = 0, shellPos = nil, uiScale = 1,

    hidingNow = false, origT = "SleepOrigT", partsFolder = nil, touchAttr = "SleepOrigTouch",

    baseSpeed = nil, dropSince = nil, lastWrite = nil,
    stunOn = false, stunSince = 0,

    dashOn = false, dashKey = Enum.KeyCode.Q, dashDist = 12, dashCool = 0.6, dashCd = 0,
    dashActive = false, dashT = 0, dashDur = 0.16, dashSpeed = 0, dashDir = nil,
    dashLast = nil, dashBase = nil, dashTail = 0, dashTailSpeed = 0, dashCapturing = false,

    lastHp = nil,

    espOn = false, espPlayers = true, espKiller = true, espObjects = true, espTag = true,
    espFill = 0.45, espOutline = true, objLabelDist = 40,
    espMap = {}, espFolder = nil, objMap = {},

    skyMode = "off", skyStars = 0, skyFog = 600, skyFogStart = 0, skyClock = 1, skyTint = Color3.fromRGB(0, 0, 0),
    skyAmbient = Color3.fromRGB(0, 0, 0), skyOutdoor = Color3.fromRGB(0, 0, 0), skyBrightness = 1,
    skySaved = nil, ourSky = nil, fbOn = false, fbSaved = nil,

    boost = false, shadowsOff = false, fxOff = false, partsOff = false, texOff = false, cap = 240, capOn = false,
    orig = {}, killedFx = {}, killedParts = {}, killedShadow = {}, killedTex = {},
    matSaved = setmetatable({}, { __mode = "k" }),

    hudOn = false, hudFrame = nil, hudFps = nil, hudPing = nil, hudPos = nil,
    protectParts = false, godHealth = false, healthGuard = false,

    infItems = true, infTools = setmetatable({}, { __mode = "k" }), infStash = {},

    fovTarget = 70, fovWriting = false,

    scanCache = {}, scanAt = 0, tmpList = {}, tmpSeen = {},
    plist = {}, plistN = 0,
    enfAcc = 0, enfList = nil, enfAt = 0, bound = false, dirty = false,

    killerCache = nil, killerAt = 0,
}
S.watched = setmetatable({}, { __mode = "k" })
S.hooked = setmetatable({}, { __mode = "k" })
S.charMode = setmetatable({}, { __mode = "k" })
S.cmTries = setmetatable({}, { __mode = "k" })
S.savedCharMesh = setmetatable({}, { __mode = "k" })

--===================== хелперы =====================
local function tween(o, props, t, style, dir)
    if not o then return end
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
local function markDirty() S.dirty = true end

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
    { id = "misc", label = "Проч" },
}

local function rebuildPlayers()
    local n = 0
    for _, p in ipairs(Players:GetPlayers()) do
        n = n + 1
        S.plist[n] = p
    end
    for i = n + 1, S.plistN do S.plist[i] = nil end
    S.plistN = n
end
rebuildPlayers()
track(Players.PlayerAdded:Connect(rebuildPlayers))
track(Players.PlayerRemoving:Connect(rebuildPlayers))

--===================== сохранение =====================
local CFG_DIR, CFG_FILE = "SleepVD", "SleepVD/config.json"
local function canFs() return type(writefile) == "function" and type(readfile) == "function" end
local function saveNow()
    if not canFs() then return false end
    local c = {
        headless = CONFIG.headless, korblox = CONFIG.korbloxRight, force = CONFIG.force, turnFix = CONFIG.turnFix,
        dashOn = S.dashOn, dashKey = S.dashKey.Name, dashDist = S.dashDist, dashCool = S.dashCool,
        espOn = S.espOn, espPlayers = S.espPlayers, espKiller = S.espKiller, espObjects = S.espObjects,
        espTag = S.espTag, espFill = S.espFill, espOutline = S.espOutline, objLabelDist = S.objLabelDist,
        sky = S.skyMode, skyFog = S.skyFog, skyFogStart = S.skyFogStart, skyBrightness = S.skyBrightness,
        skyClock = S.skyClock, skyAmbR = S.skyAmbient.R * 255, skyTintR = S.skyTint.R * 255,
        skyTintG = S.skyTint.G * 255, skyTintB = S.skyTint.B * 255,
        boost = S.boost, shadowsOff = S.shadowsOff, fxOff = S.fxOff,
        partsOff = S.partsOff, texOff = S.texOff, cap = S.cap, fov = S.fovTarget,
        hudOn = S.hudOn, hudX = S.hudPos and S.hudPos.X or nil, hudY = S.hudPos and S.hudPos.Y or nil,
        protect = S.protectParts, godHealth = S.godHealth, fb = S.fbOn, infItems = S.infItems,
        shellX = S.shellPos and S.shellPos.X or nil, shellY = S.shellPos and S.shellPos.Y or nil,
    }
    local ok, data = pcall(function() return game:GetService("HttpService"):JSONEncode(c) end)
    if not ok or not data then return false end
    return pcall(function()
        if isfolder and makefolder and not isfolder(CFG_DIR) then makefolder(CFG_DIR) end
        writefile(CFG_FILE, data)
    end)
end
task.spawn(function()
    while true do
        task.wait(2.5)
        if S.dirty then S.dirty = false pcall(saveNow) end
    end
end)

--===================== загрузка конфига (ДО сборки меню) =====================
if canFs() then
    local ok, raw = pcall(readfile, CFG_FILE)
    if ok and type(raw) == "string" and raw ~= "" then
        local ok2, c = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if ok2 and type(c) == "table" then
            pcall(function()
                if type(c.dashKey) == "string" and Enum.KeyCode[c.dashKey] then S.dashKey = Enum.KeyCode[c.dashKey] end
                if type(c.dashDist) == "number" then S.dashDist = math.clamp(c.dashDist, 6, 40) end
                if type(c.dashCool) == "number" then S.dashCool = math.clamp(c.dashCool, 0.2, 1.5) end
                if type(c.espFill) == "number" then S.espFill = math.clamp(c.espFill, 0.15, 1) end
                if type(c.espOutline) == "boolean" then S.espOutline = c.espOutline end
                if type(c.espPlayers) == "boolean" then S.espPlayers = c.espPlayers end
                if type(c.espKiller) == "boolean" then S.espKiller = c.espKiller end
                if type(c.espTag) == "boolean" then S.espTag = c.espTag end
                if type(c.espObjects) == "boolean" then S.espObjects = c.espObjects end
                if type(c.objLabelDist) == "number" then S.objLabelDist = math.clamp(c.objLabelDist, 5, 200) end
                if c.espOn == true then S.espOn = true end
                if type(c.fov) == "number" then S.fovTarget = math.clamp(c.fov, 40, 120) end
                if type(c.cap) == "number" then S.cap = math.clamp(c.cap, 60, 360) end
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
                if type(c.hudX) == "number" and type(c.hudY) == "number" then S.hudPos = Vector2.new(c.hudX, c.hudY) end
                if type(c.shellX) == "number" and type(c.shellY) == "number" then S.shellPos = Vector2.new(c.shellX, c.shellY) end
                if type(c.sky) == "string" then S.skyMode = c.sky end
                if c.turnFix == false then CONFIG.turnFix = false end
                if c.headless == true then CONFIG.headless = true end
                if c.korblox == true then CONFIG.korbloxRight = true end
                if c.force == false then CONFIG.force = false end
                if c.protect == true then S.protectParts = true end
                if c.godHealth == true then S.godHealth = true end
                if c.hudOn == true then S.hudOn = true end
                if c.dashOn == true then S.dashOn = true end
                if c.boost == true then S.boost = true end
                if c.shadowsOff == false then S.shadowsOff = false else if c.boost then S.shadowsOff = true end end
                if c.fxOff == false then S.fxOff = false else if c.boost then S.fxOff = true end end
                if c.partsOff == false then S.partsOff = false else if c.boost then S.partsOff = true end end
                if c.texOff == false then S.texOff = false else if c.boost then S.texOff = true end end
                if c.fb == true then S.fbOn = true end
                if c.infItems == false then S.infItems = false end
            end)
        end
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
    local ch = WS:GetChildren()
    for i = 1, #ch do
        local m = ch[i]
        if m.Name == name then addModel(list, seen, m)
        elseif m:IsA("Folder") or m:IsA("Model") then
            local kids = m:GetChildren()
            for j = 1, #kids do if kids[j].Name == name then addModel(list, seen, kids[j]) end end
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
    local sc = S.scanCache
    for i = 1, #sc do addModel(S.tmpList, S.tmpSeen, sc[i]) end
    return S.tmpList
end
local function myChar()
    local c = LP.Character
    if c and c:FindFirstChild("Head") then return c end
    if os.clock() - S.scanAt > 0.6 then refreshScan() end
    local sc = S.scanCache
    for i = 1, #sc do if sc[i].Parent and sc[i]:FindFirstChild("Head") then return sc[i] end end
    return nil
end

--===================== свойства / голова =====================
local function hookPart(p)
    if not p or S.hooked[p] then return end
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
    for i = 1, #parts do set[parts[i]] = true end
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
    for i = 1, #parts do
        local p = parts[i]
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

--===================== движение (стан + повороты) =====================
local function speedHum()
    local c = LP.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or not hum.RootPart then return nil end
    return hum, hum.RootPart
end

local function setTurnFix(on)
    CONFIG.turnFix = on
    local hum = speedHum()
    if on then
        if hum then S.baseSpeed = hum.WalkSpeed S.dropSince, S.lastWrite = nil, nil end
    else
        if hum and S.baseSpeed then pcall(function() hum.WalkSpeed = S.baseSpeed end) end
        S.baseSpeed, S.dropSince, S.lastWrite = nil, nil, nil
    end
    markDirty()
end

local STUN_ATTRS = { "Stun", "Stunned", "stun", "stunned", "Ragdoll", "ragdoll", "IsStunned" }

local function stunNow(hum, cur, base)
    if hum.PlatformStand then return true end
    local okS, st = pcall(function() return hum:GetState() end)
    if okS and (st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.FallingDown) then return true end
    local c = hum.Parent
    for i = 1, #STUN_ATTRS do
        local a = STUN_ATTRS[i]
        if hum:GetAttribute(a) == true then return true end
        if c and c:GetAttribute(a) == true then return true end
    end
    if cur <= 0.6 then return true end
    if cur <= math.max(1.6, base * 0.32) and hum.MoveDirection.Magnitude > 0.05 then return true end
    return false
end

local function moveStep(dt)
    if not CONFIG.turnFix then return end
    if S.dashActive or S.dashTail > 0 then return end
    local hum = speedHum()
    if not hum then return end
    if not hum.AutoRotate then pcall(function() hum.AutoRotate = true end) end

    local cur = hum.WalkSpeed
    if S.baseSpeed == nil then S.baseSpeed = cur end
    local base = S.baseSpeed

    if stunNow(hum, cur, base) then
        S.stunOn = true
        S.stunSince = os.clock()
        S.dropSince = nil
        S.lastWrite = nil
        return
    end

    if S.stunOn then
        if os.clock() - S.stunSince < 0.06 then return end
        S.stunOn = false
        if cur > 0.5 then
            base = cur
            S.baseSpeed = cur
        end
        S.lastWrite = nil
        S.dropSince = nil
        return
    end

    local ours = S.lastWrite ~= nil and math.abs(cur - S.lastWrite) <= 0.03
    if not ours then
        S.lastWrite = nil
        if cur > base + 0.05 then
            base = cur
            S.baseSpeed = cur
            S.dropSince = nil
        elseif cur < base - 0.05 then
            S.dropSince = S.dropSince or os.clock()
            local realDrop = cur <= 1 or (base - cur > 6)
            if realDrop and os.clock() - S.dropSince > 0.14 then
                base = cur
                S.baseSpeed = cur
                S.dropSince = nil
            elseif os.clock() - S.dropSince > 0.5 then
                base = cur
                S.baseSpeed = cur
                S.dropSince = nil
            end
        else
            S.dropSince = nil
        end
    end

    if base < 0 then base = 0 end
    if math.abs(cur - base) > 0.02 then
        pcall(function() hum.WalkSpeed = base end)
        S.lastWrite = base
    end
end

--===================== дэш (без отката) =====================
local DASH_TAIL = 0.12
local DASH_MAX_STEP = 1.35

local dashFilter = {}
local dashParams = RaycastParams.new()
dashParams.FilterType = Enum.RaycastFilterType.Exclude
dashParams.FilterDescendantsInstances = dashFilter

local function dashDir()
    local hum = speedHum()
    if hum then
        local mv = hum.MoveDirection
        local flat = Vector3.new(mv.X, 0, mv.Z)
        if flat.Magnitude > 0.1 then return flat.Unit end
    end
    local cam = WS.CurrentCamera
    if not cam then return nil end
    local l = cam.CFrame.LookVector
    local flat = Vector3.new(l.X, 0, l.Z)
    if flat.Magnitude < 0.05 then return nil end
    return flat.Unit
end

local function dashMove(root, dir, amount)
    if amount <= 0 then return false end
    local remain = amount
    dashFilter[1] = LP.Character
    local blocked = false
    while remain > 0.001 do
        local sub = math.min(remain, DASH_MAX_STEP)
        local hit = WS:Raycast(root.Position, dir * (sub + 0.4), dashParams)
        if hit then
            local free = (hit.Position - root.Position).Magnitude - 0.45
            if free > 0.02 then root.CFrame = root.CFrame + dir * math.min(free, sub) end
            blocked = true
            break
        end
        root.CFrame = root.CFrame + dir * sub
        remain = remain - sub
    end
    return blocked
end

local function dashStick(root)
    local half = root.Size.Y / 2
    dashFilter[1] = LP.Character
    local vy = math.min(root.AssemblyLinearVelocity.Y, 0)
    local down = WS:Raycast(root.Position, Vector3.new(0, -(half + 1.1), 0), dashParams)
    if down then
        local ny = down.Position.Y + half + 0.04
        if math.abs(root.Position.Y - ny) <= 1.7 then
            root.CFrame = CFrame.new(root.Position.X, ny, root.Position.Z) * (root.CFrame - root.Position)
            vy = 0
        end
    end
    root.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
end

local function dashStep(dt)
    if S.dashActive then
        local hum, root = speedHum()
        if not hum or not root then
            S.dashActive = false S.dashTail = 0 S.dashBase = nil
            return
        end
        S.dashT = S.dashT + dt
        local speed = S.dashSpeed
        local done = S.dashT >= S.dashDur
        if done then speed = speed * 0.6 end
        local dir = S.dashDir or VZERO
        local blocked = dashMove(root, dir, speed * dt)
        dashStick(root)
        if blocked or done then
            S.dashActive = false
            S.dashTail = DASH_TAIL
            S.dashTailSpeed = speed
            S.dashLast = root.Position
        end
        return
    end

    if S.dashTail > 0 then
        local hum, root = speedHum()
        if not hum or not root then
            S.dashTail = 0 S.dashBase = nil S.dashTailSpeed = 0
            return
        end
        S.dashTail = math.max(S.dashTail - dt, 0)
        local k = S.dashTail / DASH_TAIL
        local base = S.dashBase or hum.WalkSpeed
        local speed = base + (S.dashTailSpeed - base) * k
        dashMove(root, S.dashDir or VZERO, speed * dt)
        dashStick(root)
        if S.dashTail <= 0 then
            pcall(function()
                hum.WalkSpeed = base
                local d = S.dashDir
                if d then
                    local v = root.AssemblyLinearVelocity
                    root.AssemblyLinearVelocity = Vector3.new(d.X * base * 0.8, v.Y, d.Z * base * 0.8)
                end
            end)
            S.baseSpeed = base
            S.lastWrite = nil
            S.dropSince = nil
            S.dashBase = nil
            S.dashTailSpeed = 0
        end
    end
end

local function doDash()
    if not S.dashOn or S.dashActive or S.stunOn or S.dashCapturing or os.clock() < S.dashCd then return end
    local hum, root = speedHum()
    if not hum or not root then return end
    local dir = dashDir()
    if not dir then return end

    local dist = S.dashDist
    dashFilter[1] = LP.Character
    local hit = WS:Raycast(root.Position, dir * (dist + 1), dashParams)
    if hit then dist = math.clamp((hit.Position - root.Position).Magnitude - 0.9, 2, dist) end
    if dist < 1.5 then return end

    S.dashBase = S.baseSpeed or hum.WalkSpeed
    S.dashActive = true
    S.dashTail = 0
    S.dashT = 0
    S.dashDir = dir
    S.dashSpeed = math.clamp(dist / 0.17, 55, 165)
    S.dashDur = dist / S.dashSpeed
    S.dashTailSpeed = S.dashSpeed
    S.dashCd = os.clock() + S.dashCool
    S.dashLast = root.Position

    pcall(function() hum.AutoRotate = true end)
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
    dashMove(root, dir, 0.6)
    dashStick(root)
end

local function bindDash()
    pcall(function() CAS:UnbindAction("SleepDash") end)
    if not S.dashOn then return end
    pcall(function()
        CAS:BindActionAtPriority("SleepDash", function(_, state, input)
            if state ~= Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
            if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
            if input and input.KeyCode ~= S.dashKey then return Enum.ContextActionResult.Pass end
            doDash()
            return Enum.ContextActionResult.Pass
        end, false, Enum.ContextActionPriority.High.Value, S.dashKey)
    end)
end

if not pcall(function() RunS:BindToRenderStep("SleepMove", Enum.RenderPriority.Last.Value - 5, moveStep) end) then
    track(RunS.RenderStepped:Connect(moveStep))
end
if not pcall(function() RunS:BindToRenderStep("SleepDash", Enum.RenderPriority.Last.Value - 3, dashStep) end) then
    track(RunS.RenderStepped:Connect(dashStep))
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

--===================== звук LeftAlt =====================
local ALT_SOUND = "rbxassetid://943422981"
track(UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.LeftAlt then
        local s = Instance.new("Sound")
        s.SoundId, s.Volume = ALT_SOUND, 1
        s.Parent = SndS
        s.Ended:Connect(function() pcall(function() s:Destroy() end) end)
        task.delay(6, function() if s.Parent then pcall(function() s:Destroy() end) end end)
        pcall(function() s:Play() end)
    end
end))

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
    markDirty()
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
local function applyFov()
    local cam = WS.CurrentCamera
    if not cam then return end
    if math.abs(cam.FieldOfView - S.fovTarget) > 0.2 then
        S.fovWriting = true
        pcall(function() cam.FieldOfView = S.fovTarget end)
        S.fovWriting = false
    end
end

local function bindCam(cam)
    if not cam then return end
    track(cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
        if S.fovWriting then return end
        if math.abs(cam.FieldOfView - S.fovTarget) > 0.2 then
            S.fovWriting = true
            pcall(function() cam.FieldOfView = S.fovTarget end)
            S.fovWriting = false
        end
    end))
end

bindCam(WS.CurrentCamera)
track(WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    bindCam(WS.CurrentCamera)
    applyFov()
end))

if not pcall(function() RunS:BindToRenderStep("SleepFov", Enum.RenderPriority.Camera.Value + 2, applyFov) end) then
    track(RunS.RenderStepped:Connect(applyFov))
end

--===================== небо =====================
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
    markDirty()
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
    markDirty()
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
    RunS:BindToRenderStep("SleepEnforce", Enum.RenderPriority.Last.Value - 2, function(dt)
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
    for i = 1, #ROLE_ATTRS do
        local a = ROLE_ATTRS[i]
        local v = plr:GetAttribute(a) or c:GetAttribute(a)
        if type(v) == "string" then
            local l = v:lower()
            if l:find("kill") or l:find("убий") or l:find("hunter") or l:find("monster") then return 100 end
        elseif v == true then sc = sc + 20 end
    end
    local team = plr.Team
    if team then
        local tn = team.Name:lower()
        if tn:find("kill") or tn:find("убий") then return 100 end
    end
    for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then sc = sc + 8 end end
    local bp = plr:FindFirstChildOfClass("Backpack")
    if bp and bp:FindFirstChildOfClass("Tool") then sc = sc + 4 end
    if c:FindFirstChildWhichIsA("Highlight") then sc = sc + 2 end
    return sc
end
local function killerPlr()
    local kc = S.killerCache
    if kc and kc.Parent and kc.Character and os.clock() - S.killerAt < 2 then return kc end
    S.killerAt = os.clock()
    local best, bs = nil, 6
    local list = S.plist
    for i = 1, S.plistN do
        local sc = roleScore(list[i])
        if sc > bs then best, bs = list[i], sc end
    end
    S.killerCache = best
    return best
end
local WEAPON_KEYS = { "dagger", "knife", "blade", "sword", "кинжал", "нож", "меч", "клинок", "weapon", "оружие", "bat", "бита", "axe", "топор", "spear", "копь" }
local function armedPlr(p)
    local c = p and p.Character
    if not c then return false end
    for _, t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") and hasKey(t.Name, WEAPON_KEYS) then return true end
    end
    return false
end
local function killerNow()
    local k = killerPlr()
    if k and k.Character then return k end
    local _, mine = speedHum()
    if not mine then return nil end
    local best, bd = nil, INF
    local list = S.plist
    for i = 1, S.plistN do
        local p = list[i]
        if p ~= LP and armedPlr(p) then
            local c = p.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            if r then
                local d = (r.Position - mine.Position).Magnitude
                if d < bd then best, bd = p, d end
            end
        end
    end
    return best
end
task.spawn(function()
    while true do
        task.wait(0.5)
        S.killerRef = killerNow()
    end
end)

--===================== ESP =====================
local function espFolder()
    if S.espFolder and S.espFolder.Parent then return S.espFolder end
    local f = Instance.new("Folder")
    f.Name = "SleepESP"
    f.Parent = LP:FindFirstChild("PlayerGui") or S.gui or WS
    S.espFolder = f
    return f
end
local function pespPaint(p)
    local e = S.espMap[p]
    if not e then return end
    local killer = (p == S.killerRef)
    local col = killer and ESP_KILLER or ESP_PLAYER
    local hl = e.hl
    if hl then
        hl.FillColor = col
        hl.OutlineColor = col
        hl.FillTransparency = S.espFill
        hl.OutlineTransparency = S.espOutline and 0.05 or 1
    end
    local lb = e.label
    if lb then lb.TextColor3 = col end
end
local function pespMakeTag(head, name)
    local bb = Instance.new("BillboardGui")
    bb.Name = "SleepTag"
    bb.Size = UDim2.fromOffset(230, 26)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 400
    bb.LightInfluence = 0
    bb.Adornee = head
    bb.Parent = espFolder()
    local l = Instance.new("TextLabel")
    l.Name = "Label"
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextSize = 13
    l.TextColor3 = ESP_PLAYER
    l.TextStrokeTransparency = 0.35
    l.TextStrokeColor3 = BG
    l.Text = name
    l.Parent = bb
    return bb, l
end
local function pespAdd(p)
    if p == LP then return end
    local c = p.Character
    if not c or not c:FindFirstChildOfClass("Humanoid") or not c:FindFirstChild("Head") then return end
    if S.espMap[p] then return end
    local e = { char = c }
    local hl = Instance.new("Highlight")
    hl.Name = "SleepPHL"
    hl.Adornee = c
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.OutlineTransparency = 0
    hl.FillTransparency = S.espFill
    hl.Parent = espFolder()
    e.hl = hl
    if S.espTag then
        local bb, l = pespMakeTag(c:FindFirstChild("Head"), p.Name)
        e.tag, e.label = bb, l
    end
    S.espMap[p] = e
    pespPaint(p)
end
local function pespClearEntry(p)
    local e = S.espMap[p]
    if not e then return end
    if e.hl then pcall(function() e.hl:Destroy() end) end
    if e.tag then pcall(function() e.tag:Destroy() end) end
    S.espMap[p] = nil
end
local function pespClearAll()
    for p in pairs(S.espMap) do pespClearEntry(p) end
end
local function espRefreshColors()
    for p in pairs(S.espMap) do pespPaint(p) end
end

-- палеты / окна
local PALLET_KEYS = { "pallet", "pallete", "palllet", "палет", "паллет", "доск" }
local WINDOW_KEYS = { "window", "vault", "vaultable", "окно", "прыж", "ledge", "перелаз" }
local function objKind(name)
    local l = name:lower()
    for i = 1, #PALLET_KEYS do if l:find(PALLET_KEYS[i], 1, true) then return "pallet" end end
    for i = 1, #WINDOW_KEYS do if l:find(WINDOW_KEYS[i], 1, true) then return "window" end end
    return nil
end
local function objPart(inst)
    if inst:IsA("BasePart") then return inst end
    return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
end
local function objClear(inst)
    local e = S.objMap[inst]
    if not e then return end
    if e.hl then pcall(function() e.hl:Destroy() end) end
    if e.tag then pcall(function() e.tag:Destroy() end) end
    S.objMap[inst] = nil
end
local function objAdd(inst, kind)
    if S.objMap[inst] then return end
    local part = objPart(inst)
    if not part then return end
    local col = kind == "pallet" and ESP_PALLET or ESP_WINDOW
    local e = { kind = kind, part = part, base = kind == "pallet" and "ПАЛЕТ" or "ОКНО" }
    local hl = Instance.new("Highlight")
    hl.Name = "SleepOHL"
    hl.Adornee = inst
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.FillTransparency = S.espFill
    hl.OutlineTransparency = S.espOutline and 0.05 or 1
    hl.FillColor, hl.OutlineColor = col, col
    hl.Parent = espFolder()
    e.hl = hl
    local bb = Instance.new("BillboardGui")
    bb.Name = "SleepOTag"
    bb.Size = UDim2.fromOffset(110, 18)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 400
    bb.LightInfluence = 0
    bb.Adornee = part
    bb.Parent = espFolder()
    local l = Instance.new("TextLabel")
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextSize = 10
    l.TextColor3 = col
    l.TextStrokeTransparency = 0.45
    l.TextStrokeColor3 = BG
    l.Text = e.base
    l.Enabled = false
    l.Parent = bb
    e.tag, e.label = bb, l
    S.objMap[inst] = e
end

local function setEsp(on)
    S.espOn = on
    if not on then
        pespClearAll()
        for inst in pairs(S.objMap) do objClear(inst) end
    else
        local list = S.plist
        for i = 1, S.plistN do pcall(pespAdd, list[i]) end
    end
    markDirty()
end
local function setEspTag(on)
    S.espTag = on
    for p, e in pairs(S.espMap) do
        if on then
            local h = p.Character and p.Character:FindFirstChild("Head")
            if not e.tag and h then
                local bb, l = pespMakeTag(h, p.Name)
                e.tag, e.label = bb, l
                pespPaint(p)
            end
        elseif e.tag then
            pcall(function() e.tag:Destroy() end)
            e.tag, e.label = nil, nil
        end
    end
    for _, e in pairs(S.objMap) do
        if e.label then e.label.Enabled = on end
    end
    markDirty()
end

local function espWatchPlayer(p)
    if p == LP then return end
    track(p.CharacterAdded:Connect(function()
        task.delay(0.5, function()
            if S.espOn and (S.espPlayers or (S.espKiller and p == S.killerRef)) then pcall(pespAdd, p) end
        end)
    end))
end
for i = 1, S.plistN do pcall(espWatchPlayer, S.plist[i]) end
track(Players.PlayerAdded:Connect(function(p) pcall(espWatchPlayer, p) end))
track(Players.PlayerRemoving:Connect(function(p) pespClearEntry(p) end))

task.spawn(function()
    while true do
        task.wait(0.25)
        local originPos
        local _, rootNow = speedHum()
        if rootNow then originPos = rootNow.Position end

        local playersOn = S.espOn and (S.espPlayers or S.espKiller)
        if not playersOn then
            if next(S.espMap) then pespClearAll() end
        else
            for p, e in pairs(S.espMap) do
                if not p.Parent or p == LP or not p.Character or e.char ~= p.Character then pespClearEntry(p) end
            end
            local list = S.plist
            for i = 1, S.plistN do
                local p = list[i]
                local want = p ~= LP and (S.espPlayers or (S.espKiller and p == S.killerRef))
                if want then
                    if not S.espMap[p] then pcall(pespAdd, p) end
                    local e = S.espMap[p]
                    if e then
                        pespPaint(p)
                        local lb = e.label
                        if lb then
                            local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                            local d = (r and originPos) and math.floor((r.Position - originPos).Magnitude + 0.5) or 0
                            lb.Text = (p == S.killerRef and "УБИЙЦА  " or "") .. p.Name .. "  [" .. d .. "м]"
                        end
                    end
                elseif S.espMap[p] then
                    pespClearEntry(p)
                end
            end
        end

        if S.espOn and S.espObjects then
            for inst, e in pairs(S.objMap) do
                if not inst.Parent then
                    objClear(inst)
                elseif e.label and e.part then
                    local d = originPos and math.floor((e.part.Position - originPos).Magnitude + 0.5) or 0
                    local show = S.espTag and d <= S.objLabelDist
                    if e.label.Enabled ~= show then e.label.Enabled = show end
                    if show then e.label.Text = e.base .. "  [" .. d .. "м]" end
                end
            end
        elseif next(S.objMap) then
            for inst in pairs(S.objMap) do objClear(inst) end
        end
    end
end)

-- скан палет / окон
task.spawn(function()
    while true do
        task.wait(2)
        if S.espOn and S.espObjects then
            local seen = {}
            local list = WS:GetDescendants()
            for i = 1, #list do
                local d = list[i]
                if (d:IsA("BasePart") or d:IsA("Model")) and not S.objMap[d] then
                    local kind = objKind(d.Name)
                    if kind then
                        local anc = d:FindFirstAncestorOfClass("Model")
                        if not (anc and Players:GetPlayerFromCharacter(anc)) then
                            seen[d] = true
                            pcall(objAdd, d, kind)
                        end
                    end
                elseif S.objMap[d] then seen[d] = true end
                if i % 400 == 0 then task.wait() end
            end
            for inst in pairs(S.objMap) do if not inst.Parent or not seen[inst] then objClear(inst) end end
        end
    end
end)

--===================== бесконечные предметы =====================
local INF_KEYS = { "use", "charge", "ammo", "durability", "count", "quantity", "left", "remaining", "battery", "fuel", "energy", "times", "time" }
local function infKey(name)
    local l = name:lower()
    if l:find("max", 1, true) then return false end
    if l:find("cool", 1, true) then return false end
    for i = 1, #INF_KEYS do if l:find(INF_KEYS[i], 1, true) then return true end end
    return false
end
local function infWatch(t)
    if not t or S.infTools[t] then return end
    local rec = { attr = {}, obj = {} }
    S.infTools[t] = rec
    local name = t.Name
    if not S.infStash[name] then
        local okc, cl = pcall(function() return t:Clone() end)
        if okc and cl then S.infStash[name] = { clone = cl, at = 0 } end
    end
    local function bump(k, v)
        if type(v) ~= "number" then return end
        rec.attr[k] = math.max(rec.attr[k] or 0, v)
    end
    for n, v in pairs(t:GetAttributes()) do if infKey(n) then bump(n, v) end end
    for _, d in ipairs(t:GetDescendants()) do
        if d:IsA("IntValue") or d:IsA("NumberValue") then
            if infKey(d.Name) then rec.obj[d] = math.max(rec.obj[d] or 0, d.Value) end
        end
    end
    track(t.AttributeChanged:Connect(function(n)
        if not S.infItems then return end
        local v = t:GetAttribute(n)
        if type(v) ~= "number" or not infKey(n) then return end
        local mx = rec.attr[n] or 0
        if v < mx - 0.001 then
            task.defer(function() if t.Parent then pcall(function() t:SetAttribute(n, mx) end) end end)
        elseif v > mx then
            rec.attr[n] = v
        end
    end))
    track(t.DescendantAdded:Connect(function(d)
        if (d:IsA("IntValue") or d:IsA("NumberValue")) and infKey(d.Name) then
            rec.obj[d] = math.max(rec.obj[d] or 0, d.Value)
        end
    end))
end
local function infEnforce(t)
    local rec = S.infTools[t]
    if not rec then return end
    for n, mx in pairs(rec.attr) do
        local v = t:GetAttribute(n)
        if type(v) == "number" and v < mx - 0.001 then pcall(function() t:SetAttribute(n, mx) end) end
    end
    for inst, mx in pairs(rec.obj) do
        if inst.Parent then
            if inst:IsA("IntValue") or inst:IsA("NumberValue") then
                if inst.Value < mx - 0.001 then pcall(function() inst.Value = mx end) end
            end
        end
    end
end
task.spawn(function()
    while true do
        task.wait(0.4)
        if S.infItems then
            local c = LP.Character
            local bp = LP:FindFirstChildOfClass("Backpack")
            for _, holder in ipairs({ c, bp }) do
                if holder then
                    for _, t in ipairs(holder:GetChildren()) do
                        if t:IsA("Tool") then
                            infWatch(t)
                            infEnforce(t)
                        end
                    end
                end
            end
            local now = os.clock()
            for name, data in pairs(S.infStash) do
                local alive = false
                if c and c:FindFirstChild(name) then alive = true end
                if bp and bp:FindFirstChild(name) then alive = true end
                if not alive and data.clone and (c or bp) and now - (data.at or 0) > 1 then
                    data.at = now
                    local okc, cl = pcall(function() return data.clone:Clone() end)
                    if okc and cl then
                        cl.Parent = bp or c
                        infWatch(cl)
                    end
                end
            end
        end
    end
end)

--===================== GUI утилиты =====================
local W_SHELL, H_SHELL = 512, 352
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
    s.Thickness, s.Transparency = thick or 1, 0.28
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, a) })
    g.Parent = s
    return s, g
end
local function ripple(parent)
    local r = create("Frame", { Size = UDim2.fromOffset(5, 5), Position = UDim2.new(0.5, -2, 0.5, -2),
        BackgroundColor3 = ACCENT2, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 20 }, parent)
    corner(r, 999)
    tween(r, { Size = UDim2.fromOffset(170, 170), Position = UDim2.new(0.5, -85, 0.5, -85), BackgroundTransparency = 1 }, 0.42)
    task.delay(0.46, function() pcall(function() r:Destroy() end) end)
end
local function section(text)
    local f = create("Frame", { Size = UDim2.new(1, -2, 0, 14), BackgroundTransparency = 1, ZIndex = 7 }, S.panel)
    local l = create("TextLabel", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = ACCENT2,
        TextXAlignment = Enum.TextXAlignment.Left, Text = text }, f)
    local line = create("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = STROKE, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, f)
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
    local bar = create("Frame", { Size = UDim2.new(0, 2, 1, -14), Position = UDim2.fromOffset(0, 7),
        BackgroundColor3 = ACCENT, BackgroundTransparency = 1, BorderSizePixel = 0 }, r)
    corner(bar, 999)
    create("TextLabel", { Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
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
        markDirty()
        task.spawn(function() pcall(cb, state) end)
    end)
    btn.MouseButton1Down:Connect(function() ripple(r) tween(sc, { Scale = 0.98 }, 0.08) end)
    btn.MouseButton1Up:Connect(function() tween(sc, { Scale = 1.015 }, 0.15) end)
    btn.MouseEnter:Connect(function()
        tween(r, { BackgroundColor3 = ROW_HL, BackgroundTransparency = 0 }, 0.12)
        tween(bar, { BackgroundTransparency = 0 }, 0.12)
        tween(sc, { Scale = 1.012 }, 0.15)
    end)
    btn.MouseLeave:Connect(function()
        tween(r, { BackgroundColor3 = ROW, BackgroundTransparency = 0.14 }, 0.14)
        tween(bar, { BackgroundTransparency = 1 }, 0.14)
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
    btn.MouseEnter:Connect(function() tween(r, { BackgroundColor3 = ROW_HL, BackgroundTransparency = 0 }, 0.12) end)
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
        markDirty()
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
    create("TextLabel", { Size = UDim2.new(1, -58, 0, 14), Position = UDim2.fromOffset(12, 5), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, r)
    local v = create("TextLabel", { Size = UDim2.fromOffset(46, 14), Position = UDim2.new(1, -53, 0, 5),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = ACCENT2,
        TextXAlignment = Enum.TextXAlignment.Right, Text = fmt and fmt(default) or tostring(default) }, r)
    local bar = create("Frame", { Size = UDim2.new(1, -22, 0, 4), Position = UDim2.fromOffset(11, 26),
        BackgroundColor3 = OFF, BorderSizePixel = 0 }, r)
    corner(bar, 999)
    local rel0 = math.clamp((default - min) / (max - min), 0, 1)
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
        markDirty()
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

--===================== меню =====================
local function setOpen(force)
    if not S.shell then return end
    S.open = force ~= nil and force or not S.open
    if S.open then
        S.shell.Visible = true
        S.shellScale.Scale = 0.9 * S.uiScale
        tween(S.shellScale, { Scale = S.uiScale }, 0.32, Enum.EasingStyle.Back)
    else
        tween(S.shellScale, { Scale = S.uiScale * 0.94 }, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        task.delay(0.16, function()
            if not S.open and S.shell then S.shell.Visible = false end
        end)
    end
end
local function setTab(id)
    S.activeTab = id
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
            tween(b, { BackgroundColor3 = ROW, TextColor3 = SUB, BackgroundTransparency = 0.08 }, 0.13)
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
    markDirty()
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
        Font = Enum.Font.GothamBold, TextSize = 7, TextColor3 = ACCENT2, TextXAlignment = Enum.TextXAlignment.Left, Text = "SLEEP STATS" }, S.hudFrame)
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
            markDirty()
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
        BackgroundColor3 = BG, BackgroundTransparency = 0.03, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 1 }, S.gui)
    corner(shell, 14)
    S.shell = shell
    S.shellScale = Instance.new("UIScale", shell)

    local bg = Instance.new("UIGradient")
    bg.Rotation = 130
    bg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 14, 38)),
        ColorSequenceKeypoint.new(0.5, BG),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 16, 46)),
    })
    bg.Parent = shell

    local topLine = create("Frame", { Size = UDim2.new(1, -28, 0, 2), Position = UDim2.fromOffset(14, 0),
        BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 9 }, shell)
    local tlg = Instance.new("UIGradient")
    tlg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, ACCENT),
        ColorSequenceKeypoint.new(0.5, WHITE),
        ColorSequenceKeypoint.new(1, ACCENT),
    })
    tlg.Parent = topLine

    local st, stg = stroke(shell, ACCENT, ACCENT2, 1.1)
    task.spawn(function()
        local dir = 1
        while st.Parent do
            tween(stg, { Offset = Vector2.new(dir * 0.45, 0) }, 2.6, Enum.EasingStyle.Sine)
            task.wait(2.7)
            dir = -dir
        end
    end)

    local head = create("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 8 }, shell)
    local accentBar = create("Frame", { Size = UDim2.fromOffset(3, 20), Position = UDim2.fromOffset(13, 12),
        BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 9 }, head)
    corner(accentBar, 999)
    local glow = Instance.new("UIStroke", accentBar)
    glow.Color = ACCENT2 glow.Thickness = 2 glow.Transparency = 0.45
    task.spawn(function()
        while accentBar.Parent do
            tween(glow, { Transparency = 0.9, Thickness = 5 }, 1.05, Enum.EasingStyle.Sine) task.wait(1.1)
            tween(glow, { Transparency = 0.3, Thickness = 1.5 }, 1.05, Enum.EasingStyle.Sine) task.wait(1.1)
        end
    end)
    create("TextLabel", { Position = UDim2.fromOffset(24, 11), Size = UDim2.fromOffset(110, 24), BackgroundTransparency = 1,
        Text = "SLEEPSCRIPT", TextColor3 = ACCENT2, TextSize = 15, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 }, head)
    create("TextLabel", { Position = UDim2.fromOffset(138, 15), Size = UDim2.fromOffset(60, 16), BackgroundTransparency = 1,
        Text = "v" .. VERSION, TextColor3 = SUB, TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9 }, head)
    local close = create("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -36, 0, 9), BackgroundColor3 = ROW,
        BackgroundTransparency = 0.1, Text = "×", TextColor3 = TEXT, TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 9 }, head)
    corner(close, 8)
    close.MouseButton1Click:Connect(function() setOpen(false) end)
    close.MouseEnter:Connect(function() tween(close, { BackgroundColor3 = ACCENT, BackgroundTransparency = 0, TextColor3 = BG }, 0.12) end)
    close.MouseLeave:Connect(function() tween(close, { BackgroundColor3 = ROW, BackgroundTransparency = 0.1, TextColor3 = TEXT }, 0.12) end)

    local tabBar = create("Frame", { Position = UDim2.fromOffset(8, 46), Size = UDim2.new(1, -16, 0, 26), BackgroundTransparency = 1, ZIndex = 8 }, shell)
    local tl = Instance.new("UIListLayout")
    tl.FillDirection, tl.Padding, tl.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 3), Enum.SortOrder.LayoutOrder
    tl.Parent = tabBar
    create("Frame", { Position = UDim2.fromOffset(8, 76), Size = UDim2.new(1, -16, 0, 1), BackgroundColor3 = STROKE,
        BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 7 }, shell)
    S.categoryLabel = create("TextLabel", { Position = UDim2.fromOffset(9, 80), Size = UDim2.new(1, -18, 0, 16), BackgroundTransparency = 1,
        Text = "ВНЕШНОСТЬ", TextColor3 = ACCENT2, TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, shell)

    for i, t in ipairs(TABS) do
        local b = create("TextButton", { Name = t.id, Size = UDim2.new(1 / #TABS, -3, 1, 0), LayoutOrder = i, BackgroundColor3 = ROW,
            BackgroundTransparency = 0.08, Text = t.label, TextColor3 = SUB, TextSize = 8,
            Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 8 }, tabBar)
        corner(b, 7)
        S.tabBtns[t.id] = b
        b.MouseButton1Click:Connect(function() setTab(t.id) end)
        b.MouseEnter:Connect(function() if S.activeTab ~= t.id then tween(b, { BackgroundTransparency = 0 }, 0.12) end end)
        b.MouseLeave:Connect(function() if S.activeTab ~= t.id then tween(b, { BackgroundTransparency = 0.08 }, 0.13) end end)
        local p = create("ScrollingFrame", { Size = UDim2.new(1, -16, 1, -164), Position = UDim2.fromOffset(8, 102),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = ACCENT,
            ScrollBarImageTransparency = 0.35, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 7 }, shell)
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
    section("ПОДСВЕТКА")
    row("ESP вкл", S.espOn, function(v) setEsp(v) status(v and "esp вкл" or "esp выкл") end)
    row("Игроки (фиолет)", S.espPlayers, function(v) S.espPlayers = v end, 28)
    row("Убийца (красный)", S.espKiller, function(v) S.espKiller = v end, 28)
    row("Палеты и окна", S.espObjects, function(v)
        S.espObjects = v
        if not v then for inst in pairs(S.objMap) do objClear(inst) end end
        status(v and "объекты вкл" or "объекты выкл")
    end, 28)
    row("Ник + дистанция", S.espTag, function(v) setEspTag(v) end, 28)
    row("Обводка", S.espOutline, function(v) S.espOutline = v espRefreshColors() end, 28)
    slider("Заливка", 0.15, 1, S.espFill, function(v) S.espFill = v espRefreshColors() end, 0.05,
        function(v) return math.floor((1 - v) * 100) .. "%" end)
    slider("Подписи объектов", 5, 200, S.objLabelDist, function(v) S.objLabelDist = v end, 5,
        function(v) return v .. "м" end)

    -- Движение
    S.panel = S.pages.move
    section("ДЭШ")
    row("Дэш", S.dashOn, function(v) S.dashOn = v S.dashActive = false S.dashTail = 0 bindDash() status(v and "дэш вкл" or "дэш выкл") end)
    slider("Дистанция", 6, 40, S.dashDist, function(v) S.dashDist = v end, 1)
    slider("Перезарядка", 0.2, 1.5, S.dashCool, function(v) S.dashCool = v end, 0.1, function(v) return string.format("%.1f", v) .. "с" end)
    local dkBtn = button("Клавиша дэша: " .. S.dashKey.Name, function()
        status("нажми клавишу")
        captureKey(function(k) S.dashKey = k dkBtn.Text = "Клавиша дэша: " .. k.Name bindDash() markDirty() end, "dashCapturing")
    end)
    section("ПОВОРОТЫ")
    row("Убрать замедление в поворотах", CONFIG.turnFix, function(v) setTurnFix(v) status(v and "штраф поворота снят" or "штраф поворота обычный") end)

    -- FOV
    S.panel = S.pages.fov
    section("ПОЛЕ ЗРЕНИЯ")
    slider("FOV", 40, 120, S.fovTarget, function(v)
        S.fovTarget = math.clamp(v, 40, 120)
        applyFov()
    end, 1)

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
    section("СВЕТ")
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

    -- Прочее
    S.panel = S.pages.misc
    section("СТАТИСТИКА")
    row("Пинг и FPS", S.hudOn, function(v) setHud(v) end)
    section("ПРЕДМЕТЫ")
    row("Бесконечные предметы", S.infItems, function(v)
        S.infItems = v
        status(v and "предметы бесконечны" or "предметы обычные")
    end)
    section("ЗАЩИТА")
    row("Защита от шипов", S.protectParts, function(v) setProtect(v) end)
    row("Бесконечное HP", S.godHealth, function(v) S.godHealth = v end, 28)

    setTab("look")
    buildHud()

    -- держим окно в экране: позиция считается от центра
    local function shellLimits()
        local cam = WS.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local w = shell.Size.X.Offset * S.uiScale
        local h = shell.Size.Y.Offset * S.uiScale
        return vp, math.max(vp.X / 2 - w / 2, 0), math.max(vp.Y / 2 - h / 2, 0)
    end
    local function clampShell()
        local vp, mx, my = shellLimits()
        local px = math.clamp(shell.Position.X.Offset, -mx, mx)
        local py = math.clamp(shell.Position.Y.Offset, -my, my)
        shell.Position = UDim2.new(0.5, px, 0.5, py)
    end
    local function fitScale()
        local cam = WS.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        S.uiScale = math.clamp(math.min(vp.X / 620, vp.Y / 430), 0.72, 1.2)
        if S.open then S.shellScale.Scale = S.uiScale end
        local w = math.clamp(math.floor(vp.X * 0.72), 380, W_SHELL)
        local h = math.clamp(math.floor(vp.Y * 0.82), 300, H_SHELL)
        shell.Size = UDim2.fromOffset(w, h)
        clampShell()
    end
    fitScale()
    local cam = WS.CurrentCamera
    if cam then track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)) end
    track(WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        local c = WS.CurrentCamera
        if c then track(c:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)) end
        fitScale()
    end))

    local drag, ds, sp = false, nil, nil
    head.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then drag, ds, sp = true, i.Position, shell.Position end
    end)
    track(UIS.InputChanged:Connect(function(i)
        if not drag or i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d = i.Position - ds
        local _, mx, my = shellLimits()
        shell.Position = UDim2.new(0.5,
            math.clamp(sp.X.Offset + d.X, -mx, mx),
            0.5,
            math.clamp(sp.Y.Offset + d.Y, -my, my))
    end))
    track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 and drag then
            drag = false
            S.shellPos = Vector2.new(shell.Position.X.Offset, shell.Position.Y.Offset)
            markDirty()
        end
    end))

    if S.shellPos then
        shell.Position = UDim2.new(0.5, S.shellPos.X, 0.5, S.shellPos.Y)
        clampShell()
    end

    S.gui.Destroying:Connect(function()
        pcall(saveNow)
        for _, n in ipairs({ "SleepEnforce", "SleepMove", "SleepDash", "SleepCap", "SleepFov" }) do
            pcall(function() RunS:UnbindFromRenderStep(n) end)
        end
        for _, n in ipairs({ "SleepMenu", "SleepDash" }) do pcall(function() CAS:UnbindAction(n) end) end
        pcall(pespClearAll)
        for inst in pairs(S.objMap) do pcall(objClear, inst) end
        if S.espFolder then pcall(function() S.espFolder:Destroy() end) end
        if S.ourSky then pcall(function() S.ourSky:Destroy() end) end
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
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.RightShift)
end)

--===================== применение загруженного =====================
task.defer(function()
    applyFov()
    if CONFIG.headless or CONFIG.korbloxRight then enforce() end
    if S.protectParts then setProtect(true) end
    if S.hudOn then setHud(true) end
    if S.dashOn then bindDash() end
    if S.espOn then setEsp(true) end
    if S.boost then syncFps() end
    if S.fbOn then setFullbright(true) end
    if S.skyMode ~= "off" then applySky(S.skyMode) end
    if not CONFIG.turnFix then setTurnFix(false) end
end)

--===================== слежение за персонажем =====================
local function watchChar(char)
    if not char or S.watched[char] then return end
    S.watched[char] = true
    S.cmTries[char], S.charMode[char] = nil, nil
    S.baseSpeed, S.dropSince, S.lastWrite = nil, nil, nil
    S.stunOn, S.stunSince = false, 0
    S.dashActive, S.dashBase, S.dashLast, S.dashTail = false, nil, nil, 0
    pcall(enforce)
    for _, d in ipairs({ 0.3, 0.8, 1.6 }) do task.delay(d, enforce) end
    track(char.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then
            hookPart(d)
            if S.boost then pcall(flatPart, d) end
        elseif d:IsA("Tool") then
            pcall(infWatch, d)
        end
    end))
    track(char.ChildAdded:Connect(function(d)
        if d:IsA("CharacterMesh") and d.BodyPart == Enum.BodyPart.RightLeg and CONFIG.korbloxRight and not d.Name:match("^SleepKorblox") then
            pcall(function() d:Destroy() end)
        end
        if d:IsA("Tool") then pcall(infWatch, d) end
    end))
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        if CONFIG.turnFix then S.baseSpeed = hum.WalkSpeed end
        pcall(function() hum.AutoRotate = true end)
        S.lastHp = hum.Health
        track(hum:GetPropertyChangedSignal("Health"):Connect(function()
            local hp = hum.Health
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
if LP.Character then pcall(watchChar, LP.Character) end
track(LP.CharacterAdded:Connect(function(c) pcall(watchChar, c) end))
task.spawn(function()
    while true do
        task.wait(0.8)
        local c = myChar()
        if c and not S.watched[c] then pcall(watchChar, c) end
    end
end)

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
