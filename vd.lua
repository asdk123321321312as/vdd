--[[  Sleepscript VD  ·  single file
  RightShift — меню      Z — змейка (открывает меню на вкладке)      X — третье лицо
  F — снятие с крюка     Q — дэш
  Палитра: чёрный / белый / фиолетовый.  Всё в одном файле, без вложений.
]]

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
        f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel = UDim2.new(0, 540, 0, 200), UDim2.fromOffset(20, 20), Color3.fromRGB(16, 12, 24), 0
        f.Parent = g
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
        local t = Instance.new("TextLabel")
        t.Size, t.Position, t.BackgroundTransparency = UDim2.new(1, -16, 1, -16), UDim2.fromOffset(8, 8), 1
        t.Font, t.TextSize, t.TextWrapped, t.TextXAlignment, t.TextYAlignment = Enum.Font.Code, 11, true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
        t.TextColor3 = Color3.fromRGB(200, 170, 255)
        t.Text = "SLEEPSCRIPT ERROR\n\n" .. tostring(msg)
        t.Parent = f
        local b = Instance.new("TextButton")
        b.Size, b.Position, b.BackgroundColor3, b.TextColor3 = UDim2.fromOffset(70, 20), UDim2.new(1, -78, 1, -26), Color3.fromRGB(52, 36, 74), Color3.fromRGB(230, 220, 255)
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
local ACCENT = Color3.fromRGB(139, 92, 246)
local ACCENT2 = Color3.fromRGB(196, 181, 253)
local WHITE = Color3.fromRGB(245, 243, 255)
local BG = Color3.fromRGB(10, 9, 14)
local BG2 = Color3.fromRGB(17, 15, 24)
local ROW = Color3.fromRGB(26, 23, 36)
local OFF = Color3.fromRGB(58, 54, 72)
local STROKE = Color3.fromRGB(62, 54, 84)
local TEXT = Color3.fromRGB(240, 238, 250)
local SUB = Color3.fromRGB(148, 142, 168)
local OKC = Color3.fromRGB(130, 226, 168)
local WARN = Color3.fromRGB(240, 202, 96)
local BAD = Color3.fromRGB(236, 96, 110)

local CYCLE = {
    Color3.fromRGB(160, 110, 255), Color3.fromRGB(255, 110, 200), Color3.fromRGB(255, 90, 90),
    Color3.fromRGB(96, 226, 255), Color3.fromRGB(120, 240, 160), Color3.fromRGB(255, 214, 96),
    Color3.fromRGB(255, 255, 255),
}

local CONFIG = { korbloxRight = false, headless = false, force = true, infJump = false, jumpLimit = -1, noclip = false, turnFix = true }

local S = {
    gui = nil, shell = nil, shellScale = nil, open = false, pages = {}, tabBtns = {}, activeTab = nil,
    panel = nil, categoryLabel = nil, statusLabel = nil, statusToken = 0, logBox = nil, logLines = {},

    accCurrent = 0, accOffsetY = 0, accAttr = "SleepHatPart", accLast = "не запускалось",
    accTemplate = nil, accState = "idle", accMountAt = 0, accFailAt = 0, accCache = {},
    accAlpha = 0, accGen = 0, accNode = nil, accHead = nil, accHandle = nil, accList = {},
    accMode = nil, accWeld = nil, nativeFails = 0, accTick = 0, accHeadAt = 0,
    hidingNow = false, origT = "SleepOrigT", partsFolder = nil, touchAttr = "SleepOrigTouch",

    noclipSaved = {}, noclipLock = false,
    speedOn = false, speedVal = 32, speedMode = "velocity", speedSaved = nil, speedWrite = false,

    dashOn = false, dashKey = Enum.KeyCode.Q, dashDist = 12, dashCool = 0.6, dashCd = 0,
    dashActive = false, dashT = 0, dashDur = 0.14, dashSpeed = 0, dashLeft = 0, dashDir = nil,
    dashCapturing = false, dashKeyBtn = nil,

    spinOn = false, spinSpeed = 720, spinYaw = 0,

    espOn = false, espCat = { player = true, killer = true, gen = true, obj = true },
    espColor = { player = CYCLE[1], killer = CYCLE[3], gen = CYCLE[6], obj = CYCLE[4] },
    espAlpha = 0.82, espWidth = 0.55, espFolder = nil, espMap = { player = {}, killer = {}, gen = {}, obj = {} },
    espLast = 0, espScan = 0, espSeen = {},

    skyMode = "off", skyStars = 0, skyFog = 600, skyClock = 1, skyTint = Color3.fromRGB(0, 0, 0),
    skyAmbient = Color3.fromRGB(0, 0, 0), skyOutdoor = Color3.fromRGB(0, 0, 0), skyBrightness = 1,
    skySaved = nil, ourSky = nil, custom = false,
    fbOn = false, fbSaved = nil,

    boost = false, shadowsOff = false, fxOff = false, partsOff = false, texOff = false, cap = 240, capOn = false,
    orig = {}, killedFx = {}, killedParts = {}, killedShadow = {}, killedTex = {},
    matSaved = setmetatable({}, { __mode = "k" }),

    hookOn = true, hookKey = Enum.KeyCode.F, hookAuto = true, hookActive = false, hookCF = nil,
    hookPhase = "idle", hookT0 = 0, hookCamp = nil, hookKeyBtn = nil,

    parryOn = false, parryRange = 14, parryDelay = 0.08, parryCool = 0.35, parryCd = 0,
    parrySpam = false, parryHits = 0,

    hudOn = false, hudFrame = nil, hudFps = nil, hudPing = nil, hudPos = nil,
    protectParts = false, godHealth = false, healthGuard = false,

    snOn = false, snDir = nil, snNext = nil, snBody = {}, snFood = nil, snScore = 0, snBest = 0,
    snOver = false, snAcc = 0, snTick = 0.115, snSegs = {}, snCanvas = nil, snScoreLbl = nil,

    fovTarget = 70, fovWriting = false, thirdPerson = false, camMode = nil, camMin = nil, camMax = nil,
    watched = setmetatable({}, { __mode = "k" }), hooked = setmetatable({}, { __mode = "k" }),
    charMode = setmetatable({}, { __mode = "k" }), cmTries = setmetatable({}, { __mode = "k" }),
    savedCharMesh = setmetatable({}, { __mode = "k" }),
    scanCache = {}, scanAt = 0, tmpList = {}, tmpSeen = {}, lastJump = 0, airJumps = 0,
    enfAcc = 0, bound = false, cfg = nil, killerCache = nil, killerAt = 0,
    remCache = {}, remAt = 0,
}
S.watched = setmetatable({}, { __mode = "k" })
S.hooked = setmetatable({}, { __mode = "k" })
S.charMode = setmetatable({}, { __mode = "k" })
S.cmTries = setmetatable({}, { __mode = "k" })
S.savedCharMesh = setmetatable({}, { __mode = "k" })

local ACCS = {
    { id = 132809431, name = "Doomsekkar" }, { id = 74891470, name = "Frozen Horns" },
    { id = 215718515, name = "Fiery Horns" }, { id = 1744060292, name = "Poisoned Horns" },
    { id = 10159600649, name = "Pixel Crown" }, { id = 439945661, name = "Silver King" },
    { id = 1223107595, name = "Santa Tentacles" }, { id = 102887469225690, name = "Inferno Skull" },
}

local HAZ = { "kill", "damage", "dmg", "hurt", "lava", "spike", "saw", "trap", "hazard", "death", "die",
    "void", "poison", "acid", "burn", "crush", "checkpoint", "respawn", "reset", "teleport", "killbrick" }

local TABS = {
    { id = "look", label = "Внеш" }, { id = "esp", label = "ESP" }, { id = "move", label = "Движ" },
    { id = "cam", label = "Кам" }, { id = "sky", label = "Небо" }, { id = "fps", label = "FPS" },
    { id = "hook", label = "Крюк" }, { id = "parry", label = "Парри" }, { id = "snake", label = "Змейка" },
    { id = "misc", label = "Проч" },
}

--===================== сохранение =====================
local CFG_DIR, CFG_FILE = "SleepVD", "SleepVD/config.json"
local function canFs() return type(writefile) == "function" and type(readfile) == "function" end
local function saveNow()
    if not canFs() then return false end
    local c = {
        headless = CONFIG.headless, korblox = CONFIG.korbloxRight, force = CONFIG.force,
        infJump = CONFIG.infJump, jumpLimit = CONFIG.jumpLimit, noclip = CONFIG.noclip, turnFix = CONFIG.turnFix,
        acc = S.accCurrent, accOffset = S.accOffsetY, accAlpha = S.accAlpha,
        speedOn = S.speedOn, speedVal = S.speedVal, speedMode = S.speedMode,
        dashOn = S.dashOn, dashKey = S.dashKey.Name, dashDist = S.dashDist, dashCool = S.dashCool,
        spinOn = S.spinOn, spinSpeed = S.spinSpeed,
        espOn = S.espOn, espAlpha = S.espAlpha, espWidth = S.espWidth,
        sky = S.skyMode, boost = S.boost, shadowsOff = S.shadowsOff, fxOff = S.fxOff,
        partsOff = S.partsOff, texOff = S.texOff, cap = S.cap, fov = S.fovTarget, third = S.thirdPerson,
        hudOn = S.hudOn, hudX = S.hudPos and S.hudPos.X or nil, hudY = S.hudPos and S.hudPos.Y or nil,
        protect = S.protectParts, godHealth = S.godHealth, fb = S.fbOn,
        hookKey = S.hookKey.Name, hookAuto = S.hookAuto, parryOn = S.parryOn, snBest = S.snBest,
    }
    local ok, data = pcall(function() return game:GetService("HttpService"):JSONEncode(c) end)
    if not ok or not data then return false end
    return pcall(function()
        if isfolder and makefolder and not isfolder(CFG_DIR) then makefolder(CFG_DIR) end
        writefile(CFG_FILE, data)
    end)
