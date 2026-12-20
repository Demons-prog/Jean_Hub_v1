-- >>> PARTE 1/6 <<<
--==================================================
-- JEAN HUB PRIV v1 (WINDUI) - Completo y corregido
-- UI: WindUI | Créditos: Jean
-- Pega las 5 partes EN ORDEN, una debajo de otra, en un solo archivo.
--==================================================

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

-- === JUEGO ===
local MUSCLE_LEGENDS_PLACE_ID = 3623096087

if game.PlaceId ~= MUSCLE_LEGENDS_PLACE_ID then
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
    BossUnknown = true, ChristmasMode = false, ChristmasAll = false,
}

local Connections = {}
local function Track(c) table.insert(Connections, c); return c end

-- === CARGAR WINDUI ===
local WindUI
do
    local ok, lib = pcall(function()
        return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
    end)
    if ok and lib then WindUI = lib end
end
if not WindUI then
    return warn("[Hub] No se pudo cargar WindUI.")
end

local function Notify(titulo, texto)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = titulo, Text = texto, Duration = 4 })
    end)
end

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
            t.Parent = char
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
    if #missing == 0 th