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
    RepBatch = 60, RepDelay = 0.03,
    RebirthTargetEnabled = false, RebirthTargetValue = 0,
    FpsBoost = false, OledSaver = false, FogRemoved = false, PopupShield = false,
    Fly = false, FlySpeed = 80, WaterWalk = false, AntiRagdoll = false, AntiFling = false,
    BodySize = nil, Headless = false, HideLeg = false, HideName = false,
    ToolName = "Weight", FastAttackTime = true, AttackTimeMs = 0, PunchAuto = true,
    InstantReps = false, FreeGifts = false, AutoCrystal = false, CrystalName = nil,
    BestPerk = nil, BestCount = 12,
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

-- === AUTO REP ===
local REP_MODES = {
    normal = { batch = 55,  delay = 0.05 },
    fast   = { batch = 100, delay = 0.05 },
    ultra  = { batch = 100, delay = 0.01 },
}

local repThread = nil
local function StopAutoRep()
    State.AutoRepFarm = false
    Perf.Lag = false
    if repThread then
        pcall(task.cancel, repThread)
        repThread = nil
    end
end

local function StartAutoRep()
    if repThread then pcall(task.cancel, repThread); repThread = nil end
    State.AutoRepFarm = true
    repThread = task.spawn(function()
        -- Nunca se detiene por sí solo (Normal / Fast / Ultra / Custom): solo se pausa si el
        -- ping llega a 5000 ms y se reanuda en cuanto baja a 500 ms o menos.
        local nextPing, paused = 0, false
        while State.Alive and State.AutoRepFarm do
            local ok = pcall(function()
                local now = os.clock()
                if now >= nextPing then
                    nextPing = now + 0.5
                    local p = ReadPing() or 0
                    if not paused and p >= 5000 then
                        paused = true
                        Notify("Auto Rep", "Ping de " .. math.floor(p) .. " ms: pausado hasta que baje a 500 ms.")
                    elseif paused and p <= 500 then
                        paused = false
                        Notify("Auto Rep", "Ping normalizado: farmeo reanudado.")
                    end
                    Perf.Lag = paused
                end
                if paused then
                    task.wait(0.5)
                else
                    local m = (State.RepMode == "custom") and { batch = State.RepBatch, delay = State.RepDelay }
                        or REP_MODES[State.RepMode] or REP_MODES.normal
                    FireRep(m.batch)
                    task.wait(m.delay)
                end
            end)
            if not ok then task.wait(0.1) end -- si algo falla, sigue en el siguiente ciclo
        end
    end)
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

-- Equipa hasta "count" mascotas por nombre
local function EquipPetsByName(names, count)
    local folder = player:FindFirstChild("petsFolder")
    local eq = GetEquipRemote()
    if not folder or not eq then return end
    local equipped = GetEquippedSet()
    local n = 0
    local function try(pet)
        if not equipped[pet] then CallRemote(eq, "equipPet", pet) end
        n = n + 1
        return n >= count
    end
    for _, want in ipairs(names) do
        for _, sub in ipairs(folder:GetChildren()) do
            if sub:IsA("Folder") then
                for _, pet in ipairs(sub:GetChildren()) do
                    if pet.Name == want and try(pet) then return end
                end
            elseif sub.Name == want and try(sub) then
                return
            end
        end
    end
end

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
    labels = { "% ganancia de fuerza", "% velocidad de reps", "fuerza (flat)", "durabilidad (flat)",
        "agilidad (flat)", "daño", "% daño a bosses", "% XP de mascotas" },
    map = {
        ["% ganancia de fuerza"] = "strengthGainPercent", ["% velocidad de reps"] = "repTimeBoostPercent",
        ["fuerza (flat)"] = "strength", ["durabilidad (flat)"] = "durability", ["agilidad (flat)"] = "agility",
        ["daño"] = "damage", ["% daño a bosses"] = "bossDamagePercent", ["% XP de mascotas"] = "petXpGainPercent",
    },
    auraWarned = false,
}

function BEST.Perk(item, perk)
    local pf = item:FindFirstChild("perksFolder")
    local v = pf and pf:FindFirstChild(perk)
    return v and ToNum(v.Value) or 0
end

function BEST.EquipPets(perk, count, silent)
    local eq = GetEquipRemote()
    if not eq then
        if not silent then Notify("Mascotas", "Remote de equipar no encontrado.") end
        return 0
    end
    local pets = GetAllPets()
    table.sort(pets, function(a, b)
        local va, vb = BEST.Perk(a, perk), BEST.Perk(b, perk)
        if va ~= vb then return va > vb end
        return BEST.Perk(a, "strength") > BEST.Perk(b, "strength")
    end)
    local equipped, n = GetEquippedSet(), 0
    for _, p in ipairs(pets) do
        if n >= count then break end
        if BEST.Perk(p, perk) > 0 then
            if not equipped[p] then
                CallRemote(eq, "equipPet", p)
                task.wait(0.05)
            end
            n = n + 1
        end
    end
    if not silent then
        Notify("Mascotas", n > 0 and ("Equipando " .. n .. " por «" .. perk .. "»") or "No hay mascotas con ese perk.")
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
-- >>> FIN PARTE 1 (sigue la Parte 2) <<<