end
local saveQueued = false
local function queueSave()
    if saveQueued then return end
    saveQueued = true
    task.delay(0.5, function() saveQueued = false pcall(saveNow) end)
end
local function withSave(fn) return function(...) pcall(queueSave) return fn(...) end end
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
        hookPart(p) setHidden(p, on)
        for _, d in ipairs(p:GetDescendants()) do if d:IsA("Decal") then setHidden(d, on) end end
    end
    for _, acc in ipairs(headAccessories(char, parts)) do
        if not acc:GetAttribute("SleepHat") then
            for _, d in ipairs(acc:GetDescendants()) do
                if d:IsA("BasePart") then hookPart(d) setHidden(d, on)
                elseif d:IsA("Decal") then setHidden(d, on) end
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
local function headPartOf(char)
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local direct = char:FindFirstChild("Head") or char:FindFirstChild("head")
    if direct then
        if direct:IsA("BasePart") then return direct end
        local best, bs = nil, -1
        for _, d in ipairs(direct:GetDescendants()) do
            if d:IsA("BasePart") then local s = d.Size.X * d.Size.Y * d.Size.Z if s > bs then best, bs = d, s end end
        end
        if best then return best end
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") and d.Name:lower() == "head" then return d end
    end
    if hum and hum.RootPart then return hum.RootPart end
    return char.PrimaryPart
end

--===================== аксессуары =====================
local function hasAcc() return S.accNode ~= nil and S.accNode.Parent ~= nil end
local function clearAcc()
    if S.accWeld then pcall(function() S.accWeld:Destroy() end) end
    S.accWeld = nil
    if S.accNode then pcall(function() S.accNode:Destroy() end) end
    S.accNode, S.accHead, S.accHandle, S.accOffsetCF = nil, nil, nil, nil
    S.accMode, S.accHeadAt = nil, 0
    table.clear(S.accList)
end
local function grab(container)
    for _, o in ipairs(container) do
        if o:IsA("Accessory") or o:IsA("Hat") then return o end
        for _, d in ipairs(o:GetDescendants()) do if d:IsA("Accessory") or d:IsA("Hat") then return d end end
    end
    for _, o in ipairs(container) do
        if o:IsA("BasePart") then return o end
        for _, d in ipairs(o:GetDescendants()) do if d:IsA("BasePart") then return d end end
    end
end
local function loadAcc(id)
    if S.accCache[id] then return S.accCache[id] end
    local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
    if ok and objs and #objs > 0 then
        local g = grab(objs) if g then S.accCache[id] = g return g end
    end
    local ok2, model = pcall(function() return game:GetService("InsertService"):LoadAsset(id) end)
    if ok2 and model then
        local g = grab(model:GetChildren()) if g then S.accCache[id] = g return g end
    end
    return nil
end
local mountAcc
local function loadAccAsync(id)
    S.accGen = S.accGen + 1
    local gen = S.accGen
    S.accState, S.accLast = "loading", "загрузка ассета"
    task.spawn(function()
        for attempt = 1, 4 do
            if S.accGen ~= gen or S.accCurrent ~= id then return end
            local ok, res = pcall(function()
                local h = loadAcc(id) if not h then error("нет частей") end return h
            end)
            if S.accGen ~= gen or S.accCurrent ~= id then return end
            if ok then
                S.accTemplate, S.accState, S.accLast, S.accMountAt = res, "ready", "ассет готов", 0
                pcall(mountAcc) return
            end
            S.accLast = "ошибка: " .. tostring(res)
            task.wait(0.35 * attempt)
        end
        if S.accGen ~= gen then return end
        S.accState, S.accFailAt = "failed", os.clock()
    end)
end
local function handleFrom(template)
    if template:IsA("Accessory") or template:IsA("Hat") then
        return template:FindFirstChild("Handle") or template:FindFirstChildWhichIsA("BasePart", true)
    end
    if template:IsA("BasePart") then return template end
    return template:FindFirstChildWhichIsA("BasePart", true)
end
local function accPartsOf(inst)
    local out = {}
    if inst:IsA("BasePart") then table.insert(out, inst) end
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then table.insert(out, d) end
    end
    return out
end
local function accAlphaApply(inst)
    local a = S.accAlpha or 0
    for _, p in ipairs(accPartsOf(inst)) do
        local orig = p:GetAttribute("SleepAccT")
        if orig == nil then orig = p.Transparency pcall(function() p:SetAttribute("SleepAccT", orig) end) end
        pcall(function() p.Transparency = math.max(orig, a) end)
    end
end
local function applyAccAlpha() if S.accNode then pcall(accAlphaApply, S.accNode) end end
local function stripJoints(inst)
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("JointInstance") or d:IsA("WeldConstraint") then pcall(function() d:Destroy() end) end
    end
end
local function prepPart(p)
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Archivable = false, false, false, false, false, true
    pcall(function() p.Massless = true end)
    pcall(function() p.LocalTransparencyModifier = 0 end)
end
local function headMountCF(head)
    local att = head:FindFirstChild("HatAttachment") or head:FindFirstChild("HairAttachment") or head:FindFirstChild("AccessoryAttachment")
    local base
    if att and att:IsA("Attachment") then base = att.WorldCFrame
    else
        local s = head.Size
        base = head.CFrame * CFrame.new(0, s.Y * 0.55, -s.Z * 0.35)
    end
    return base * CFrame.new(0, S.accOffsetY, 0)
end
local function accMark(node)
    node:SetAttribute(S.accAttr, true)
    node:SetAttribute("SleepHat", true)
    for _, d in ipairs(node:GetDescendants()) do pcall(function() d:SetAttribute(S.accAttr, true) end) end
end
local function unhook(handle, head)
    for _, d in ipairs(handle:GetChildren()) do
        if d:IsA("JointInstance") or d:IsA("WeldConstraint") then pcall(function() d:Destroy() end) end
    end
    if head then
        for _, d in ipairs(head:GetChildren()) do
            if (d:IsA("JointInstance") or d:IsA("WeldConstraint")) and (d.Part0 == handle or d.Part1 == handle) then
                pcall(function() d:Destroy() end)
            end
        end
    end
    S.accWeld = nil
end
local function weldedTo(handle, head)
    if not handle or not head then return false end
    for _, d in ipairs(handle:GetChildren()) do
        if (d:IsA("JointInstance") or d:IsA("WeldConstraint")) and (d.Part0 == head or d.Part1 == head) then return true end
    end
    for _, d in ipairs(head:GetChildren()) do
        if (d:IsA("JointInstance") or d:IsA("WeldConstraint")) and (d.Part0 == handle or d.Part1 == handle) then return true end
    end
    return false
end
local function tryNative(tpl, hum, char, head)
    if S.nativeFails >= 2 or not (tpl:IsA("Accessory") or tpl:IsA("Hat")) then return nil end
    local ok, clone = pcall(function() return tpl:Clone() end)
    if not ok or not clone then return nil end
    accMark(clone)
    for _, d in ipairs(clone:GetDescendants()) do if d:IsA("BasePart") then prepPart(d) end end
    pcall(function() clone:PivotTo(headMountCF(head)) end)
    local okAdd = pcall(function() hum:AddAccessory(clone) end)
    local h = clone:FindFirstChild("Handle") or clone:FindFirstChildWhichIsA("BasePart", true)
    if okAdd and h and h:IsDescendantOf(char) and weldedTo(h, head) and (h.Position - head.Position).Magnitude < 4 then
        return clone, h
    end
    pcall(function() clone:Destroy() end)
    S.nativeFails = S.nativeFails + 1
    return nil
end
local function buildManual(tpl, src, head)
    local node = Instance.new("Model") node.Name = "SleepHat" node.Archivable = true accMark(node)
    local handle = src:Clone() handle.Name = "Handle" prepPart(handle) handle.Transparency = 0
    handle:SetAttribute(S.accAttr, true) handle.Parent = node
    local parts = { handle }
    for _, d in ipairs(tpl:GetDescendants()) do
        if d:IsA("BasePart") and d ~= src then
            local c = d:Clone() prepPart(c) c:SetAttribute(S.accAttr, true) c.Parent = node table.insert(parts, c)
        end
    end
    stripJoints(node)
    for i = 2, #parts do
        local w = Instance.new("WeldConstraint") w.Part0 = handle w.Part1 = parts[i] w.Parent = parts[i]
    end
    local headSize = math.max(head.Size.X, head.Size.Y, head.Size.Z)
    if #parts == 1 then
        local big = math.max(handle.Size.X, handle.Size.Y, handle.Size.Z)
        if big < 0.25 then handle.Size = handle.Size * (0.6 / math.max(big, 0.01)) end
    end
    local okBB, bbSize = pcall(function() local _, s = node:GetBoundingBox() return s end)
    if okBB and bbSize then
        local big = math.max(bbSize.X, bbSize.Y, bbSize.Z)
        if big > 1e-3 then
            local ratio = big / math.max(headSize, 0.01)
            if ratio > 5 or ratio < 0.2 then pcall(function() node:ScaleTo(math.clamp(1.5 / ratio, 0.05, 20)) end) end
        end
    end
    return node, handle
end
function mountAcc()
    if S.accState ~= "ready" or not S.accTemplate or hasAcc() then return end
    local char = LP.Character or myChar()
    local head = headPartOf(char)
    if not char or not head then S.accLast = "нет головы" return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then S.accLast = "нет Humanoid" return end
    local tpl = S.accTemplate
    local src = handleFrom(tpl)
    if not src then S.accState, S.accFailAt = "failed", os.clock() return end
    local node, handle, mode = tryNative(tpl, hum, char, head)
    if not node then
        local okB, n2, h2 = pcall(buildManual, tpl, src, head)
        if not okB or not n2 then S.accLast, S.accState, S.accFailAt = "сборка не удалась", "failed", os.clock() return end
        node, handle, mode = n2, h2, "weld"
    end
    S.accHead, S.accHeadAt, S.accHandle, S.accNode, S.accMode, S.accList = head, os.clock(), handle, node, mode, accPartsOf(node)
    if mode == "native" then pcall(accAlphaApply, node) S.accLast = "надет"
    else
        node.Parent = getFolder()
        handle.CFrame = headMountCF(head)
        local w = Instance.new("WeldConstraint") w.Part0 = handle w.Part1 = head w.Parent = handle
        S.accWeld = w
        pcall(accAlphaApply, node)
        S.accLast = "надет"
    end
    task.delay(0.35, function()
        if S.accNode ~= node or not handle.Parent or not head.Parent then return end
        unhook(handle, head)
        if node.Parent ~= getFolder() then pcall(function() node.Parent = getFolder() end) end
        handle.Anchored = true
        handle.CFrame = headMountCF(head)
        S.accMode = "cframe"
    end)
