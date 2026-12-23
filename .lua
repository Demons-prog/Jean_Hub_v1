-- >>> PARTE 1/9 <<<
--==================================================
-- JEAN HUB PRIV v1 (WINDUI) - Completo y corregido
-- UI: WindUI | Créditos: Jean
-- Pega las 9 partes EN ORDEN, una debajo de otra, en un solo archivo.
--==================================================

local __bootOk, __bootErr = xpcall(function()
local env = (getgenv and getgenv()) or _G
if env.JeanHubDestroy then pcall(env.JeanHubDestroy) end -- evita cargas duplicadas

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
pcall(function()
    StarterGui:SetCore("SendNotification", { Title = "Jean Hub", Text = "Cargando…", Duration = 3 })
end)

-- === JUEGO ===
local MUSCLE_LEGENDS_PLACE_ID = 3623096087

if game.PlaceId ~= MUSCLE_LEGENDS_PLACE_ID then
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Jean Hub", Text = "Solo funciona en Muscle Legends (PlaceId " .. MUSCLE_LEGENDS_PLACE_ID .. "). Estás en " .. game.PlaceId .. ".", Duration = 10 })
    end)
    return warn("[Hub] Solo funciona en Muscle Legends.")
end

-- === ESTADO ===
local State = {
    Alive = true,
    AutoRepFarm = false, RepMode = "normal",
    AutoSell = { Enabled = false, SelectedPets = {}, KeepOnePerType = false },
    AutoEvo = { Enabled = false, SelectedPets = {}, KeepOneBase = false },
    AutoFarmBoss = false,
    BossSelection = {
        Boss1 = true, Boss2 = true, Boss3 = true, Boss4 = true, Boss5 = true, RainbowBoss = true,
        ["Cookie Crusher"] = false, ["Frostfang Yeti"] = false, ["Peppermint Commander"] = false,
        ["Krampus Warlord"] = false, ["North Star Titan"] = false,
    },
    AutoFarmingNormal = false, AutoFarmingRebirth = false, FastRebirth = false,
    AutoKill = false, AutoWhitelistFriends = true,
    AutoKillWhitelist = {}, -- por UserId
    FastPunch = false, SpamPack = false, SpamPackType = "dano", ShowHealth = false,
    RebirthBoost = true, BoostTerms = {}, AntiLag = false,
    ShowOwnHP = true, ShowBossHP = false,
    KillTarget = nil, KillTargetEnabled = false,
    AutoSpinWheel = false, AntiAFK = true,
    Noclip = false, InfJump = false,
    AutoChristmasBoss = false, AutoChristmasSpots = false,
    AutoEquipWeight = false, ReequipWeightAfterRebirth = true,
    WalkSpeed = nil, JumpPower = nil, LowGraphics = false,
    -- extras
    BossBehind = false, BossHitbox = 12,
    PunchTurbo = false, PunchBurst = nil, PunchFreeze = false, TwistGuard = false, KillTurbo = false,
    RepBatch = 40, RepDelay = 0, RepAuto = true,
    RebirthTargetEnabled = false, RebirthTargetValue = 0,
    FpsBoost = false, OledSaver = false, FogRemoved = false, PopupShield = false,
    Fly = false, FlySpeed = 80, WaterWalk = false, AntiRagdoll = false, AntiFling = false,
    BodySize = nil, Headless = false, HideLeg = false, HideName = false,
    ToolName = "Weight", FastAttackTime = true, AttackTimeMs = 0, PunchAuto = true,
    InstantReps = false, FreeGifts = false, AutoCrystal = false, CrystalName = nil,
    BestPerk = nil, BestCount = 12,
    BossUnknown = true, ChristmasMode = false, ChristmasAll = false, KillStopOnKill = true,
}

local Connections = {}
local function Track(c) table.insert(Connections, c); return c end

-- === CARGAR WINDUI (con reintentos, alternativas y aviso visible si falla) ===
local function Fetch(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 100 then return body end
    local req = (syn and syn.request) or http_request or request
    if req then
        local ok2, res = pcall(req, { Url = url, Method = "GET" })
        if ok2 and type(res) == "table" and type(res.Body) == "string" and #res.Body > 100 then return res.Body end
    end
    return nil
end

local WindUI, windErr
local useMini = (env.JeanMini == true) -- getgenv().JeanMini = true fuerza la interfaz de respaldo
for attempt = 1, (useMini and 0 or 2) do
    for _, url in ipairs({
        "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
        "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
    }) do
        local body = Fetch(url)
        if body then
            local fn, e = loadstring(body)
            if fn then
                local ok, lib = pcall(fn)
                if ok and lib then WindUI = lib; break end
                windErr = tostring(lib)
            else
                windErr = tostring(e)
            end
        else
            windErr = "sin respuesta de " .. url
        end
    end
    if WindUI then break end
    task.wait(1)
end
if not WindUI and not useMini then
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "Jean Hub", Text = "No se pudo cargar WindUI (" .. tostring(windErr) .. "). Uso la interfaz de respaldo.", Duration = 12 })
    end)
    warn("[Hub] No se pudo cargar WindUI: " .. tostring(windErr))
    useMini = true
end

local function Notify(titulo, texto)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = titulo, Text = texto, Duration = 4 })
    end)
end

-- === INTERFAZ DE RESPALDO (MiniUI) ===
-- Misma API que usa el menú (Window:Tab, tab:Toggle/Button/Input/Slider/Dropdown/Paragraph).
-- Se usa si WindUI no se puede descargar, si falla al crear la ventana, con el botón «M»
-- o si ejecutas antes:  getgenv().JeanMini = true
local MiniUI = { accent = Color3.fromHex("#1e6bff"), reg = {} }
local MiniWindow, MiniTab = {}, {}
MiniWindow.__index = MiniWindow
MiniTab.__index = MiniTab
local MINI_THEMES = { Azul = "#1e6bff", Rojo = "#e02424", Blanco = "#9aa0a6", Verde = "#22c55e", Amarillo = "#facc15" }

function MiniUI:AddTheme() end
function MiniUI:SetTheme(name)
    local hex = MINI_THEMES[name]
    if not hex then return end
    self.accent = Color3.fromHex(hex)
    for _, repaint in ipairs(self.reg) do pcall(repaint) end
end

local function MiniRound(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = obj
end

local function MiniText(parent, text, size, bold)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(235, 238, 245)
    l.TextSize = size or 14
    l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
    l.Parent = parent
    return l
end

local function MiniRun(cb, ...)
    if not cb then return end
    local args = table.pack(...)
    task.spawn(function()
        local ok, e = pcall(cb, table.unpack(args, 1, args.n))
        if not ok then warn("[MiniUI] " .. tostring(e)) end
    end)
end

local function MiniRow(tab, height)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, height)
    row.BackgroundColor3 = Color3.fromRGB(28, 33, 48)
    row.BorderSizePixel = 0
    row.Parent = tab.page
    MiniRound(row, 8)
    return row
end

local function MiniIsPress(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

function MiniTab:Toggle(cfg)
    local row = MiniRow(self, 40)
    local lbl = MiniText(row, cfg.Title or "", 14)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.Size = UDim2.new(1, -78, 1, 0)
    local sw = Instance.new("TextButton")
    sw.Size = UDim2.fromOffset(52, 26)
    sw.Position = UDim2.new(1, -62, 0.5, -13)
    sw.BorderSizePixel = 0
    sw.Font = Enum.Font.GothamBold
    sw.TextSize = 12
    sw.TextColor3 = Color3.new(1, 1, 1)
    sw.Parent = row
    MiniRound(sw, 13)
    local state = cfg.Value and true or false
    local function paint()
        sw.BackgroundColor3 = state and MiniUI.accent or Color3.fromRGB(70, 76, 92)
        sw.Text = state and "ON" or "OFF"
    end
    paint()
    table.insert(MiniUI.reg, paint)
    sw.MouseButton1Click:Connect(function()
        state = not state
        paint()
        MiniRun(cfg.Callback, state)
    end)
    local obj = {}
    function obj:Set(v)
        state = v and true or false
        paint()
        MiniRun(cfg.Callback, state)
    end
    return obj
end

function MiniTab:Button(cfg)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 38)
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextWrapped = true
    b.Text = cfg.Title or ""
    b.Parent = self.page
    MiniRound(b, 8)
    local function paint() b.BackgroundColor3 = MiniUI.accent end
    paint()
    table.insert(MiniUI.reg, paint)
    b.MouseButton1Click:Connect(function() MiniRun(cfg.Callback) end)
    return {}
end

function MiniTab:Input(cfg)
    local row = MiniRow(self, 62)
    local lbl = MiniText(row, cfg.Title or "", 13)
    lbl.Position = UDim2.new(0, 10, 0, 4)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 0, 30)
    box.Position = UDim2.new(0, 10, 0, 26)
    box.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
    box.BorderSizePixel = 0
    box.Text = cfg.Value or ""
    box.PlaceholderText = cfg.Placeholder or ""
    box.PlaceholderColor3 = Color3.fromRGB(130, 136, 150)
    box.TextColor3 = Color3.fromRGB(235, 238, 245)
    box.Font = Enum.Font.Gotham
    box.TextSize = 14
    box.ClearTextOnFocus = false
    box.Parent = row
    MiniRound(box, 6)
    box.FocusLost:Connect(function() MiniRun(cfg.Callback, box.Text) end)
    return {}
end

function MiniTab:Slider(cfg)
    local v = cfg.Value or {}
    local min, max = v.Min or 0, v.Max or 100
    local cur = v.Default or min
    local row = MiniRow(self, 54)
    local lbl = MiniText(row, "", 13)
    lbl.Position = UDim2.new(0, 10, 0, 4)
    lbl.Size = UDim2.new(1, -20, 0, 20)
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 10)
    bar.Position = UDim2.new(0, 10, 0, 34)
    bar.BackgroundColor3 = Color3.fromRGB(70, 76, 92)
    bar.BorderSizePixel = 0
    bar.Parent = row
    MiniRound(bar, 5)
    local fill = Instance.new("Frame")
    fill.BorderSizePixel = 0
    fill.Parent = bar
    MiniRound(fill, 5)
    local function paint()
        local t = (max > min) and math.clamp((cur - min) / (max - min), 0, 1) or 0
        fill.Size = UDim2.new(t, 0, 1, 0)
        fill.BackgroundColor3 = MiniUI.accent
        lbl.Text = (cfg.Title or "") .. ": " .. tostring(cur)
    end
    paint()
    table.insert(MiniUI.reg, paint)
    local dragging = false
    local function setFromX(x)
        local w = bar.AbsoluteSize.X
        if w <= 0 then return end
        local t = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
        local val = math.floor(min + (max - min) * t + 0.5)
        if val ~= cur then
            cur = val
            paint()
            MiniRun(cfg.Callback, cur)
        end
    end
    bar.InputBegan:Connect(function(i)
        if MiniIsPress(i) then
            dragging = true
            self.page.ScrollingEnabled = false
            setFromX(i.Position.X)
        end
    end)
    Track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end))
    Track(UIS.InputEnded:Connect(function(i)
        if dragging and MiniIsPress(i) then
            dragging = false
            self.page.ScrollingEnabled = true
        end
    end))
    return {}
end

function MiniTab:Dropdown(cfg)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 0)
    holder.AutomaticSize = Enum.AutomaticSize.Y
    holder.BackgroundColor3 = Color3.fromRGB(28, 33, 48)
    holder.BorderSizePixel = 0
    holder.Parent = self.page
    MiniRound(holder, 8)
    local hl = Instance.new("UIListLayout")
    hl.SortOrder = Enum.SortOrder.LayoutOrder
    hl.Parent = holder
    local head = Instance.new("TextButton")
    head.Size = UDim2.new(1, 0, 0, 40)
    head.BackgroundTransparency = 1
    head.Font = Enum.Font.Gotham
    head.TextSize = 14
    head.TextColor3 = Color3.fromRGB(235, 238, 245)
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.TextWrapped = true
    head.LayoutOrder = 1
    head.Parent = holder
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.Parent = head
    local list = Instance.new("Frame")
    list.Size = UDim2.new(1, 0, 0, 0)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.BackgroundTransparency = 1
    list.Visible = false
    list.LayoutOrder = 2
    list.Parent = holder
    local ll = Instance.new("UIListLayout")
    ll.Padding = UDim.new(0, 3)
    ll.Parent = list
    local values, current = cfg.Values or {}, cfg.Value
    local function title()
        head.Text = (cfg.Title or "") .. ":  " .. (current ~= nil and tostring(current) or "—") .. "  ▾"
    end
    local function build()
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for _, val in ipairs(values) do
            local ob = Instance.new("TextButton")
            ob.Size = UDim2.new(1, -12, 0, 32)
            ob.BackgroundColor3 = Color3.fromRGB(40, 47, 66)
            ob.BorderSizePixel = 0
            ob.Font = Enum.Font.Gotham
            ob.TextSize = 13
            ob.TextColor3 = Color3.fromRGB(235, 238, 245)
            ob.TextWrapped = true
            ob.Text = tostring(val)
            ob.Parent = list
            MiniRound(ob, 6)
            ob.MouseButton1Click:Connect(function()
                current = val
                title()
                list.Visible = false
                MiniRun(cfg.Callback, val)
            end)
        end
    end
    title()
    build()
    head.MouseButton1Click:Connect(function() list.Visible = not list.Visible end)
    local obj = {}
    function obj:Refresh(newValues)
        values = newValues or {}
        build()
    end
    function obj:Set(val)
        current = val
        title()
    end
    return obj
end

function MiniTab:Paragraph(cfg)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundColor3 = Color3.fromRGB(28, 33, 48)
    row.BorderSizePixel = 0
    row.Parent = self.page
    MiniRound(row, 8)
    local pad = Instance.new("UIPadding")
    pad.PaddingBottom = UDim.new(0, 8)
    pad.Parent = row
    local t = MiniText(row, cfg.Title or "", 14, true)
    t.Position = UDim2.new(0, 10, 0, 6)
    t.Size = UDim2.new(1, -20, 0, 20)
    local d = MiniText(row, cfg.Desc or "", 13)
    d.Position = UDim2.new(0, 10, 0, 28)
    d.Size = UDim2.new(1, -20, 0, 0)
    d.AutomaticSize = Enum.AutomaticSize.Y
    local obj = {}
    function obj:SetDesc(text) d.Text = tostring(text) end
    function obj:SetTitle(text) t.Text = tostring(text) end
    return obj
end

function MiniWindow:Tab(cfg)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 0, 0, 30)
    btn.AutomaticSize = Enum.AutomaticSize.X
    btn.BorderSizePixel = 0
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Text = cfg.Title or "Tab"
    btn.Parent = self.tabsBar
    MiniRound(btn, 8)
    local bp = Instance.new("UIPadding")
    bp.PaddingLeft = UDim.new(0, 10)
    bp.PaddingRight = UDim.new(0, 10)
    bp.Parent = btn
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.CanvasSize = UDim2.new()
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = self.content
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page
    local pp = Instance.new("UIPadding")
    pp.PaddingLeft = UDim.new(0, 8)
    pp.PaddingRight = UDim.new(0, 8)
    pp.PaddingTop = UDim.new(0, 6)
    pp.PaddingBottom = UDim.new(0, 12)
    pp.Parent = page
    local tab = setmetatable({ page = page, btn = btn }, MiniTab)
    local window = self
    local function select()
        for _, t in ipairs(window.tabs) do
            t.page.Visible = false
            t.btn.BackgroundColor3 = Color3.fromRGB(40, 47, 66)
        end
        page.Visible = true
        btn.BackgroundColor3 = MiniUI.accent
    end
    table.insert(MiniUI.reg, function() if page.Visible then btn.BackgroundColor3 = MiniUI.accent end end)
    btn.BackgroundColor3 = Color3.fromRGB(40, 47, 66)
    btn.MouseButton1Click:Connect(select)
    table.insert(self.tabs, tab)
    if #self.tabs == 1 then select() end
    return tab
end

function MiniWindow:Toggle() self.main.Visible = not self.main.Visible end
function MiniWindow:Open() self.main.Visible = true end
function MiniWindow:Close() self.main.Visible = false end
function MiniWindow:EditOpenButton() end
function MiniWindow:SetToggleKey(key)
    Track(UIS.InputBegan:Connect(function(i, processed)
        if not processed and i.KeyCode == key then self.main.Visible = not self.main.Visible end
    end))
end
function MiniWindow:Destroy()
    pcall(function() self.gui:Destroy() end)
end

function MiniUI:CreateWindow(cfg)
    local gui = Instance.new("ScreenGui")
    gui.Name = "JeanMiniUI"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 998
    gui.Parent = player:WaitForChild("PlayerGui")
    local main = Instance.new("Frame")
    main.Size = UDim2.fromOffset(330, 430)
    main.Position = UDim2.new(0.5, -165, 0.5, -215)
    main.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
    main.BorderSizePixel = 0
    main.Parent = gui
    MiniRound(main, 12)
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 34)
    bar.BackgroundColor3 = Color3.fromRGB(28, 33, 48)
    bar.BorderSizePixel = 0
    bar.Parent = main
    MiniRound(bar, 12)
    local title = MiniText(bar, (cfg and cfg.Title or "Jean Hub") .. "  (respaldo)", 14, true)
    title.Position = UDim2.new(0, 12, 0, 0)
    title.Size = UDim2.new(1, -52, 1, 0)
    local hide = Instance.new("TextButton")
    hide.Size = UDim2.fromOffset(30, 26)
    hide.Position = UDim2.new(1, -36, 0, 4)
    hide.BackgroundColor3 = Color3.fromRGB(70, 76, 92)
    hide.BorderSizePixel = 0
    hide.Text = "—"
    hide.TextColor3 = Color3.new(1, 1, 1)
    hide.Font = Enum.Font.GothamBold
    hide.TextSize = 14
    hide.Parent = bar
    MiniRound(hide, 6)
    local tabsBar = Instance.new("ScrollingFrame")
    tabsBar.Size = UDim2.new(1, -12, 0, 38)
    tabsBar.Position = UDim2.new(0, 6, 0, 38)
    tabsBar.BackgroundTransparency = 1
    tabsBar.BorderSizePixel = 0
    tabsBar.ScrollBarThickness = 3
    tabsBar.ScrollingDirection = Enum.ScrollingDirection.X
    tabsBar.CanvasSize = UDim2.new()
    tabsBar.AutomaticCanvasSize = Enum.AutomaticSize.X
    tabsBar.Parent = main
    local tl = Instance.new("UIListLayout")
    tl.FillDirection = Enum.FillDirection.Horizontal
    tl.Padding = UDim.new(0, 6)
    tl.Parent = tabsBar
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, 0, 1, -80)
    content.Position = UDim2.new(0, 0, 0, 80)
    content.BackgroundTransparency = 1
    content.Parent = main
    local win = setmetatable({ gui = gui, main = main, tabsBar = tabsBar, content = content, tabs = {} }, MiniWindow)
    hide.MouseButton1Click:Connect(function() main.Visible = false end)
    -- arrastrar la ventana desde la barra de título
    local dragging, dragStart, startPos = false, nil, nil
    bar.InputBegan:Connect(function(i)
        if MiniIsPress(i) then
            dragging, dragStart, startPos = true, i.Position, main.Position
        end
    end)
    Track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
    Track(UIS.InputEnded:Connect(function(i)
        if MiniIsPress(i) then dragging = false end
    end))
    return win
end

if useMini or not WindUI then WindUI = MiniUI end
-- >>> FIN PARTE 1 (sigue la Parte 2) <<<
 -- >>> PARTE 2/9 <<<
-- === UTILIDADES (con caché) ===
local cache = { hrp = nil, hum = nil }

local function GetCharacter() return player.Character end

local function GetHRP()
    local c = player.Character
    if not c then return nil end
    local h = cache.hrp
    if h and h.Parent == c then return h end
    h = c:FindFirstChild("HumanoidRootPart")
    cache.hrp = h
    return h
end

local function GetHum()
    local c = player.Character
    if not c then return nil end
    local h = cache.hum
    if h and h.Parent == c then return h end
    h = c:FindFirstChildOfClass("Humanoid")
    cache.hum = h
    return h
end

-- Aplica velocidad/salto guardados (se reaplica al reaparecer)
local function ApplyMovement()
    local h = GetHum()
    if not h then return end
    if State.WalkSpeed then h.WalkSpeed = State.WalkSpeed end
    if State.JumpPower then h.UseJumpPower = true; h.JumpPower = State.JumpPower end
end

Track(player.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid", 5)
    task.wait(0.2)
    ApplyMovement()
end))