end
track(RunS.RenderStepped:Connect(function()
    if S.accCurrent == 0 or not hasAcc() then return end
    local h = S.accHandle
    if not h or not h.Parent then return end
    S.accTick = S.accTick + 1
    if S.accTick % 4 == 0 then
        for i = 1, #S.accList do
            local p = S.accList[i]
            if p.Parent and p.LocalTransparencyModifier ~= 0 then p.LocalTransparencyModifier = 0 end
        end
    end
    local head = S.accHead
    if not head or not head.Parent then
        if os.clock() - S.accHeadAt > 0.5 then S.accHeadAt = os.clock() S.accHead = headPartOf(LP.Character or myChar()) end
        return
    end
    if S.accMode ~= "cframe" then
        if (h.Position - head.Position).Magnitude > 2.5 then h.CFrame = headMountCF(head) end
        return
    end
    h.CFrame = headMountCF(head)
end))
local function setAcc(id)
    S.accGen = S.accGen + 1
    S.accCurrent, S.nativeFails = id, 0
    pcall(clearAcc)
    S.accTemplate, S.accMountAt = nil, 0
    if id == 0 then S.accState, S.accLast = "idle", "снято" return end
    S.accState = "idle"
    loadAccAsync(id)
end
local function reAcc()
    pcall(clearAcc)
    S.accMountAt = 0
    if S.accCurrent == 0 then return end
    if S.accTemplate then S.accState = "ready" task.defer(function() pcall(mountAcc) end)
    else loadAccAsync(S.accCurrent) end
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

--===================== ноклип =====================
local function unstick(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = hum and hum.RootPart
    if not root then return end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }
    local hit = WS:Raycast(root.Position + Vector3.new(0, 300, 0), Vector3.new(0, -700, 0), params)
    if hit and hit.Position.Y > root.Position.Y + 1.5 then
        char:PivotTo(char:GetPivot() + Vector3.new(0, math.min(hit.Position.Y - root.Position.Y + 3, 400), 0))
    end
end
local function noclipOne(d, on)
    if not d:IsA("BasePart") then return end
    if on then
        if S.noclipSaved[d] == nil then S.noclipSaved[d] = d.CanCollide end
        if d.CanCollide then pcall(function() d.CanCollide = false end) end
    else
        local o = S.noclipSaved[d]
        S.noclipSaved[d] = nil
        if o ~= nil then pcall(function() d.CanCollide = o end) end
    end
end
local function restoreNoclip()
    for d, o in pairs(S.noclipSaved) do if d.Parent then pcall(function() d.CanCollide = o end) end end
    table.clear(S.noclipSaved)
end
track(RunS.RenderStepped:Connect(function()
    if not CONFIG.noclip or S.noclipLock then return end
    local c = LP.Character
    if not c then return end
    for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") and d.CanCollide then noclipOne(d, true) end end
end))

--===================== движение =====================
local function speedHum()
    local c = LP.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or not hum.RootPart then return nil end
    return hum, hum.RootPart
end
local function applySpeed(on)
    S.speedOn = on
    local hum = speedHum()
    if on then
        if hum then
            if S.speedSaved == nil then S.speedSaved = hum.WalkSpeed end
            S.speedWrite = true pcall(function() hum.WalkSpeed = S.speedVal end) S.speedWrite = false
        end
    else
        if hum then
            S.speedWrite = true pcall(function() hum.WalkSpeed = S.speedSaved or 16 end) S.speedWrite = false
            local r = hum.RootPart
            if r then pcall(function() local v = r.AssemblyLinearVelocity r.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0) end) end
        end
        S.speedSaved = nil
    end
end
local function moveStep(dt)
    local hum, root = speedHum()
    if not hum then return end
    local target = S.speedOn and S.speedVal or nil
    if CONFIG.turnFix then
        if target and hum.WalkSpeed ~= target and not S.speedWrite then
            S.speedWrite = true pcall(function() hum.WalkSpeed = target end) S.speedWrite = false
        end
        local mv = hum.MoveDirection
        if mv.Magnitude > 0.1 and not S.dashActive then
            local want = mv.Unit * (target or hum.WalkSpeed)
            local v = root.AssemblyLinearVelocity
            if (Vector3.new(v.X, 0, v.Z) - want).Magnitude > 0.8 then
                pcall(function() root.AssemblyLinearVelocity = Vector3.new(want.X, v.Y, want.Z) end)
            end
        end
    end
    if S.spinOn then
        S.spinYaw = (S.spinYaw + math.rad(S.spinSpeed) * dt) % (math.pi * 2)
        pcall(function() root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, S.spinYaw, 0) end)
    end
end
if not pcall(function() RunS:BindToRenderStep("SleepMove", Enum.RenderPriority.Last.Value - 3, moveStep) end) then
    track(RunS.RenderStepped:Connect(moveStep))
end

--===================== дэш =====================
local function dashDir()
    local hum = speedHum()
    if not hum then return nil end
    local mv = hum.MoveDirection
    local flat = Vector3.new(mv.X, 0, mv.Z)
    if flat.Magnitude > 0.1 then return flat.Unit end
    local cam = WS.CurrentCamera
    if not cam then return nil end
    local l = cam.CFrame.LookVector
    flat = Vector3.new(l.X, 0, l.Z)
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
        local keep = math.max(hum.WalkSpeed, 8)
        local d = S.dashDir or Vector3.zero
        pcall(function() root.AssemblyLinearVelocity = Vector3.new(d.X * keep, v.Y, d.Z * keep) end)
        return
    end
    S.dashT = S.dashT + dt
    local step = math.min(S.dashLeft, S.dashSpeed * dt)
    S.dashLeft = S.dashLeft - step
    pcall(function()
        root.CFrame = root.CFrame + S.dashDir * step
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
    if not CONFIG.noclip then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LP.Character }
        local hit = WS:Raycast(root.Position, dir * (dist + 1.2), params)
        if hit then dist = math.clamp((hit.Position - root.Position).Magnitude - 0.7, 2, dist) end
    end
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
        CAS:BindActionAtPriority("SleepDash", function(_, state)
            if state ~= Enum.UserInputState.Begin or S.dashCapturing then return Enum.ContextActionResult.Pass end
            doDash()
            return Enum.ContextActionResult.Pass
        end, false, Enum.ContextActionPriority.High.Value, S.dashKey)
    end)
end
local function captureKey(cb, btn)
    if S.dashCapturing then return end
    S.dashCapturing = true
    local conn
    local function stop() S.dashCapturing = false if conn then pcall(function() conn:Disconnect() end) end end
    conn = UIS.InputBegan:Connect(function(input)
        if not S.dashCapturing or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Enum.KeyCode.Unknown then return end
        stop()
        if input.KeyCode == Enum.KeyCode.Escape then return end
        cb(input.KeyCode)
    end)
    task.delay(6, function() if S.dashCapturing then stop() end end)
end

--===================== прыжок =====================
local function holdingJump() return UIS:IsKeyDown(Enum.KeyCode.Space) end
local function infJump(auto)
    if not CONFIG.infJump then return end
    local now = os.clock()
    if now - S.lastJump < (auto and 0.15 or 0.04) then return end
    local hum, root = speedHum()
    if not hum or not root or root.Anchored then return end
    if hum.FloorMaterial == Enum.Material.Air then
        if CONFIG.jumpLimit >= 0 and S.airJumps >= CONFIG.jumpLimit then return end
        S.airJumps = S.airJumps + 1
    else S.airJumps = 0 end
    S.lastJump = now
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    local jp = hum.JumpPower
    if not hum.UseJumpPower then jp = math.sqrt(2 * WS.Gravity * hum.JumpHeight) end
    if jp and jp > 0 then
        local v = root.AssemblyLinearVelocity
        if v.Y < jp * 0.95 then root.AssemblyLinearVelocity = Vector3.new(v.X, jp, v.Z) end
    end