-- Sufijos de K hasta Dc (decillón)
local SUFFIX = {
    K = 1e3, M = 1e6, B = 1e9, T = 1e12,
    QA = 1e15, QI = 1e18, SX = 1e21, SP = 1e24,
    OC = 1e27, NO = 1e30, DC = 1e33,
}
local NUM_STEPS = {
    { 1e33, "Dc" }, { 1e30, "No" }, { 1e27, "Oc" }, { 1e24, "Sp" },
    { 1e21, "Sx" }, { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" },
    { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" },
}

local function ToNum(v)
    if type(v) == "number" then return v end
    if type(v) ~= "string" then return tonumber(v) or 0 end
    local clean = v:gsub(",", "")
    local n = tonumber(clean)
    if n then return n end
    local num, suf = clean:match("^([%d%.]+)%s*(%a+)$")
    local mult = suf and SUFFIX[suf:upper()]
    if num and mult then return (tonumber(num) or 0) * mult end
    return 0
end

-- 1500 -> "1.5K" | 2.3e12 -> "2.3T" | 4e33 -> "4Dc"
local function FormatNum(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "inf" end
    local neg = n < 0
    if neg then n = -n end
    local sign = neg and "-" or ""
    if n < 1000 then return sign .. tostring(math.floor(n + 0.5)) end
    for i, base in ipairs(NUM_STEPS) do
        if n >= base[1] then
            local st = base
            local v = n / st[1]
            if v >= 999.5 and i > 1 then -- 999 999 -> "1M" y no "1000K"
                st = NUM_STEPS[i - 1]
                v = n / st[1]
            end
            local s = string.format(v >= 100 and "%.0f" or (v >= 10 and "%.1f" or "%.2f"), v)
            if s:find("%.") then
                s = s:gsub("0+$", "")
                s = s:gsub("%.$", "")
            end
            return sign .. s .. st[2]
        end
    end
    return sign .. tostring(math.floor(n))
end

local function GetStats() -- devuelve fuerza, rebirths
    local ls = player:FindFirstChild("leaderstats")
    if not ls then return 0, 0 end
    local s, r = ls:FindFirstChild("Strength"), ls:FindFirstChild("Rebirths")
    return s and ToNum(s.Value) or 0, r and ToNum(r.Value) or 0
end
local function GetRequiredStrength(reb) return math.floor(5000 + 2500 * reb) end

-- Remotes en caché
local RemoteCache = {}
local function FindRemote(key, folders, names)
    local r = RemoteCache[key]
    if r and r.Parent then return r end
    for _, fname in ipairs(folders) do
        local f = RS:FindFirstChild(fname)
        if f then
            for _, n in ipairs(names) do
                local o = f:FindFirstChild(n)
                if o and (o:IsA("RemoteEvent") or o:IsA("RemoteFunction")) then
                    RemoteCache[key] = o
                    return o
                end
            end
        end
    end
    return nil
end

local function GetMuscleEvent()
    local e = RemoteCache.muscle
    if e and e.Parent then return e end
    e = player:FindFirstChild("muscleEvent")
    RemoteCache.muscle = e
    return e
end

local function FirePunch()
    local ev = GetMuscleEvent()
    if ev then pcall(function() ev:FireServer("punch", "leftHand"); ev:FireServer("punch", "rightHand") end) end
end

local function FireRep(n)
    local ev = GetMuscleEvent()
    if not ev then return end
    pcall(function() for _ = 1, n or 1 do ev:FireServer("rep") end end)
end

local function CallRemote(remote, action, arg)
    return pcall(function()
        if remote:IsA("RemoteFunction") then remote:InvokeServer(action, arg)
        else remote:FireServer(action, arg) end
    end)
end

-- "Auto": elige la herramienta con más ganancia total (fuerza+durabilidad+agilidad)
-- a la que ya llegas (requiredAmount <= tu fuerza). Datos reales de cada tool.
local function BestExerciseName()
    local strength = GetStats()
    local best, bestScore = nil, -1
    for _, holder in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                local sg = t:IsA("Tool") and t:FindFirstChild("strengthGain")
                if sg then
                    local req = t:FindFirstChild("requiredAmount")
                    if not req or ToNum(req.Value) <= strength then
                        local score = ToNum(sg.Value)
                        for _, n in ipairs({ "durabilityGain", "agilityGain" }) do
                            local v = t:FindFirstChild(n)
                            if v then score = score + ToNum(v.Value) end
                        end
                        if score > bestScore then best, bestScore = t.Name, score end
                    end
                end
            end
        end
    end
    return best
end

local function EquipWeightOnce()
    local bp = player:FindFirstChild("Backpack")
    local char = player.Character
    if not bp or not char then return end
    local want = string.lower(State.ToolName or "Weight")
    if want == "auto" then want = string.lower(BestExerciseName() or "weight") end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and string.find(string.lower(t.Name), want, 1, true) then
            local hum = GetHum()
            local done = false
            if hum then done = pcall(function() hum:EquipTool(t) end) end -- replica al servidor
            if not done then t.Parent = char end
            break
        end
    end
end

-- Convierte "a, b, c" en un set { ["a"]=true, ... } (minúsculas)
local function ParseNames(text)
    local set = {}
    for name in string.gmatch(text or "", "[^,]+") do
        local clean = string.lower((name:gsub("^%s+", ""):gsub("%s+$", "")))
        if clean ~= "" then set[clean] = true end
    end
    return set
end

-- === RENDIMIENTO (ping / FPS) ===
local Perf = { Ping = nil, Fps = 0, Lag = false }
local pingItem
local function ReadPing()
    if not pingItem then
        pcall(function() pingItem = Stats.Network.ServerStatsItem["Data Ping"] end)
    end
    if pingItem then
        local ok, v = pcall(pingItem.GetValue, pingItem)
        if ok and type(v) == "number" then return v end
    end
    return nil
end

local frames = 0
Track(RunService.Heartbeat:Connect(function() frames = frames + 1 end))

-- === AUTO REP (por fotograma: Heartbeat + Stepped) ===
-- Antes: lotes de 55-100 reps cada 0.01-0.05 s. Ahora cada modo dispara un lote en CADA fotograma
-- (2 veces por fotograma) y el tamaño se auto-ajusta según el ping: sube mientras la conexión
-- aguanta y baja si empieza a lagear, así va lo más rápido que permita tu conexión.
-- Nunca se detiene solo: solo se pausa con ping >= 5000 ms y se reanuda al bajar a 500 ms o menos.
local REP_MODES = {
    normal = { batch = 20 },
    fast   = { batch = 50 },
    ultra  = { batch = 150 },
}
local RepS = { conns = {}, f = 1, nextPing = 0, paused = false, last = 0 }

local function StopAutoRep()
    State.AutoRepFarm = false
    Perf.Lag = false
    RepS.paused = false
    for i = #RepS.conns, 1, -1 do
        pcall(function() RepS.conns[i]:Disconnect() end)
        RepS.conns[i] = nil
    end
end

local function RepStep()
    if not State.Alive or not State.AutoRepFarm then
        return StopAutoRep()
    end
    pcall(function()
        local now = os.clock()
        if now >= RepS.nextPing then
            RepS.nextPing = now + 0.5
            local p = ReadPing() or 0
            if not RepS.paused and p >= 5000 then
                RepS.paused = true
                Notify("Auto Rep", "Ping de " .. math.floor(p) .. " ms: pausado hasta que baje a 500 ms.")
            elseif RepS.paused and p <= 500 then
                RepS.paused = false
                Notify("Auto Rep", "Ping normalizado: farmeo reanudado.")
            end
            Perf.Lag = RepS.paused
            if State.RepAuto and not RepS.paused then
                if p < 150 then RepS.f = math.min(1, RepS.f * 1.15 + 0.02)
                elseif p > 350 then RepS.f = math.max(0.03, RepS.f * 0.7) end
            end
        end
        if RepS.paused then return end
        local cap, gap
        if State.RepMode == "custom" then
            cap, gap = State.RepBatch, State.RepDelay
        else
            cap, gap = (REP_MODES[State.RepMode] or REP_MODES.normal).batch, 0
        end
        if gap > 0 and now - RepS.last < gap then return end
        RepS.last = now
        local n = State.RepAuto and math.floor(cap * RepS.f) or cap
        FireRep(math.max(1, n))
    end)
end

local function StartAutoRep()
    StopAutoRep() -- evita conexiones duplicadas
    State.AutoRepFarm = true
    RepS.f = 0.2 -- arranca suave y sube
    RepS.paused, RepS.nextPing, RepS.last = false, 0, 0
    RepS.conns[1] = Track(RunService.Heartbeat:Connect(RepStep))
    RepS.conns[2] = Track(RunService.Stepped:Connect(RepStep))
end

-- === PETS ===
local function GetAllPets()
    local out = {}
    local f = player:FindFirstChild("petsFolder")
    if not f then return out end
    for _, s in ipairs(f:GetChildren()) do
        if not string.find(string.lower(s.Name), "aura", 1, true) then
            if s:IsA("Folder") then
                for _, p in ipairs(s:GetChildren()) do out[#out + 1] = p end
            else
                out[#out + 1] = s
            end
        end
    end
    return out
end

local function GetEquippedSet()
    local set = {}
    local eq = player:FindFirstChild("equippedPets")
    if not eq then return set end
    for _, h in ipairs(eq:GetChildren()) do
        set[h] = true
        if h:IsA("ObjectValue") and h.Value then set[h.Value] = true end -- el hijo ES la referencia
        for _, d in ipairs(h:GetDescendants()) do
            if d:IsA("ObjectValue") and d.Value then set[d.Value] = true end
        end
    end
    return set
end

local SELL_NAMES = { "sellPetEvent", "sellPetRemote", "sellPet", "sellPetsEvent", "sellPetFunction" }
local EVO_NAMES = { "petEvolveEvent", "evolvePetEvent", "evolvePetRemote", "evoPetEvent", "evoPetRemote", "petEvolutionEvent" }
local EQUIP_NAMES = { "equipPetEvent", "equipPetRemote", "equipPet", "EquipPet", "equipPetsEvent", "EquipPetEvent" }

local function GetSellRemote() return FindRemote("sell", { "rEvents" }, SELL_NAMES) end
local function GetEvoRemote() return FindRemote("evo", { "rEvents" }, EVO_NAMES) end
local function GetEquipRemote() return FindRemote("equip", { "rEvents", "Remotes" }, EQUIP_NAMES) end

local function StartAutoSell()
    if State.AutoSell.Enabled then return end
    State.AutoSell.Enabled = true
    task.spawn(function()
        local remote = GetSellRemote()
        if not remote then
            State.AutoSell.Enabled = false
            return Notify("Auto Sell", "Remote de venta no encontrado.")
        end
        while State.Alive and State.AutoSell.Enabled do
            local selected = State.AutoSell.SelectedPets
            if next(selected) then
                local equipped = GetEquippedSet()
                local groups = {}
                for _, p in ipairs(GetAllPets()) do
                    if selected[string.lower(p.Name)] and not equipped[p] then
                        local g = groups[p.Name]
                        if not g then g = {}; groups[p.Name] = g end
                        g[#g + 1] = p
                    end
                end
                for _, list in pairs(groups) do
                    local limit = State.AutoSell.KeepOnePerType and (#list - 1) or #list
                    for i = 1, math.max(0, limit) do
                        if not State.AutoSell.Enabled then break end
                        if list[i] and list[i].Parent then CallRemote(remote, "sellPet", list[i]) end
                        task.wait(0.03)
                    end
                end
            end
            task.wait(0.5)
        end
    end)
end

local function StartAutoEvo()
    if State.AutoEvo.Enabled then return end
    State.AutoEvo.Enabled = true
    task.spawn(function()
        local remote = GetEvoRemote()
        if not remote then
            State.AutoEvo.Enabled = false
            return Notify("Auto Evo", "Remote de evolución no encontrado.")
        end
        while State.Alive and State.AutoEvo.Enabled do
            local selected = State.AutoEvo.SelectedPets
            if next(selected) then
                local groups = {}
                for _, p in ipairs(GetAllPets()) do
                    if selected[string.lower(p.Name)] then
                        local g = groups[p.Name]
                        if not g then g = {}; groups[p.Name] = g end
                        g[#g + 1] = p
                    end
                end
                for _, list in pairs(groups) do
                    local keep = State.AutoEvo.KeepOneBase and 1 or 0
                    for i = 1, #list - keep do
                        if not State.AutoEvo.Enabled then break end
                        if list[i] and list[i].Parent then CallRemote(remote, "evolvePet", list[i]) end
                        task.wait(0.08)
                    end
                end
            end
            task.wait(0.6)
        end
    end)
end

-- === MOTOR DE EQUIPAR MASCOTAS ===
-- Arregla dos fallos: (1) con los espacios llenos nunca se equipaba nada porque no se desequipaba
-- ninguna; (2) equippedPets puede guardar ObjectValues que apuntan a la mascota y no se leían,
-- así que se reenviaba "equipar" a mascotas ya puestas. Ahora lee bien lo equipado, desequipa las
-- que sobran SOLO si falta sitio (unequipPet) y verifica el resultado.
local PETS = {
    packNames = { "Swift Samurai", "Omega Overlord", "Mythic Boss Pet", "Legendary Boss Pet",
        "Rainbow Boss Pet", "Zeus Spark", "Epic Boss Pet" },
    warned = false,
}

function PETS.Snapshot()
    local snap = { set = {}, names = {}, total = 0, refs = false, list = {} }
    local eq = player:FindFirstChild("equippedPets")
    if not eq then return snap end
    for _, h in ipairs(eq:GetChildren()) do
        snap.total = snap.total + 1
        local ref = nil
        if h:IsA("ObjectValue") and h.Value then
            ref = h.Value
        else
            for _, d in ipairs(h:GetDescendants()) do
                if d:IsA("ObjectValue") and d.Value then ref = d.Value; break end
            end
        end
        local item = ref or h
        if ref then snap.refs = true end
        snap.set[item] = true
        snap.names[item.Name] = (snap.names[item.Name] or 0) + 1
        snap.list[#snap.list + 1] = item
    end
    return snap
end

-- ¿está equipada? Por referencia; si el juego no guarda referencias, por nombre (con conteo)
function PETS.Has(snap, left, pet)
    if snap.set[pet] then return true end
    if not snap.refs and (left[pet.Name] or 0) > 0 then
        left[pet.Name] = left[pet.Name] - 1
        return true
    end
    return false
end

function PETS.CountLeft(snap)
    local left = {}
    for k, v in pairs(snap.names) do left[k] = v end
    return left
end

-- Equipa la lista (instancias, por prioridad) hasta "slots". Devuelve cuántas quedaron equipadas.
function PETS.EquipList(desired, slots, silent)
    local eq = GetEquipRemote()
    if not eq or #desired == 0 then return 0 end
    local want, target = {}, {}
    for i = 1, math.min(#desired, slots) do
        want[desired[i]] = true
        target[#target + 1] = desired[i]
    end
    local snap = PETS.Snapshot()
    local left = PETS.CountLeft(snap)
    local missing = {}
    for _, p in ipairs(target) do
        if not PETS.Has(snap, left, p) then missing[#missing + 1] = p end
    end
    if #missing == 0 then return #target end

    -- hacer sitio: desequipar las que no están en la lista
    local need = #missing - math.max(0, slots - snap.total)
    if need > 0 then
        if snap.refs then
            for _, item in ipairs(snap.list) do
                if need <= 0 then break end
                if not want[item] and item.Parent then
                    CallRemote(eq, "unequipPet", item)
                    need = need - 1
                    task.wait(0.06)
                end
            end
        else
            for _, pet in ipairs(GetAllPets()) do
                if need <= 0 then break end
                if not want[pet] and (snap.names[pet.Name] or 0) > 0 then
                    CallRemote(eq, "unequipPet", pet)
                    snap.names[pet.Name] = snap.names[pet.Name] - 1
                    need = need - 1
                    task.wait(0.06)
                end
            end
        end
    end

    for _, p in ipairs(missing) do
        CallRemote(eq, "equipPet", p)
        task.wait(0.06)
    end

    -- verificar
    task.wait(0.25)
    local snap2 = PETS.Snapshot()
    local left2 = PETS.CountLeft(snap2)
    local ok = 0
    for _, p in ipairs(target) do
        if PETS.Has(snap2, left2, p) then ok = ok + 1 end
    end
    if ok < #target and not PETS.warned and not silent then
        PETS.warned = true
        local first = snap2.list[1]
        Notify("Mascotas", string.format("Solo %d de %d equipadas (hijos en equippedPets: %d, ej.: %s). Revisa tus espacios; si siempre pasa, dime ese formato.",
            ok, #target, snap2.total, first and (first.ClassName .. " " .. first.Name) or "vacío"))
    end
    return ok
end

-- Equipa por nombre, en orden, hasta "count" (admite varias copias del mismo nombre)
local function EquipPetsByName(names, count)
    local all = GetAllPets()
    local list, seen = {}, {}
    for _, want in ipairs(names) do
        for _, p in ipairs(all) do
            if p.Name == want and not seen[p] then
                seen[p] = true
                list[#list + 1] = p
            end
        end
    end
    PETS.EquipList(list, count)
end
-- >>> FIN PARTE 2 (sigue la Parte 3) <<<
-- >>> PARTE 3/9 <<<
-- === CHAOS PACK ===
local CHAOS_HEALTH = { "Mighty Monster" }
local CHAOS_DAMAGE = { "Wild Wizard" }

local function EquipChaosPack(tipo)
    if tipo == "vida" then EquipPetsByName(CHAOS_HEALTH, 12)
    elseif tipo == "dano" then EquipPetsByName(CHAOS_DAMAGE, 12) end
end

-- === MEJORES MASCOTAS / AURAS POR PERK ===
-- Perks reales (perksFolder): strengthGainPercent, repTimeBoostPercent, strength,
-- durability, agility, damage, bossDamagePercent, petXpGainPercent y, en auras,
-- momentumGainPercent. Si tus espacios están llenos, desequipa primero.
local BEST = {
    labels = { "todo lo relacionado con reps", "% ganancia de fuerza", "% velocidad de reps", "fuerza (flat)", "durabilidad (flat)",
        "agilidad (flat)", "daño", "% daño a bosses", "% XP de mascotas" },
    map = {
        ["todo lo relacionado con reps"] = "__rep",
        ["% ganancia de fuerza"] = "strengthGainPercent", ["% velocidad de reps"] = "repTimeBoostPercent",
        ["fuerza (flat)"] = "strength", ["durabilidad (flat)"] = "durability", ["agilidad (flat)"] = "agility",
        ["daño"] = "damage", ["% daño a bosses"] = "bossDamagePercent", ["% XP de mascotas"] = "petXpGainPercent",
    },
    auraWarned = false,
}

-- Puntuación "de reps": suma TODO perk cuyo nombre tenga que ver con reps
-- (repTimeBoostPercent, cualquier "rep...", y "momentum" de las auras).
function BEST.RepScore(item)
    local pf = item:FindFirstChild("perksFolder")
    local score = 0
    if pf then
        for _, v in ipairs(pf:GetChildren()) do
            if v:IsA("ValueBase") then
                local n = string.lower(v.Name)
                if string.find(n, "rep", 1, true) or string.find(n, "momentum", 1, true) then
                    score = score + ToNum(v.Value)
                end
            end
        end
    end
    return score
end

function BEST.Perk(item, perk)
    if perk == "__rep" then return BEST.RepScore(item) end
    local pf = item:FindFirstChild("perksFolder")
    local v = pf and pf:FindFirstChild(perk)
    return v and ToNum(v.Value) or 0
end

function BEST.EquipPets(perk, count, silent)
    if not GetEquipRemote() then
        if not silent then Notify("Mascotas", "Remote de equipar no encontrado.") end
        return 0
    end
    local pets = {}
    for _, p in ipairs(GetAllPets()) do
        if BEST.Perk(p, perk) > 0 then pets[#pets + 1] = p end
    end
    table.sort(pets, function(a, b)
        local va, vb = BEST.Perk(a, perk), BEST.Perk(b, perk)
        if va ~= vb then return va > vb end
        return BEST.Perk(a, "strength") > BEST.Perk(b, "strength")
    end)
    local n = PETS.EquipList(pets, count, silent)
    if not silent then
        Notify("Mascotas", #pets > 0 and ("Equipadas " .. n .. " por «" .. (perk == "__rep" and "reps" or perk) .. "»") or "No hay mascotas con ese perk.")
    end
    return n
end

function BEST.EquipAura(perk, silent)
    local folder = player:FindFirstChild("powerUpsFolder")
    local ev = player:FindFirstChild("equipPowerUpEvent")
    if not folder or not ev then return false end
    local best, bestV = nil, 0
    local function consider(a)
        local v = BEST.Perk(a, perk)
        if v > bestV then best, bestV = a, v end
    end
    for _, c in ipairs(folder:GetChildren()) do
        if c:IsA("Folder") then
            for _, a in ipairs(c:GetChildren()) do consider(a) end
        else
            consider(c)
        end
    end
    if not best then
        if not silent then Notify("Aura", "No hay auras con ese perk.") end
        return false
    end
    local cur = player:FindFirstChild("equippedPowerUp")
    if cur and cur.Value == best then return true end
    pcall(function() ev:FireServer("equipPowerUp", best) end)
    task.wait(0.3)
    if cur and cur.Value ~= best then
        if not BEST.auraWarned then
            BEST.auraWarned = true
            Notify("Aura", "Envié «" .. best.Name .. "» pero el juego no la equipó (formato sin confirmar).")
        end
    elseif not silent then
        Notify("Aura", "Aura equipada: " .. best.Name)
    end
    return true
end

-- === PET/AURA 2x RENACIMIENTOS ===
local boostWarned = false

local function EquipOwned(matchFn, count)
    local folder = player:FindFirstChild("petsFolder")
    local eq = GetEquipRemote()
    if not folder or not eq then return 0 end
    local equipped = GetEquippedSet()
    local n, targets = 0, {}
    local function visit(item)
        if n < count and matchFn(string.lower(item.Name), item) then
            if not equipped[item] then CallRemote(eq, "equipPet", item) end
            n = n + 1
            targets[#targets + 1] = item
        end
    end
    for _, sub in ipairs(folder:GetChildren()) do
        visit(sub)
        if sub:IsA("Folder") then
            for _, it in ipairs(sub:GetChildren()) do visit(it) end
        end
    end
    return n, targets
end

local function AnyEquipped(list)
    local set = GetEquippedSet()
    for _, p in ipairs(list) do
        if set[p] then return true end
    end
    return false
end

local function IsRebirthItem(name, item)
    if string.find(name, "rebirth", 1, true) or string.find(name, "renac", 1, true) then return true end
    local pf = item and item:FindFirstChild("perksFolder")
    if pf then
        for _, c in ipairs(pf:GetChildren()) do
            if string.find(string.lower(c.Name), "rebirth", 1, true) then return true end
        end
    end
    return false
end

-- Prioridad para renacer: tu lista de renacimientos > mascotas con perk "rebirth" >
-- mejor velocidad de reps > mejor ganancia de fuerza. Devuelve hasta "slots" instancias.
function PETS.RebirthSet(slots)
    local all = GetAllPets()
    local list, seen = {}, {}
    local function add(p)
        if #list < slots and not seen[p] then
            seen[p] = true
            list[#list + 1] = p
        end
    end
    for _, name in ipairs(PETS.packNames) do
        for _, p in ipairs(all) do
            if p.Name == name then add(p) end
        end
    end
    for _, p in ipairs(all) do
        if IsRebirthItem(string.lower(p.Name), p) then add(p) end
    end
    for _, perk in ipairs({ "__rep", "strengthGainPercent" }) do
        local sorted = {}
        for _, p in ipairs(all) do
            if BEST.Perk(p, perk) > 0 then sorted[#sorted + 1] = p end
        end
        table.sort(sorted, function(a, b)
            local va, vb = BEST.Perk(a, perk), BEST.Perk(b, perk)
            if va ~= vb then return va > vb end
            return BEST.Perk(a, "strength") > BEST.Perk(b, "strength")
        end)
        for _, p in ipairs(sorted) do add(p) end
    end
    return list
end

local auraWarned = false
local function EquipRebirthAura()
    local folder = player:FindFirstChild("powerUpsFolder")
    local ev = player:FindFirstChild("equipPowerUpEvent")
    if not folder or not ev then return false end
    local current = player:FindFirstChild("equippedPowerUp")
    local function try(aura)
        if not IsRebirthItem(string.lower(aura.Name), aura) then return false end
        if current and current.Value == aura then return true end
        pcall(function() ev:FireServer("equipPowerUp", aura) end)
        task.wait(0.3)
        if current and current.Value ~= aura and not auraWarned then
            auraWarned = true
            Notify("Rebirth", "Encontré un aura de renacimientos pero el juego no la equipó (formato del remote sin confirmar).")
        end
        return true
    end
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("Folder") then
            for _, aura in ipairs(child:GetChildren()) do
                if try(aura) then return true end
            end
        elseif try(child) then
            return true
        end
    end
    return false
end

local function EquipRebirthBoost(withAura)
    local slots = State.BestCount or 12
    local n = 0
    if not (PETS.failUntil and os.clock() < PETS.failUntil) then
        local want = PETS.RebirthSet(slots)
        n = PETS.EquipList(want, slots)
        if n < math.min(#want, slots) then
            PETS.failUntil = os.clock() + 45 -- no se pudo: no frenar cada renacimiento reintentando
        end
    end
    if withAura ~= false then
        local auraOk = false
        pcall(function() auraOk = EquipRebirthAura() end)
        if not auraOk then pcall(BEST.EquipAura, "__rep", true) end
    end
    return n
end

-- === FAST PUNCH / TURBO (método real + ráfagas por fotograma) ===
-- El tool "Punch" trae un NumberValue "attackTime" (0.35 s) que el script local
-- del juego usa como pausa entre golpes. Aquí se baja a 0 (y se restaura al
-- apagar) y se activa el tool en CADA fotograma (Heartbeat + Stepped). Encima se
-- dispara una ráfaga del remote muscleEvent por fotograma, con auto-ajuste por
-- ping: sube mientras la conexión aguanta y baja si empieza a lagear.
local FP = { orig = setmetatable({}, { __mode = "k" }), frame = 0, burst = nil, nextAdj = 0 }

local function PunchBurst(n)
    local ev = GetMuscleEvent()
    if not ev then return end
    pcall(function()
        for _ = 1, n do
            ev:FireServer("punch", "leftHand")
            ev:FireServer("punch", "rightHand")
        end
    end)
end

-- Pone (on=true) o restaura (on=false) un NumberValue de un tool
function FP.Tweak(tool, valueName, target, on)
    local v = tool and tool:FindFirstChild(valueName)
    if not (v and v:IsA("ValueBase")) then return end
    if on then
        if FP.orig[v] == nil then FP.orig[v] = v.Value end
        if v.Value ~= target then v.Value = target end
    elseif FP.orig[v] ~= nil then
        v.Value = FP.orig[v]
        FP.orig[v] = nil
    end
end

-- attackTime del Punch (mochila y personaje)
function FP.SetPunchTime(on)
    local target = (State.AttackTimeMs or 0) / 1000
    local bp, ch = player:FindFirstChild("Backpack"), player.Character
    FP.Tweak(bp and bp:FindFirstChild("Punch"), "attackTime", target, on)
    FP.Tweak(ch and ch:FindFirstChild("Punch"), "attackTime", target, on)
end

-- repTime de las herramientas de ejercicio
FP.repTools = { "Weight", "Pushups", "Situps", "Handstands" }
function FP.SetRepTime(on)
    for _, holder in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
        if holder then
            for _, n in ipairs(FP.repTools) do
                FP.Tweak(holder:FindFirstChild(n), "repTime", 0, on)
            end
        end
    end
end

local punchConns = {}

local function StopFastPunch()
    for i = #punchConns, 1, -1 do
        pcall(function() punchConns[i]:Disconnect() end)
        punchConns[i] = nil
    end
    FP.burst = nil
    pcall(FP.SetPunchTime, false)
end

local function PunchStep()
    if not State.Alive or not State.FastPunch then
        return StopFastPunch()
    end
    local ping = Perf.Ping or 0
    if ping > 600 then return end -- pausa si hay mucho lag
    local cap = (State.PunchBurst or 24) * (State.PunchTurbo and 2.5 or 1)
    local n = cap
    if State.PunchAuto then
        local now = os.clock()
        if now >= FP.nextAdj then
            FP.nextAdj = now + 0.5
            local cur = FP.burst or math.min(8, cap)
            if ping < 150 then cur = cur * 1.25 + 1
            elseif ping > 350 then cur = cur * 0.6 end
            FP.burst = math.clamp(cur, math.min(2, cap), cap)
        end
        n = math.min(FP.burst or 8, cap)
    end
    PunchBurst(math.floor(n))

    FP.frame = FP.frame + 1
    if State.FastAttackTime and FP.frame % 30 == 0 then FP.SetPunchTime(true) end
    local char, hum = player.Character, GetHum()
    if char and hum and hum.Health > 0 then
        local punch = char:FindFirstChild("Punch")
        if not punch then
            local bp = player:FindFirstChild("Backpack")
            punch = bp and bp:FindFirstChild("Punch")
            if punch then
                if State.FastAttackTime then FP.SetPunchTime(true) end
                pcall(function() hum:EquipTool(punch) end)
            end
        else
            pcall(function() punch:Activate() end) -- en cada fotograma
        end
    end
end

local function StartFastPunch()
    if #punchConns > 0 then return end
    if State.FastAttackTime then FP.SetPunchTime(true) end
    punchConns[1] = Track(RunService.Heartbeat:Connect(PunchStep))
    punchConns[2] = Track(RunService.Stepped:Connect(PunchStep))
end

-- Reps instantáneos: repTime = 0 (se reaplica porque el tool se recrea al reaparecer)
local function StartInstantReps()
    if FP.repThread then return end
    FP.repThread = task.spawn(function()
        while State.Alive and State.InstantReps do
            pcall(FP.SetRepTime, true)
            task.wait(1)
        end
        pcall(FP.SetRepTime, false)
        FP.repThread = nil
    end)
end

local spamPackRunning = false
local function StartSpamPack()
    if spamPackRunning then return end
    spamPackRunning = true
    task.spawn(function()
        while State.Alive and State.SpamPack do
            pcall(EquipChaosPack, State.SpamPackType or "dano")
            task.wait(2)
        end
        spamPackRunning = false
    end)
end

-- === POSICIONES / TAGS ===
local function PosOf(inst)
    if not inst then return nil end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Attachment") then return inst.WorldPosition end
    if inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetPivot() end)
        if ok and cf then return cf.Position end
        local pp = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        return pp and pp.Position or nil
    end
    return nil
end

-- Punto de pie FUERA del objeto (cofre, punto de evento...): del lado desde donde vienes,
-- a la distancia de su tamaño + margen, para que no te metas dentro del modelo.
local function OutsidePos(inst, fromPos)
    local center = PosOf(inst)
    if not center then return nil end
    local sizeX, sizeZ = 4, 4
    if inst:IsA("Model") then
        local ok, _, size = pcall(function() return inst:GetBoundingBox() end)
        if ok and size then sizeX, sizeZ = size.X, size.Z end
    elseif inst:IsA("BasePart") then
        sizeX, sizeZ = inst.Size.X, inst.Size.Z
    end
    local radius = math.max(sizeX, sizeZ) / 2 + 5
    local dir = Vector3.new((fromPos and fromPos.X or center.X) - center.X, 0, (fromPos and fromPos.Z or center.Z) - center.Z)
    dir = dir.Magnitude > 0.5 and dir.Unit or Vector3.new(0, 0, 1)
    return center + dir * radius + Vector3.new(0, 3, 0)
end
-- >>> FIN PARTE 3 (sigue la Parte 4) <<<
-- >>> PARTE 4/9 <<<
-- === COINCIDENCIA DE BOSSES (flexible) ===
-- El nombre real del modelo puede no ser exactamente "Boss1" / "Cookie Crusher". Se normaliza
-- (minúsculas, sin espacios ni símbolos) y se compara con el nombre del modelo, sus atributos,
-- el DisplayName del Humanoid y un texto de su GUI. Boss1..Boss5 también aceptan la rareza
-- (common, rare, epic, legend, mythic) y RainbowBoss acepta "rainbow".
local BOSSKEY = {
    order = { "Cookie Crusher", "Frostfang Yeti", "Peppermint Commander", "Krampus Warlord", "North Star Titan",
        "RainbowBoss", "Boss1", "Boss2", "Boss3", "Boss4", "Boss5" },
    alias = {
        RainbowBoss = { "rainbowboss", "rainbow" },
        Boss1 = { "boss1", "common" }, Boss2 = { "boss2", "rare" }, Boss3 = { "boss3", "epic" },
        Boss4 = { "boss4", "legend" }, Boss5 = { "boss5", "mythic" },
    },
    ids = setmetatable({}, { __mode = "k" }), lastWarn = 0, idle = false, seen = {}, onKill = nil,
    xmasKeys = { ["Cookie Crusher"] = true, ["Frostfang Yeti"] = true, ["Peppermint Commander"] = true,
        ["Krampus Warlord"] = true, ["North Star Titan"] = true },
}

function BOSSKEY.Norm(str)
    return string.lower((tostring(str or ""):gsub("[%s_%-%.]", "")))
end

function BOSSKEY.Ids(model)
    local c = BOSSKEY.ids[model]
    if c and os.clock() - c.t < 1 then return c.list end
    local ids = { BOSSKEY.Norm(model.Name) }
    for _, a in ipairs({ "DisplayName", "BossName", "Name" }) do
        local v = model:GetAttribute(a)
        if type(v) == "string" and v ~= "" then ids[#ids + 1] = BOSSKEY.Norm(v) end
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.DisplayName ~= "" then ids[#ids + 1] = BOSSKEY.Norm(hum.DisplayName) end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("TextLabel") then
            local t = d.Text
            if #t >= 3 and #t <= 32 and not t:find("[%d/]") then ids[#ids + 1] = BOSSKEY.Norm(t) end
        end
    end
    BOSSKEY.ids[model] = { t = os.clock(), list = ids }
    return ids
end

-- Devuelve la clave de selección (Boss1, RainbowBoss, "Cookie Crusher"...) o nil
function BOSSKEY.KeyOf(model)
    local ids = BOSSKEY.Ids(model)
    for _, key in ipairs(BOSSKEY.order) do
        for _, w in ipairs(BOSSKEY.alias[key] or { BOSSKEY.Norm(key) }) do
            for _, id in ipairs(ids) do
                if string.find(id, w, 1, true) then return key end
            end
        end
    end
    return nil
end

-- ¿Se ataca este boss? Devuelve (permitido, clave)
function BOSSKEY.Allowed(model, fromXmasTag)
    local key = BOSSKEY.KeyOf(model)
    if key then return State.BossSelection[key] == true, key end
    if fromXmasTag then -- boss navideño sin nombre reconocible: solo si elegiste "Todos"
        return (State.ChristmasMode and State.ChristmasAll) and true or false, nil
    end
    -- boss de playa sin nombre reconocible: se ataca si el interruptor está activo
    return (State.BossUnknown and not State.ChristmasMode) and true or false, nil
end

-- Vigilancia: detecta al instante cuando aparece (o reaparece) un boss y despierta el farm,
-- sin esperar al siguiente ciclo. Se activa mientras el Auto Farm de bosses está encendido.
BOSSKEY.wake = false
function BOSSKEY.Watch()
    if BOSSKEY.conns then return end
    BOSSKEY.conns = {}
    local function onNew(inst, tag)
        if not inst:IsA("Model") then return end
        BOSSKEY.wake = true
        task.wait(0.3) -- deja que carguen sus partes
        BOSSKEY.ids[inst] = nil
        BOSSKEY.wake = true
        if tag == "arena" and not (inst:FindFirstChildOfClass("Humanoid") or inst:FindFirstChild("stats")
            or inst:FindFirstChild("BossDamageHitbox", true)) then
            return -- escenario de la arena, no un boss
        end
        if (BOSSKEY.Allowed(inst, tag == "ChristmasBoss")) then
            Notify("Bosses", "Apareció «" .. inst.Name .. "»: yendo a atacarlo.")
        end
    end
    for _, tag in ipairs({ "BossEventBoss", "ChristmasBoss" }) do
        BOSSKEY.conns[#BOSSKEY.conns + 1] = Track(
            CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst) onNew(inst, tag) end))
    end
    local ev = Workspace:FindFirstChild("Events")
    local arena = ev and ev:FindFirstChild("BossArena")
    if arena then
        BOSSKEY.conns[#BOSSKEY.conns + 1] = Track(arena.ChildAdded:Connect(function(inst) onNew(inst, "arena") end))
    end
end

function BOSSKEY.Unwatch()
    if BOSSKEY.conns then
        for _, c in ipairs(BOSSKEY.conns) do pcall(function() c:Disconnect() end) end
        BOSSKEY.conns = nil
    end
end

local function GetBossList()
    local list, seen = {}, {}
    local function add(c, xmas, needBossLike)
        if seen[c] then return end
        if needBossLike and not (c:FindFirstChildOfClass("Humanoid") or c:FindFirstChild("stats")
            or c:FindFirstChild("BossDamageHitbox", true)) then
            return -- p. ej. Arena1/Arena2: son escenarios, no bosses
        end
        if (BOSSKEY.Allowed(c, xmas)) then
            seen[c] = true
            table.insert(list, c)
        end
    end
    local ev = Workspace:FindFirstChild("Events")
    local arena = ev and ev:FindFirstChild("BossArena")
    if arena then
        for _, c in ipairs(arena:GetChildren()) do
            if c:IsA("Model") then add(c, false, true) end
        end
    end
    for _, c in ipairs(CollectionService:GetTagged("BossEventBoss")) do
        if c:IsA("Model") then add(c, false, false) end
    end
    for _, c in ipairs(CollectionService:GetTagged("ChristmasBoss")) do
        if c:IsA("Model") then add(c, true, false) end
    end
    return list
end

local function GetBossHealth(boss)
    local s = boss:FindFirstChild("stats")
    local hp = s and s:FindFirstChild("Health")
    if hp and hp:IsA("ValueBase") and type(hp.Value) == "number" then return hp.Value end
    local hum = boss:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health end
end

local function MakeHitbox(boss)
    if not boss then return nil end
    local size = State.BossHitbox or 12
    local e = boss:FindFirstChild("Hitbox")
    if e and e:IsA("BasePart") then
        e.Size = Vector3.new(size, size, size)
        return e
    end
    local base = boss:FindFirstChild("BossDamageHitbox", true) or boss:FindFirstChild("HumanoidRootPart", true) or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart")
    if not base then return nil end
    local hb = Instance.new("Part")
    hb.Name = "Hitbox"; hb.Size = Vector3.new(size, size, size); hb.Transparency = 1; hb.CanCollide = false; hb.CanTouch = true
    hb.Massless = true; hb.Anchored = false; hb.CFrame = base.CFrame
    local w = Instance.new("WeldConstraint"); w.Part0 = base; w.Part1 = hb; w.Parent = hb
    hb.Parent = boss
    return hb
end

-- === NOMBRES DE BOSSES ===
-- Navidad: los 5 nombres reales del evento. Playa: el juego los llama Boss1..Boss5 y RainbowBoss
-- en el código; si conoces el nombre completo de cada uno, escríbelo aquí a la derecha.
-- El botón "Detectar bosses del servidor" lee los nombres reales de los bosses que haya activos.
local BOSSN = {
    full = {
        Boss1 = "Boss 1 (playa)", Boss2 = "Boss 2 (playa)", Boss3 = "Boss 3 (playa)",
        Boss4 = "Boss 4 (playa)", Boss5 = "Boss 5 (playa)", RainbowBoss = "Rainbow Boss (playa)",
        ["Cookie Crusher"] = "Cookie Crusher (Navidad)", ["Frostfang Yeti"] = "Frostfang Yeti (Navidad)",
        ["Peppermint Commander"] = "Peppermint Commander (Navidad)", ["Krampus Warlord"] = "Krampus Warlord (Navidad)",
        ["North Star Titan"] = "North Star Titan (Navidad)",
    },
    found = {}, paragraph = nil,
}

function BOSSN.Label(key)
    local base = BOSSN.full[key] or key
    local real = BOSSN.found[key]
    return real and (base .. " — " .. real) or base
end

-- Intenta leer el nombre real del boss: atributo, DisplayName del Humanoid o un texto de su GUI
function BOSSN.NameFrom(model)
    for _, attr in ipairs({ "DisplayName", "BossName", "Name" }) do
        local a = model:GetAttribute(attr)
        if type(a) == "string" and a ~= "" and a ~= model.Name then return a end
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.DisplayName ~= "" and hum.DisplayName ~= model.Name then return hum.DisplayName end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("TextLabel") then
            local t = d.Text
            if #t >= 3 and #t <= 32 and not t:find("[%d/]") then return t end
        end
    end
    return nil
end

function BOSSN.Scan()
    local lines, seen = {}, {}
    for _, tag in ipairs({ "BossEventBoss", "ChristmasBoss" }) do
        for _, m in ipairs(CollectionService:GetTagged(tag)) do
            if m:IsA("Model") and not seen[m] and m:IsDescendantOf(Workspace) then
                seen[m] = true
                local nm = BOSSN.NameFrom(m)
                if nm then BOSSN.found[m.Name] = nm end
                local allowed, key = BOSSKEY.Allowed(m, tag == "ChristmasBoss")
                lines[#lines + 1] = string.format("%s%s [%s] → %s | %s", m.Name, nm and (" = " .. nm) or "", tag,
                    key and ("coincide con " .. key) or "sin coincidencia", allowed and "SE ATACA" or "no se ataca")
            end
        end
    end
    local text = #lines > 0 and table.concat(lines, "\n") or "No hay bosses activos ahora mismo."
    if BOSSN.paragraph then pcall(function() BOSSN.paragraph:SetDesc(text) end) else Notify("Bosses", text) end
end

-- === ATAQUE / BOSSES ===
local function AttackTarget(target, hitbox)
    local char = GetCharacter()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end
    local bp = player:FindFirstChild("Backpack")
    local punch = char:FindFirstChild("Punch") or (bp and bp:FindFirstChild("Punch"))
    if punch and punch.Parent == bp then hum:EquipTool(punch) end
    local head = target:FindFirstChild("Head", true)
    local pos = head and head.Position or (hitbox.Position + Vector3.new(0, hitbox.Size.Y * 0.35, 0))
    local dest = pos + Vector3.new(0, 8, 0)
    if State.BossBehind then -- aparece detrás de la espalda del boss
        local root = target:FindFirstChild("HumanoidRootPart", true) or hitbox
        dest = pos - root.CFrame.LookVector * 6 + Vector3.new(0, 2, 0)
    end
    hrp.CFrame = CFrame.lookAt(dest, pos)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    local lh, rh = char:FindFirstChild("LeftHand"), char:FindFirstChild("RightHand")
    if lh and rh then
        pcall(function()
            firetouchinterest(hitbox, rh, 0); firetouchinterest(hitbox, rh, 1)
            firetouchinterest(hitbox, lh, 0); firetouchinterest(hitbox, lh, 1)
        end)
    end
    PunchBurst(State.PunchTurbo and 20 or 3)
    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
end

-- filtro de cofres (lo define la sección de Navidad): decide a qué cofres se puede ir
local CHESTFILTER = { fn = nil }
local ChestSeen = setmetatable({}, { __mode = "k" })

local function FindChest()
    for _, c in ipairs(CollectionService:GetTagged("BossEventChest")) do
        if c:IsDescendantOf(Workspace) and not ChestSeen[c] and (not CHESTFILTER.fn or CHESTFILTER.fn(c)) then
            local p = c:FindFirstChild("bossChestPrompt", true)
            local part = p and p.Parent or c:FindFirstChildWhichIsA("BasePart", true)
            if part and part:IsA("BasePart") then return c, p, part end
        end
    end
end

local function ClaimChest(boss, prompt, part)
    ChestSeen[boss] = true
    task.wait(0.3)
    local hrp = GetHRP()
    if hrp and part.Parent then
        pcall(function()
            local dest = OutsidePos(boss, hrp.Position) or (part.Position + Vector3.new(0, 3, 6))
            hrp.CFrame = CFrame.lookAt(dest, Vector3.new(part.Position.X, dest.Y, part.Position.Z))
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
    end
    task.wait(0.2)
    for _ = 1, 6 do
        if not State.AutoFarmBoss or not boss.Parent then break end
        local ok = false
        if prompt and prompt.Parent and type(fireproximityprompt) == "function" then ok = pcall(fireproximityprompt, prompt) end
        if not ok then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.1)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end
        task.wait(0.5)
    end
end

local function StartBossFarm()
    if State.AutoFarmBoss then return end
    State.AutoFarmBoss = true
    BOSSKEY.Watch()
    task.spawn(function()
        local cur, curKey, curPos, curXmas = nil, nil, nil, false -- boss que atacas (para detectar su muerte)
        while State.Alive and State.AutoFarmBoss do
            BOSSKEY.idle = false
            pcall(function()
                if cur and (not cur.Parent or (GetBossHealth(cur) or 1) <= 0) then
                    local info = { key = curKey, pos = curPos, xmas = curXmas }
                    cur = nil
                    if BOSSKEY.onKill then pcall(BOSSKEY.onKill, info) end -- p. ej. reclamar su cofre
                end
                local chest, prompt, part = FindChest()
                if chest and part then ClaimChest(chest, prompt, part); return end
                local hrp = GetHRP()
                local best, bestD = nil, math.huge
                for _, b in ipairs(GetBossList()) do
                    local hp = GetBossHealth(b)
                    if hp == nil or hp > 0 then
                        local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
                        local d = (hrp and base) and (hrp.Position - base.Position).Magnitude or 0
                        if d < bestD then best = b; bestD = d end
                    end
                end
                if not best then
                    BOSSKEY.idle = true -- esperando que aparezca: revisa 4 veces por segundo, no 50
                    local now = os.clock()
                    if not State.ChristmasMode and now - BOSSKEY.lastWarn > 20 then
                        BOSSKEY.lastWarn = now
                        Notify("Bosses", "No hay bosses activos que coincidan con tu selección. Usa «Detectar bosses del servidor».")
                    end
                    return
                end
                cur, curKey = best, BOSSKEY.KeyOf(best)
                curXmas = (curKey ~= nil and BOSSKEY.xmasKeys[curKey]) or CollectionService:HasTag(best, "ChristmasBoss")
                curPos = PosOf(best) or curPos
                if curKey and curPos then BOSSKEY.seen[curKey] = { pos = curPos, t = os.clock() } end
                local hb = best:FindFirstChild("BossDamageHitbox", true)
                if not (hb and hb:IsA("BasePart")) then hb = MakeHitbox(best) end
                if hb then
                    AttackTarget(best, hb)
                else
                    local pos = PosOf(best) -- su hitbox aún no cargó: ve hacia el boss sin esperar
                    if pos and hrp then hrp.CFrame = CFrame.new(pos + Vector3.new(0, 10, 0)) end
                end
            end)
            local t, waited = BOSSKEY.idle and 0.25 or 0.02, 0
            while waited < t and not BOSSKEY.wake do -- un boss nuevo interrumpe la espera al instante
                task.wait(0.02)
                waited = waited + 0.02
            end
            BOSSKEY.wake = false
        end
        BOSSKEY.Unwatch()
    end)
end

-- === REBIRTH ===
local REBIRTH_PACK_PETS = PETS.packNames -- (editable en PETS.packNames)

local function DoRebirthLoop(flagKey, usePacks, fast)
    task.spawn(function()
        local paused, mult = false, 1 -- mult: si el servidor pide más fuerza que la fórmula, se aprende aquí
        while State.Alive and State[flagKey] do
            local _, curReb = GetStats()
            if State.RebirthTargetEnabled and State.RebirthTargetValue > 0 and curReb >= State.RebirthTargetValue then
                State[flagKey] = false
                Notify("Rebirth", "Meta alcanzada: " .. FormatNum(curReb))
                break
            end
            -- 1) mascotas de renas + de reps (+ aura si está activo)
            if usePacks or State.RebirthBoost then
                pcall(EquipRebirthBoost, State.RebirthBoost)
            end
            -- 2) la herramienta de ejercicio tiene que estar equipada para que las reps suban la fuerza
            pcall(EquipWeightOnce)
            -- 3) farmear reps hasta la fuerza necesaria (pausa solo con ping >= 5000, vuelve con <= 500)
            local need = GetRequiredStrength(curReb) * mult
            local batch = fast and 250 or 80
            local f, nextAdj, nextEquip = 1, 0, os.clock() + 3
            local lastStr, lastMove = GetStats(), os.clock()
            while State.Alive and State[flagKey] do
                local str = GetStats()
                if str >= need then break end
                local now = os.clock()
                local ping = Perf.Ping or 0
                if not paused and ping >= 5000 then
                    paused = true
                    Notify("Rebirth", "Ping de " .. math.floor(ping) .. " ms: pausado hasta que baje a 500 ms.")
                elseif paused and ping <= 500 then
                    paused = false
                    Notify("Rebirth", "Ping normalizado: continúo.")
                end
                if paused then
                    task.wait(0.5)
                else
                    if now >= nextAdj then -- auto-ajuste: sube mientras la conexión aguanta, baja si lagea
                        nextAdj = now + 0.5
                        if ping < 150 then f = math.min(1, f * 1.15 + 0.02)
                        elseif ping > 350 then f = math.max(0.05, f * 0.7) end
                    end
                    if now >= nextEquip then
                        nextEquip = now + 3
                        pcall(EquipWeightOnce)
                    end
                    if str > lastStr then
                        lastStr, lastMove = str, now
                    elseif now - lastMove > 8 then -- las reps no suben la fuerza
                        lastMove = now
                        Notify("Rebirth", "Las reps no están subiendo tu fuerza. ¿Tienes la pesa equipada?")
                        pcall(EquipWeightOnce)
                    end
                    FireRep(math.max(1, math.floor(batch * f)))
                    task.wait() -- un lote por fotograma
                end
            end
            if not (State.Alive and State[flagKey]) then break end
            -- 4) renacer
            local _, before = GetStats()
            local rEvents = RS:FindFirstChild("rEvents")
            local rr = rEvents and rEvents:FindFirstChild("rebirthRemote")
            if not rr then
                Notify("Rebirth", "No encuentro rebirthRemote en este servidor.")
                State[flagKey] = false
                break
            end
            local attempts, success = 0, false
            repeat
                pcall(function() rr:InvokeServer("rebirthRequest") end)
                task.wait(fast and 0.08 or 0.25)
                attempts = attempts + 1
                success = select(2, GetStats()) > before
            until success or not State[flagKey] or attempts > 25
            if success then
                mult = math.max(1, mult * 0.9)
                if State.ReequipWeightAfterRebirth then
                    task.wait(0.15)
                    pcall(EquipWeightOnce)
                end
                task.wait(fast and 0.05 or 0.5)
            elseif State[flagKey] then
                mult = math.min(50, mult * 1.3)
                Notify("Rebirth", "El servidor no aceptó el renacimiento: farmeo más fuerza y reintento.")
            end
        end
    end)
end

-- === CONTADOR DE RENAS ===
local RebirthCounter = { Start = nil, Last = nil, Reb = nil, First = nil }
local function UpdateRebirthCounter()
    local _, reb = GetStats()
    if RebirthCounter.Reb == nil then
        RebirthCounter.Reb = reb
        RebirthCounter.First = reb
        RebirthCounter.Start = tick()
        RebirthCounter.Last = tick()
    elseif reb > RebirthCounter.Reb then
        RebirthCounter.Reb = reb
        RebirthCounter.Last = tick()
    end
end
-- >>> FIN PARTE 4 (sigue la Parte 5) <<<
-- >>> PARTE 5/9 <<<
-- === JUGADORES / KILL ===
-- Se pega al objetivo y golpea en cada fotograma; la amistad se consulta una
-- sola vez por jugador (antes se llamaba a IsFriendsWith en cada vuelta).
local friendCache = {}
local function IsFriend(plr)
    local c = friendCache[plr.UserId]
    if c == nil then
        friendCache[plr.UserId] = "pending"
        task.spawn(function()
            local ok, res = pcall(function() return player:IsFriendsWith(plr.UserId) end)
            friendCache[plr.UserId] = (ok and res) and true or false
        end)
        return true -- mientras se consulta se trata como amigo (no se ataca por error)
    end
    return c == true or c == "pending"
end

local function IsWhitelisted(plr)
    if State.AutoWhitelistFriends and IsFriend(plr) then return true end
    return State.AutoKillWhitelist[plr.UserId] == true
end

local function KillPunch()
    PunchBurst(State.KillTurbo and 30 or 4)
end

local function KillRoot(plr)
    local ch = plr.Character
    local h = ch and ch:FindFirstChildOfClass("Humanoid")
    local r = ch and ch:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return r end
end

-- Target Kill: se queda pegado al objetivo HASTA MATARLO. Si aún no carga o reaparece, espera
-- (no se desvía a otros jugadores). Al matarlo avisa y, con "Detener al matar", se apaga solo.
local KILL = { toggle = nil, seen = false }

function KILL.Finish()
    State.KillTargetEnabled = false
    KILL.seen = false
    if KILL.toggle then pcall(function() KILL.toggle:Set(false) end) end
end

local function PickKillTarget()
    if State.KillTargetEnabled and State.KillTarget then
        local p = Players:FindFirstChild(State.KillTarget)
        if not p then
            Notify("Target Kill", State.KillTarget .. " salió del servidor.")
            KILL.Finish()
        else
            local ch = p.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.Health > 0 then
                KILL.seen = true
                return root
            end
            if KILL.seen and (not hum or hum.Health <= 0) then
                KILL.seen = false
                Notify("Target Kill", "Eliminaste a " .. p.Name .. ".")
                if State.KillStopOnKill then KILL.Finish() end
            end
            if State.KillTargetEnabled and not State.AutoKill then return nil end -- espera a que reaparezca
        end
    end
    if State.AutoKill then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and not IsWhitelisted(plr) then
                local r = KillRoot(plr)
                if r then return r end
            end
        end
    end
end

local killConn = nil
local function StartAutoKill()
    if killConn then return end
    local frame = 0
    killConn = Track(RunService.Heartbeat:Connect(function()
        if not State.Alive or not (State.AutoKill or State.KillTargetEnabled) then
            if killConn then killConn:Disconnect(); killConn = nil end
            return
        end
        local char = player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local myHum = GetHum()
        if not hrp or not myHum or myHum.Health <= 0 then return end
        local troot = PickKillTarget()
        if not troot then return end
        hrp.CFrame = troot.CFrame * CFrame.new(0, 0, 2)
        hrp.AssemblyLinearVelocity = Vector3.zero
        KillPunch()
        frame = frame + 1
        if State.KillTurbo and frame % 30 == 1 then FP.SetPunchTime(true) end
        if State.KillTurbo or frame % 3 == 0 then -- en turbo se activa en cada fotograma
            local punch = char:FindFirstChild("Punch")
            if punch then pcall(function() punch:Activate() end) end
        end
    end))
end

-- === EVENTO DE NAVIDAD (por tags de CollectionService) ===
-- Datos reales del juego: cada punto del evento tiene su tag, así que ya no se
-- busca por nombre ni se recorre el mapa. Solo se leen listas pequeñas:
--   ChristmasQuestSpot (27) · ChristmasBossChestSpot (5)  (los cofres de la CASA navideña ya NO se visitan)
--   AdventCalendarPrompt (2) · ChristmasBoss (5 bosses, ya entran en GetBossList)
local XMAS = {
    bosses = { "Cookie Crusher", "Frostfang Yeti", "Peppermint Commander", "Krampus Warlord", "North Star Titan" },
    cats = {
        quest  = { on = false, tags = { "ChristmasQuestSpot" } },
        chests = { on = false, owned = true, tags = { "ChristmasBossChestSpot" } },
        advent = { on = false, tags = { "AdventCalendarPrompt" } },
    },
    visited = setmetatable({}, { __mode = "k" }), cooldown = 20,
    prevSel = nil, ownsFarm = false, gen = 0, running = false, sel = {}, toggles = {}, wantBoss = false,
    ownerCache = setmetatable({}, { __mode = "k" }),
}

-- ¿A qué boss pertenece un cofre? 1) por el nombre del propio cofre o de sus padres;
-- 2) si no, por cercanía (<150 studs) a un punto con nombre de boss (spawn, cartel o el boss).
-- Si no se puede saber, devuelve nil y a ese cofre NO se va.
function XMAS.Norm(str)
    return string.lower((tostring(str):gsub("[%s_%-]", "")))
end

function XMAS.NameMatch(inst)
    local cur = inst
    while cur and cur ~= Workspace do
        local nm = XMAS.Norm(cur.Name)
        for _, b in ipairs(XMAS.bosses) do
            if string.find(nm, XMAS.Norm(b), 1, true) then return b end
        end
        cur = cur.Parent
    end
    return nil
end

function XMAS.OwnerOf(inst)
    local cached = XMAS.ownerCache[inst]
    if cached and (cached[1] or os.clock() - cached[2] < 10) then return cached[1] end
    local owner = XMAS.NameMatch(inst)
    if not owner then
        local pos = PosOf(inst)
        if pos then
            local bestD = 150
            for _, tag in ipairs({ "ChristmasBossSpawn", "ChristmasBossSign", "ChristmasBoss" }) do
                for _, a in ipairs(CollectionService:GetTagged(tag)) do
                    local nm = XMAS.NameMatch(a)
                    local ap = nm and PosOf(a)
                    if ap and (ap - pos).Magnitude < bestD then
                        bestD = (ap - pos).Magnitude
                        owner = nm
                    end
                end
            end
        end
    end
    if not owner then -- por dónde estaba un boss navideño que atacaste (no depende de nombres)
        local pos = PosOf(inst)
        local bestS = 150
        for _, b in ipairs(XMAS.bosses) do
            local rec = BOSSKEY.seen[b]
            if pos and rec and os.clock() - rec.t < 900 and (rec.pos - pos).Magnitude < bestS then
                bestS = (rec.pos - pos).Magnitude
                owner = b
            end
        end
    end
    XMAS.ownerCache[inst] = { owner, os.clock() }
    return owner
end

-- Cofres de la CASA navideña: NUNCA se visitan ni te teletransportas a ellos.
-- Se detectan por su tag (ChristmasHouseChestSpot) en el objeto o en sus padres, o por estar
-- a menos de 35 studs de uno de esos puntos y más cerca de él que de un cofre de boss.
function XMAS.NearestTagDist(tag, pos)
    local best = math.huge
    for _, o in ipairs(CollectionService:GetTagged(tag)) do
        local p = PosOf(o)
        if p then
            local d = (p - pos).Magnitude
            if d < best then best = d end
        end
    end
    return best
end

function XMAS.IsHouse(inst)
    if not inst then return false end
    local cur = inst
    while cur and cur ~= Workspace do
        if CollectionService:HasTag(cur, "ChristmasHouseChestSpot") then return true end
        cur = cur.Parent
    end
    local pos = PosOf(inst)
    if not pos and inst:IsA("ProximityPrompt") and inst.Parent then
        local pp = inst.Parent
        pos = (pp:IsA("BasePart") and pp.Position) or (pp:IsA("Attachment") and pp.WorldPosition) or nil
    end
    if not pos then return false end
    local dh = XMAS.NearestTagDist("ChristmasHouseChestSpot", pos)
    if dh > 35 then return false end
    return dh < XMAS.NearestTagDist("ChristmasBossChestSpot", pos)
end

-- Cofre del boss que ACABAS de matar: el punto "ChristmasBossChestSpot" más cercano a donde murió.
-- No depende de nombres. Los cofres de la CASA navideña nunca se tocan.
function XMAS.NearestChestSpot(pos, maxDist)
    local best, bestD = nil, maxDist
    for _, o in ipairs(CollectionService:GetTagged("ChristmasBossChestSpot")) do
        if o:IsDescendantOf(Workspace) then
            local p = PosOf(o)
            if p and (p - pos).Magnitude < bestD then best, bestD = o, (p - pos).Magnitude end
        end
    end
    return best
end

-- Prompt de interacción del cofre: en el propio punto o en piezas a menos de 40 studs
function XMAS.PromptNear(spot)
    local sp = PosOf(spot)
    if not sp then return nil end
    local found = spot:FindFirstChildWhichIsA("ProximityPrompt", true)
    if found and found.Enabled and not XMAS.IsHouse(found) then return found end
    local best, bestD = nil, 40
    local ok, parts = pcall(function() return Workspace:GetPartBoundsInRadius(sp, 40) end)
    if ok and parts then
        for _, part in ipairs(parts) do
            local pr = part:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr and pr.Enabled and not XMAS.IsHouse(pr) then
                local d = (part.Position - sp).Magnitude
                if d < bestD then best, bestD = pr, d end
            end
        end
    end
    return best
end

-- Va al cofre y lo activa: cerca del prompt, sin tiempo de espera ni línea de visión (valores locales)
function XMAS.UsePrompt(spot, prompt)
    if XMAS.IsHouse(prompt) or XMAS.IsHouse(spot) then return false end -- nunca a la casa navideña
    local hrp = GetHRP()
    local part = prompt.Parent
    local ppos = (part and part:IsA("BasePart") and part.Position)
        or (part and part:IsA("Attachment") and part.WorldPosition) or PosOf(spot)
    if hrp and ppos then
        local dir = Vector3.new(hrp.Position.X - ppos.X, 0, hrp.Position.Z - ppos.Z)
        dir = dir.Magnitude > 0.5 and dir.Unit or Vector3.new(0, 0, 1)
        local dest = ppos + dir * 4 + Vector3.new(0, 3, 0)
        hrp.CFrame = CFrame.lookAt(dest, Vector3.new(ppos.X, dest.Y, ppos.Z))
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
    task.wait(0.25)
    pcall(function()
        prompt.HoldDuration = 0
        prompt.RequiresLineOfSight = false
        prompt.MaxActivationDistance = math.max(prompt.MaxActivationDistance, 25)
    end)
    if type(fireproximityprompt) == "function" then
        pcall(fireproximityprompt, prompt)
    else
        pcall(function() prompt:InputHoldBegin(); task.wait(0.1); prompt:InputHoldEnd() end)
    end
end

-- Al morir un boss navideño que tú atacaste: busca entre los 5 cofres de boss el que tenga su
-- interacción activa y esté más cerca de donde murió, y lo reclama. Los cofres de la CASA nunca.
function XMAS.ClaimAfterKill(info)
    if not info or not info.xmas or XMAS.claiming then return end
    XMAS.claiming = true
    local pos = info.pos
    local deadline, fired = os.clock() + 12, 0
    while os.clock() < deadline and State.Alive and fired < 3 do
        local best, bestPrompt, bestD = nil, nil, math.huge
        for _, spot in ipairs(CollectionService:GetTagged("ChristmasBossChestSpot")) do
            if spot:IsDescendantOf(Workspace) and not XMAS.IsHouse(spot) then
                local sp = PosOf(spot)
                local pr = sp and XMAS.PromptNear(spot)
                if pr then
                    local d = pos and (sp - pos).Magnitude or 0
                    if d < bestD then best, bestPrompt, bestD = spot, pr, d end
                end
            end
        end
        if best then
            XMAS.UsePrompt(best, bestPrompt)
            fired = fired + 1
            task.wait(0.8)
        else
            -- aún no aparece su interacción: acércate al cofre más cercano y espera
            local near = pos and XMAS.NearestChestSpot(pos, math.huge)
            local hrp, sp = GetHRP(), near and PosOf(near)
            if hrp and sp then
                local dest = OutsidePos(near, hrp.Position) or (sp + Vector3.new(0, 4, 0))
                hrp.CFrame = CFrame.lookAt(dest, Vector3.new(sp.X, dest.Y, sp.Z))
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
            task.wait(0.6)
        end
    end
    XMAS.claiming = false
    if fired > 0 then Notify("Navidad", "Cofre del boss: interacción enviada (" .. fired .. ").") end
end

function XMAS.Count()
    local n = 0
    for _, b in ipairs(XMAS.bosses) do
        if XMAS.sel[b] then n = n + 1 end
    end
    return n
end

-- solo los cofres de los bosses que elegiste (puedes elegir varios)
function XMAS.IsAllowedChest(inst)
    if XMAS.Count() == 0 then return false end
    local owner = XMAS.OwnerOf(inst)
    return owner ~= nil and XMAS.sel[owner] == true
end

function XMAS.Candidates()
    local list = {}
    for _, cat in pairs(XMAS.cats) do
        if cat.on then
            for _, tag in ipairs(cat.tags) do
                for _, o in ipairs(CollectionService:GetTagged(tag)) do
                    if o:IsDescendantOf(Workspace) and not XMAS.IsHouse(o) and (not cat.owned or XMAS.IsAllowedChest(o)) then
                        list[#list + 1] = o
                    end
                end
            end
        end
    end
    return list
end

function XMAS.Step()
    local hrp = GetHRP()
    if not hrp then return end
    local now = os.clock()
    local best, bestPos, bestD = nil, nil, math.huge
    for _, o in ipairs(XMAS.Candidates()) do
        if (XMAS.visited[o] or 0) <= now then
            local pos = PosOf(o)
            if pos then
                local d = (hrp.Position - pos).Magnitude
                if d < bestD then best, bestPos, bestD = o, pos, d end
            end
        end
    end
    if not best then return end
    local dest = OutsidePos(best, hrp.Position) or (bestPos + Vector3.new(0, 4, 0))
    hrp.CFrame = CFrame.lookAt(dest, Vector3.new(bestPos.X, dest.Y, bestPos.Z))
    hrp.AssemblyLinearVelocity = Vector3.zero
    task.wait(0.15)
    local model = best:FindFirstAncestorOfClass("Model")
    local prompt = best:FindFirstChildWhichIsA("ProximityPrompt", true)
        or (model and model:FindFirstChildWhichIsA("ProximityPrompt", true))
    if prompt and type(fireproximityprompt) == "function" then pcall(fireproximityprompt, prompt) end
    local click = best:FindFirstChildWhichIsA("ClickDetector", true)
        or (model and model:FindFirstChildWhichIsA("ClickDetector", true))
    if click and type(fireclickdetector) == "function" then pcall(fireclickdetector, click) end
    XMAS.visited[best] = now + XMAS.cooldown
end

function XMAS.Refresh()
    local any = false
    for _, c in pairs(XMAS.cats) do
        if c.on then any = true end
    end
    State.AutoChristmasSpots = any
    if not any then
        XMAS.gen = XMAS.gen + 1
        XMAS.running = false
        return
    end
    if XMAS.running then return end
    XMAS.running = true
    local gen = XMAS.gen
    task.spawn(function()
        while State.Alive and gen == XMAS.gen and State.AutoChristmasSpots do
            pcall(XMAS.Step)
            task.wait(0.4)
        end
        if gen == XMAS.gen then XMAS.running = false end
    end)
end

function XMAS.SetCat(name, on)
    XMAS.cats[name].on = on and true or false
    XMAS.Refresh()
end

function XMAS.StopSpots()
    for _, c in pairs(XMAS.cats) do c.on = false end
    XMAS.Refresh()
end

-- Boss: usa el Auto Farm de bosses con SOLO los 5 bosses navideños
-- (La vigilancia de apariciones la hace BOSSKEY.Watch mientras el farm de bosses está encendido.)
function XMAS.Arm() end
function XMAS.Disarm() end

-- Aplica el boss elegido ("Todos" o uno solo). Los bosses de playa quedan apagados,
-- así que NO te teletransporta a ningún otro boss que no hayas elegido.
function XMAS.ApplyTarget()
    for k in pairs(State.BossSelection) do State.BossSelection[k] = false end
    for _, n in ipairs(XMAS.bosses) do
        State.BossSelection[n] = XMAS.sel[n] == true
    end
    State.ChristmasAll = (XMAS.Count() == #XMAS.bosses)
end

-- Elegir / quitar los 5 a la vez (y reflejarlo en los interruptores)
function XMAS.SetAll(on)
    for _, n in ipairs(XMAS.bosses) do
        XMAS.sel[n] = on
        local t = XMAS.toggles[n]
        if t then pcall(function() t:Set(on) end) end
    end
    if XMAS.prevSel then
        XMAS.ApplyTarget()
    elseif XMAS.wantBoss and on then
        XMAS.StartBoss()
    end
end

function XMAS.StartBoss()
    XMAS.wantBoss = true
    if XMAS.prevSel then return end
    if XMAS.Count() == 0 then
        Notify("Navidad", "Elige primero al menos un boss de la lista «Elegir: …».")
        return
    end
    XMAS.prevSel = {}
    for k, v in pairs(State.BossSelection) do XMAS.prevSel[k] = v end
    State.ChristmasMode = true
    XMAS.ApplyTarget()
    XMAS.ownsFarm = not State.AutoFarmBoss
    State.AutoChristmasBoss = true
    StartBossFarm()
    XMAS.Arm()
    if #GetBossList() == 0 then
        Notify("Navidad", "Armado: cuando aparezca el boss elegido te teletransporto a atacarlo.")
    end
end

function XMAS.StopBoss()
    XMAS.wantBoss = false
    XMAS.Disarm()
    State.ChristmasMode, State.ChristmasAll = false, false
    State.AutoChristmasBoss = false
    if XMAS.prevSel then
        for k, v in pairs(XMAS.prevSel) do State.BossSelection[k] = v end
        XMAS.prevSel = nil
    end
    if XMAS.ownsFarm then State.AutoFarmBoss = false end
    XMAS.ownsFarm = false
end

function XMAS.StopAll()
    XMAS.StopSpots()
    XMAS.StopBoss()
end

-- Filtro del Auto Farm de bosses: en modo Navidad solo va al cofre del boss elegido;
-- en el farm normal NO te manda a cofres de bosses navideños.
CHESTFILTER.fn = function(chest)
    if XMAS.IsHouse(chest) then return false end -- nunca a los cofres de la casa navideña
    local owner = XMAS.OwnerOf(chest)
    if XMAS.prevSel then return owner ~= nil and XMAS.sel[owner] == true end
    if owner == nil then return true end
    return State.BossSelection[owner] == true -- cofre de un boss navideño: solo si lo elegiste
end
BOSSKEY.onKill = XMAS.ClaimAfterKill -- al matar un boss navideño elegido, va a su cofre

-- === BARRAS DE VIDA (K ... Dc) ===
-- Usa FormatNum (el string.format("%d") revienta con vidas enormes),
-- se actualiza 10 veces/seg y se recrea al reaparecer.
local healthGui = Instance.new("ScreenGui")
healthGui.Name = "JeanHealthBars"
healthGui.ResetOnSpawn = false
healthGui.Parent = player:WaitForChild("PlayerGui")

local HP = { bars = {}, boss = {}, acc = 0 }

local function HPDestroy(tbl, key)
    local d = tbl[key]
    if d and d.gui then pcall(function() d.gui:Destroy() end) end
    tbl[key] = nil
end

local function HPClear(tbl)
    for k in pairs(tbl) do HPDestroy(tbl, k) end
end

local function HPMake(adornee, width, offsetY)
    local gui = Instance.new("BillboardGui")
    gui.Name = "HPBar"
    gui.Adornee = adornee
    gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(width or 150, 18)
    gui.StudsOffset = Vector3.new(0, offsetY or 2.6, 0)
    gui.MaxDistance = 500
    gui.Parent = healthGui

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    bg.BorderSizePixel = 0
    bg.Parent = gui

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
    fill.BorderSizePixel = 0
    fill.Parent = bg

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.4
    label.TextSize = 11
    label.Font = Enum.Font.GothamBold
    label.Text = ""
    label.Parent = bg

    return { gui = gui, fill = fill, label = label, max = 0 }
end

-- Lee vida actual y máxima: primero stats.Health (como los bosses), si no, Humanoid
local function ReadHP(model)
    local stats = model:FindFirstChild("stats")
    local hv = stats and stats:FindFirstChild("Health")
    if hv and hv:IsA("ValueBase") and type(hv.Value) == "number" then
        local mv = stats:FindFirstChild("MaxHealth")
        return hv.Value, (mv and type(mv.Value) == "number") and mv.Value or nil
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health, hum.MaxHealth end
end

local function HPSet(d, name, cur, max)
    cur = cur or 0
    if max and (max ~= max or max == math.huge) then max = nil end
    d.max = max or math.max(d.max or 0, cur)
    local ratio = d.max > 0 and math.clamp(cur / d.max, 0, 1) or 0
    d.fill.Size = UDim2.fromScale(ratio, 1)
    d.fill.BackgroundColor3 = Color3.fromRGB(255 * (1 - ratio), 200 * ratio, 0)
    d.label.Text = FormatNum(cur) .. " / " .. FormatNum(d.max) -- solo la vida, sin nombre
    d.gui.Enabled = cur > 0
end

local function HPSync()
    -- Jugadores
    local live = {}
    if State.ShowHealth then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player or State.ShowOwnHP then
                local char = plr.Character
                local head = char and char:FindFirstChild("Head")
                if head then
                    live[plr] = true
                    local d = HP.bars[plr]
                    if not d or not d.gui.Parent or d.gui.Adornee ~= head then
                        HPDestroy(HP.bars, plr)
                        d = HPMake(head, 150, 2.6)
                        HP.bars[plr] = d
                    end
                    local cur, max = ReadHP(char)
                    HPSet(d, plr.Name, cur, max)
                end
            end
        end
    end
    for plr in pairs(HP.bars) do
        if not live[plr] then HPDestroy(HP.bars, plr) end
    end

    -- Bosses
    local liveB = {}
    if State.ShowBossHP then
        for _, b in ipairs(GetBossList()) do
            local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
            if base then
                liveB[b] = true
                local d = HP.boss[b]
                if not d or not d.gui.Parent or d.gui.Adornee ~= base then
                    HPDestroy(HP.boss, b)
                    d = HPMake(base, 210, 8)
                    HP.boss[b] = d
                end
                local cur, max = ReadHP(b)
                HPSet(d, b.Name, cur, max)
            end
        end
    end
    for b in pairs(HP.boss) do
        if not liveB[b] then HPDestroy(HP.boss, b) end
    end
end

Track(RunService.Heartbeat:Connect(function(dt)
    HP.acc = HP.acc + dt
    if HP.acc < 0.1 then return end
    HP.acc = 0
    if State.ShowHealth or State.ShowBossHP or next(HP.bars) or next(HP.boss) then
        pcall(HPSync)
    end
end))
-- >>> FIN PARTE 5 (sigue la Parte 6) <<<
-- >>> PARTE 6/9 <<<
-- === FUNCIONES EXTRA ===
local function FindPlayerByName(text)
    text = string.lower(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if string.lower(p.Name) == text or string.lower(p.DisplayName) == text then return p end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if string.find(string.lower(p.Name), text, 1, true) or string.find(string.lower(p.DisplayName), text, 1, true) then
            return p
        end
    end
end

local function WhitelistPlayer(text, add)
    local plr = FindPlayerByName(text)
    if not plr or plr == player then return Notify("Whitelist", "Jugador no encontrado.") end
    State.AutoKillWhitelist[plr.UserId] = add and true or nil
    Notify("Whitelist", plr.Name .. (add and " agregado." or " quitado."))
end

local function StopBossFarm() State.AutoFarmBoss = false end

local function RebirthReport()
    local _, reb = GetStats()
    local C = RebirthCounter
    if not C.Start then return Notify("Renas", "Aún sin datos.") end
    local gained = reb - (C.First or reb)
    local hours = math.max((tick() - C.Start) / 3600, 1 / 3600)
    Notify("Renas", string.format("Total: %s | Ganadas: %s | %s/hora | Ping: %s ms | FPS: %d",
        FormatNum(reb), FormatNum(gained), FormatNum(gained / hours), tostring(math.floor(Perf.Ping or 0)), Perf.Fps))
end

-- === CALCULADORA (fuerza / durabilidad / renacimientos) ===
-- Cantidades REALES: valor actual completo (con separadores de miles) y lo ganado desde que
-- empezó la medición, sumando cada subida exacta del valor (evento Changed, no por muestreo).
-- Al renacer, fuerza y durabilidad bajan: esa caída no se resta. Proyecta por hora/día/semana/mes.
local CALC = {
    t0 = nil, cur = {}, gain = { str = 0, dur = 0, reb = 0 }, hooked = {}, paragraph = nil, lastUi = 0,
    stats = { { "str", "Fuerza", "Strength" }, { "dur", "Durabilidad", "Durability" }, { "reb", "Renacimientos", "Rebirths" } },
    periods = { { "Hora", 3600 }, { "Día", 86400 }, { "Semana", 604800 }, { "Mes", 2592000 } },
}

-- 1634292689097929 -> "1,634,292,689,097,929"
function CALC.Full(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "inf" end
    local digits = string.format("%.0f", math.abs(n))
    local out = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    out = out:gsub("^,", "")
    return (n < 0 and "-" or "") .. out
end

function CALC.Fmt(v) -- cifras pequeñas con decimal, grandes abreviadas
    if v >= 1000 then return FormatNum(v) end
    local str = string.format("%.1f", v)
    if str:sub(-2) == ".0" then str = str:sub(1, -3) end
    return str
end

function CALC.Time(sec)
    sec = math.floor(sec)
    return string.format("%dh %02dm %02ds", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

-- Busca el valor por nombre en leaderstats y en el jugador
function CALC.Find(name)
    local holders = { player:FindFirstChild("leaderstats"), player }
    for _, h in ipairs(holders) do
        local v = h and h:FindFirstChild(name)
        if v and v:IsA("ValueBase") then return v end
    end
    local low = string.lower(name)
    for _, h in ipairs(holders) do
        if h then
            for _, c in ipairs(h:GetChildren()) do
                if c:IsA("ValueBase") and string.find(string.lower(c.Name), low, 1, true) then return c end
            end
        end
    end
    return nil
end

-- Engancha el valor: cada subida se suma exacta (sin perder lo ganado justo antes de un renacer)
function CALC.Hook(key, obj)
    if CALC.hooked[key] == obj then return end
    CALC.hooked[key] = obj
    CALC.cur[key] = ToNum(obj.Value)
    Track(obj:GetPropertyChangedSignal("Value"):Connect(function()
        local v = ToNum(obj.Value)
        local last = CALC.cur[key]
        if last and v > last and CALC.t0 then CALC.gain[key] = CALC.gain[key] + (v - last) end
        CALC.cur[key] = v
    end))
end

local function CalcUpdate()
    if not CALC.t0 then CALC.t0 = tick() end
    for _, st in ipairs(CALC.stats) do
        local obj = CALC.hooked[st[1]]
        if not obj or not obj.Parent then
            local o = CALC.Find(st[3])
            if o then CALC.Hook(st[1], o) end
            obj = CALC.hooked[st[1]]
        end
        if obj then CALC.cur[st[1]] = ToNum(obj.Value) end
    end
end

local function CalcReset()
    CALC.gain = { str = 0, dur = 0, reb = 0 }
    CALC.t0 = tick()
    CalcUpdate()
    Notify("Calculadora", "Medición reiniciada.")
end

local function CalcText()
    local elapsed = CALC.t0 and (tick() - CALC.t0) or 0
    local lines = { "Tiempo medido: " .. CALC.Time(elapsed) }
    for _, st in ipairs(CALC.stats) do
        local cur = CALC.cur[st[1]]
        if cur == nil then
            lines[#lines + 1] = st[2] .. ": no encontrada en este juego"
        else
            local gain = CALC.gain[st[1]]
            lines[#lines + 1] = string.format("%s: %s (%s)", st[2], CALC.Full(cur), FormatNum(cur))
            lines[#lines + 1] = string.format("  Ganado: %s (%s)", CALC.Full(gain), FormatNum(gain))
            if elapsed >= 10 then
                local rate = gain / elapsed
                local parts = {}
                for _, p in ipairs(CALC.periods) do parts[#parts + 1] = p[1] .. ": " .. CALC.Fmt(rate * p[2]) end
                lines[#lines + 1] = "  " .. table.concat(parts, " | ")
            else
                lines[#lines + 1] = "  Midiendo..."
            end
        end
    end
    return table.concat(lines, "\n")
end

local function CalcNotify()
    local elapsed = CALC.t0 and (tick() - CALC.t0) or 0
    if elapsed < 10 then return Notify("Calculadora", "Midiendo... espera unos segundos.") end
    for _, st in ipairs(CALC.stats) do
        local cur = CALC.cur[st[1]]
        if cur ~= nil then
            local gain = CALC.gain[st[1]]
            local rate = gain / elapsed
            local parts = {}
            for _, p in ipairs(CALC.periods) do parts[#parts + 1] = p[1] .. ": " .. CALC.Fmt(rate * p[2]) end
            Notify(st[2], "Actual: " .. FormatNum(cur) .. "\nGanado: " .. FormatNum(gain) .. "\n" .. table.concat(parts, "\n"))
        end
    end
end

-- Se llama cada segundo; refresca el panel de la interfaz cada 2 s
local function CalcTick()
    CalcUpdate()
    local now = tick()
    if CALC.paragraph and now - CALC.lastUi >= 0.9 then -- cada ~1 segundo
        CALC.lastUi = now
        local text = CalcText()
        pcall(function() CALC.paragraph:SetDesc(text) end)
    end
end

-- === EXTRAS: rendimiento, FPS boost, vuelo, tamaño, anti-ragdoll, escáner ===
local EX = {
    perf = { dts = {}, n = 0, peak = 0, pings = {}, lastUi = 0 },
    orig = {}, fog = nil, c0 = {}, paragraph = nil, scanParagraph = nil,
    shieldWords = { "strength", "durab", "agil" },
}
setmetatable(EX.orig, { __mode = "k" })
EX.shielded = setmetatable({}, { __mode = "k" })

---------------- Panel de rendimiento ----------------
function EX.PerfSample(dt)
    local P = EX.perf
    if dt <= 0 or dt > 1 then return end
    P.n = (P.n % 600) + 1
    P.dts[P.n] = dt
    local fps = 1 / dt
    if fps < 1000 and fps > P.peak then P.peak = fps end
end

-- devuelve fps promedio, fps "1% low" y pico
function EX.PerfStats()
    local P = EX.perf
    local count = #P.dts
    if count < 10 then return nil end
    local list, sum = {}, 0
    for i = 1, count do list[i] = P.dts[i]; sum = sum + P.dts[i] end
    table.sort(list, function(a, b) return a > b end)
    local k = math.max(1, math.floor(count * 0.01))
    local worst = 0
    for i = 1, k do worst = worst + list[i] end
    return count / sum, k / worst, P.peak
end

function EX.PingSample()
    local p = ReadPing()
    if not p then return end
    local t = EX.perf.pings
    t[#t + 1] = p
    if #t > 30 then table.remove(t, 1) end
end

function EX.PingStats()
    local t = EX.perf.pings
    if #t == 0 then return nil end
    local jitter = 0
    for i = 2, #t do jitter = jitter + math.abs(t[i] - t[i - 1]) end
    return t[#t], (#t > 1) and (jitter / (#t - 1)) or 0
end

function EX.PerfText()
    local lines = {}
    local avg, low, peak = EX.PerfStats()
    if avg then
        lines[#lines + 1] = string.format("FPS: %d | 1%% low: %d | Pico: %d",
            math.floor(avg + 0.5), math.floor(low + 0.5), math.floor(peak + 0.5))
    else
        lines[#lines + 1] = "FPS: midiendo..."
    end
    local ping, jit = EX.PingStats()
    lines[#lines + 1] = ping and string.format("Ping: %d ms | Jitter: %.1f ms", math.floor(ping + 0.5), jit) or "Ping: n/d"
    local rx, tx = 0, 0
    pcall(function() rx = Stats.DataReceiveKbps; tx = Stats.DataSendKbps end)
    lines[#lines + 1] = string.format("Red: bajada %.1f KB/s | subida %.1f KB/s", tonumber(rx) or 0, tonumber(tx) or 0)
    local mem, heap = 0, 0
    pcall(function() mem = Stats:GetTotalMemoryUsageMb() end)
    pcall(function() heap = collectgarbage("count") / 1024 end)
    lines[#lines + 1] = string.format("Memoria: %d MB | Heap Lua: %.1f MB", math.floor((tonumber(mem) or 0) + 0.5), tonumber(heap) or 0)
    return table.concat(lines, "\n")
end

function EX.PerfTick() -- cada segundo
    EX.PingSample()
    local now = tick()
    if EX.paragraph and now - EX.perf.lastUi >= 2 then
        EX.perf.lastUi = now
        local text = EX.PerfText()
        pcall(function() EX.paragraph:SetDesc(text) end)
    end
end

function EX.Purge()
    pcall(function() collectgarbage("collect") end)
    Notify("Memoria", "Recolector de basura ejecutado.")
end

function EX.SetFpsCap(n)
    if type(setfpscap) == "function" then
        pcall(setfpscap, n)
        Notify("FPS", n == 0 and "Sin límite de FPS." or ("Límite: " .. n .. " FPS."))
    else
        Notify("FPS", "Tu executor no soporta setfpscap.")
    end
end

---------------- Recursos, misiones y regalos (datos reales del juego) ----------------
local RES = { paragraph = nil, qparagraph = nil, lastUi = 0 }

local function RVal(container, name)
    local v = container and container:FindFirstChild(name)
    if v and v:IsA("ValueBase") then return ToNum(v.Value) end
end

function RES.Text()
    local ls = player:FindFirstChild("leaderstats")
    local gc = player:FindFirstChild("GymCurrencies")
    local lines = {}
    local function add(label, v, fmt)
        if v ~= nil then lines[#lines + 1] = label .. ": " .. (fmt and fmt(v) or FormatNum(v)) end
    end
    local function both(v) return CALC.Full(v) .. " (" .. FormatNum(v) .. ")" end
    add("Fuerza", RVal(ls, "Strength"), both)
    add("Durabilidad", RVal(player, "Durability"), both)
    add("Agilidad", RVal(player, "Agility"), both)
    add("Renacimientos", RVal(ls, "Rebirths"), both)
    add("Multiplicador de renas", RVal(player, "rebirthMultiplier"))
    add("Tokens de renacer", RVal(player, "RebirthTokens"))
    add("Kills", RVal(ls, "Kills"))
    add("Brawls", RVal(ls, "Brawls"))
    add("Gemas", RVal(player, "Gems"))
    add("Fragmentos Overcharged", RVal(player, "OverchargedShards"))
    add("Caramelos (Candy Corn)", RVal(player, "CandyCorn"))
    add("Copos de nieve", RVal(gc, "Snowflakes"))
    add("Bastones de caramelo", RVal(gc, "CandyCanes"))
    add("Fichas alien", RVal(gc, "AlienTokens"))
    add("Almas", RVal(player, "Souls"))
    add("Medallas", RVal(player, "Medals"))
    add("Tokens de intercambio", RVal(player, "TradeTokens"))
    add("Puntos de clan", RVal(player, "ClanPoints"))
    add("Karma bueno / malo", RVal(player, "goodKarma"), function(g)
        return FormatNum(g) .. " / " .. FormatNum(RVal(player, "evilKarma") or 0)
    end)
    local cap = RVal(player, "maxPetCapacity")
    if cap then lines[#lines + 1] = string.format("Mascotas: %d / %d", #GetAllPets(), cap) end
    local ap = player:FindFirstChild("equippedPowerUp")
    if ap and ap:IsA("ObjectValue") and ap.Value then lines[#lines + 1] = "Aura equipada: " .. ap.Value.Name end
    local bt = player:FindFirstChild("boostTimersFolder")
    if bt then
        for _, b in ipairs(bt:GetChildren()) do
            if b:IsA("ValueBase") then
                local sec = math.max(0, math.floor(ToNum(b.Value)))
                lines[#lines + 1] = string.format("Boost %s: %02d:%02d:%02d",
                    b.Name, math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
            end
        end
    end
    return #lines > 0 and table.concat(lines, "\n") or "Sin datos todavía."
end

function RES.QuestText()
    local q = player:FindFirstChild("Quests")
    if not q then return "Sin misiones." end
    local lines = {}
    for _, group in ipairs(q:GetChildren()) do
        lines[#lines + 1] = "== " .. group.Name .. " =="
        for _, quest in ipairs(group:GetChildren()) do
            local req = quest:FindFirstChild("requirements")
            local rv = req and req:GetChildren()[1]
            if rv and rv:IsA("ValueBase") then
                local goal = ToNum(rv.Value)
                local prog = rv:FindFirstChild("progress")
                local p = prog and ToNum(prog.Value) or 0
                lines[#lines + 1] = string.format("%s %s  %s/%s (%s)",
                    p >= goal and "[x]" or "[ ]", quest.Name, FormatNum(p), FormatNum(goal), rv.Name)
            end
        end
    end
    return #lines > 0 and table.concat(lines, "\n") or "Sin misiones."
end

function RES.Tick() -- se llama cada segundo; refresca los paneles cada 3 s
    local now = tick()
    if now - RES.lastUi < 3 then return end
    RES.lastUi = now
    if RES.paragraph then
        local t = RES.Text()
        pcall(function() RES.paragraph:SetDesc(t) end)
    end
    if RES.qparagraph then
        local t = RES.QuestText()
        pcall(function() RES.qparagraph:SetDesc(t) end)
    end
end

-- Regalos gratis: la GUI tiene gift1..gift8 (giftNumber 1-8) y el remote freeGiftClaimRemote.
-- El formato exacto del llamado no está confirmado.
local freeGiftThread = nil
local function StartFreeGifts()
    if freeGiftThread then return end
    freeGiftThread = task.spawn(function()
        while State.Alive and State.FreeGifts do
            local r = RS:FindFirstChild("rEvents")
            local rf = r and r:FindFirstChild("freeGiftClaimRemote")
            if rf then
                for i = 1, 8 do
                    if not State.FreeGifts then break end
                    pcall(function() rf:InvokeServer("claimGift", i) end)
                    task.wait(0.3)
                end
            end
            for _ = 1, 60 do -- reintenta cada 60 s
                if not (State.Alive and State.FreeGifts) then break end
                task.wait(1)
            end
        end
        freeGiftThread = nil
    end)
end


---------------- Stats exactas de otros jugadores ----------------
-- Lee los valores que el servidor replica de cada jugador (leaderstats y los valores del Player).
-- Lo que el juego no replica a otros clientes se muestra como "no visible".
local PST = { sel = nil, paragraph = nil, auto = true }

function PST.Names()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do t[#t + 1] = p.Name end
    table.sort(t, function(a, b) return string.lower(a) < string.lower(b) end)
    return #t > 0 and t or { "(sin jugadores)" }
end

function PST.Val(container, name)
    local v = container and container:FindFirstChild(name)
    if v and v:IsA("ValueBase") then return ToNum(v.Value) end
    return nil
end

function PST.Text(plr)
    if not plr or not plr.Parent then return "Elige un jugador (o el jugador salió del servidor)." end
    local ls = plr:FindFirstChild("leaderstats")
    local lines = { plr.DisplayName .. " (@" .. plr.Name .. ")" }
    local function add(label, v)
        if v == nil then
            lines[#lines + 1] = label .. ": no visible"
        else
            lines[#lines + 1] = string.format("%s: %s (%s)", label, CALC.Full(v), FormatNum(v))
        end
    end
    add("Fuerza", PST.Val(ls, "Strength"))
    add("Durabilidad", PST.Val(plr, "Durability"))
    add("Agilidad", PST.Val(plr, "Agility"))
    add("Renacimientos", PST.Val(ls, "Rebirths"))
    add("Kills", PST.Val(ls, "Kills"))
    add("Brawls", PST.Val(ls, "Brawls"))
    add("Gemas", PST.Val(plr, "Gems"))
    add("Multiplicador de renas", PST.Val(plr, "rebirthMultiplier"))
    add("Karma bueno", PST.Val(plr, "goodKarma"))
    add("Karma malo", PST.Val(plr, "evilKarma"))
    add("Medallas", PST.Val(plr, "Medals"))
    add("Puntos de clan", PST.Val(plr, "ClanPoints"))
    local pets = plr:FindFirstChild("petsFolder")
    if pets then
        local n = 0
        for _, sub in ipairs(pets:GetChildren()) do
            if sub:IsA("Folder") then n = n + #sub:GetChildren() else n = n + 1 end
        end
        local cap = PST.Val(plr, "maxPetCapacity")
        lines[#lines + 1] = "Mascotas: " .. n .. (cap and (" / " .. cap) or "")
    end
    local eq = plr:FindFirstChild("equippedPets")
    if eq then
        local counts, order = {}, {}
        for _, h in ipairs(eq:GetChildren()) do
            local nm = (h:IsA("ObjectValue") and h.Value and h.Value.Name) or h.Name
            if not counts[nm] then counts[nm] = 0; order[#order + 1] = nm end
            counts[nm] = counts[nm] + 1
        end
        if #order > 0 then
            local parts = {}
            for _, nm in ipairs(order) do parts[#parts + 1] = counts[nm] > 1 and (nm .. " x" .. counts[nm]) or nm end
            lines[#lines + 1] = "Equipadas: " .. table.concat(parts, ", ")
        end
    end
    local ap = plr:FindFirstChild("equippedPowerUp")
    if ap and ap:IsA("ObjectValue") and ap.Value then lines[#lines + 1] = "Aura: " .. ap.Value.Name end
    return table.concat(lines, "\n")
end

function PST.Show()
    local plr = PST.sel and Players:FindFirstChild(PST.sel)
    local text = PST.Text(plr)
    if PST.paragraph then pcall(function() PST.paragraph:SetDesc(text) end) end
    return text
end

function PST.Tick() -- cada segundo
    if PST.auto and PST.paragraph and PST.sel then PST.Show() end
end

function PST.Copy()
    local text = PST.Show()
    if type(setclipboard) == "function" then
        pcall(setclipboard, text)
        Notify("Jugadores", "Stats copiadas al portapapeles.")
    else
        Notify("Jugadores", "Tu executor no soporta copiar al portapapeles.")
    end
end
-- >>> FIN PARTE 6 (sigue la Parte 7) <<<
-- >>> PARTE 7/9 <<<
---------------- Destinos de teletransporte (Zero Degrees, portales, jugadores) ----------------
-- Todo se lee del mapa en el momento (no hay coordenadas fijas). Usa:
--   Workspace.ZeroDegreesGym (+ IceUpgrades) · Workspace.mapCrystalsFolder["Zero Degrees Crystal"]
--   tags "Portal" (3) y "JoinEvent" (4)
local DEST = { inst = {}, names = {}, sel = nil, plr = nil }

function DEST.Pos(inst)
    if not inst then return nil end
    local p = PosOf(inst)
    if p then return p end
    local bp = inst:FindFirstChildWhichIsA("BasePart", true) -- Folder u otros sin pivote
    return bp and bp.Position or nil
end

function DEST.Refresh()
    DEST.inst, DEST.names = {}, {}
    local function add(label, inst)
        if inst and DEST.Pos(inst) then
            DEST.inst[label] = inst
            DEST.names[#DEST.names + 1] = label
        end
    end
    -- Zero Degrees y sus puntos
    local zg = Workspace:FindFirstChild("ZeroDegreesGym")
    add("Zero Degrees Gym", zg)
    if zg then
        local ice = zg:FindFirstChild("IceUpgrades")
        add("Zero Degrees: mejoras de hielo", ice)
        add("Zero Degrees: vendedor", ice and ice:FindFirstChild("IceUpgrades_Shopkeeper_Group"))
        add("Zero Degrees: portal de regreso", zg:FindFirstChild("ZD_FrostReturnPortal"))
        local map = zg:FindFirstChild("Map")
        add("Zero Degrees: centro", map and map:FindFirstChild("CenterPiece"))
        add("Zero Degrees: gigante de hielo", map and map:FindFirstChild("FrostGiantInIce"))
    end
    -- un cristal por cada zona del mapa
    local mc = Workspace:FindFirstChild("mapCrystalsFolder")
    if mc then
        for _, c in ipairs(mc:GetChildren()) do add("Cristal: " .. c.Name, c) end
    end
    -- otros gimnasios (nivel superior del Workspace con "Gym" en el nombre)
    for _, c in ipairs(Workspace:GetChildren()) do
        if c ~= zg and (c:IsA("Model") or c:IsA("Folder")) and string.find(string.lower(c.Name), "gym", 1, true) then
            add("Gym: " .. c.Name, c)
        end
    end
    -- arenas de boss
    local ev = Workspace:FindFirstChild("Events")
    local arena = ev and ev:FindFirstChild("BossArena")
    if arena then
        for _, c in ipairs(arena:GetChildren()) do
            if c:IsA("Model") and string.find(string.lower(c.Name), "arena", 1, true) then
                add("Boss: " .. c.Name, c)
            end
        end
    end
    -- puntos con tag
    local TAGS = {
        { "Portal", "Portal" }, { "JoinEvent", "Evento" }, { "Egg", "Huevo" },
        { "PetEnchant", "Encantar mascotas" }, { "LimitedMountPodium", "Podio de monturas" },
        { "InteractRewards", "Recompensas" }, { "TradePlazaDuelTable", "Mesa de duelo" },
        { "ChristmasDuelPad", "Duelo navideño" }, { "BossArenaSpawn", "Spawn de arena" },
        { "FireworkDispenser", "Fuegos artificiales" },
    }
    for _, t in ipairs(TAGS) do
        local i = 0
        for _, o in ipairs(CollectionService:GetTagged(t[1])) do
            if o:IsDescendantOf(Workspace) then
                i = i + 1
                add(string.format("%s %d (%s)", t[2], i, o.Name), o)
            end
        end
    end
end

function DEST.Go(inst)
    local hrp = GetHRP()
    local pos = inst and DEST.Pos(inst)
    if not hrp or not pos then return Notify("Teleport", "Destino no disponible (puede no estar cargado aún).") end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 6, 0))
    hrp.AssemblyLinearVelocity = Vector3.zero
end

function DEST.OpenIceUpgrades()
    local zg = Workspace:FindFirstChild("ZeroDegreesGym")
    local booth = zg and zg:FindFirstChild("IceUpgrades")
    if not booth then return Notify("Zero Degrees", "No encontré IceUpgrades (¿está cargado el mapa?).") end
    DEST.Go(booth)
    task.wait(0.4)
    local prompt = booth:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt and type(fireproximityprompt) == "function" then
        pcall(fireproximityprompt, prompt)
    else
        Notify("Zero Degrees", "Ya estás junto a las mejoras; usa el botón de interacción.")
    end
end

function DEST.PlayerNames()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then t[#t + 1] = p.Name end
    end
    return #t > 0 and t or { "(sin jugadores)" }
end

---------------- Cristales (cada zona tiene uno en Workspace.mapCrystalsFolder) ----------------
-- openCrystalRemote:InvokeServer("openCrystal", nombre) — formato sin confirmar. GASTA GEMAS.
local CRY = { thread = nil }

function CRY.Names()
    local t = {}
    local mc = Workspace:FindFirstChild("mapCrystalsFolder")
    if mc then
        for _, c in ipairs(mc:GetChildren()) do t[#t + 1] = c.Name end
    end
    table.sort(t)
    return #t > 0 and t or { "(sin cristales)" }
end

function CRY.Start()
    if CRY.thread then return end
    CRY.thread = task.spawn(function()
        while State.Alive and State.AutoCrystal do
            local r = RS:FindFirstChild("rEvents")
            local rf = r and r:FindFirstChild("openCrystalRemote")
            if rf and State.CrystalName then
                pcall(function() rf:InvokeServer("openCrystal", State.CrystalName) end)
            end
            task.wait(0.3)
        end
        CRY.thread = nil
    end)
end

---------------- FPS Boost por bloques / OLED / niebla / popups ----------------
function EX.OptimizeObject(o)
    if o:IsA("BasePart") then
        if not EX.orig[o] then EX.orig[o] = { o.Material, o.CastShadow } end
        o.Material = Enum.Material.SmoothPlastic
        o.CastShadow = false
    elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
        if not EX.orig[o] then EX.orig[o] = { o.Enabled } end
        o.Enabled = false
    end
end

function EX.RestoreBoost()
    for o, v in pairs(EX.orig) do
        if o.Parent then
            pcall(function()
                if o:IsA("BasePart") then
                    o.Material = v[1]
                    o.CastShadow = v[2]
                else
                    o.Enabled = v[1]
                end
            end)
        end
        EX.orig[o] = nil
    end
end

function EX.FpsBoostStart()
    if EX.boostThread or EX.boostConn then return end
    EX.boostThread = task.spawn(function()
        local list = Workspace:GetDescendants()
        local i, total = 0, #list
        while State.Alive and State.FpsBoost and i < total do
            for _ = 1, 250 do -- 250 objetos por fotograma para no congelar el juego
                i = i + 1
                local o = list[i]
                if not o then break end
                if o.Parent then pcall(EX.OptimizeObject, o) end
            end
            task.wait()
        end
        if State.Alive and State.FpsBoost then
            -- objetos que aparezcan después también se optimizan
            EX.boostConn = Track(Workspace.DescendantAdded:Connect(function(o)
                if State.FpsBoost then
                    task.defer(function() pcall(EX.OptimizeObject, o) end)
                end
            end))
        else
            EX.RestoreBoost() -- se apagó mientras escaneaba
        end
        EX.boostThread = nil
    end)
end

function EX.FpsBoostStop()
    State.FpsBoost = false
    if EX.boostConn then EX.boostConn:Disconnect(); EX.boostConn = nil end
    EX.RestoreBoost()
end

function EX.SetOled(on)
    pcall(function() RunService:Set3dRenderingEnabled(not on) end)
end

function EX.SetFog(on)
    if on then
        if not EX.fog then
            EX.fog = { Lighting.FogStart, Lighting.FogEnd, {} }
            for _, a in ipairs(Lighting:GetChildren()) do
                if a:IsA("Atmosphere") then EX.fog[3][a] = a.Density end
            end
        end
        Lighting.FogStart = 1e8
        Lighting.FogEnd = 1e9
        for a in pairs(EX.fog[3]) do a.Density = 0 end
    elseif EX.fog then
        Lighting.FogStart = EX.fog[1]
        Lighting.FogEnd = EX.fog[2]
        for a, d in pairs(EX.fog[3]) do
            if a.Parent then a.Density = d end
        end
        EX.fog = nil
    end
end

-- Escudo de popups: oculta los textos "+123 Strength / Durability / Agility"
function EX.ShieldCheck(o)
    if not State.PopupShield or not o:IsA("TextLabel") then return end
    local t = string.lower(o.Text or "")
    local hide = false
    if string.find(t, "^%s*%+") then
        for _, w in ipairs(EX.shieldWords) do
            if string.find(t, w, 1, true) then hide = true; break end
        end
    end
    if hide then
        if not EX.shielded[o] then EX.shielded[o] = { o.Visible, o.TextTransparency } end
        o.Visible = false
        o.TextTransparency = 1
    elseif EX.shielded[o] then
        local v = EX.shielded[o]
        o.Visible = v[1]
        o.TextTransparency = v[2]
        EX.shielded[o] = nil
    end
end

function EX.ShieldStart()
    if EX.shieldConn then return end
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if not pg then return end
    EX.shieldConn = Track(pg.DescendantAdded:Connect(function(o)
        if not State.PopupShield then
            if EX.shieldConn then EX.shieldConn:Disconnect(); EX.shieldConn = nil end
            return
        end
        if o:IsA("TextLabel") then
            task.defer(EX.ShieldCheck, o)
            o:GetPropertyChangedSignal("Text"):Connect(function() EX.ShieldCheck(o) end)
        end
    end))
end

---------------- Congelar / anti-giro ----------------
function EX.SetFreeze(on)
    local hrp = GetHRP()
    if hrp then pcall(function() hrp.Anchored = on and true or false end) end
end

function EX.GuardRebuild(char)
    EX.c0 = {}
    EX.joints = { char = char, list = {} }
    for _, j in ipairs(char:GetDescendants()) do
        if j:IsA("Motor6D") and (j.Name == "RootJoint" or j.Name == "Waist" or j.Name == "Neck") then
            EX.c0[j] = j.C0
            EX.joints.list[#EX.joints.list + 1] = j
        end
    end
end

function EX.GuardStart()
    if EX.guardConn then return end
    EX.guardConn = Track(RunService.Stepped:Connect(function()
        if not State.Alive or not State.TwistGuard then
            if EX.guardConn then EX.guardConn:Disconnect(); EX.guardConn = nil end
            EX.joints = nil
            return
        end
        local char = player.Character
        if not char then return end
        if not EX.joints or EX.joints.char ~= char then EX.GuardRebuild(char) end
        for _, j in ipairs(EX.joints.list) do
            local c0 = EX.c0[j]
            if c0 and j.Parent and j.C0 ~= c0 then j.C0 = c0 end
        end
    end))
end

---------------- Vuelo ----------------
function EX.FlyStop()
    State.Fly = false
    if EX.flyConn then EX.flyConn:Disconnect(); EX.flyConn = nil end
    local hrp = GetHRP()
    if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
end

function EX.FlyStart()
    if EX.flyConn then return end
    EX.flyConn = Track(RunService.Heartbeat:Connect(function()
        if not State.Alive or not State.Fly then
            EX.FlyStop()
            return
        end
        local hrp, hum = GetHRP(), GetHum()
        local cam = Workspace.CurrentCamera
        if not hrp or not hum or not cam then return end
        local md = hum.MoveDirection
        local vel = Vector3.zero
        if md.Magnitude > 0 then
            -- el joystick/teclas se interpretan respecto a la cámara (incluye subir/bajar al mirar arriba/abajo)
            local dir = cam.CFrame:VectorToObjectSpace(md)
            vel = cam.CFrame.LookVector * (-dir.Z) + cam.CFrame.RightVector * dir.X
        end
        hrp.AssemblyLinearVelocity = vel * (State.FlySpeed or 80)
        hrp.AssemblyAngularVelocity = Vector3.zero
    end))
end

---------------- Anti-ragdoll / personaje ----------------
function EX.ApplyAntiRagdoll(on)
    local hum = GetHum()
    if not hum then return end
    for _, st in ipairs({ Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.FallingDown }) do
        pcall(function() hum:SetStateEnabled(st, not on) end)
    end
end

function EX.SetSize(v)
    local hum = GetHum()
    if not hum then return end
    local found = false
    for _, n in ipairs({ "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }) do
        local nv = hum:FindFirstChild(n)
        if nv and nv:IsA("NumberValue") then nv.Value = v; found = true end
    end
    if not found and v ~= 1 and not EX.sizeWarned then
        EX.sizeWarned = true
        Notify("Tamaño", "Tu personaje no es R15 y no admite escala.")
    end
end

function EX.SetHeadless(on)
    local char = player.Character
    local head = char and char:FindFirstChild("Head")
    if not head then return end
    head.Transparency = on and 1 or 0
    for _, d in ipairs(head:GetChildren()) do
        if d:IsA("Decal") then d.Transparency = on and 1 or 0 end
    end
end

EX.legNames = { "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }
function EX.SetLeg(on)
    local char = player.Character
    if not char then return end
    for _, n in ipairs(EX.legNames) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then p.Transparency = on and 1 or 0 end
    end
end

function EX.SetHideName(on)
    local hum = GetHum()
    if hum then
        hum.DisplayDistanceType = on and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
    end
end

-- Reaplica las opciones de personaje al reaparecer
function EX.OnRespawn()
    task.wait(0.6)
    if not State.Alive then return end
    pcall(function()
        if State.AntiRagdoll then EX.ApplyAntiRagdoll(true) end
        if State.BodySize then EX.SetSize(State.BodySize) end
        if State.Headless then EX.SetHeadless(true) end
        if State.HideLeg then EX.SetLeg(true) end
        if State.HideName then EX.SetHideName(true) end
        if State.PunchFreeze then EX.SetFreeze(true) end
    end)
end
Track(player.CharacterAdded:Connect(function() task.spawn(EX.OnRespawn) end))

---------------- Caminar sobre el agua / anti-fling / anti-ragdoll (por fotograma) ----------------
function EX.WaterStep()
    if not State.WaterWalk then
        if EX.waterPart then EX.waterPart:Destroy(); EX.waterPart = nil end
        EX.waterY = nil
        return
    end
    local hrp, hum = GetHRP(), GetHum()
    if not hrp or not hum then return end
    if not EX.waterY and hum:GetState() == Enum.HumanoidStateType.Swimming then
        EX.waterY = hrp.Position.Y - 3.2
    end
    if EX.waterY then
        if math.abs(hrp.Position.Y - EX.waterY) > 14 then -- te alejaste del agua
            if EX.waterPart then EX.waterPart:Destroy(); EX.waterPart = nil end
            EX.waterY = nil
            return
        end
        if not EX.waterPart then
            local p = Instance.new("Part")
            p.Name = "JeanWater"
            p.Size = Vector3.new(30, 1, 30)
            p.Anchored = true
            p.Transparency = 1
            p.CanQuery = false
            p.Parent = Workspace
            EX.waterPart = p
        end
        EX.waterPart.CFrame = CFrame.new(hrp.Position.X, EX.waterY - 0.5, hrp.Position.Z)
    end
end

function EX.ExtraStep()
    if not State.Alive then return end
    if State.AntiRagdoll then
        local hum = GetHum()
        if hum then
            local st = hum:GetState()
            if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end
    end
    if State.AntiFling then
        -- sin colisión con jugadores cercanos (solo los que están a menos de 40 studs)
        local hrp = GetHRP()
        if hrp then
            for _, plr in ipairs(Players:GetPlayers()) do
                local ch = plr ~= player and plr.Character
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                if r and (r.Position - hrp.Position).Magnitude < 40 then
                    for _, p in ipairs(ch:GetChildren()) do
                        if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
                    end
                end
            end
        end
    end
    EX.WaterStep()
end

Track(RunService.Heartbeat:Connect(function(dt) EX.PerfSample(dt) end))
Track(RunService.Stepped:Connect(function() pcall(EX.ExtraStep) end))

---------------- Escáner de servidor ----------------
function EX.ScanServer()
    local plist = Players:GetPlayers()
    local rows = {}
    for _, plr in ipairs(plist) do
        local ls = plr:FindFirstChild("leaderstats")
        local rv = ls and ls:FindFirstChild("Rebirths")
        local sv = ls and ls:FindFirstChild("Strength")
        local dv = plr:FindFirstChild("Durability")
        rows[#rows + 1] = { name = plr.Name, reb = rv and ToNum(rv.Value) or 0, str = sv and ToNum(sv.Value) or 0,
            dur = (dv and dv:IsA("ValueBase")) and ToNum(dv.Value) or nil }
    end
    table.sort(rows, function(a, b)
        if a.reb ~= b.reb then return a.reb > b.reb end
        return a.str > b.str
    end)
    local lines = {
        string.format("Jugadores: %d / %d", #plist, Players.MaxPlayers),
        "Bosses activos: " .. #GetBossList(),
        "Ping: " .. tostring(math.floor(Perf.Ping or 0)) .. " ms",
    }
    for i = 1, math.min(#rows, 15) do
        local r = rows[i]
        lines[#lines + 1] = string.format("%d. %s | Renas: %s | Fuerza: %s%s", i, r.name,
            CALC.Full(r.reb), CALC.Full(r.str), r.dur and (" | Dura: " .. CALC.Full(r.dur)) or "")
    end
    local text = table.concat(lines, "\n")
    if EX.scanParagraph then
        pcall(function() EX.scanParagraph:SetDesc(text) end)
    else
        Notify("Escáner", text)
    end
end
-- >>> FIN PARTE 7 (sigue la Parte 8) <<<
-- >>> PARTE 8/9 <<<
---------------- Limpieza al detener el script ----------------
function EX.Cleanup()
    State.FpsBoost, State.PopupShield, State.TwistGuard, State.WaterWalk = false, false, false, false
    pcall(EX.FpsBoostStop)
    if State.OledSaver then pcall(EX.SetOled, false) end
    pcall(EX.SetFog, false)
    pcall(EX.FlyStop)
    if State.AntiRagdoll then pcall(EX.ApplyAntiRagdoll, false) end
    if State.BodySize then pcall(EX.SetSize, 1) end
    if State.Headless then pcall(EX.SetHeadless, false) end
    if State.HideLeg then pcall(EX.SetLeg, false) end
    if State.HideName then pcall(EX.SetHideName, false) end
    if State.PunchFreeze then pcall(EX.SetFreeze, false) end
    if EX.waterPart then pcall(function() EX.waterPart:Destroy() end); EX.waterPart = nil end
    for o, v in pairs(EX.shielded) do
        if o.Parent then
            pcall(function() o.Visible = v[1]; o.TextTransparency = v[2] end)
        end
        EX.shielded[o] = nil
    end
end

-- === ANTI LAG ===
local antiLagThread = nil
local function StartAntiLag()
    if antiLagThread then return end
    antiLagThread = task.spawn(function()
        while State.Alive and State.AntiLag do
            pcall(function()
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                        obj.Enabled = false
                    elseif obj:IsA("BasePart") and obj.Material == Enum.Material.Neon and obj.Transparency < 1 then
                        obj.Material = Enum.Material.SmoothPlastic
                    end
                end
                for _, light in ipairs(Lighting:GetChildren()) do
                    if light:IsA("BlurEffect") or light:IsA("BloomEffect") or light:IsA("SunRaysEffect") then
                        light.Enabled = false
                    end
                end
            end)
            task.wait(5)
        end
        antiLagThread = nil
    end)
end

-- === TELEPORT A PORTALES ===
local PORTAL = { Saved = nil }
local function SavePortalPos()
    local hrp = GetHRP()
    if hrp then
        PORTAL.Saved = hrp.CFrame
        Notify("Portal", "Posición guardada.")
    end
end
local function TeleportToPortal()
    local hrp = GetHRP()
    if hrp and PORTAL.Saved then
        hrp.CFrame = PORTAL.Saved
        hrp.AssemblyLinearVelocity = Vector3.zero
        Notify("Portal", "Teletransportado.")
    else
        Notify("Portal", "Primero guarda una posición.")
    end
end

-- === GIMNASIO CERO ===
local GYM = { Saved = nil }
local function SaveGymPos()
    local hrp = GetHRP()
    if hrp then
        GYM.Saved = hrp.CFrame
        Notify("Gimnasio", "Posición guardada.")
    end
end
local function TeleportToGym()
    local hrp = GetHRP()
    if hrp and GYM.Saved then
        hrp.CFrame = GYM.Saved
        hrp.AssemblyLinearVelocity = Vector3.zero
        Notify("Gimnasio", "Teletransportado al gimnasio cero.")
    else
        Notify("Gimnasio", "Primero guarda una posición.")
    end
end

-- === OPTIMIZAR RENDIMIENTO ===
local PERF = { Original = {} }
local function OptimizeGraphics()
    if State.LowGraphics then return end
    State.LowGraphics = true
    pcall(function()
        for _, v in ipairs(Lighting:GetDescendants()) do
            if v:IsA("PostEffect") then
                PERF.Original[v] = v.Enabled
                v.Enabled = false
            end
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    Notify("Rendimiento", "Gráficos bajados al mínimo.")
end
local function RestoreGraphics()
    if not State.LowGraphics then return end
    State.LowGraphics = false
    pcall(function()
        for v, enabled in pairs(PERF.Original) do
            if v and v.Parent then v.Enabled = enabled end
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
    end)
    Notify("Rendimiento", "Gráficos restaurados.")
end

-- === UI (WindUI: temas de color + pestañas laterales) ===
WindUI.TransparencyValue = 0.45

local function tema(nombre, acento, fondo, texto)
    pcall(function()
        WindUI:AddTheme({
            Name = nombre,
            Accent = Color3.fromHex(acento),
            Dialog = Color3.fromHex(fondo),
            Outline = Color3.fromHex(acento),
            Text = Color3.fromHex(texto),
            Placeholder = Color3.fromHex("#9aa0a6"),
            Background = Color3.fromHex(fondo),
            Button = Color3.fromHex(acento),
            Icon = Color3.fromHex(texto),
        })
    end)
end

tema("Azul",     "#1e6bff", "#0a1a3a", "#ffffff")
tema("Rojo",     "#e02424", "#2a0a0a", "#ffffff")
tema("Blanco",   "#e8e8e8", "#f4f4f4", "#111111")
tema("Verde",    "#22c55e", "#0a2a14", "#ffffff")
tema("Amarillo", "#facc15", "#2a2405", "#ffffff")

local Window
local okW, errW = pcall(function()
    Window = WindUI:CreateWindow({
        Title = "Jean Hub Priv v1",
        Author = "Muscle Legends",
        Folder = "JeanHubPriv",
        Transparent = true,
        Theme = "Azul",
    })
    WindUI:SetTheme("Azul")
end)
if not Window then
    warn("[Hub] CreateWindow falló: " .. tostring(errW))
    if WindUI ~= MiniUI then
        Notify("Jean Hub", "La interfaz principal falló: uso la de respaldo.")
        WindUI = MiniUI
        pcall(function() Window = MiniUI:CreateWindow({ Title = "Jean Hub Priv v1" }) end)
    end
elseif not okW then
    warn("[Hub] Aviso al crear la ventana: " .. tostring(errW))
end

local BuildUI -- (se define más abajo)
local function SwitchToMini()
    if WindUI == MiniUI and Window and Window.main then
        Window.main.Visible = true
        return
    end
    pcall(function() if Window and Window.Destroy then Window:Destroy() end end)
    WindUI = MiniUI
    local ok, w = pcall(function() return MiniUI:CreateWindow({ Title = "Jean Hub Priv v1" }) end)
    if ok and w then
        Window = w
        BuildUI()
    end
end

-- Botón para reabrir el menú: si lo minimizas, ya no se pierde.
-- 1) botón nativo de WindUI (visible y arrastrable)  2) botón flotante propio como respaldo.
local OPENBTN = { gui = nil }
if Window then
    pcall(function()
        Window:EditOpenButton({
            Title = "Jean Hub",
            Icon = "dumbbell",
            CornerRadius = UDim.new(0, 16),
            StrokeThickness = 2,
            Color = ColorSequence.new(Color3.fromHex("#1e6bff"), Color3.fromHex("#0a1a3a")),
            OnlyMobile = false,
            Enabled = true,
            Draggable = true,
        })
    end)
    pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
    pcall(function()
        local gui = Instance.new("ScreenGui")
        gui.Name = "JeanOpenButton"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 999
        gui.Parent = player:WaitForChild("PlayerGui")
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(46, 46)
        btn.Position = UDim2.new(0, 10, 0.5, -23)
        btn.BackgroundColor3 = Color3.fromHex("#1e6bff")
        btn.BackgroundTransparency = 0.25
        btn.Text = "J"
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 22
        btn.Active = true
        btn.Draggable = true
        btn.Parent = gui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = btn
        Track(btn.MouseButton1Click:Connect(function()
            local ok = pcall(function() Window:Toggle() end)
            if not ok then pcall(function() Window:Open() end) end
        end))
        local mbtn = Instance.new("TextButton")
        mbtn.Size = UDim2.fromOffset(46, 26)
        mbtn.Position = UDim2.new(0, 10, 0.5, 28)
        mbtn.BackgroundColor3 = Color3.fromRGB(70, 76, 92)
        mbtn.BackgroundTransparency = 0.25
        mbtn.Text = "M"
        mbtn.TextColor3 = Color3.new(1, 1, 1)
        mbtn.Font = Enum.Font.GothamBold
        mbtn.TextSize = 16
        mbtn.Parent = gui
        local mcorner = Instance.new("UICorner")
        mcorner.CornerRadius = UDim.new(0, 8)
        mcorner.Parent = mbtn
        -- «M»: si el menú no se ve, abre la interfaz de respaldo
        Track(mbtn.MouseButton1Click:Connect(function() SwitchToMini() end))
        OPENBTN.gui = gui
    end)
end

local function SafeCall(fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then warn("[Hub UI] " .. tostring(res)) end
    return ok and res or nil
end

-- WindUI puede llamar a los callbacks al crear los elementos:
-- se ignoran hasta que la interfaz termina de construirse.
local uiReady = false
local function gate(cb)
    return function(...) if uiReady then cb(...) end end
end

local function Sw(tab, title, default, cb)
    return SafeCall(function() return tab:Toggle({ Title = title, Value = default and true or false, Callback = gate(cb) }) end)
end
local function Btn(tab, title, cb)
    SafeCall(function() tab:Button({ Title = title, Callback = cb }) end)
end
local function Inp(tab, title, placeholder, cb)
    SafeCall(function() tab:Input({ Title = title, Value = "", Placeholder = placeholder or "", Callback = gate(cb) }) end)
end
local function Sld(tab, title, min, max, default, cb)
    SafeCall(function() tab:Slider({ Title = title, Value = { Min = min, Max = max, Default = default }, Callback = gate(cb) }) end)
end
local function Drop(tab, title, values, default, cb)
    SafeCall(function() tab:Dropdown({ Title = title, Values = values, Value = default, Callback = gate(cb) }) end)
end
local function NewTab(title, icon)
    return SafeCall(function() return Window:Tab({ Title = title, Icon = icon }) end)
end

BuildUI = function()
    uiReady = false
if Window then
    ------------------------------------------------------------------
    -- FARM & REPS
    ------------------------------------------------------------------
    local tabFarm = NewTab("Farm & Reps", "dumbbell")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabFarm then
        Drop(tabFarm, "Velocidad de Reps", { "Normal", "Fast", "Ultra", "Custom" }, "Normal", function(o)
            State.RepMode = (o == "Fast" and "fast") or (o == "Ultra" and "ultra") or (o == "Custom" and "custom") or "normal"
        end)
        Sld(tabFarm, "Custom: reps por disparo", 1, 500, 40, function(v) State.RepBatch = v end)
        Sld(tabFarm, "Custom: pausa entre disparos (ms, 0 = cada fotograma)", 0, 200, 0, function(v) State.RepDelay = v / 1000 end)
        Sw(tabFarm, "Auto-ajuste por ping (sube y baja la velocidad solo)", true, function(e) State.RepAuto = e end)
        Drop(tabFarm, "Ejercicio / herramienta", { "Auto", "Weight", "Pushups", "Situps", "Handstands" }, "Weight", function(o)
            State.ToolName = o
        end)
        Sw(tabFarm, "Reps instantáneos (repTime 0)", false, function(e)
            State.InstantReps = e
            if e then StartInstantReps() end
        end)
        Sw(tabFarm, "Auto Rep Farm", false, function(e)
            if e then StartAutoRep() else StopAutoRep() end
        end)
        Sw(tabFarm, "Auto Equipar Pesa", false, function(e)
            State.AutoEquipWeight = e
            if e then
                task.spawn(function()
                    while State.Alive and State.AutoEquipWeight do
                        pcall(EquipWeightOnce)
                        task.wait(1)
                    end
                end)
            end
        end)
    end
    end)

    ------------------------------------------------------------------
    -- REBIRTHS
    ------------------------------------------------------------------
    local tabReb = NewTab("Rebirths", "refresh-cw")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabReb then
        Sw(tabReb, "Auto Rebirth Normal", false, function(e)
            State.AutoFarmingNormal = e
            if e then DoRebirthLoop("AutoFarmingNormal", false, false) end
        end)
        Sw(tabReb, "Auto Rebirth Packs", false, function(e)
            State.AutoFarmingRebirth = e
            if e then DoRebirthLoop("AutoFarmingRebirth", true, false) end
        end)
        Sw(tabReb, "Fast Rebirth", false, function(e)
            State.FastRebirth = e
            if e then DoRebirthLoop("FastRebirth", true, true) end
        end)
        Sw(tabReb, "Reequipar pesa al renacer", true, function(e) State.ReequipWeightAfterRebirth = e end)
        Sw(tabReb, "Pet/Aura 2x renacimientos", true, function(e) State.RebirthBoost = e end)
        Sw(tabReb, "Detener al llegar a la meta", false, function(e) State.RebirthTargetEnabled = e end)
        Inp(tabReb, "Meta de renacimientos", "ej: 5000 o 2.5K", function(txt) State.RebirthTargetValue = ToNum(txt) end)
    end
    end)

    ------------------------------------------------------------------
    -- PETS
    ------------------------------------------------------------------
    local tabPets = NewTab("Pets", "paw-print")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabPets then
        Inp(tabPets, "Mascotas a vender", "nombres separados por coma", function(txt)
            State.AutoSell.SelectedPets = ParseNames(txt)
        end)
        Sw(tabPets, "Mantener 1 por tipo", false, function(e) State.AutoSell.KeepOnePerType = e end)
        Sw(tabPets, "AUTO SELL", false, function(e)
            if e then StartAutoSell() else State.AutoSell.Enabled = false end
        end)
        Inp(tabPets, "Mascotas a evolucionar", "nombres separados por coma", function(txt)
            State.AutoEvo.SelectedPets = ParseNames(txt)
        end)
        Sw(tabPets, "AUTO EVO", false, function(e)
            if e then StartAutoEvo() else State.AutoEvo.Enabled = false end
        end)
        Drop(tabPets, "Perk para equipar los mejores", BEST.labels, BEST.labels[1], function(o)
            State.BestPerk = BEST.map[o]
        end)
        Sld(tabPets, "Espacios de mascotas (al renacer y al equipar las mejores)", 1, 20, 12, function(v) State.BestCount = v end)
        Btn(tabPets, "Equipar mascotas de reps (cualquiera con perk de reps)", function()
            task.spawn(BEST.EquipPets, "__rep", State.BestCount or 12)
        end)
        Btn(tabPets, "Equipar las mejores mascotas (según el perk elegido)", function()
            task.spawn(BEST.EquipPets, State.BestPerk or BEST.map[BEST.labels[1]], State.BestCount or 12)
        end)
        Btn(tabPets, "Equipar la mejor aura de reps", function()
            task.spawn(BEST.EquipAura, "__rep")
        end)
    end
    end)

    ------------------------------------------------------------------
    -- PACK DEL CAOS
    ------------------------------------------------------------------
    local tabChaos = NewTab("Pack del Caos", "flame")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabChaos then
        Sw(tabChaos, "Equipar Pack Vida (Mighty Monster)", false, function(e)
            if e then
                State.SpamPackType = "vida"; State.SpamPack = true; StartSpamPack()
            elseif State.SpamPackType == "vida" then
                State.SpamPack = false
            end
        end)
        Sw(tabChaos, "Equipar Pack Daño (Wild Wizard)", false, function(e)
            if e then
                State.SpamPackType = "dano"; State.SpamPack = true; StartSpamPack()
            elseif State.SpamPackType == "dano" then
                State.SpamPack = false
            end
        end)
        Btn(tabChaos, "Equipar Vida una vez", function() pcall(function() EquipChaosPack("vida") end) end)
        Btn(tabChaos, "Equipar Daño una vez", function() pcall(function() EquipChaosPack("dano") end) end)
    end
    end)

    ------------------------------------------------------------------
    -- KILLS & BRAWL
    ------------------------------------------------------------------
    local tabKills = NewTab("Kills & Brawl", "skull")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabKills then
        Sw(tabKills, "Auto Kill Jugadores", false, function(e)
            State.AutoKill = e
            if e then StartAutoKill() end
        end)
        Sw(tabKills, "Whitelist automática (amigos)", true, function(e) State.AutoWhitelistFriends = e end)
        Inp(tabKills, "Objetivo (Target Kill)", "nombre del jugador", function(txt)
            local plr = FindPlayerByName(txt)
            State.KillTarget = plr and plr.Name or nil
            Notify("Target Kill", plr and ("Objetivo: " .. plr.Name) or "Jugador no encontrado.")
        end)
        KILL.toggle = Sw(tabKills, "Target Kill (te pega al objetivo hasta matarlo)", false, function(e)
            State.KillTargetEnabled = e
            if e then StartAutoKill() end
        end)
        Sw(tabKills, "Apagar Target Kill al matar al objetivo", true, function(e) State.KillStopOnKill = e end)
        Sw(tabKills, "Fast Punch", false, function(e)
            State.FastPunch = e
            if e then StartFastPunch() end
        end)
        Sw(tabKills, "Fast Punch Kill (turbo)", false, function(e)
            State.KillTurbo = e
            if e then FP.SetPunchTime(true) elseif not State.FastPunch then FP.SetPunchTime(false) end
        end)
        Inp(tabKills, "Agregar a whitelist", "nombre del jugador", function(txt) WhitelistPlayer(txt, true) end)
        Inp(tabKills, "Quitar de whitelist", "nombre del jugador", function(txt) WhitelistPlayer(txt, false) end)
    end
    end)

    ------------------------------------------------------------------
    -- BOSSES
    ------------------------------------------------------------------
    local tabBoss = NewTab("Bosses", "swords")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabBoss then
        Sw(tabBoss, "Auto Farm Bosses", false, function(e)
            if e then StartBossFarm() else StopBossFarm() end
        end)
        for _, bossName in ipairs({ "Boss1", "Boss2", "Boss3", "Boss4", "Boss5", "RainbowBoss" }) do
            Sw(tabBoss, "Atacar " .. BOSSN.Label(bossName), true, function(e) State.BossSelection[bossName] = e end)
        end
        local BEACH_LIST = { "Boss1", "Boss2", "Boss3", "Boss4", "Boss5", "RainbowBoss" }
        local XMAS_LIST = { "Cookie Crusher", "Frostfang Yeti", "Peppermint Commander", "Krampus Warlord", "North Star Titan" }
        Sw(tabBoss, "Todos los bosses de playa", true, function(e)
            for _, n in ipairs(BEACH_LIST) do State.BossSelection[n] = e end
        end)
        Sw(tabBoss, "Todos los bosses navideños", false, function(e)
            for _, n in ipairs(XMAS_LIST) do State.BossSelection[n] = e end
        end)
        for _, n in ipairs(XMAS_LIST) do
            Sw(tabBoss, "Atacar " .. BOSSN.Label(n), false, function(e) State.BossSelection[n] = e end)
        end
        Sw(tabBoss, "Atacar bosses de playa con nombre no reconocido", true, function(e) State.BossUnknown = e end)
        Sw(tabBoss, "Teletransportar detrás del boss", false, function(e) State.BossBehind = e end)
        Sld(tabBoss, "Tamaño del hitbox", 12, 60, 12, function(v) State.BossHitbox = v end)
        SafeCall(function()
            BOSSN.paragraph = tabBoss:Paragraph({ Title = "Bosses detectados", Desc = "Pulsa «Detectar bosses del servidor»." })
        end)
        Btn(tabBoss, "Detectar bosses del servidor", BOSSN.Scan)
    end
    end)
-- >>> FIN PARTE 8 (sigue la Parte 9) <<<
-- >>> PARTE 9/9 <<<
    ------------------------------------------------------------------
    -- JUGADOR
    ------------------------------------------------------------------
    local tabPlayer = NewTab("Jugador", "user")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabPlayer then
        Sld(tabPlayer, "Velocidad", 16, 250, 16, function(v) State.WalkSpeed = v; ApplyMovement() end)
        Sld(tabPlayer, "Salto", 50, 300, 50, function(v) State.JumpPower = v; ApplyMovement() end)
        Sw(tabPlayer, "Noclip", false, function(e) State.Noclip = e end)
        Sw(tabPlayer, "Salto Infinito", false, function(e) State.InfJump = e end)
        Sw(tabPlayer, "Anti-AFK", true, function(e) State.AntiAFK = e end)
        Sw(tabPlayer, "Mostrar barras de vida", false, function(e)
            State.ShowHealth = e
            if not e then HPClear(HP.bars) end
        end)
        Sw(tabPlayer, "Mostrar mi propia vida", true, function(e) State.ShowOwnHP = e end)
        Sw(tabPlayer, "Mostrar vida de bosses", false, function(e)
            State.ShowBossHP = e
            if not e then HPClear(HP.boss) end
        end)
        Sw(tabPlayer, "Anti Lag", false, function(e)
            State.AntiLag = e
            if e then StartAntiLag() end
        end)
        Btn(tabPlayer, "Optimizar rendimiento", OptimizeGraphics)
        Btn(tabPlayer, "Restaurar gráficos", RestoreGraphics)
    end
    end)

    ------------------------------------------------------------------
    -- TELEPORT (Zero Degrees, portales, jugadores)
    ------------------------------------------------------------------
    local tabTp = NewTab("Teleport", "map-pin")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabTp then
        DEST.Refresh()
        local ddDest = SafeCall(function()
            return tabTp:Dropdown({
                Title = "Destino (portales, Zero Degrees)",
                Values = #DEST.names > 0 and DEST.names or { "(sin destinos)" },
                Callback = gate(function(o) DEST.sel = o end),
            })
        end)
        Btn(tabTp, "Ir al destino elegido", function()
            DEST.Refresh() -- posiciones al momento
            DEST.Go(DEST.sel and DEST.inst[DEST.sel])
        end)
        Btn(tabTp, "Actualizar destinos", function()
            DEST.Refresh()
            if ddDest and ddDest.Refresh then
                pcall(function() ddDest:Refresh(#DEST.names > 0 and DEST.names or { "(sin destinos)" }) end)
            end
            Notify("Teleport", #DEST.names .. " destinos encontrados.")
        end)
        Btn(tabTp, "Ir a Zero Degrees Gym", function()
            DEST.Refresh()
            DEST.Go(DEST.inst["Zero Degrees Gym"])
        end)
        Btn(tabTp, "Zero Degrees: abrir mejoras de hielo", DEST.OpenIceUpgrades)
        Btn(tabTp, "Zero Degrees: portal de regreso", function()
            DEST.Refresh()
            DEST.Go(DEST.inst["Zero Degrees: portal de regreso"])
        end)
        Btn(tabTp, "Ir al Zero Degrees Crystal", function()
            DEST.Refresh()
            DEST.Go(DEST.inst["Cristal: Zero Degrees Crystal"])
        end)
        local ddPlr = SafeCall(function()
            return tabTp:Dropdown({
                Title = "Jugador",
                Values = DEST.PlayerNames(),
                Callback = gate(function(o) DEST.plr = o end),
            })
        end)
        Btn(tabTp, "Teletransportarme al jugador", function()
            local p = DEST.plr and Players:FindFirstChild(DEST.plr)
            local hrp = GetHRP()
            if p and p.Character and hrp then
                hrp.CFrame = p.Character:GetPivot() * CFrame.new(0, 0, 3)
            else
                Notify("Teleport", "Jugador no disponible.")
            end
        end)
        Btn(tabTp, "Actualizar lista de jugadores", function()
            if ddPlr and ddPlr.Refresh then pcall(function() ddPlr:Refresh(DEST.PlayerNames()) end) end
        end)
    end
    end)

    ------------------------------------------------------------------
    -- UTILIDADES
    ------------------------------------------------------------------
    local tabUtil = NewTab("Utilidades", "wrench")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabUtil then
        Btn(tabUtil, "Guardar posición del portal", SavePortalPos)
        Btn(tabUtil, "Ir al portal", TeleportToPortal)
        Btn(tabUtil, "Guardar posición del gimnasio cero", SaveGymPos)
        Btn(tabUtil, "Ir al gimnasio cero", TeleportToGym)
        Sw(tabUtil, "Auto Girar Ruleta", false, function(e) State.AutoSpinWheel = e end)
        Sw(tabUtil, "Auto reclamar regalos gratis (sin confirmar)", false, function(e)
            State.FreeGifts = e
            if e then StartFreeGifts() end
        end)
        local crNames = CRY.Names()
        if crNames[1] ~= "(sin cristales)" then State.CrystalName = crNames[1] end
        Drop(tabUtil, "Cristal a abrir", crNames, crNames[1], function(o) State.CrystalName = o end)
        Sw(tabUtil, "Auto abrir cristal (GASTA GEMAS, sin confirmar)", false, function(e)
            State.AutoCrystal = e
            if e then CRY.Start() end
        end)
        Btn(tabUtil, "Ver renas / ping / FPS", RebirthReport)
    end
    end)

    ------------------------------------------------------------------
    -- EVENTO NAVIDAD (optimizado)
    ------------------------------------------------------------------
    local tabXmas = NewTab("Evento Navidad", "gift")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabXmas then
        Sw(tabXmas, "Auto Christmas Boss (solo bosses navideños)", false, function(e)
            if e then XMAS.StartBoss() else XMAS.StopBoss() end
        end)
        for _, n in ipairs(XMAS.bosses) do
            XMAS.toggles[n] = Sw(tabXmas, "Elegir: " .. BOSSN.Label(n), false, function(e)
                XMAS.sel[n] = e
                if XMAS.prevSel then
                    XMAS.ApplyTarget() -- cambia en vivo si ya está encendido
                elseif XMAS.wantBoss and XMAS.Count() > 0 then
                    XMAS.StartBoss() -- ya lo habías encendido: arranca al elegir
                end
            end)
        end
        Btn(tabXmas, "Elegir los 5 bosses", function() XMAS.SetAll(true) end)
        Btn(tabXmas, "Quitar todos", function() XMAS.SetAll(false) end)
        Sw(tabXmas, "Auto puntos de misión (ChristmasQuestSpot)", false, function(e) XMAS.SetCat("quest", e) end)
        Sw(tabXmas, "Auto cofre del boss elegido (solo ese cofre)", false, function(e) XMAS.SetCat("chests", e) end)
        Sw(tabXmas, "Auto Calendario de Adviento", false, function(e) XMAS.SetCat("advent", e) end)
        Sld(tabXmas, "Segundos entre visitas al mismo punto", 5, 120, 20, function(v) XMAS.cooldown = v end)
    end
    end)

    ------------------------------------------------------------------
    -- TURBO PUNCH
    ------------------------------------------------------------------
    local tabTurbo = NewTab("Turbo Punch", "zap")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabTurbo then
        Sw(tabTurbo, "Auto Punch (Fast Punch)", false, function(e)
            State.FastPunch = e
            if e then StartFastPunch() end
        end)
        Sw(tabTurbo, "Modo Turbo (x2.5 ráfagas)", false, function(e) State.PunchTurbo = e end)
        Sld(tabTurbo, "Golpes por fotograma (máximo)", 1, 200, 24, function(v) State.PunchBurst = v end)
        Sw(tabTurbo, "Auto-ajuste por ping", true, function(e) State.PunchAuto = e end)
        Sw(tabTurbo, "attackTime del Punch a 0 (método real)", true, function(e)
            State.FastAttackTime = e
            if State.FastPunch then FP.SetPunchTime(e) end
        end)
        Sld(tabTurbo, "attackTime (ms, 0 = lo más rápido)", 0, 350, 0, function(v)
            State.AttackTimeMs = v
            if State.FastPunch and State.FastAttackTime then FP.SetPunchTime(true) end
        end)
        Sw(tabTurbo, "Fast Punch Kill (turbo en Auto Kill / Target Kill)", false, function(e)
            State.KillTurbo = e
            if e then FP.SetPunchTime(true) elseif not State.FastPunch then FP.SetPunchTime(false) end
        end)
        Sw(tabTurbo, "Congelar personaje", false, function(e)
            State.PunchFreeze = e
            EX.SetFreeze(e)
        end)
        Sw(tabTurbo, "Guardia anti-giro (anti-twist)", false, function(e)
            State.TwistGuard = e
            if e then EX.GuardStart() else EX.c0 = {} end
        end)
    end
    end)

    ------------------------------------------------------------------
    -- RENDIMIENTO (FPS boost, OLED, panel en vivo)
    ------------------------------------------------------------------
    local tabPerf = NewTab("Rendimiento", "gauge")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabPerf then
        SafeCall(function()
            EX.paragraph = tabPerf:Paragraph({ Title = "Estadísticas en vivo", Desc = "Midiendo..." })
        end)
        Sw(tabPerf, "FPS Boost (por bloques)", false, function(e)
            State.FpsBoost = e
            if e then EX.FpsBoostStart() else EX.FpsBoostStop() end
        end)
        Sw(tabPerf, "Modo OLED (3D apagado)", false, function(e)
            State.OledSaver = e
            EX.SetOled(e)
        end)
        Sw(tabPerf, "Quitar niebla", false, function(e)
            State.FogRemoved = e
            EX.SetFog(e)
        end)
        Sw(tabPerf, "Escudo de popups (+Strength / Durability / Agility)", false, function(e)
            State.PopupShield = e
            if e then EX.ShieldStart() end
        end)
        Drop(tabPerf, "Límite de FPS", { "Sin cambios", "30", "60", "120", "240", "Sin límite" }, "Sin cambios", function(o)
            if o == "Sin cambios" then return end
            EX.SetFpsCap(o == "Sin límite" and 0 or (tonumber(o) or 60))
        end)
        Btn(tabPerf, "Purgar memoria (GC)", EX.Purge)
    end
    end)

    ------------------------------------------------------------------
    -- EXTRAS (vuelo, tamaño, anti-ragdoll, cosméticos)
    ------------------------------------------------------------------
    local tabExtra = NewTab("Extras", "sparkles")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabExtra then
        Sw(tabExtra, "Volar", false, function(e)
            State.Fly = e
            if e then EX.FlyStart() else EX.FlyStop() end
        end)
        Sld(tabExtra, "Velocidad de vuelo", 20, 300, 80, function(v) State.FlySpeed = v end)
        Sw(tabExtra, "Caminar sobre el agua", false, function(e) State.WaterWalk = e end)
        Sw(tabExtra, "Anti-ragdoll", false, function(e)
            State.AntiRagdoll = e
            EX.ApplyAntiRagdoll(e)
        end)
        Sw(tabExtra, "Anti-fling", false, function(e) State.AntiFling = e end)
        Sld(tabExtra, "Tamaño del personaje", 1, 5, 1, function(v)
            State.BodySize = v
            EX.SetSize(v)
        end)
        Sw(tabExtra, "Sin cabeza (solo visual)", false, function(e)
            State.Headless = e
            EX.SetHeadless(e)
        end)
        Sw(tabExtra, "Ocultar pierna derecha (solo visual)", false, function(e)
            State.HideLeg = e
            EX.SetLeg(e)
        end)
        Sw(tabExtra, "Ocultar mi nombre", false, function(e)
            State.HideName = e
            EX.SetHideName(e)
        end)
    end
    end)

    ------------------------------------------------------------------
    -- ESCÁNER DE SERVIDOR
    ------------------------------------------------------------------
    local tabScan = NewTab("Escáner", "radar")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabScan then
        SafeCall(function()
            EX.scanParagraph = tabScan:Paragraph({ Title = "Escáner de servidor", Desc = "Pulsa «Escanear servidor»." })
        end)
        Btn(tabScan, "Escanear servidor", EX.ScanServer)
    end
    end)

    ------------------------------------------------------------------
    -- JUGADORES (stats exactas de otros)
    ------------------------------------------------------------------
    local tabPl = NewTab("Jugadores", "users")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabPl then
        local ddPl = SafeCall(function()
            return tabPl:Dropdown({
                Title = "Jugador",
                Values = PST.Names(),
                Callback = gate(function(o) PST.sel = o; PST.Show() end),
            })
        end)
        SafeCall(function() PST.paragraph = tabPl:Paragraph({ Title = "Stats exactas", Desc = "Elige un jugador." }) end)
        Inp(tabPl, "Buscar jugador por nombre", "nombre o parte del nombre", function(txt)
            local p = FindPlayerByName(txt)
            if p then PST.sel = p.Name; PST.Show() else Notify("Jugadores", "Jugador no encontrado.") end
        end)
        Btn(tabPl, "Ver stats ahora", function() PST.Show() end)
        Btn(tabPl, "Actualizar lista de jugadores", function()
            if ddPl and ddPl.Refresh then pcall(function() ddPl:Refresh(PST.Names()) end) end
        end)
        Btn(tabPl, "Copiar stats al portapapeles", PST.Copy)
        Sw(tabPl, "Actualizar cada segundo", true, function(e) PST.auto = e end)
    end
    end)

    ------------------------------------------------------------------
    -- CALCULADORA (fuerza / durabilidad / renacimientos)
    ------------------------------------------------------------------
    local tabCalc = NewTab("Calculadora", "calculator")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabCalc then
        SafeCall(function()
            CALC.paragraph = tabCalc:Paragraph({
                Title = "Fuerza · Durabilidad · Renacimientos",
                Desc = "Midiendo... espera unos segundos.",
            })
        end)
        Btn(tabCalc, "Ver en notificaciones", CalcNotify)
        Btn(tabCalc, "Reiniciar medición", CalcReset)
    end
    end)

    ------------------------------------------------------------------
    -- RECURSOS y MISIONES (solo lectura)
    ------------------------------------------------------------------
    local tabRes = NewTab("Recursos", "wallet")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabRes then
        SafeCall(function() RES.paragraph = tabRes:Paragraph({ Title = "Recursos y monedas", Desc = "Cargando..." }) end)
        SafeCall(function() RES.qparagraph = tabRes:Paragraph({ Title = "Misiones", Desc = "Cargando..." }) end)
        Btn(tabRes, "Actualizar ahora", function() RES.lastUi = 0; RES.Tick() end)
    end
    end)

    ------------------------------------------------------------------
    -- AJUSTES (color del menú)
    ------------------------------------------------------------------
    local tabSet = NewTab("Ajustes", "settings")
    SafeCall(function() -- si esta pestaña falla, el resto del menú sigue funcionando
    if tabSet then
        Drop(tabSet, "Color del menú", { "Azul", "Rojo", "Blanco", "Verde", "Amarillo" }, "Azul", function(c)
            pcall(function() WindUI:SetTheme(c) end)
        end)
        Sw(tabSet, "Botón flotante para abrir el menú", true, function(e)
            if OPENBTN.gui then OPENBTN.gui.Enabled = e end
        end)
        Btn(tabSet, "Detener script (apagar todo)", function()
            if env.JeanHubDestroy then pcall(env.JeanHubDestroy) end
        end)
    end
    end)
end
    uiReady = true
end
BuildUI()

-- === CONEXIONES y bucles ===
Track(RunService.Stepped:Connect(function()
    if State.Noclip then
        local char = player.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end))

Track(UIS.JumpRequest:Connect(function()
    if State.InfJump then
        local hum = GetHum()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

Track(player.Idled:Connect(function()
    if State.AntiAFK then
        pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end)
    end
end))

local lastFpsTime = tick()
local lastFrames = 0
Track(RunService.Heartbeat:Connect(function()
    local now = tick()
    if now - lastFpsTime >= 1 then
        Perf.Fps = frames - lastFrames
        lastFrames = frames
        lastFpsTime = now
        Perf.Ping = ReadPing()
        UpdateRebirthCounter()
        pcall(CalcTick)
        pcall(EX.PerfTick)
        pcall(RES.Tick)
        pcall(PST.Tick)
    end
end))

task.spawn(function()
    while State.Alive do
        if State.AutoSpinWheel then
            pcall(function()
                local r = RS:FindFirstChild("rEvents")
                local rf = r and r:FindFirstChild("openFortuneWheelRemote")
                if rf then rf:InvokeServer("openFortuneWheel") end
            end)
        end
        task.wait(0.5)
    end
end)

-- === DESTROY ===
env.JeanHubDestroy = function()
    State.Alive = false
    for _, c in ipairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    pcall(XMAS.StopAll)
    State.FreeGifts, State.InstantReps, State.FastPunch, State.AutoCrystal = false, false, false, false
    pcall(FP.SetPunchTime, false)
    pcall(FP.SetRepTime, false)
    HPClear(HP.bars)
    HPClear(HP.boss)
    pcall(EX.Cleanup)
    pcall(function() healthGui:Destroy() end)
    pcall(function() if OPENBTN.gui then OPENBTN.gui:Destroy() end end)
    pcall(function() if Window and Window.Destroy then Window:Destroy() end end)
    env.JeanHubDestroy = nil
    Notify("Hub", "Script detenido correctamente.")
end

Track(player.AncestryChanged:Connect(function()
    if not player:IsDescendantOf(game) then
        pcall(env.JeanHubDestroy)
    end
end))

Notify("JEAN HUB PRIV v1", "Cargado correctamente. Créditos: Jean.")
end, function(e) return debug.traceback(tostring(e), 2) end)
if not __bootOk then
    warn("[Jean Hub] ERROR AL INICIAR:\n" .. tostring(__bootErr))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Jean Hub: error", Text = tostring(__bootErr):sub(1, 200), Duration = 20 })
    end)
    pcall(function() if setclipboard then setclipboard(tostring(__bootErr)) end end)
end
-- >>> FIN: ya pegaste las 9 partes <<<