end
track(UIS.JumpRequest:Connect(function() pcall(infJump) end))
track(RunS.Stepped:Connect(function()
    if not CONFIG.infJump then return end
    local hum = speedHum()
    if not hum then return end
    if hum.FloorMaterial ~= Enum.Material.Air then
        S.airJumps = 0
        if CONFIG.jumpLimit == 0 and holdingJump() then pcall(infJump, true) end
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
task.spawn(function()
    while true do
        task.wait(5)
        if S.protectParts then
            local n = 0
            for _, d in ipairs(WS:GetDescendants()) do
                if d:IsA("BasePart") and isHazName(d.Name) then protectPart(d, true) n = n + 1 if n > 8000 then break end end
            end
        end
    end
end)
track(WS.DescendantAdded:Connect(function(d)
    if S.protectParts and d:IsA("BasePart") then pcall(protectPart, d, true) end
end))

--===================== fov / камера =====================
local function applyFov()
    local cam = WS.CurrentCamera
    if cam and math.abs(cam.FieldOfView - S.fovTarget) > 0.2 then
        S.fovWriting = true pcall(function() cam.FieldOfView = S.fovTarget end) S.fovWriting = false
    end
end
local THIRD_ZOOM = 13
local function applyThirdPerson(on)
    if on then
        if S.camMode == nil then
            S.camMode, S.camMin, S.camMax = LP.CameraMode, LP.CameraMinZoomDistance, LP.CameraMaxZoomDistance
        end
        pcall(function() LP.CameraMode = Enum.CameraMode.Classic end)
        pcall(function()
            LP.CameraMinZoomDistance = THIRD_ZOOM
            if LP.CameraMaxZoomDistance < THIRD_ZOOM + 2 then LP.CameraMaxZoomDistance = THIRD_ZOOM + 2 end
        end)
    else
        if S.camMode ~= nil then
            pcall(function()
                LP.CameraMode, LP.CameraMinZoomDistance, LP.CameraMaxZoomDistance = S.camMode, S.camMin, S.camMax
            end)
        end
        S.camMode = nil
    end
    S.thirdPerson = on
end

--===================== небо / fullbright =====================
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
local function pushSky()
    local p = PRESETS[S.skyMode]
    if not p then return end
    if S.custom then
        if S.ourSky then
            S.ourSky.StarCount = S.skyStars
            S.ourSky.Parent = Lighting
        end
        Lighting.ClockTime, Lighting.Ambient, Lighting.OutdoorAmbient = S.skyClock, S.skyAmbient, S.skyOutdoor
        Lighting.Brightness, Lighting.FogColor, Lighting.FogStart, Lighting.FogEnd = S.skyBrightness, S.skyTint, 0, S.skyFog
        return
    end
    if S.ourSky then S.ourSky.Parent = Lighting S.ourSky.StarCount = S.skyStars end
    Lighting.ClockTime, Lighting.Ambient, Lighting.OutdoorAmbient = S.skyClock, S.skyAmbient, S.skyOutdoor
    Lighting.Brightness, Lighting.FogColor, Lighting.FogStart, Lighting.FogEnd = S.skyBrightness, S.skyTint, 0, S.skyFog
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
    S.skyStars, S.skyFog, S.skyClock, S.skyTint = p.stars, p.fog, p.clock, p.tint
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
local function isOurFx(d)
    local p = d.Parent
    local depth = 0
    while p and depth < 4 do
        if p:GetAttribute(S.accAttr) then return true end
        p = p.Parent
        depth = depth + 1
    end
    return d:GetAttribute("SleepGrade") == true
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
    if isOurFx(d) or not d.Enabled then return end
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
            if isEmitter(d) and d.Enabled and not isOurFx(d) then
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
        for _, d in ipairs(WS:GetDescendants()) do
            if d:IsA("Decal") or d:IsA("Texture") then flatTex(d) end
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
    elseif S.partsOff and isEmitter(d) and not isOurFx(d) then pcall(killFx, d) end
end))

--===================== фиксация =====================
local function enforce()
    if not S.partsFolder or not S.partsFolder.Parent then pcall(getFolder) end
    local list = targets()
    for i = 1, #list do
        if CONFIG.headless then pcall(applyHeadless, list[i], true) end
        if CONFIG.korbloxRight then pcall(applyKorbloxRight, list[i], true) end
    end
    pcall(cleanupParts, list)
    if S.accCurrent ~= 0 then
        if S.accState == "ready" then
            if not hasAcc() and os.clock() - S.accMountAt > 0.4 then S.accMountAt = os.clock() pcall(mountAcc) end
        elseif S.accState == "idle" and not S.accTemplate then loadAccAsync(S.accCurrent)
        elseif S.accState == "failed" and os.clock() - S.accFailAt > 3 then loadAccAsync(S.accCurrent) end
    end
    if S.thirdPerson then
        if LP.CameraMode ~= Enum.CameraMode.Classic then pcall(function() LP.CameraMode = Enum.CameraMode.Classic end) end
        if LP.CameraMinZoomDistance < THIRD_ZOOM - 0.5 then pcall(function() LP.CameraMinZoomDistance = THIRD_ZOOM end) end
    end
    pcall(applyFov)
    if S.skyMode ~= "off" or S.fbOn then pcall(pushSky) end
end
if not pcall(function()
    RunS:BindToRenderStep("SleepEnforce", Enum.RenderPriority.Last.Value - 1, function(dt)
        if CONFIG.force then enforce()
        else S.enfAcc = S.enfAcc + dt if S.enfAcc >= 0.12 then S.enfAcc = 0 enforce() end end
    end)
    S.bound = true
end) then
    track(RunS.Heartbeat:Connect(function(dt) S.enfAcc = S.enfAcc + dt if S.enfAcc >= 0.12 then S.enfAcc = 0 enforce() end end))
end

--===================== слежение за персонажем =====================
local function watchChar(char)
    if not char or S.watched[char] then return end
    S.watched[char] = true
    S.cmTries[char], S.charMode[char], S.airJumps, S.accMountAt = nil, nil, 0, 0
    S.accState = S.accTemplate and "ready" or "idle"
    S.accHead, S.accHeadAt = nil, 0
    enforce()
    for _, d in ipairs({ 0.2, 0.5, 0.9, 1.4, 2.2, 3.2 }) do task.delay(d, enforce) end
    if S.speedOn then task.delay(0.3, function() if S.speedOn then pcall(applySpeed, true) end end) end
    track(char.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then
            hookPart(d)
            if CONFIG.noclip then pcall(noclipOne, d, true) end
            if S.boost then pcall(flatPart, d) end
        end
        task.defer(enforce)
    end))
    track(char.ChildAdded:Connect(function(d)
        if d:IsA("CharacterMesh") and d.BodyPart == Enum.BodyPart.RightLeg and CONFIG.korbloxRight and not d.Name:match("^SleepKorblox") then
            pcall(function() d:Destroy() end)
        end
        task.defer(enforce)
    end))
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        track(hum:GetPropertyChangedSignal("Health"):Connect(function()
            if not S.godHealth or S.healthGuard then return end
            if hum.Health < hum.MaxHealth then
                S.healthGuard = true pcall(function() hum.Health = hum.MaxHealth end) S.healthGuard = false
            end
        end))
        track(hum.Died:Connect(function() for _, d in ipairs({ 0.2, 0.6, 1.2 }) do task.delay(d, enforce) end end))
    end
end
if LP.Character then watchChar(LP.Character) end
track(LP.CharacterAdded:Connect(watchChar))
task.spawn(function()
    while true do
        task.wait(0.5)
        local c = myChar()
        if c and not S.watched[c] then watchChar(c) end
        if LP.Character and not S.watched[LP.Character] then watchChar(LP.Character) end
    end
end)

--===================== роли / убийца =====================
local ROLE_ATTRS = { "Role", "role", "Killer", "IsKiller", "Team", "Class" }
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
    if S.killerCache and S.killerCache.Parent and S.killerCache.Character then
        if os.clock() - S.killerAt < 3 then return S.killerCache end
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
local function killerRoot()
    local k = killerPlr()
    local c = k and k.Character
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    return hum and hum.RootPart
end

--===================== ESP =====================
local OBJ_KEYS = {
    gen = { "generator", "gen", "fuse", "machine" },
    obj = { "pallet", "palet", "board", "hook", "chain", "spike", "item", "chest", "crate", "medkit",
        "bandage", "flashlight", "dagger", "candle", "water", "shield", "paw", "adrenaline", "clone",
        "tracker", "gate", "exit", "door", "window" },
}
local function espFolder()
    if S.espFolder and S.espFolder.Parent then return S.espFolder end
    local cam = WS.CurrentCamera
    local f = Instance.new("Folder") f.Name = "SleepESP"
    f.Parent = cam or WS
    S.espFolder = f
    return f
end
local function espMake(cat)
    local p = Instance.new("Part")
    p.Name = "SleepShaft"
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
    p.Material = Enum.Material.Neon
    p.Color = S.espColor[cat] or ACCENT
    p.Transparency = S.espAlpha
    p.Size = Vector3.new(S.espWidth, 4000, S.espWidth)
    pcall(function() p.LightInfluence = 0 end)
    p.Parent = espFolder()
    return p
end
local function espAdd(inst, cat)
    local map = S.espMap[cat]
    if not map or map[inst] then return end
    if inst:IsDescendantOf(LP.Character or LP) then return end
    map[inst] = { part = espMake(cat) }
end
local function espRemove(inst, cat)
    local map = S.espMap[cat]
    local e = map and map[inst]
    if not e then return end
    if e.part then pcall(function() e.part:Destroy() end) end
    map[inst] = nil
end
local function espClear()
    for cat, map in pairs(S.espMap) do
        for inst in pairs(map) do espRemove(inst, cat) end
    end
    if S.espFolder then pcall(function() S.espFolder:Destroy() end) S.espFolder = nil end
end
local function espRefreshColors()
    for cat, map in pairs(S.espMap) do
        for _, e in pairs(map) do
            if e.part then
                pcall(function()
                    e.part.Color = S.espColor[cat]
                    e.part.Transparency = S.espAlpha
                    e.part.Size = Vector3.new(S.espWidth, 4000, S.espWidth)
                end)
            end
        end
    end
end
local function espScan()
    if not S.espOn then return end
    table.clear(S.espSeen)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local root = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character.PrimaryPart
            if root then
                S.espSeen[root] = true
                if S.espCat.killer and plr == killerPlr() then espAdd(root, "killer")
                elseif S.espCat.player then espAdd(root, "player") end
            end
        end
    end
    for cat, keys in pairs(OBJ_KEYS) do
        if S.espCat[cat] then
            local map = S.espMap[cat]
            for inst in pairs(map) do
                if not inst.Parent or S.espSeen[inst] then espRemove(inst, cat) end
            end
        end
    end
    local n = 0
    for _, d in ipairs(WS:GetDescendants()) do
        if d:IsA("BasePart") and not S.espSeen[d] and not d:IsDescendantOf(S.espFolder or WS.CurrentCamera) then
            local nl = d.Name:lower()
            local cat = nil
            if S.espCat.gen then
                for _, k in ipairs(OBJ_KEYS.gen) do if nl:find(k, 1, true) then cat = "gen" break end end
            end
            if not cat and S.espCat.obj then
                for _, k in ipairs(OBJ_KEYS.obj) do if nl:find(k, 1, true) then cat = "obj" break end end
            end
            if cat then espAdd(d, cat) end
            n = n + 1
            if n > 9000 then break end
        end
    end
end
track(RunS.RenderStepped:Connect(function()
    if not S.espOn then return end
    local now = os.clock()
    if now - S.espLast < 0.05 then return end
    S.espLast = now
    for cat, map in pairs(S.espMap) do
        for inst, e in pairs(map) do
            if not inst.Parent then espRemove(inst, cat)
            else
                local ok, pos = pcall(function() return inst.Position end)
                if ok and e.part then e.part.CFrame = CFrame.new(pos.X, 700, pos.Z) end
            end
        end
    end
    if now - S.espScan > 2 then S.espScan = now espScan() end
end))
local function setEsp(on)
    S.espOn = on
    if on then espScan() else espClear() end
end

--===================== крюк / парри =====================
local function findRemotes(keys, ttl)
    local now = os.clock()
    if now - S.remAt > (ttl or 4) then
        S.remAt = now
        S.remCache = {}
        for _, d in ipairs(RS:GetDescendants()) do
            if d:IsA("RemoteEvent") or d:IsA("UnreliableRemoteEvent") or d:IsA("RemoteFunction") then
                local nl = d.Name:lower()
                for _, k in ipairs(keys) do if nl:find(k, 1, true) then table.insert(S.remCache, d) break end end
            end
        end
    end
    return S.remCache
end
local HOOK_REM = { "unhook", "selfunhook", "self_unhook", "escape", "struggle", "breakfree", "break_free", "wriggle", "wiggle" }
local PARRY_REM = { "parry", "block", "guard", "counter", "deflect" }
local function guiButtons(keys)
    local out = {}
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return out end
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextButton") or d:IsA("ImageButton") then
            local nl = d.Name:lower()
            for _, k in ipairs(keys) do if nl:find(k, 1, true) then table.insert(out, d) break end end
        end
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
local function pressKey(k)
    if keypress and keyrelease then
        pcall(keypress, k) task.wait(0.04) pcall(keyrelease, k)
        return true
    end
    pcall(function()
        VIM:SendKeyEvent(true, k, false, game)
        task.wait(0.04)
        VIM:SendKeyEvent(false, k, false, game)
    end)
    return true
end
local function fireRemotes(keys)
    local fired = 0
    local c = LP.Character
    for _, r in ipairs(findRemotes(keys)) do
        if r:IsA("RemoteFunction") then
            for _, args in ipairs({ {}, { c }, { "unhook" } }) do
                if pcall(function() return r:InvokeServer(table.unpack(args)) end) then fired = fired + 1 break end
            end
        else
            pcall(function() r:FireServer() end) fired = fired + 1
            pcall(function() r:FireServer(c) end)
        end
    end
    return fired
end
local function isHooked()
    local c = LP.Character
    if not c then return false end
    local root = c:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    for _, a in ipairs({ "Hooked", "IsHooked", "OnHook", "hookStage", "HookStage", "hook" }) do
        local v = c:GetAttribute(a) or root:GetAttribute(a)
        if v == true then return true end
        if type(v) == "number" and v > 0 then return true end
    end
    if #guiButtons({ "unhook", "struggle", "breakfree", "wiggle", "camp" }) > 0 then return true end
    if root.Anchored then return true end
    return false
end
local function readCamp()
    local c = LP.Character
    local root = c and c:FindFirstChild("HumanoidRootPart")
    for _, inst in ipairs({ c, root }) do
        if inst then
            for _, a in ipairs({ "Camp", "CampProgress", "AntiCamp", "camp", "campProgress" }) do
                local v = inst:GetAttribute(a)
                if type(v) == "number" then return v > 1 and v / 100 or v end
            end
        end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("Frame") or d:IsA("ImageLabel") then
                local nl = d.Name:lower()
                if nl:find("camp") or nl:find("hook") or nl:find("progress") then
                    local par = d.Parent
                    if par and par:IsA("GuiObject") and par.AbsoluteSize.X > 4 then
                        local rel = d.AbsoluteSize.X / par.AbsoluteSize.X
                        if rel >= 0 and rel <= 1.05 then return math.clamp(rel, 0, 1) end
                    end
                    if d.Size.X.Scale > 0 and d.Size.X.Scale <= 1 then return d.Size.X.Scale end
                end
            end
        end
    end
    return nil
end
local function startUnhook()
    if S.hookActive or not S.hookOn then return end
    local c = LP.Character
    local root = c and c:FindFirstChild("HumanoidRootPart")
    if not root then return end
    if not isHooked() then status("не на крюке", WARN) return end
    S.hookActive, S.hookCF, S.hookT0 = true, root.CFrame, os.clock()
    local cam = WS.CurrentCamera
    local oldType = cam and cam.CameraType
    task.spawn(function()
        while S.hookActive do
            local kr = killerRoot()
            if kr then
                pcall(function() root.CFrame = kr.CFrame * CFrame.new(0, -520, 0) end)
                if cam then
                    pcall(function()
                        cam.CameraType = Enum.CameraType.Scriptable
                        cam.CFrame = CFrame.lookAt(kr.Position + Vector3.new(0, 8, 14), kr.Position)
                    end)
                end
            end
            local camp = readCamp()
            S.hookCamp = camp
            if (camp and camp >= 0.97) or os.clock() - S.hookT0 > 25 then break end
            task.wait()
        end
        if not S.hookActive then return end
        pcall(function() root.CFrame = S.hookCF end)
        if cam and oldType then pcall(function() cam.CameraType = oldType end) end
        task.wait(0.06)
        fireRemotes(HOOK_REM)
        for _, b in ipairs(guiButtons({ "unhook", "struggle", "breakfree", "wiggle" })) do clickBtn(b) end
        pressKey(Enum.KeyCode.Space)
        task.wait(0.4)
        if isHooked() then
            fireRemotes(HOOK_REM)
            for _, b in ipairs(guiButtons({ "unhook", "struggle", "breakfree" })) do clickBtn(b) end
            pressKey(Enum.KeyCode.Space)
        end
        S.hookActive = false
        S.hookCamp = nil
        status(isHooked() and "крюк: не снялся" or "снят с крюка", isHooked() and WARN or OKC)
    end)
end
local function doParry()
    if os.clock() < S.parryCd then return end
    S.parryCd = os.clock() + S.parryCool
    S.parryHits = S.parryHits + 1
    local c = LP.Character
    if not c then return end
    local tool = c:FindFirstChildWhichIsA("Tool")
    if tool then pcall(function() tool:Activate() end) end
    fireRemotes(PARRY_REM)
    for _, b in ipairs(guiButtons(PARRY_REM)) do clickBtn(b) end
end
task.spawn(function()
    while true do
        task.wait(0.05)
        if not S.parryOn or S.parryActive or true then end
        if S.parryOn then
            local kr = killerRoot()
            local hum, root = speedHum()
            if kr and root and (kr.Position - root.Position).Magnitude <= S.parryRange then
                if S.parrySpam then pcall(doParry) end
            end
        end
    end
end)
local parryAnims = {}
track(Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function()
        task.wait(1)
        local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        local anim = hum and hum:FindFirstChildOfClass("Animator")
        if not anim or parryAnims[p] then return end
        parryAnims[p] = true
        track(anim.AnimationPlayed:Connect(function(trackObj)
            if not S.parryOn or S.parrySpam then return end
            if p ~= killerPlr() then return end
            local id = tostring(trackObj.Animation and trackObj.Animation.AnimationId or "")
            local nm = tostring(trackObj.Name or ""):lower()
            if nm:find("slash") or nm:find("attack") or nm:find("stab") or nm:find("swing") or nm:find("hit") or nm:find("lunge") or nm:find("swipe")
                or id:find("slash") or id:find("attack") or id:find("swing") then
                task.delay(S.parryDelay, function() pcall(doParry) end)
            end
        end))
    end)
end))
for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LP then
        p.CharacterAdded:Connect(function()
            task.wait(1)
            local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
            local anim = hum and hum:FindFirstChildOfClass("Animator")
            if not anim or parryAnims[p] then return end
            parryAnims[p] = true
            track(anim.AnimationPlayed:Connect(function(trackObj)
                if not S.parryOn or S.parrySpam or p ~= killerPlr() then return end
                local nm = tostring(trackObj.Name or ""):lower()
                if nm:find("slash") or nm:find("attack") or nm:find("stab") or nm:find("swing") or nm:find("lunge") then
                    task.delay(S.parryDelay, function() pcall(doParry) end)
                end
            end))
        end)
    end
end

--===================== GUI утилиты =====================
local W_SHELL, H_SHELL = 500, 340
local function create(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r)
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = o
end
local function tween(o, props, t, style, dir)
    TweenS:Create(o, TweenInfo.new(t or 0.16, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out), props):Play()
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
local function status(text, color)
    if not S.statusLabel then return end
    S.statusToken = S.statusToken + 1
    local token = S.statusToken
    S.statusLabel.Text = text
    S.statusLabel.TextColor3 = color or ACCENT2
    tween(S.statusLabel, { TextTransparency = 0 }, 0.1)
    task.delay(1.8, function() if S.statusToken == token then tween(S.statusLabel, { TextTransparency = 1 }, 0.4) end end)
end
local function log(line)
    if not S.logBox then return end
    table.insert(S.logLines, line)
    if #S.logLines > 60 then table.remove(S.logLines, 1) end
    S.logBox.Text = table.concat(S.logLines, "\n")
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
        task.spawn(withSave(function() pcall(cb, state) end))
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
    return function(v) state = v paint(v) task.spawn(withSave(function() pcall(cb, v) end)) end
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
        task.spawn(withSave(function() pcall(cb) end))
    end)
    btn.MouseButton1Down:Connect(function() ripple(r) tween(sc, { Scale = 0.98 }, 0.08) end)
    btn.MouseButton1Up:Connect(function() tween(sc, { Scale = 1.015 }, 0.15) end)
    btn.MouseEnter:Connect(function() tween(r, { BackgroundColor3 = ROW:Lerp(WHITE, 0.09), BackgroundTransparency = 0 }, 0.12) end)
    btn.MouseLeave:Connect(function() tween(r, { BackgroundColor3 = ROW, BackgroundTransparency = 0.14 }, 0.14) end)
    return l
end
local function chip(parent, text, cb, w)
    local b = create("TextButton", { BackgroundColor3 = ROW, BackgroundTransparency = 0.06, BorderSizePixel = 0,
        AutoButtonColor = false, ClipsDescendants = true, Font = Enum.Font.GothamBold, TextSize = 10,
        TextColor3 = TEXT, Text = text, ZIndex = 7 }, parent)
    if w then b.Size = UDim2.fromOffset(w, 22) end
    corner(b, 7)
    local sc = Instance.new("UIScale", b)
    b.MouseButton1Click:Connect(function()
        tween(b, { BackgroundColor3 = ACCENT, TextColor3 = BG }, 0.09)
        task.delay(0.18, function() tween(b, { BackgroundColor3 = ROW, TextColor3 = TEXT }, 0.2) end)
        task.spawn(withSave(function() pcall(cb) end))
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
    local wrapped = withSave(function(val) pcall(cb, val) end)
    local function setX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local raw = min + (max - min) * rel
        local val = step and math.floor(raw / step + 0.5) * step or math.floor(raw + 0.5)
        v.Text = fmt and fmt(val) or tostring(val)
        fill.Size = UDim2.fromScale(rel, 1)
        knob.Position = UDim2.new(rel, -4, 0.5, -4)
        wrapped(val)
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

--===================== змейка =====================
local SN_CELL, SN_COLS, SN_ROWS = 14, 20, 13
local function snFrame(i)
    local f = S.snSegs[i]
    if not f then
        f = create("Frame", { Size = UDim2.fromOffset(SN_CELL - 2, SN_CELL - 2), BackgroundColor3 = ACCENT,
            BorderSizePixel = 0, Visible = false, ZIndex = 9 }, S.snCanvas)
        corner(f, 3)
        S.snSegs[i] = f
    end
    return f
end
local function snDraw()
    for i, f in ipairs(S.snSegs) do
        local s = S.snBody[i]
        if s then
            f.Visible = true
            f.Position = UDim2.fromOffset((s.x - 1) * SN_CELL, (s.y - 1) * SN_CELL)
            f.BackgroundColor3 = i == 1 and WHITE or ACCENT
        else f.Visible = false end
    end
    if S.snFood then
        S.snFood.Visible = S.snOn and not S.snOver
        S.snFood.Position = UDim2.fromOffset((S.snFood.X.Offset), 0)
        S.snFood.Position = UDim2.fromOffset((S.snFoodPos.x - 1) * SN_CELL, (S.snFoodPos.y - 1) * SN_CELL)
    end
    if S.snScoreLbl then S.snScoreLbl.Text = "счёт: " .. S.snScore .. "  ·  рекорд: " .. S.snBest end
end
local function snFoodPlace()
    local tries = 0
    repeat
        S.snFoodPos = { x = math.random(1, SN_COLS), y = math.random(1, SN_ROWS) }
        tries = tries + 1
        local bad = false
        for _, s in ipairs(S.snBody) do if s.x == S.snFoodPos.x and s.y == S.snFoodPos.y then bad = true break end end
        if not bad then break end
    until tries > 200
end
local function snStart()
    S.snBody = { { x = 6, y = 7 }, { x = 5, y = 7 }, { x = 4, y = 7 } }
    S.snDir, S.snNext = Vector2.new(1, 0), Vector2.new(1, 0)
    S.snScore, S.snOver, S.snAcc = 0, false, 0
    snFoodPlace() snDraw()
end
local function snStep()
    S.snDir = S.snNext
    local head = S.snBody[1]
    local nx, ny = head.x + S.snDir.X, head.y + S.snDir.Y
    if nx < 1 or nx > SN_COLS or ny < 1 or ny > SN_ROWS then
        S.snOver = true
        if S.snScore > S.snBest then S.snBest = S.snScore pcall(queueSave) end
        snDraw() return
    end
    for i = 1, #S.snBody - 1 do
        if S.snBody[i].x == nx and S.snBody[i].y == ny then
            S.snOver = true
            if S.snScore > S.snBest then S.snBest = S.snScore pcall(queueSave) end
            snDraw() return
        end
    end
    table.insert(S.snBody, 1, { x = nx, y = ny })
    if S.snFoodPos.x == nx and S.snFoodPos.y == ny then
        S.snScore = S.snScore + 1
        if S.snTick > 0.06 then S.snTick = S.snTick - 0.002 end
        snFoodPlace()
    else table.remove(S.snBody) end
    snDraw()
end
task.spawn(function()
    while true do
        local dt = task.wait()
        if S.snOn and not S.snOver and S.activeTab == "snake" and S.open then
            S.snAcc = S.snAcc + dt
            if S.snAcc >= S.snTick then S.snAcc = 0 snStep() end
        end
    end
end)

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
        task.delay(0.16, function() if not S.open and S.shell then S.shell.Visible = false end end)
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
            tween(b, { BackgroundColor3 = ROW, TextColor3 = Color3.fromRGB(205, 200, 220), BackgroundTransparency = 0.08 }, 0.13)
        end
    end
    for _, t in ipairs(TABS) do if t.id == id and S.categoryLabel then S.categoryLabel.Text = string.upper(t.label) end end
end
local function openSnake()
    if not S.open then setOpen(true) end
    setTab("snake")
    if S.snOver or not S.snOn then S.snOn = true snStart() end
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
            pcall(queueSave)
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
                S.hudPing.TextColor3 = hudTone(math.floor(v + 0.5), 999, 80)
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

    local shell = create("Frame", { Position = UDim2.new(0.5, -W_SHELL / 2, 0.5, -H_SHELL / 2), Size = UDim2.fromOffset(W_SHELL, H_SHELL),
        BackgroundColor3 = BG, BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 1 }, S.gui)
    corner(shell, 12)
    S.shell = shell
    S.shellScale = Instance.new("UIScale", shell)

    local bg = Instance.new("UIGradient")
    bg.Rotation = 120
    bg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, BG2), ColorSequenceKeypoint.new(0.55, BG), ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 17, 36)) })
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
    local close = create("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -36, 0, 9), BackgroundColor3 = ROW,
        BackgroundTransparency = 0.1, Text = "×", TextColor3 = TEXT, TextSize = 16, Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 9 }, head)
    corner(close, 8)
    close.MouseButton1Click:Connect(function() setOpen(false) end)
    close.MouseEnter:Connect(function() tween(close, { BackgroundColor3 = Color3.fromRGB(92, 62, 150), BackgroundTransparency = 0 }, 0.12) end)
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
            BackgroundTransparency = 0.08, Text = t.label, TextColor3 = Color3.fromRGB(205, 200, 220), TextSize = 8,
            Font = Enum.Font.GothamBold, AutoButtonColor = false, ZIndex = 8 }, tabBar)
        corner(b, 7)
        S.tabBtns[t.id] = b
        b.MouseButton1Click:Connect(function()
            setTab(t.id)
            if t.id == "snake" and not S.snOn then S.snOn = true snStart() end
        end)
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
    S.statusLabel = create("TextLabel", { Size = UDim2.new(1, -160, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 8, TextColor3 = ACCENT2, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, Text = "" }, foot)
    create("TextLabel", { Size = UDim2.fromOffset(156, 12), Position = UDim2.new(1, -156, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 8, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Right,
        Text = "RS меню · Z змейка · X камера" }, foot)

    -- Внеш
    S.panel = S.pages.look
    section("ВНЕШКА")
    local setHeadless = row("Headless", CONFIG.headless, function(v)
        CONFIG.headless = v
        local list = targets()
        for i = 1, #list do pcall(applyHeadless, list[i], v) end
        status(v and "headless вкл" or "headless выкл")
    end)
    local setKor = row("Korblox правая нога", CONFIG.korbloxRight, function(v)
        CONFIG.korbloxRight = v
        local list = targets()
        for i = 1, #list do pcall(applyKorbloxRight, list[i], v) end
        status(v and "korblox вкл" or "korblox выкл")
    end)
    row("Жёсткая фиксация", CONFIG.force, function(v) CONFIG.force = v enforce() end, 28)
    section("АКСЕССУАРЫ")
    local ag = chipGrid(5, 2)
    for _, a in ipairs(ACCS) do
        chip(ag, a.name, function() setAcc(a.id) status("аксессуар: " .. a.name) end)
    end
    chip(ag, "Снять", function() setAcc(0) status("снято") end)
    local accInfo = create("TextLabel", { Size = UDim2.new(1, -2, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 8, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, Text = "шляпа: не надета", ZIndex = 7 }, S.panel)
    button("Перевесить", function() if S.accCurrent ~= 0 then reAcc() else status("не выбрано", WARN) end end)
    slider("Смещение", -0.6, 1.2, S.accOffsetY, function(v) S.accOffsetY = v if S.accCurrent ~= 0 then reAcc() end end, 0.05)
    slider("Прозрачность", 0, 1, S.accAlpha, function(v) S.accAlpha = v applyAccAlpha() end, 0.05,
        function(v) return math.floor(v * 100 + 0.5) .. "%" end)
    task.spawn(function()
        while accInfo.Parent do
            task.wait(0.5)
            if not hasAcc() then accInfo.Text = "шляпа: не надета · " .. tostring(S.accLast) accInfo.TextColor3 = SUB
            else
                local h, hd = S.accHandle, S.accHead
                if not h or not h.Parent or not hd or not hd.Parent then accInfo.Text = "шляпа: потеряна" accInfo.TextColor3 = WARN
                else
                    local d = (h.Position - hd.Position).Magnitude
                    accInfo.Text = string.format("%s · %.1f", tostring(S.accMode), d)
                    accInfo.TextColor3 = d < 2 and OKC or (d > 8 and BAD or WARN)
                end
            end
        end
    end)

    -- ESP
    S.panel = S.pages.esp
    section("ПРОСВЕТЫ")
    row("ESP вкл", S.espOn, function(v) setEsp(v) status(v and "esp вкл" or "esp выкл") end)
    row("Игроки", S.espCat.player, function(v) S.espCat.player = v setEsp(S.espOn) end, 28)
    row("Убийца", S.espCat.killer, function(v) S.espCat.killer = v setEsp(S.espOn) end, 28)
    row("Генераторы", S.espCat.gen, function(v) S.espCat.gen = v setEsp(S.espOn) end, 28)
    row("Объекты / крюки / двери", S.espCat.obj, function(v) S.espCat.obj = v setEsp(S.espOn) end, 28)
    slider("Яркость (прозрачность)", 0.4, 1, S.espAlpha, function(v) S.espAlpha = v espRefreshColors() end, 0.02,
        function(v) return math.floor((1 - v) * 100) .. "%" end)
    slider("Толщина", 0.2, 2, S.espWidth, function(v) S.espWidth = v espRefreshColors() end, 0.05)
    section("ЦВЕТА")
    local cg = chipGrid(2, 2)
    for _, item in ipairs({ { "player", "Игроки" }, { "killer", "Убийца" }, { "gen", "Генераторы" }, { "obj", "Объекты" } }) do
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
    section("СКОРОСТЬ")
    row("Спидхак", S.speedOn, function(v) applySpeed(v) status(v and "скорость " .. S.speedVal or "скорость обычная") end)
    slider("Скорость", 16, 250, S.speedVal, function(v)
        S.speedVal = v
        if S.speedOn then local hum = speedHum() if hum then S.speedWrite = true pcall(function() hum.WalkSpeed = v end) S.speedWrite = false end end
    end, 1)
    row("Убрать замедление в поворотах", CONFIG.turnFix, function(v) CONFIG.turnFix = v end, 28)
    section("АВТОДОВОРОТ 360")
    row("Крутить", S.spinOn, function(v) S.spinOn = v status(v and "доворот вкл" or "доворот выкл") end)
    slider("Градусов в секунду", 90, 2000, S.spinSpeed, function(v) S.spinSpeed = v end, 10)
    section("ДЭШ")
    row("Дэш", S.dashOn, function(v) S.dashOn = v S.dashActive = false bindDash() status(v and "дэш вкл" or "дэш выкл") end)
    slider("Дистанция", 6, 40, S.dashDist, function(v) S.dashDist = v end, 1)
    slider("Перезарядка", 0.2, 1.5, S.dashCool, function(v) S.dashCool = v end, 0.1, function(v) return string.format("%.1f", v) .. "с" end)
    local dkBtn = button("Клавиша дэша: " .. S.dashKey.Name, function()
        status("нажми клавишу")
        captureKey(function(k) S.dashKey = k dkBtn.Text = "Клавиша дэша: " .. k.Name bindDash() pcall(queueSave) end)
    end)
    section("ПРЫЖОК")
    row("Бесконечный прыжок", CONFIG.infJump, function(v) CONFIG.infJump = v S.airJumps = 0 status(v and "прыжок inf" or "прыжок обычный") end)
    slider("Прыжков в воздухе", -1, 10, CONFIG.jumpLimit, function(v) CONFIG.jumpLimit = v S.airJumps = 0 end, 1,
        function(v) return v < 0 and "inf" or (v == 0 and "bhop" or tostring(v)) end)
    section("КОЛЛИЗИИ")
    row("Ноклип", CONFIG.noclip, function(v)
        CONFIG.noclip = v
        if v then
            local c = LP.Character
            if c then for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then noclipOne(d, true) end end end
        else
            restoreNoclip()
            local c = LP.Character
            if c then pcall(unstick, c) end
        end
        status(v and "ноклип вкл" or "ноклип выкл")
    end)

    -- Камера
    S.panel = S.pages.cam
    section("КАМЕРА")
    slider("FOV", 40, 120, S.fovTarget, function(v) S.fovTarget = v applyFov() end, 1)
    row("Третье лицо (X)", S.thirdPerson, function(v) applyThirdPerson(v) status(v and "третье лицо" or "обычная камера") end)

    -- Небо
    S.panel = S.pages.sky
    section("ПРЕСЕТЫ")
    local skyBox = chipGrid(6, 2)
    local SKY_LIST = { { "Выкл", "off" }, { "Ночь", "night" }, { "Космос", "space" }, { "Закат", "sunset" },
        { "Сумерки", "dusk" }, { "Классика", "classic" }, { "Пасмурно", "overcast" }, { "Пустота", "void" },
        { "Инферно", "inferno" }, { "Лёд", "ice" }, { "Матрица", "matrix" }, { "Кровь", "blood" } }
    for _, sk in ipairs(SKY_LIST) do
        chip(skyBox, sk[1], function() S.custom = false applySky(sk[2]) status("небо: " .. sk[1]) end)
    end
    section("СВОЙ ПРЕСЕТ")
    row("Ручная настройка", S.custom, function(v)
        S.custom = v
        if v and S.skyMode == "off" then applySky("night") end
        pushSky()
    end, 28)
    slider("Время", 0, 24, S.skyClock, function(v) S.skyClock = v if S.custom then pushSky() end end, 0.1,
        function(v) return string.format("%.1f", v) end)
    slider("Туман (дальность)", 100, 6000, S.skyFog, function(v) S.skyFog = v if S.custom then pushSky() end end, 50)
    slider("Звёзды", 0, 5000, S.skyStars, function(v) S.skyStars = v if S.custom then pushSky() end end, 50)
    slider("Яркость", 0.2, 4, S.skyBrightness, function(v) S.skyBrightness = v if S.custom then pushSky() end end, 0.1,
        function(v) return string.format("%.1f", v) end)
    slider("Тон тумана R", 0, 255, S.skyTint.R * 255, function(v) S.skyTint = Color3.fromRGB(v, S.skyTint.G * 255, S.skyTint.B * 255) if S.custom then pushSky() end end, 1)
    slider("Тон тумана G", 0, 255, S.skyTint.G * 255, function(v) S.skyTint = Color3.fromRGB(S.skyTint.R * 255, v, S.skyTint.B * 255) if S.custom then pushSky() end end, 1)
    slider("Тон тумана B", 0, 255, S.skyTint.B * 255, function(v) S.skyTint = Color3.fromRGB(S.skyTint.R * 255, S.skyTint.G * 255, v) if S.custom then pushSky() end end, 1)
    slider("Свет окружения", 0, 255, S.skyAmbient.R * 255, function(v) S.skyAmbient = Color3.fromRGB(v, v, v) if S.custom then pushSky() end end, 1)
    section("FULLBRIGHT")
    row("Fullbright", S.fbOn, function(v) setFullbright(v) status(v and "fullbright вкл" or "fullbright выкл") end)

    -- FPS
    S.panel = S.pages.fps
    section("FPS BOOST")
    local setBoost = row("FPS Boost", S.boost, function(v)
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

    -- Крюк
    S.panel = S.pages.hook
    section("СНЯТИЕ С КРЮКА")
    row("Система включена", S.hookOn, function(v) S.hookOn = v status(v and "крюк: вкл" or "крюк: выкл") end)
    local hkBtn = button("Клавиша: " .. S.hookKey.Name, function()
        status("нажми клавишу")
        captureKey(function(k) S.hookKey = k hkBtn.Text = "Клавиша: " .. k.Name pcall(queueSave) status("биндо: " .. k.Name) end)
    end)
    row("Авто при попадании на крюк", S.hookAuto, function(v) S.hookAuto = v end, 28)
    button("Снять сейчас", function() startUnhook() end, true)
    local campLbl = create("TextLabel", { Size = UDim2.new(1, -2, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 9, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, Text = "camp: --", ZIndex = 7 }, S.panel)
    task.spawn(function()
        while campLbl.Parent do
            task.wait(0.2)
            local v = readCamp()
            local hooked = isHooked()
            campLbl.Text = string.format("крюк: %s · camp: %s", hooked and "да" or "нет", v and string.format("%.0f%%", v * 100) or "--")
            campLbl.TextColor3 = hooked and (v and v > 0.9 and OKC or WARN) or SUB
        end
    end)
    section("ДИАГНОСТИКА")
    button("Показать unhook-объекты", function()
        log("— unhook —")
        for _, r in ipairs(findRemotes(HOOK_REM, 0)) do log("remote: " .. r:GetFullName()) end
        for _, b in ipairs(guiButtons(HOOK_REM)) do log("gui: " .. b:GetFullName()) end
        for _, a in ipairs({ "Hooked", "Camp", "CampProgress" }) do
            local v = LP.Character and (LP.Character:GetAttribute(a) or (LP.Character:FindFirstChild("HumanoidRootPart") and LP.Character.HumanoidRootPart:GetAttribute(a)))
            if v ~= nil then log(a .. " = " .. tostring(v)) end
        end
        status("см. вкладку Проч → лог")
    end)

    -- Парри
    S.panel = S.pages.parry
    section("AUTO PARRY DAGGER")
    row("Авто-парри", S.parryOn, function(v) S.parryOn = v status(v and "парри вкл" or "парри выкл") end)
    row("Режим спама", S.parrySpam, function(v) S.parrySpam = v end, 28)
    slider("Дистанция", 4, 30, S.parryRange, function(v) S.parryRange = v end, 1)
    slider("Задержка по анимации", 0, 0.4, S.parryDelay, function(v) S.parryDelay = v end, 0.01,
        function(v) return string.format("%.2f", v) .. "с" end)
    slider("Перезарядка", 0.1, 1, S.parryCool, function(v) S.parryCool = v end, 0.05,
        function(v) return string.format("%.2f", v) .. "с" end)
    button("Парри сейчас", function() doParry() status("парри") end, true)
    button("Показать parry-объекты", function()
        log("— parry —")
        for _, r in ipairs(findRemotes(PARRY_REM, 0)) do log("remote: " .. r:GetFullName()) end
        for _, b in ipairs(guiButtons(PARRY_REM)) do log("gui: " .. b:GetFullName()) end
        status("см. лог")
    end)

    -- Змейка
    S.panel = S.pages.snake
    section("ЗМЕЙКА")
    S.snScoreLbl = create("TextLabel", { Size = UDim2.new(1, -2, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 9, TextColor3 = ACCENT2, TextXAlignment = Enum.TextXAlignment.Left, Text = "счёт: 0 · рекорд: " .. S.snBest, ZIndex = 7 }, S.panel)
    S.snCanvas = create("Frame", { Size = UDim2.fromOffset(SN_COLS * SN_CELL, SN_ROWS * SN_CELL), BackgroundColor3 = Color3.fromRGB(16, 14, 22),
        BorderSizePixel = 0, ZIndex = 8 }, S.panel)
    corner(S.snCanvas, 8)
    stroke(S.snCanvas, ACCENT, ACCENT2, 1)
    S.snFood = create("Frame", { Size = UDim2.fromOffset(SN_CELL - 2, SN_CELL - 2), BackgroundColor3 = WHITE,
        BorderSizePixel = 0, Visible = false, ZIndex = 10 }, S.snCanvas)
    corner(S.snFood, 999)
    S.snFoodPos = { x = 1, y = 1 }
    create("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 11,
        TextColor3 = ACCENT2, Text = "стрелки / WASD", ZIndex = 6 }, S.snCanvas)
    local srow = create("Frame", { Size = UDim2.new(1, -2, 0, 24), BackgroundTransparency = 1, ZIndex = 7 }, S.panel)
    local sg = Instance.new("UIGridLayout", srow)
    sg.CellSize = UDim2.new(0.5, -3, 0, 22) sg.CellPadding = UDim2.fromOffset(3, 0)
    chip(srow, "Заново", function() snStart() status("змейка заново") end)
    chip(srow, "Пауза", function() S.snOn = not S.snOn status(S.snOn and "продолжаю" or "пауза") end)

    -- Прочее
    S.panel = S.pages.misc
    section("HUD")
    row("FPS / пинг", S.hudOn, function(v) setHud(v) end)
    section("ЗАЩИТА")
    row("Иммунитет к урону", S.protectParts, function(v)
        S.protectParts = v
        if v then
            for _, d in ipairs(WS:GetDescendants()) do if d:IsA("BasePart") and isHazName(d.Name) then protectPart(d, true) end end
        else
            for _, d in ipairs(WS:GetDescendants()) do if d:IsA("BasePart") and d:GetAttribute(S.touchAttr) ~= nil then protectPart(d, false) end end
        end
        status(v and "иммунитет вкл" or "иммунитет выкл")
    end)
    row("Держать здоровье", S.godHealth, function(v)
        S.godHealth = v
        if v then
            local hum = speedHum() if hum then pcall(function() hum.Health = hum.MaxHealth end) end
        end
        status(v and "здоровье зафиксировано" or "здоровье свободно")
    end, 28)
    section("ДИАГНОСТИКА")
    button("Дамп RemoteEvent", function()
        log("— remotes —")
        local n = 0
        for _, d in ipairs(RS:GetDescendants()) do
            if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then log(d:GetFullName()) n = n + 1 if n > 70 then break end end
        end
        status("найдено " .. n)
    end)
    button("Дамп PlayerGui", function()
        log("— gui —")
        local pg = LP:FindFirstChild("PlayerGui")
        local n = 0
        if pg then
            for _, d in ipairs(pg:GetDescendants()) do
                if d:IsA("GuiObject") then log(d:GetFullName()) n = n + 1 if n > 70 then break end end
            end
        end
        status("найдено " .. n)
    end)
    button("Копировать лог", function()
        if setclipboard then pcall(setclipboard, table.concat(S.logLines, "\n")) status("скопировано") else status("буфер недоступен", WARN) end
    end)
    local logScroll = create("ScrollingFrame", { Size = UDim2.new(1, -2, 0, 150), BackgroundColor3 = Color3.fromRGB(14, 12, 20),
        BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 2,
        ScrollBarImageColor3 = ACCENT, ZIndex = 7 }, S.panel)
    corner(logScroll, 8)
    local pad = Instance.new("UIPadding", logScroll)
    pad.PaddingTop, pad.PaddingLeft, pad.PaddingBottom, pad.PaddingRight = UDim.new(0, 5), UDim.new(0, 6), UDim.new(0, 5), UDim.new(0, 6)
    S.logBox = create("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        Font = Enum.Font.Code, TextSize = 9, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Text = "" }, logScroll)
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
        for _, n in ipairs({ "SleepEnforce", "SleepMove", "SleepDash", "SleepCap" }) do pcall(function() RunS:UnbindFromRenderStep(n) end) end
        for _, n in ipairs({ "SleepMenu", "SleepHook", "SleepSnake", "SleepThird" }) do pcall(function() CAS:UnbindAction(n) end) end
        pcall(restoreNoclip)
        pcall(saveNow)
        pcall(espClear)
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
pcall(function()
    CAS:BindActionAtPriority("SleepThird", function(_, state)
        if state ~= Enum.UserInputState.Begin or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        applyThirdPerson(not S.thirdPerson) return Enum.ContextActionResult.Sink
    end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.X)
end)
pcall(function()
    CAS:BindActionAtPriority("SleepHook", function(_, state)
        if state ~= Enum.UserInputState.Begin or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        startUnhook() return Enum.ContextActionResult.Sink
    end, false, Enum.ContextActionPriority.High.Value, S.hookKey)
end)

local snKeys = {
    [Enum.KeyCode.Up] = Vector2.new(0, -1), [Enum.KeyCode.W] = Vector2.new(0, -1),
    [Enum.KeyCode.Down] = Vector2.new(0, 1), [Enum.KeyCode.S] = Vector2.new(0, 1),
    [Enum.KeyCode.Left] = Vector2.new(-1, 0), [Enum.KeyCode.A] = Vector2.new(-1, 0),
    [Enum.KeyCode.Right] = Vector2.new(1, 0), [Enum.KeyCode.D] = Vector2.new(1, 0),
}
track(UIS.InputBegan:Connect(function(input, gp)
    if gp or UIS:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.Z then
        openSnake()
        return
    end
    if S.open and S.activeTab == "snake" then
        local d = snKeys[input.KeyCode]
        if d then
            if not (d.X == -S.snDir.X and d.Y == -S.snDir.Y) and not (d.X == S.snDir.X and d.Y == S.snDir.Y) then S.snNext = d end
            if S.snOver then snStart() end
        elseif input.KeyCode == Enum.KeyCode.Space and S.snOver then snStart() end
    end
end))

-- авто-крюк
task.spawn(function()
    local wasHooked = false
    while true do
        task.wait(0.3)
        if S.hookOn and S.hookAuto and not S.hookActive then
            local h = isHooked()
            if h and not wasHooked then task.delay(0.25, function() if S.hookOn and S.hookAuto then pcall(startUnhook) end end) end
            wasHooked = h
        else wasHooked = isHooked() end
    end
end)

--===================== применение сохранения =====================
if S.cfg then
    task.defer(function()
        local c = S.cfg
        pcall(function()
            if type(c.accOffset) == "number" then S.accOffsetY = c.accOffset end
            if type(c.accAlpha) == "number" then S.accAlpha = c.accAlpha end
            if type(c.acc) == "number" and c.acc > 0 then pcall(setAcc, c.acc) end
            if type(c.speedVal) == "number" then S.speedVal = c.speedVal end
            if type(c.speedMode) == "string" then S.speedMode = c.speedMode end
            if type(c.dashKey) == "string" and Enum.KeyCode[c.dashKey] then S.dashKey = Enum.KeyCode[c.dashKey] end
            if type(c.hookKey) == "string" and Enum.KeyCode[c.hookKey] then
                S.hookKey = Enum.KeyCode[c.hookKey]
                pcall(function() CAS:UnbindAction("SleepHook") end)
                pcall(function()
                    CAS:BindActionAtPriority("SleepHook", function(_, state)
                        if state ~= Enum.UserInputState.Begin or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
                        startUnhook() return Enum.ContextActionResult.Sink
                    end, false, Enum.ContextActionPriority.High.Value, S.hookKey)
                end)
            end
            if type(c.hookAuto) == "boolean" then S.hookAuto = c.hookAuto end
            if type(c.dashDist) == "number" then S.dashDist = c.dashDist end
            if type(c.dashCool) == "number" then S.dashCool = c.dashCool end
            if type(c.spinSpeed) == "number" then S.spinSpeed = c.spinSpeed end
            if type(c.espAlpha) == "number" then S.espAlpha = c.espAlpha end
            if type(c.espWidth) == "number" then S.espWidth = c.espWidth end
            if type(c.snBest) == "number" then S.snBest = c.snBest end
            if type(c.fov) == "number" then S.fovTarget = c.fov end
            if type(c.cap) == "number" then setCap(c.cap) end
            if type(c.jumpLimit) == "number" then CONFIG.jumpLimit = c.jumpLimit end
            if type(c.hudX) == "number" and type(c.hudY) == "number" then
                S.hudPos = Vector2.new(c.hudX, c.hudY)
                if S.hudFrame then S.hudFrame.Position = UDim2.fromOffset(c.hudX, c.hudY) end
            end
            if c.headless then CONFIG.headless = true enforce() end
            if c.korblox then CONFIG.korbloxRight = true enforce() end
            if c.infJump then CONFIG.infJump = true end
            if c.noclip then CONFIG.noclip = true end
            if c.protect then S.protectParts = true end
            if c.godHealth then S.godHealth = true end
            if c.hudOn then setHud(true) end
            if c.third then applyThirdPerson(true) end
            if c.spinOn then S.spinOn = true end
            if c.dashOn then S.dashOn = true bindDash() end
            if c.speedOn then applySpeed(true) end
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
print("[Sleep] готово")

end, function(e)
    local tb = ""
    if debug and debug.traceback then pcall(function() tb = "\n" .. tostring(debug.traceback("", 2)) end) end
    return tostring(e) .. tb
end)

if not okTop then
    print("[Sleep] ОШИБКА:", errTop)
    pcall(showFatal, errTop)
end
