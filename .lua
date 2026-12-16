--==================================================
-- ISAÍAS HUB PRIV v3 (WINDUI)
-- Fast Punch real · Gimnasio Cero Grados · Navidad completa
-- PARTE 1/5
--==================================================

local env = (getgenv and getgenv()) or _G
if env.IsaiasHubDestroy then pcall(env.IsaiasHubDestroy) end -- evita cargas duplicadas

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
    AutoRepFarm = false, RepMode = "normal", RepBatch = 60, RepDelay = 0.03,
    AutoSell = { Enabled = false, SelectedPets = {}, KeepOnePerType = false },
    AutoEvo = { Enabled = false, SelectedPets = {}, KeepOneBase = false },
    AutoFarmBoss = false,
    BossSelection = {
        Boss1 = true, Boss2 = true, Boss3 = true, Boss4 = true, Boss5 = true, RainbowBoss = true,
        ["Cookie Crusher"] = true, ["Frostfang Yeti"] = true, ["Peppermint Commander"] = true,
        ["Krampus Warlord"] = true, ["North Star Titan"] = true,
    },
    XmasBossAll = true,
    AutoFarmingNormal = false, AutoFarmingRebirth = false, FastRebirth = false,
    AutoKill = false, AutoWhitelistFriends = true,
    AutoKillWhitelist = {}, -- por UserId
    -- puños
    FastPunch = false, PunchBurst = 20, PunchTurbo = false, PunchFreeze = false,
    TwistGuard = false, KillTurbo = false,
    SpamPack = false, SpamPackType = "dano",
    ShowHealth = false, ShowOwnHP = true, ShowBossHP = false,
    RebirthBoost = true, RebirthTargetEnabled = false, RebirthTargetValue = 0,
    ReequipWeightAfterRebirth = true, AntiLag = false,
    KillTarget = nil, KillTargetEnabled = false,
    AutoSpinWheel = false, AntiAFK = true,
    Noclip = false, InfJump = false,
    AutoEquipWeight = false, TrainTool = "weight",
    WalkSpeed = nil, JumpPower = nil,
    BossBehind = false, BossHitbox = 12,
    -- gimnasio Cero Grados
    GymAuto = false, GymMachine = "any",
    -- Navidad
    XmasBoss = false, XmasChest = false, XmasKeys = false, XmasGinger = false,
    XmasQuest = false, XmasDuel = false, AdventClaim = false, FreeGifts = false,
    -- extras
    FpsBoost = false, OledSaver = false, FogRemoved = false, PopupShield = false,
    Fly = false, FlySpeed = 80, WaterWalk = false, AntiRagdoll = false, AntiFling = false,
    BodySize = nil, Headless = false, HideLeg = false, HideName = false,
    PortalPos = nil, GymPos = nil,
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

-- ráfaga de n golpes (ambas manos)
local function BurstPunch(n)
    local ev = GetMuscleEvent()
    if not ev then return end
    pcall(function()
        for _ = 1, n do
            ev:FireServer("punch", "leftHand")
            ev:FireServer("punch", "rightHand")
        end
    end)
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

-- Equipa la herramienta de entrenamiento elegida (Weight, Pushups, Situps, Handstands)
local function EquipWeightOnce()
    local bp = player:FindFirstChild("Backpack")
    local char = player.Character
    if not bp or not char then return end
    local want = State.TrainTool or "weight"
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and string.find(string.lower(t.Name), want, 1, true) then return end
    end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and string.find(string.lower(t.Name), want, 1, true) then
            t.Parent = char
            return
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

-- Pulsa un botón de la interfaz del juego (si el executor lo permite)
local function ClickGui(btn)
    local fired = false
    for _, sigName in ipairs({ "MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up" }) do
        local sig = btn[sigName]
        if type(firesignal) == "function" then
            if pcall(firesignal, sig) then fired = true end
        elseif type(getconnections) == "function" then
            pcall(function()
                for _, c in ipairs(getconnections(sig)) do c:Fire() end
            end)
            fired = true
        end
    end
    return fired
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

-- >>> FIN PARTE 1 (sigue la Parte 2) <<<
-- >>> PARTE 2/5 <<<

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
        local nextPing, lag = 0, false
        while State.Alive and State.AutoRepFarm do
            local now = os.clock()
            if now >= nextPing then
                nextPing = now + 0.5
                local p = ReadPing() or 0
                if p > 500 then lag = true elseif p <= 250 then lag = false end
                Perf.Lag = lag
            end
            if lag then
                task.wait(0.2)
            else
                local m = (State.RepMode == "custom") and { batch = State.RepBatch, delay = State.RepDelay }
                    or REP_MODES[State.RepMode] or REP_MODES.normal
                FireRep(m.batch)
                task.wait(m.delay)
            end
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

local function EquipRebirthBoost()
    local found = 0
    for _ = 1, 3 do
        local n, targets = EquipOwned(IsRebirthItem, 12)
        found = n
        if n == 0 or AnyEquipped(targets) then break end
        task.wait(0.25)
        if AnyEquipped(targets) then break end
    end
    local auraOk = false
    pcall(function() auraOk = EquipRebirthAura() end)
    if found == 0 and not auraOk and not boostWarned then
        boostWarned = true
        Notify("Rebirth", "No se encontró ningún pet/aura de renacimientos en tu inventario.")
    end
    return found
end

-- >>> FIN PARTE 2 (sigue la Parte 3) <<<
-- >>> PARTE 3/5 <<<

-- === FAST PUNCH (muy rápido) ===
-- 1) Dispara una ráfaga de golpes en CADA fotograma (Heartbeat), no con pausas.
-- 2) Baja el valor "attackTime" de tu herramienta Punch (en tu cliente), que es
--    el enfriamiento que usa el juego para limitar tus golpes.
-- El servidor puede tener su propio límite: eso no se puede saltar desde aquí.
local punchConn, punchOrig = nil, nil

local function GetPunchTool()
    local char = player.Character
    local t = char and char:FindFirstChild("Punch")
    if t then return t end
    local bp = player:FindFirstChild("Backpack")
    return bp and bp:FindFirstChild("Punch")
end

local function SetPunchSpeed(on)
    local tool = GetPunchTool()
    local v = tool and tool:FindFirstChild("attackTime")
    if not v or not v:IsA("ValueBase") then return end
    if on then
        if punchOrig == nil then punchOrig = v.Value end
        pcall(function() v.Value = 0 end)
    elseif punchOrig ~= nil then
        pcall(function() v.Value = punchOrig end)
        punchOrig = nil
    end
end

local function StopFastPunch()
    State.FastPunch = false
    if punchConn then
        pcall(function() punchConn:Disconnect() end)
        punchConn = nil
    end
    SetPunchSpeed(false)
end

local function StartFastPunch()
    if punchConn then return end
    State.FastPunch = true
    local lastTweak = 0
    punchConn = RunService.Heartbeat:Connect(function()
        if not State.Alive or not State.FastPunch then
            return StopFastPunch()
        end
        local ev = GetMuscleEvent()
        if not ev then return end

        local now = os.clock()
        if now - lastTweak > 0.5 then
            lastTweak = now
            SetPunchSpeed(true)
        end

        local hum = GetHum()
        if hum and hum.Health > 0 then
            local char = player.Character
            local tool = char and char:FindFirstChild("Punch")
            if not tool then
                local bp = player:FindFirstChild("Backpack")
                tool = bp and bp:FindFirstChild("Punch")
                if tool then pcall(function() hum:EquipTool(tool) end) end
            elseif tool.Parent == char then
                pcall(function() tool:Activate() end)
            end
        end

        if (Perf.Ping or 0) > 900 and frames % 2 == 0 then return end -- red muy mala: un fotograma sí, otro no
        local n = (State.PunchBurst or 20) * (State.PunchTurbo and 3 or 1)
        pcall(function()
            for _ = 1, n do
                ev:FireServer("punch", "leftHand")
                ev:FireServer("punch", "rightHand")
            end
        end)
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

-- Lista de bosses: arena de playa, tag BossEventBoss y bosses navideños (tag ChristmasBoss)
local function GetBossList()
    local list, seen = {}, {}
    local function add(c, allowUnknown)
        if seen[c] then return end
        local sel = State.BossSelection[c.Name]
        if sel or (allowUnknown and sel == nil and State.XmasBossAll) then
            seen[c] = true
            list[#list + 1] = c
        end
    end
    local ev = Workspace:FindFirstChild("Events")
    local arena = ev and ev:FindFirstChild("BossArena")
    if arena then
        for _, c in ipairs(arena:GetChildren()) do
            if c:IsA("Model") then add(c, false) end
        end
    end
    for _, c in ipairs(CollectionService:GetTagged("BossEventBoss")) do add(c, false) end
    for _, c in ipairs(CollectionService:GetTagged("ChristmasBoss")) do
        if c:IsDescendantOf(Workspace) then add(c, true) end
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
    if lh and rh and type(firetouchinterest) == "function" then
        pcall(function()
            firetouchinterest(hitbox, rh, 0); firetouchinterest(hitbox, rh, 1)
            firetouchinterest(hitbox, lh, 0); firetouchinterest(hitbox, lh, 1)
        end)
    end
    BurstPunch(State.PunchTurbo and 12 or 3)
    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
end

local ChestSeen = setmetatable({}, { __mode = "k" })

local function FindChest()
    for _, c in ipairs(CollectionService:GetTagged("BossEventChest")) do
        if c:IsDescendantOf(Workspace) and not ChestSeen[c] then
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
            hrp.CFrame = CFrame.lookAt(part.Position + Vector3.new(0, 3, 4), part.Position)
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
    task.spawn(function()
        while State.Alive and State.AutoFarmBoss do
            pcall(function()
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
                if not best then return end
                local hb = best:FindFirstChild("BossDamageHitbox", true)
                if not (hb and hb:IsA("BasePart")) then hb = MakeHitbox(best) end
                if hb then AttackTarget(best, hb) end
            end)
            task.wait(0.02)
        end
    end)
end

-- === REBIRTH (corregido) ===
-- Soporta RemoteEvent y RemoteFunction, evita bucles duplicados y apaga los otros modos.
local REBIRTH_PACK_PETS = {"Swift Samurai","Omega Overlord","Mythic Boss Pet","Legendary Boss Pet","Rainbow Boss Pet","Zeus Spark","Epic Boss Pet"}
local REBIRTH_FLAGS = { "AutoFarmingNormal", "AutoFarmingRebirth", "FastRebirth" }
local rebirthRunning = {}

local function DoRebirthLoop(flagKey, usePacks, fast)
    if rebirthRunning[flagKey] then return end
    for _, k in ipairs(REBIRTH_FLAGS) do
        if k ~= flagKey and State[k] then State[k] = false end
    end
    rebirthRunning[flagKey] = true
    task.spawn(function()
        while State.Alive and State[flagKey] do
            local _, curReb = GetStats()
            if State.RebirthTargetEnabled and State.RebirthTargetValue > 0 and curReb >= State.RebirthTargetValue then
                State[flagKey] = false
                Notify("Rebirth", "Meta alcanzada: " .. FormatNum(curReb))
                break
            end
            if usePacks then pcall(function() EquipPetsByName(REBIRTH_PACK_PETS, 12) end) end
            if State.RebirthBoost then pcall(EquipRebirthBoost) end
            task.wait(fast and 0.1 or 0.5)
            local need = GetRequiredStrength(select(2, GetStats()))
            while State.Alive and State[flagKey] and (GetStats()) < need do
                FireRep(fast and 100 or 31)
                task.wait(fast and 0.01 or 0.05)
            end
            if not (State.Alive and State[flagKey]) then break end

            local _, before = GetStats()
            local rEvents = RS:FindFirstChild("rEvents")
            local rr = rEvents and rEvents:FindFirstChild("rebirthRemote")
            if not rr then
                Notify("Rebirth", "rebirthRemote no encontrado.")
                State[flagKey] = false
                break
            end
            local attempts = 0
            repeat
                pcall(function()
                    if rr:IsA("RemoteFunction") then rr:InvokeServer("rebirthRequest")
                    else rr:FireServer("rebirthRequest") end
                end)
                task.wait(fast and 0.1 or 0.3)
                attempts = attempts + 1
            until select(2, GetStats()) > before or not State[flagKey] or attempts > 20

            if State.ReequipWeightAfterRebirth then
                task.wait(0.5)
                pcall(EquipWeightOnce)
            end
            task.wait(fast and 0.3 or 1)
        end
        rebirthRunning[flagKey] = nil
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

-- >>> FIN PARTE 3 (sigue la Parte 4) <<<
-- >>> PARTE 4/5 <<<

-- === JUGADORES / KILL ===
-- IsFriendsWith es una consulta web: se guarda en caché para no saturar.
local friendCache = {}
local function IsWhitelisted(plr)
    if State.AutoKillWhitelist[plr.UserId] then return true end
    if not State.AutoWhitelistFriends then return false end
    local f = friendCache[plr.UserId]
    if f == nil then
        friendCache[plr.UserId] = false
        task.spawn(function()
            local ok, r = pcall(function() return player:IsFriendsWith(plr.UserId) end)
            friendCache[plr.UserId] = (ok and r) and true or false
        end)
        return true -- mientras se consulta, se protege por seguridad
    end
    return f
end

-- Golpe de kill: 1 golpe normal o ráfaga de 16 con "Fast Punch Kill (turbo)"
local function KillPunch()
    if State.KillTurbo then BurstPunch(16) else FirePunch() end
end

local killThread = nil
local function StartAutoKill()
    if killThread then return end
    killThread = task.spawn(function()
        while State.Alive and (State.AutoKill or State.KillTargetEnabled) do
            pcall(function()
                local char = GetCharacter()
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end

                local function hit(plr)
                    local thrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
                    if not (thrp and hum and hum.Health > 0) then return false end
                    hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 2)
                    task.wait(State.KillTurbo and 0.02 or 0.05)
                    if hum.Health > 0 then
                        KillPunch()
                        local punch = char:FindFirstChild("Punch") or (player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("Punch"))
                        if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
                    end
                    return true
                end

                if State.KillTargetEnabled and State.KillTarget then
                    local targetPlr = Players:FindFirstChild(State.KillTarget)
                    if targetPlr and targetPlr ~= player and hit(targetPlr) then return end
                end

                if State.AutoKill then
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= player and not IsWhitelisted(plr) and hit(plr) then break end
                    end
                end
            end)
            task.wait(State.KillTurbo and 0.03 or 0.1)
        end
        killThread = nil
    end)
end

-- =====================================================================
-- NAVIDAD (XM): usa los tags reales del juego
--   ChristmasBoss / ChristmasBossSpawn / ChristmasBossChestSpot
--   ChristmasHouseChestSpot / ChristmasHouseKey
--   ChristmasGingerbread / ChristmasGingerbreadSpawn
--   ChristmasQuestSpot (27) / ChristmasDuelPad / AdventCalendarPrompt
-- =====================================================================
local XM = { seen = setmetatable({}, { __mode = "k" }), waitAt = {} }
XM.TAGS = {
    "ChristmasBoss", "ChristmasBossSpawn", "ChristmasBossChestSpot", "ChristmasHouseChestSpot",
    "ChristmasHouseKey", "ChristmasQuestSpot", "ChristmasGingerbreadSpawn", "ChristmasGingerbread",
    "ChristmasDuelPad", "AdventCalendarPrompt",
}

function XM.Tagged(tag)
    local out = {}
    for _, o in ipairs(CollectionService:GetTagged(tag)) do
        if o:IsDescendantOf(Workspace) then out[#out + 1] = o end
    end
    return out
end

function XM.Prompt(o)
    if not o then return nil end
    if o:IsA("ProximityPrompt") then return o end
    return o:FindFirstChildWhichIsA("ProximityPrompt", true)
end

function XM.Due(o, cd)
    local t = XM.seen[o]
    return t == nil or os.clock() - t >= cd
end
function XM.Stamp(o) XM.seen[o] = os.clock() end

function XM.Nearest(list, filter)
    local hrp = GetHRP()
    local best, bd = nil, math.huge
    for _, o in ipairs(list) do
        if not filter or filter(o) then
            local p = PosOf(o)
            if p then
                local d = hrp and (hrp.Position - p).Magnitude or 0
                if d < bd then best, bd = o, d end
            end
        end
    end
    return best, bd
end

function XM.GoTo(o, offset)
    local hrp = GetHRP()
    local pos = PosOf(o)
    if not hrp or not pos then return false end
    hrp.CFrame = CFrame.new(pos + (offset or Vector3.new(0, 4, 0)))
    hrp.AssemblyLinearVelocity = Vector3.zero
    return true
end

function XM.Touch(o)
    local hrp = GetHRP()
    if not hrp or type(firetouchinterest) ~= "function" then return end
    local function t(p)
        pcall(function() firetouchinterest(hrp, p, 0); firetouchinterest(hrp, p, 1) end)
    end
    if o:IsA("BasePart") then return t(o) end
    local n = 0
    for _, p in ipairs(o:GetDescendants()) do
        if p:IsA("BasePart") then
            t(p)
            n = n + 1
            if n >= 12 then break end
        end
    end
end

-- teletransporta, pulsa el prompt (si hay) y toca las piezas
function XM.Interact(o)
    if not XM.GoTo(o, Vector3.new(0, 3, 3)) then return false end
    task.wait(0.15)
    local pr = XM.Prompt(o)
    if pr and pr.Enabled then
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, pr)
        else
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, pr.KeyboardKeyCode, false, game)
                task.wait(0.1)
                VirtualInputManager:SendKeyEvent(false, pr.KeyboardKeyCode, false, game)
            end)
        end
    end
    XM.Touch(o)
    return true
end

function XM.Attack(o)
    local hb = o:IsA("BasePart") and o or o:FindFirstChild("BossDamageHitbox", true)
    if not (hb and hb:IsA("BasePart")) then hb = MakeHitbox(o) end
    if hb then AttackTarget(o, hb) end
end

-- espera en el punto de aparición más cercano de un tag (cada 6 s)
function XM.Wait(tag)
    local now = os.clock()
    if now - (XM.waitAt[tag] or 0) < 6 then return end
    XM.waitAt[tag] = now
    local o = XM.Nearest(XM.Tagged(tag))
    if o then XM.GoTo(o) end
end

-- Duelo navideño (sin confirmar): va al pad y spamea el ataque mientras la GUI de duelo está activa
function XM.Duel()
    local pg = player:FindFirstChild("PlayerGui")
    local gui = pg and pg:FindFirstChild("ChristmasDuels")
    if gui and gui:IsA("ScreenGui") and gui.Enabled then
        local re = RS:FindFirstChild("rEvents")
        local atk = re and re:FindFirstChild("christmasDuelAttack")
        if atk and atk:IsA("RemoteEvent") then
            pcall(function() for _ = 1, 5 do atk:FireServer() end end)
        end
    end
    for _, o in ipairs(XM.Tagged("ChristmasDuelPad")) do
        if XM.Due(o, 20) then
            XM.Stamp(o)
            XM.Interact(o)
            return
        end
    end
end

-- Un paso del bucle principal; devuelve true si estuvo atacando (para ir más rápido)
function XM.Step()
    if State.XmasChest then
        for _, tag in ipairs({ "ChristmasBossChestSpot", "ChristmasHouseChestSpot" }) do
            for _, o in ipairs(XM.Tagged(tag)) do
                local pr = XM.Prompt(o)
                if pr and pr.Enabled and XM.Due(o, 12) then
                    XM.Stamp(o)
                    XM.Interact(o)
                    return true
                end
            end
        end
    end
    if State.XmasKeys then
        for _, o in ipairs(XM.Tagged("ChristmasHouseKey")) do
            if XM.Due(o, 4) then
                XM.Stamp(o)
                XM.Interact(o)
                return true
            end
        end
    end
    if State.XmasBoss then
        local best, bd = nil, math.huge
        local hrp = GetHRP()
        for _, b in ipairs(XM.Tagged("ChristmasBoss")) do
            if State.BossSelection[b.Name] ~= false then
                local hp = GetBossHealth(b)
                if hp == nil or hp > 0 then
                    local p = PosOf(b)
                    local d = (hrp and p) and (hrp.Position - p).Magnitude or 0
                    if d < bd then best, bd = b, d end
                end
            end
        end
        if best then
            XM.Attack(best)
            return true
        end
        XM.Wait("ChristmasBossSpawn")
    end
    if State.XmasGinger then
        for _, g in ipairs(XM.Tagged("ChristmasGingerbread")) do
            local hp = GetBossHealth(g)
            if hp == nil or hp > 0 then
                XM.Attack(g)
                return true
            end
        end
        XM.Wait("ChristmasGingerbreadSpawn")
    end
    if State.XmasQuest then
        for _, o in ipairs(XM.Tagged("ChristmasQuestSpot")) do
            if XM.Due(o, 45) then
                XM.Stamp(o)
                XM.Interact(o)
                task.wait(0.25)
                break
            end
        end
    end
    if State.XmasDuel then XM.Duel() end
    return false
end

function XM.Run()
    if XM.thread then return end
    XM.thread = task.spawn(function()
        while State.Alive and (State.XmasBoss or State.XmasChest or State.XmasKeys or State.XmasGinger
            or State.XmasQuest or State.XmasDuel) do
            local busy = false
            pcall(function() busy = XM.Step() end)
            task.wait(busy and 0.03 or 0.4)
        end
        XM.thread = nil
    end)
end

-- Botones "Claim / Reclamar" de menús de adviento, regalos y recompensas diarias
function XM.IsClaim(b)
    local t = ""
    if b:IsA("TextButton") then t = b.Text end
    if t == "" then
        for _, d in ipairs(b:GetDescendants()) do
            if d:IsA("TextLabel") then t = t .. " " .. d.Text end
        end
    end
    t = string.lower(t)
    return t:find("claim", 1, true) or t:find("reclam", 1, true) or t:find("collect", 1, true)
end

function XM.ClaimGuis()
    local pg = player:FindFirstChild("PlayerGui")
    if not pg then return 0 end
    local n = 0
    for _, g in ipairs(pg:GetChildren()) do
        if g:IsA("ScreenGui") and g.Enabled then
            local name = string.lower(g.Name)
            local good = name:find("advent", 1, true) or name:find("daily", 1, true) or name:find("freegift", 1, true)
                or name:find("reward", 1, true) or name:find("christmas", 1, true)
            local bad = name:find("shop", 1, true) or name:find("pack", 1, true) or name:find("stock", 1, true)
            if good and not bad then
                for _, b in ipairs(g:GetDescendants()) do
                    if b:IsA("GuiButton") and b.Visible and XM.IsClaim(b) then
                        if ClickGui(b) then n = n + 1 end
                    end
                end
            end
        end
    end
    return n
end

function XM.ClaimRun()
    if XM.claimThread then return end
    XM.claimThread = task.spawn(function()
        local lastGift, lastOpen = 0, 0
        while State.Alive and (State.AdventClaim or State.FreeGifts) do
            pcall(function()
                if State.AdventClaim then
                    local n = XM.ClaimGuis()
                    if n == 0 and os.clock() - lastOpen > 120 then
                        lastOpen = os.clock()
                        local o = XM.Nearest(XM.Tagged("AdventCalendarPrompt"))
                        if o then XM.Interact(o) end
                    end
                end
                if State.FreeGifts and os.clock() - lastGift > 60 then
                    lastGift = os.clock()
                    local re = RS:FindFirstChild("rEvents")
                    local rf = re and re:FindFirstChild("freeGiftClaimRemote")
                    if rf and rf:IsA("RemoteFunction") then
                        for i = 1, 8 do -- gift1 ... gift8 (giftNumber)
                            pcall(function() rf:InvokeServer(i) end)
                            task.wait(0.2)
                        end
                    end
                end
            end)
            task.wait(3)
        end
        XM.claimThread = nil
    end)
end

function XM.ScanText()
    local lines = {}
    for _, tag in ipairs(XM.TAGS) do
        lines[#lines + 1] = string.format("%s: %d", tag, #XM.Tagged(tag))
    end
    for _, b in ipairs(XM.Tagged("ChristmasBoss")) do
        local hp = GetBossHealth(b)
        lines[#lines + 1] = string.format("  Boss %s | HP %s", b.Name, hp and FormatNum(hp) or "?")
    end
    return table.concat(lines, "\n")
end

-- teletransporte al objeto más cercano de un tag
function XM.TP(tag)
    local o = XM.Nearest(XM.Tagged(tag))
    if o and XM.GoTo(o) then return true end
    Notify("Navidad", "No hay objetos activos de " .. tag .. ".")
    return false
end

function XM.Listen()
    local re = RS:FindFirstChild("rEvents")
    local function hook(name, msg)
        local r = re and re:FindFirstChild(name)
        if r and r:IsA("RemoteEvent") then
            Track(r.OnClientEvent:Connect(function()
                if State.XmasChest or State.XmasKeys or State.XmasBoss then Notify("Navidad", msg) end
            end))
        end
    end
    hook("christmasBossChestOpened", "Cofre de jefe abierto.")
    hook("christmasHouseChestOpened", "Cofre de la casa abierto.")
    hook("christmasHouseKeyCollected", "Llave de la casa recogida.")
    pcall(function()
        local pk = RS:FindFirstChild("packages")
        local net = pk and pk:FindFirstChild("Net")
        local m = net and net:FindFirstChild("RE/GymMasteryLevelUp")
        if m and m:IsA("RemoteEvent") then
            Track(m.OnClientEvent:Connect(function() Notify("Gimnasio", "¡Subió la maestría del gimnasio!") end))
        end
    end)
end

-- =====================================================================
-- GIMNASIO CERO GRADOS (GY): Squat, Lift y otras máquinas
-- Busca máquinas dentro de Workspace.ZeroDegreesGym (y machinesFolder si existe),
-- las usa con prompt / asiento / machineInteractRemote y hace reps mientras
-- "machineInUse" indique que estás usando una.
-- =====================================================================
local GY = { cache = nil, cacheT = 0, bad = setmetatable({}, { __mode = "k" }), warnT = 0 }
GY.KEYS = {
    lift = { "lift", "deadlift", "bench", "press", "rack" },
    other = { "pull", "curl", "row", "treadmill", "cable", "dumbbell", "barbell" },
}

function GY.Kind(n)
    if n:find("squat", 1, true) then return "squat" end
    for _, k in ipairs(GY.KEYS.lift) do
        if n:find(k, 1, true) then return "lift" end
    end
    for _, k in ipairs(GY.KEYS.other) do
        if n:find(k, 1, true) then return "other" end
    end
    return nil
end

function GY.Roots()
    local roots = {}
    local z = Workspace:FindFirstChild("ZeroDegreesGym")
    if z then roots[#roots + 1] = z end
    local mf = Workspace:FindFirstChild("machinesFolder")
    if mf then roots[#roots + 1] = mf end
    return roots
end

function GY.Scan(force)
    if not force and GY.cache and os.clock() - GY.cacheT < 15 then return GY.cache end
    local out, hit = {}, {}
    for _, root in ipairs(GY.Roots()) do
        for _, o in ipairs(root:GetDescendants()) do
            if (o:IsA("Model") or o:IsA("BasePart")) and not o:FindFirstAncestor("IceUpgrades") then
                local kind = GY.Kind(string.lower(o.Name))
                if kind and not (o.Parent and hit[o.Parent]) then
                    hit[o] = true
                    out[#out + 1] = {
                        inst = o, name = o.Name, kind = kind,
                        seat = o:FindFirstChildWhichIsA("Seat", true) or o:FindFirstChildWhichIsA("VehicleSeat", true)
                            or o:FindFirstChild("interactSeat", true),
                        prompt = o:FindFirstChildWhichIsA("ProximityPrompt", true),
                    }
                end
            end
        end
    end
    GY.cache, GY.cacheT = out, os.clock()
    return out
end

function GY.Filter(mode)
    local out = {}
    for _, m in ipairs(GY.Scan()) do
        if m.inst.Parent and (mode == "any" or m.kind == mode) then out[#out + 1] = m end
    end
    return out
end

function GY.InUse()
    local v = player:FindFirstChild("machineInUse")
    return v ~= nil and v.Value ~= nil
end

-- intenta usar una máquina; true si "machineInUse" confirma que estás en ella
function GY.Use(m)
    local hrp, hum = GetHRP(), GetHum()
    if not hrp or not hum or not m.inst.Parent then return false end
    local target = m.seat or m.inst
    local pos = PosOf(target) or PosOf(m.inst)
    if not pos then return false end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
    hrp.AssemblyLinearVelocity = Vector3.zero
    task.wait(0.2)
    if GY.InUse() then return true end
    if m.prompt and m.prompt.Parent and type(fireproximityprompt) == "function" then
        pcall(fireproximityprompt, m.prompt)
        task.wait(0.4)
        if GY.InUse() then return true end
    end
    if m.seat and m.seat:IsA("Seat") then
        pcall(function() m.seat:Sit(hum) end)
        task.wait(0.4)
        if GY.InUse() then return true end
    end
    local re = RS:FindFirstChild("rEvents")
    local rf = re and re:FindFirstChild("machineInteractRemote")
    if rf and rf:IsA("RemoteFunction") then
        for _, arg in ipairs({ m.seat or m.inst, m.inst }) do
            pcall(function() rf:InvokeServer("useMachine", arg) end)
            task.wait(0.4)
            if GY.InUse() then return true end
        end
    end
    return GY.InUse()
end

function GY.Nearest(mode)
    local hrp = GetHRP()
    local best, bd = nil, math.huge
    for _, m in ipairs(GY.Filter(mode)) do
        local bt = GY.bad[m.inst]
        if not bt or os.clock() - bt > 30 then
            local p = PosOf(m.inst)
            if p then
                local d = hrp and (hrp.Position - p).Magnitude or 0
                if d < bd then best, bd = m, d end
            end
        end
    end
    return best
end

function GY.UseNearest(mode)
    local m = GY.Nearest(mode or "any")
    if not m then return Notify("Gimnasio", "No encontré máquinas. Usa «Escanear máquinas».") end
    if GY.Use(m) then
        Notify("Gimnasio", "Usando: " .. m.name)
    else
        GY.bad[m.inst] = os.clock()
        Notify("Gimnasio", "No pude usar: " .. m.name)
    end
end

function GY.Run()
    if GY.thread then return end
    GY.thread = task.spawn(function()
        while State.Alive and State.GymAuto do
            pcall(function()
                if GY.InUse() then
                    FireRep(State.RepBatch)
                    return
                end
                local m = GY.Nearest(State.GymMachine)
                if not m then
                    if os.clock() - GY.warnT > 20 then
                        GY.warnT = os.clock()
                        Notify("Gimnasio", "No hay máquinas disponibles (¿estás en Cero Grados?).")
                    end
                    return
                end
                if not GY.Use(m) then GY.bad[m.inst] = os.clock() end
            end)
            task.wait(0.05)
        end
        GY.thread = nil
    end)
end

function GY.Text()
    local list = GY.Scan(true)
    if #list == 0 then return "No se encontraron máquinas en ZeroDegreesGym." end
    local lines = { #list .. " máquinas encontradas:" }
    for i = 1, math.min(#list, 25) do
        local m = list[i]
        lines[#lines + 1] = string.format("%s | %s%s%s", m.kind, m.name,
            m.seat and " [asiento]" or "", m.prompt and " [prompt]" or "")
    end
    return table.concat(lines, "\n")
end

function GY.GoModel(childName)
    local z = Workspace:FindFirstChild("ZeroDegreesGym")
    local o = z and (childName and z:FindFirstChild(childName, true) or z)
    local hrp = GetHRP()
    local p = o and PosOf(o)
    if hrp and p then
        hrp.CFrame = CFrame.new(p + Vector3.new(0, 6, 0))
        hrp.AssemblyLinearVelocity = Vector3.zero
 return true
    end
    Notify("Gimnasio", "No encontré el gimnasio Cero Grados.")
    return false
end

-- === BARRAS DE VIDA (K ... Dc) ===
local healthGui = Instance.new("ScreenGui")
healthGui.Name = "IsaiasHealthBars"
healthGui.ResetOnSpawn = false
healthGui.Parent = player:WaitForChild("PlayerGui")

local HP = { bars = {}, boss = {}, acc = 0 }

function HP.Destroy(tbl, key)
    local d = tbl[key]
    if d and d.gui then pcall(function() d.gui:Destroy() end) end
    tbl[key] = nil
end

function HP.Clear(tbl)
    for k in pairs(tbl) do HP.Destroy(tbl, k) end
end

function HP.Make(adornee, width, offsetY)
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

-- vida actual y máxima: primero stats.Health (bosses), si no, Humanoid
function HP.Read(model)
    local st = model:FindFirstChild("stats")
    local hv = st and st:FindFirstChild("Health")
    if hv and hv:IsA("ValueBase") and type(hv.Value) == "number" then
        local mv = st:FindFirstChild("MaxHealth")
        return hv.Value, (mv and type(mv.Value) == "number") and mv.Value or nil
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health, hum.MaxHealth end
end

function HP.Set(d, name, cur, max)
    cur = cur or 0
    if max and (max ~= max or max == math.huge) then max = nil end
    d.max = max or math.max(d.max or 0, cur)
    local ratio = d.max > 0 and math.clamp(cur / d.max, 0, 1) or 0
    d.fill.Size = UDim2.fromScale(ratio, 1)
    d.fill.BackgroundColor3 = Color3.fromRGB(255 * (1 - ratio), 200 * ratio, 0)
    d.label.Text = string.format("%s  %s / %s", name, FormatNum(cur), FormatNum(d.max))
    d.gui.Enabled = cur > 0
end

function HP.Sync()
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
                        HP.Destroy(HP.bars, plr)
                        d = HP.Make(head, 150, 2.6)
                        HP.bars[plr] = d
                    end
                    local cur, max = HP.Read(char)
                    HP.Set(d, plr.Name, cur, max)
                end
            end
        end
    end
    for plr in pairs(HP.bars) do
        if not live[plr] then HP.Destroy(HP.bars, plr) end
    end

    local liveB = {}
    if State.ShowBossHP then
        for _, b in ipairs(GetBossList()) do
            local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
            if base then
                liveB[b] = true
                local d = HP.boss[b]
                if not d or not d.gui.Parent or d.gui.Adornee ~= base then
                    HP.Destroy(HP.boss, b)
                    d = HP.Make(base, 210, 8)
                    HP.boss[b] = d
                end
                local cur, max = HP.Read(b)
                HP.Set(d, b.Name, cur, max)
            end
        end
    end
    for b in pairs(HP.boss) do
        if not liveB[b] then HP.Destroy(HP.boss, b) end
    end
end

Track(RunService.Heartbeat:Connect(function(dt)
    HP.acc = HP.acc + dt
    if HP.acc < 0.1 then return end
    HP.acc = 0
    if State.ShowHealth or State.ShowBossHP or next(HP.bars) or next(HP.boss) then
        pcall(HP.Sync)
    end
end))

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
-- Solo cuenta aumentos: al renacer, fuerza y durabilidad bajan y esa caída no se resta.
local CALC = { t0 = nil, last = {}, gain = { str = 0, dur = 0, reb = 0 }, paragraph = nil, lastUi = 0 }
CALC.PERIODS = { { "Hora", 3600 }, { "Día", 86400 }, { "Semana", 604800 }, { "Mes", 2592000 } }

function CALC.Find(name)
    local holders = { player:FindFirstChild("leaderstats"), player }
    for _, holder in ipairs(holders) do
        local v = holder and holder:FindFirstChild(name)
        if v and v:IsA("ValueBase") then return ToNum(v.Value) end
    end
    return nil
end

function CALC.Fmt(v)
    if v >= 1000 then return FormatNum(v) end
    local s = string.format("%.1f", v)
    if s:sub(-2) == ".0" then s = s:sub(1, -3) end
    return s
end

function CALC.Time(sec)
    sec = math.floor(sec)
    return string.format("%dh %02dm %02ds", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

function CALC.Update()
    local s, d, r = CALC.Find("Strength"), CALC.Find("Durability"), CALC.Find("Rebirths")
    local L = CALC.last
    if not CALC.t0 then
        CALC.t0 = tick()
    else
        if s and L.str and s > L.str then CALC.gain.str = CALC.gain.str + (s - L.str) end
        if d and L.dur and d > L.dur then CALC.gain.dur = CALC.gain.dur + (d - L.dur) end
        if r and L.reb and r > L.reb then CALC.gain.reb = CALC.gain.reb + (r - L.reb) end
    end
    L.str, L.dur, L.reb = s, d, r
end

function CALC.Reset()
    CALC.t0 = nil
    CALC.last = {}
    CALC.gain = { str = 0, dur = 0, reb = 0 }
    CALC.Update()
    Notify("Calculadora", "Medición reiniciada.")
end

function CALC.Rows()
    local elapsed = CALC.t0 and (tick() - CALC.t0) or 0
    if elapsed < 10 then return nil, elapsed end
    local rows = {}
    local function add(name, gain, found)
        if not found then
            rows[#rows + 1] = { name, nil, "no encontrada en este juego" }
            return
        end
        local rate = gain / elapsed
        local parts = {}
        for _, p in ipairs(CALC.PERIODS) do
            parts[#parts + 1] = p[1] .. ": " .. CALC.Fmt(rate * p[2])
        end
        rows[#rows + 1] = { name, gain, table.concat(parts, " | ") }
    end
    add("Fuerza", CALC.gain.str, CALC.last.str ~= nil)
    add("Durabilidad", CALC.gain.dur, CALC.last.dur ~= nil)
    add("Renacimientos", CALC.gain.reb, CALC.last.reb ~= nil)
    return rows, elapsed
end

function CALC.Text()
    local rows, elapsed = CALC.Rows()
    if not rows then return "Midiendo... espera unos segundos." end
    local lines = { "Tiempo medido: " .. CALC.Time(elapsed) }
    for _, r in ipairs(rows) do
        lines[#lines + 1] = r[2] and string.format("%s (ganado: %s)", r[1], CALC.Fmt(r[2])) or r[1]
        lines[#lines + 1] = "  " .. r[3]
    end
    return table.concat(lines, "\n")
end

function CALC.Notify()
    local rows = CALC.Rows()
    if not rows then return Notify("Calculadora", "Midiendo... espera unos segundos.") end
    for _, r in ipairs(rows) do
        Notify(r[1], (r[2] and ("Ganado: " .. CALC.Fmt(r[2]) .. "\n") or "") .. (r[3]:gsub(" | ", "\n")))
    end
end

function CALC.Tick() -- cada segundo; refresca el panel cada 2 s
    CALC.Update()
    local now = tick()
    if CALC.paragraph and now - CALC.lastUi >= 2 then
        CALC.lastUi = now
        local text = CALC.Text()
        pcall(function() CALC.paragraph:SetDesc(text) end)
    end
end

-- === EXTRAS: rendimiento, FPS boost, OLED, vuelo, cosméticos, escáner ===
local EX = {
    perf = { dts = {}, n = 0, peak = 0, pings = {}, lastUi = 0 },
    orig = {}, fog = nil, c0 = {}, paragraph = nil, scanParagraph = nil,
    shieldWords = { "strength", "durab", "agil" },
}
setmetatable(EX.orig, { __mode = "k" })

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

---------------- FPS Boost por bloques ----------------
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

function EX.FpsBoostStart()
    if EX.boostThread then return end
    EX.boostThread = task.spawn(function()
        local list = Workspace:GetDescendants()
        local i, total = 0, #list
        while State.Alive and State.FpsBoost and i < total do
            for _ = 1, 250 do -- 250 objetos por fotograma para no congelar el juego
                i = i + 1
                if i > total then break end
                local o = list[i]
                if o and o.Parent then pcall(EX.OptimizeObject, o) end
            end
            task.wait()
        end
        EX.boostThread = nil
    end)
end

function EX.FpsBoostStop()
    State.FpsBoost = false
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
    end
    EX.orig = setmetatable({}, { __mode = "k" })
    EX.boostThread = nil
end

-- objetos nuevos mientras el FPS Boost está activo
Track(Workspace.DescendantAdded:Connect(function(o)
    if State.FpsBoost then task.defer(pcall, EX.OptimizeObject, o) end
end))

---------------- Modo OLED (3D apagado + pantalla negra) ----------------
function EX.SetOled(on)
    pcall(function() RunService:Set3dRenderingEnabled(not on) end)
    if on then
        if not EX.oled then
            local g = Instance.new("ScreenGui")
            g.Name = "IsaiasOled"
            g.IgnoreGuiInset = true
            g.ResetOnSpawn = false
            g.DisplayOrder = 1000
            local f = Instance.new("Frame")
            f.Size = UDim2.fromScale(1, 1)
            f.BackgroundColor3 = Color3.new(0, 0, 0)
            f.BorderSizePixel = 0
            f.Parent = g
            g.Parent = player:WaitForChild("PlayerGui")
            EX.oled = g
        end
    elseif EX.oled then
        pcall(function() EX.oled:Destroy() end)
        EX.oled = nil
    end
end

---------------- Niebla ----------------
function EX.SetFog(on)
    if on then
        if not EX.fog then
            EX.fog = { Lighting.FogStart, Lighting.FogEnd, {} }
            for _, a in ipairs(Lighting:GetChildren()) do
                if a:IsA("Atmosphere") then EX.fog[3][a] = a.Density end
            end
        end
        Lighting.FogStart = 0
        Lighting.FogEnd = 1e6
        for a in pairs(EX.fog[3]) do
            if a.Parent then a.Density = 0 end
        end
    elseif EX.fog then
        Lighting.FogStart = EX.fog[1]
        Lighting.FogEnd = EX.fog[2]
        for a, d in pairs(EX.fog[3]) do
            if a.Parent then a.Density = d end
        end
        EX.fog = nil
    end
end

---------------- Escudo de popups (+Strength / Durability / Agility) ----------------
function EX.ShieldStart()
    if EX.shieldConn then return end
    local function check(o)
        if not State.PopupShield or not o:IsA("TextLabel") then return end
        local t = string.lower(o.Text or "")
        if t:find("+", 1, true) then
            for _, w in ipairs(EX.shieldWords) do
                if t:find(w, 1, true) then
                    o.Visible = false
                    return
                end
            end
        end
    end
    EX.shieldConn = Track(player:WaitForChild("PlayerGui").DescendantAdded:Connect(function(o)
        task.defer(check, o)
    end))
end

---------------- Congelar / anti-giro ----------------
function EX.SetFreeze(on)
    local hrp = GetHRP()
    if hrp then pcall(function() hrp.Anchored = on and true or false end) end
end

function EX.GuardStart()
    EX.c0 = {}
    local char = player.Character
    if not char then return end
    for _, m in ipairs(char:GetDescendants()) do
        if m:IsA("Motor6D") and (m.Name == "RootJoint" or m.Name == "Root") then EX.c0[m] = m.C0 end
    end
end

---------------- Volar ----------------
function EX.FlyStop()
    if EX.flyConn then EX.flyConn:Disconnect(); EX.flyConn = nil end
    if EX.flyObjs then
        for _, o in ipairs(EX.flyObjs) do pcall(function() o:Destroy() end) end
        EX.flyObjs = nil
    end
    local hum = GetHum()
    if hum then pcall(function() hum.PlatformStand = false end) end
end

function EX.FlyStart()
    EX.FlyStop()
    local hrp, hum = GetHRP(), GetHum()
    if not hrp or not hum then return end
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp
    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    bg.P = 9e4
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp
    EX.flyObjs = { bv, bg }
    hum.PlatformStand = true
    EX.flyConn = RunService.RenderStepped:Connect(function()
        if not State.Fly or not State.Alive or not hrp.Parent then
            EX.FlyStop()
            return
        end
        local cam = Workspace.CurrentCamera
        local look = cam.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        local v = Vector3.zero
        local md = hum.MoveDirection
        if md.Magnitude > 0 and flat.Magnitude > 0.01 then
            flat = flat.Unit
            local right = Vector3.new(-flat.Z, 0, flat.X)
            v = look * md:Dot(flat) + cam.CFrame.RightVector * md:Dot(right)
        end
        if hum.Jump or UIS:IsKeyDown(Enum.KeyCode.Space) then v = v + Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then v = v - Vector3.new(0, 1, 0) end
        bv.Velocity = v * (State.FlySpeed or 80)
        bg.CFrame = cam.CFrame
    end)
end

---------------- Anti-ragdoll ----------------
function EX.ApplyAntiRagdoll(on)
    local hum = GetHum()
    if not hum then return end
    pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not on)
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not on)
    end)
end

---------------- Cosméticos (solo visual, en tu cliente) ----------------
function EX.SetSize(v)
    local hum = GetHum()
    if not hum or not v then return end
    for _, n in ipairs({ "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }) do
        local o = hum:FindFirstChild(n)
        if o and o:IsA("NumberValue") then o.Value = v end
    end
end

function EX.SetHeadless(on)
    local char = player.Character
    local head = char and char:FindFirstChild("Head")
    if not head then return end
    pcall(function()
        head.Transparency = on and 1 or 0
        for _, d in ipairs(head:GetChildren()) do
            if d:IsA("Decal") then d.Transparency = on and 1 or 0 end
        end
    end)
end

function EX.SetLeg(on)
    local char = player.Character
    if not char then return end
    for _, n in ipairs({ "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then p.Transparency = on and 1 or 0 end
    end
end

function EX.SetHideName(on)
    local hum = GetHum()
    if hum then
        pcall(function()
            hum.DisplayDistanceType = on and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
        end)
    end
end

---------------- Escáner de servidor ----------------
function EX.ScanServer()
    local rows = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local ls = plr:FindFirstChild("leaderstats")
        local s = ls and ls:FindFirstChild("Strength")
        local r = ls and ls:FindFirstChild("Rebirths")
        rows[#rows + 1] = { name = plr.Name, str = s and ToNum(s.Value) or 0, reb = r and ToNum(r.Value) or 0 }
    end
    table.sort(rows, function(a, b) return a.str > b.str end)
    local lines = { string.format("Jugadores: %d | Ping: %s ms", #rows, tostring(math.floor(Perf.Ping or 0))) }
    for i = 1, math.min(#rows, 15) do
        local r = rows[i]
        lines[#lines + 1] = string.format("%d. %s | Fuerza %s | Renas %s", i, r.name, FormatNum(r.str), FormatNum(r.reb))
    end
    local text = table.concat(lines, "\n")
    if EX.scanParagraph then pcall(function() EX.scanParagraph:SetDesc(text) end) end
    Notify("Escáner", #rows .. " jugadores escaneados.")
end

---------------- Gráficos / Anti Lag / Posiciones ----------------
function EX.Optimize()
    if not EX.gfx then
        local q
        pcall(function() q = settings().Rendering.QualityLevel end)
        EX.gfx = { shadows = Lighting.GlobalShadows, quality = q }
    end
    pcall(function()
        Lighting.GlobalShadows = false
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    Notify("Gráficos", "Optimizado.")
end

function EX.Restore()
    if not EX.gfx then return end
    pcall(function()
        Lighting.GlobalShadows = EX.gfx.shadows
        if EX.gfx.quality then settings().Rendering.QualityLevel = EX.gfx.quality end
    end)
    EX.gfx = nil
    Notify("Gráficos", "Restaurado.")
end

function EX.StartAntiLag()
    if EX.antiLag then return end
    EX.antiLag = true
    task.spawn(function()
        while State.Alive and State.AntiLag do
            if Perf.Fps > 0 and Perf.Fps < 20 and not EX.gfx then EX.Optimize() end
            task.wait(5)
        end
        EX.antiLag = false
    end)
end

function EX.SavePos(key, label)
    local h = GetHRP()
    if h then State[key] = h.CFrame; Notify(label, "Posición guardada.") end
end

function EX.GoPos(key, label)
    local h = GetHRP()
    if h and State[key] then
        h.CFrame = State[key]
        h.AssemblyLinearVelocity = Vector3.zero
    else
        Notify(label, "Primero guarda una posición.")
    end
end

---------------- Limpieza total ----------------
function EX.Cleanup()
    State.Fly = false
    EX.FlyStop()
    EX.SetOled(false)
    EX.SetFog(false)
    EX.FpsBoostStop()
    EX.SetFreeze(false)
    EX.ApplyAntiRagdoll(false)
    if EX.pad then pcall(function() EX.pad:Destroy() end); EX.pad = nil end
    EX.SetSize(1)
    EX.SetHeadless(false)
    EX.SetLeg(false)
    EX.SetHideName(false)
    EX.Restore()
end

---------------- Bucle por fotograma (anti-giro, anti-ragdoll, anti-fling, agua) ----------------
local waterParams = RaycastParams.new()
waterParams.IgnoreWater = false

Track(RunService.Heartbeat:Connect(function(dt)
    EX.PerfSample(dt)
    local hrp, hum = GetHRP(), GetHum()
    if not hrp or not hum then return end

    if State.TwistGuard then
        hrp.AssemblyAngularVelocity = Vector3.zero
        for m, c in pairs(EX.c0) do
            if m.Parent and m.C0 ~= c then m.C0 = c end
        end
    end

    if State.AntiRagdoll then
        local st = hum:GetState()
        if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end

    if State.AntiFling and not State.Fly and hrp.AssemblyLinearVelocity.Magnitude > 500 then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end

    if State.WaterWalk then
        waterParams.FilterDescendantsInstances = { player.Character, EX.pad }
        local res = Workspace:Raycast(hrp.Position, Vector3.new(0, -12, 0), waterParams)
        if res and res.Material == Enum.Material.Water then
            if not EX.pad then
                local p = Instance.new("Part")
                p.Name = "IsaiasWaterPad"
                p.Size = Vector3.new(14, 1, 14)
                p.Anchored = true
                p.Transparency = 1
                p.Parent = Workspace
                EX.pad = p
            end
            EX.pad.CFrame = CFrame.new(hrp.Position.X, res.Position.Y - 0.5, hrp.Position.Z)
            EX.pad.CanCollide = true
        elseif EX.pad then
            EX.pad.CanCollide = false
        end
    elseif EX.pad then
        EX.pad.CanCollide = false
    end
end))

-- anti-fling: los demás jugadores no te empujan
Track(RunService.Stepped:Connect(function()
    if not State.AntiFling then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character then
            for _, p in ipairs(plr.Character:GetChildren()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end))

-- reaplicar extras al reaparecer
Track(player.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid", 5)
    task.wait(0.5)
    if State.PunchFreeze then EX.SetFreeze(true) end
    if State.AntiRagdoll then EX.ApplyAntiRagdoll(true) end
    if State.BodySize and State.BodySize ~= 1 then EX.SetSize(State.BodySize) end
    if State.Headless then EX.SetHeadless(true) end
    if State.HideLeg then EX.SetLeg(true) end
    if State.HideName then EX.SetHideName(true) end
    if State.TwistGuard then EX.GuardStart() end
    if State.Fly then EX.FlyStart() end
end))

XM.Listen()

-- >>> FIN PARTE 4 (sigue la Parte 5) <<<
-- >>> PARTE 5/5 <<<

-- === BUCLE GLOBAL (cada segundo) ===
task.spawn(function()
    local last = frames
    while State.Alive do
        task.wait(1)
        Perf.Fps = frames - last
        last = frames
        Perf.Ping = ReadPing()
        pcall(UpdateRebirthCounter)
        pcall(CALC.Tick)
        pcall(EX.PerfTick)
    end
end)

-- === CONEXIONES SIMPLES ===
Track(RunService.Stepped:Connect(function()
    if State.Noclip and player.Character then
        for _, p in ipairs(player.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
end))
Track(UIS.JumpRequest:Connect(function()
    local h = GetHum()
    if State.InfJump and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end))
Track(player.Idled:Connect(function()
    if State.AntiAFK then VU:CaptureController(); VU:ClickButton2(Vector2.new()) end
end))

-- === TEMAS ===
local function tema(nombre, acento, fondo, texto)
    WindUI:AddTheme({
        Name = nombre, Accent = Color3.fromHex(acento), Dialog = Color3.fromHex(fondo),
        Outline = Color3.fromHex(acento), Text = Color3.fromHex(texto),
        Placeholder = Color3.fromHex("#9aa0a6"), Background = Color3.fromHex(fondo),
        Button = Color3.fromHex(acento), Icon = Color3.fromHex(texto),
    })
end
tema("Demon", "#e02424", "#0a0505", "#ffffff")
tema("Azul", "#1e6bff", "#0a1a3a", "#ffffff")
tema("Verde", "#22c55e", "#0a2a14", "#ffffff")
WindUI:SetTheme("Demon")
WindUI.TransparencyValue = 0.45

local Window = WindUI:CreateWindow({
    Title = "💀 Isaías Hub Priv v3",
    Author = "Muscle Legends",
    Folder = "IsaiasHubPriv",
    Transparent = true,
    Theme = "Demon",
})

-- === AYUDAS DE INTERFAZ ===
-- Los callbacks se ignoran mientras se construye la interfaz (uiReady = false)
local uiReady = false

local function Safe(cb, ...)
    local ok, err = pcall(cb, ...)
    if not ok then warn("[Hub] " .. tostring(err)) end
end

local function Sw(tab, title, default, cb)
    return tab:Toggle({ Title = title, Value = default or false, Callback = function(v)
        if uiReady then Safe(cb, v) end
    end })
end
local function Btn(tab, title, cb)
    return tab:Button({ Title = title, Callback = function() Safe(cb) end })
end
local function Sld(tab, title, min, max, default, cb)
    return tab:Slider({ Title = title, Step = 1, Value = { Min = min, Max = max, Default = default }, Callback = function(v)
        if uiReady then Safe(cb, v) end
    end })
end
local function Drop(tab, title, values, default, cb)
    return tab:Dropdown({ Title = title, Values = values, Value = default, Callback = function(v)
        if uiReady then Safe(cb, v) end
    end })
end
local function Inp(tab, title, placeholder, cb)
    return tab:Input({ Title = title, Placeholder = placeholder or "", Value = "", Callback = function(v)
        if uiReady then Safe(cb, v) end
    end })
end

-- ============ 1. FARM & REPS ============
local tabFarm = Window:Tab({ Title = "Farm & Reps", Icon = "dumbbell" })
Drop(tabFarm, "Velocidad de reps", { "Normal (55 r/s)", "Fast (100 r/s)", "Ultra (1000 r/s)", "Personalizado" },
    "Normal (55 r/s)", function(o)
        if o == "Fast (100 r/s)" then State.RepMode = "fast"
        elseif o == "Ultra (1000 r/s)" then State.RepMode = "ultra"
        elseif o == "Personalizado" then State.RepMode = "custom"
        else State.RepMode = "normal" end
    end)
Sld(tabFarm, "Reps por lote (personalizado)", 1, 200, 60, function(v) State.RepBatch = v end)
Sld(tabFarm, "Pausa entre lotes en ms (personalizado)", 5, 200, 30, function(v) State.RepDelay = v / 1000 end)
Sw(tabFarm, "Auto Rep Farm", false, function(e)
    if e then StartAutoRep() else StopAutoRep() end
end)
Drop(tabFarm, "Herramienta de entrenamiento", { "Weight", "Pushups", "Situps", "Handstands" }, "Weight", function(o)
    State.TrainTool = string.lower(o)
end)
Sw(tabFarm, "Auto equipar herramienta", false, function(e)
    local was = State.AutoEquipWeight
    State.AutoEquipWeight = e
    if e and not was then
        task.spawn(function()
            while State.Alive and State.AutoEquipWeight do
                pcall(EquipWeightOnce)
                task.wait(1)
            end
        end)
    end
end)
Sw(tabFarm, "Reequipar herramienta al renacer", true, function(e) State.ReequipWeightAfterRebirth = e end)
Sw(tabFarm, "Auto girar ruleta (Fortune Wheel)", false, function(e)
    local was = State.AutoSpinWheel
    State.AutoSpinWheel = e
    if e and not was then
        task.spawn(function()
            while State.Alive and State.AutoSpinWheel do
                pcall(function()
                    local re = RS:FindFirstChild("rEvents")
                    local rf = re and re:FindFirstChild("openFortuneWheelRemote")
                    if rf then rf:InvokeServer("openFortuneWheel") end
                end)
                task.wait(0.5)
            end
        end)
    end
end)

-- ============ 2. REBIRTHS ============
local tabReb = Window:Tab({ Title = "Rebirths", Icon = "refresh-cw" })
local rebToggles = {}
local function RebirthSwitch(title, key, packs, fast)
    rebToggles[key] = Sw(tabReb, title, false, function(e)
        State[key] = e
        if e then
            for k, other in pairs(rebToggles) do
                if k ~= key and State[k] then
                    State[k] = false
                    pcall(function() other:Set(false) end)
                end
            end
            DoRebirthLoop(key, packs, fast)
        end
    end)
end
RebirthSwitch("Auto Rebirth Normal", "AutoFarmingNormal", false, false)
RebirthSwitch("Auto Rebirth con Packs", "AutoFarmingRebirth", true, false)
RebirthSwitch("⚡ Fast Rebirth", "FastRebirth", true, true)
Sw(tabReb, "Equipar pet/aura de renacimientos (x2)", true, function(e) State.RebirthBoost = e end)
Sw(tabReb, "Detenerse al llegar a una meta", false, function(e) State.RebirthTargetEnabled = e end)
Inp(tabReb, "Meta de rebirths (acepta 5K, 2M...)", "ej. 1.5M", function(v) State.RebirthTargetValue = ToNum(v) end)
Btn(tabReb, "Reporte de renas", RebirthReport)

-- ============ 3. PETS ============
local tabPets = Window:Tab({ Title = "Pets (Vender/Evo)", Icon = "paw-print" })
Inp(tabPets, "Mascotas a vender (separa con comas)", "ej. Blue Bunny, Red Kitty", function(v)
    State.AutoSell.SelectedPets = ParseNames(v)
end)
Sw(tabPets, "Mantener 1 por tipo (vender)", false, function(e) State.AutoSell.KeepOnePerType = e end)
Sw(tabPets, "AUTO SELL (no vende equipadas)", false, function(e)
    if e then StartAutoSell() else State.AutoSell.Enabled = false end
end)
Btn(tabPets, "Limpiar selección de venta", function() State.AutoSell.SelectedPets = {} end)
Inp(tabPets, "Mascotas a evolucionar (comas)", "ej. Epic Boss Pet", function(v)
    State.AutoEvo.SelectedPets = ParseNames(v)
end)
Sw(tabPets, "Mantener 1 base (evo)", false, function(e) State.AutoEvo.KeepOneBase = e end)
Sw(tabPets, "AUTO EVO", false, function(e)
    if e then StartAutoEvo() else State.AutoEvo.Enabled = false end
end)
Btn(tabPets, "Limpiar selección de evo", function() State.AutoEvo.SelectedPets = {} end)

-- ============ 4. PACK DEL CAOS ============
local tabChaos = Window:Tab({ Title = "Pack del Caos", Icon = "flame" })
Sw(tabChaos, "Pack Vida (Mighty Monster) en bucle", false, function(e)
    local was = State.ChaosHealth
    State.ChaosHealth = e
    if e and not was then
        task.spawn(function()
            while State.Alive and State.ChaosHealth do
                pcall(EquipChaosPack, "vida")
                task.wait(1.5)
            end
        end)
    end
end)
Sw(tabChaos, "Pack Daño (Wild Wizard) en bucle", false, function(e)
    local was = State.ChaosDamage
    State.ChaosDamage = e
    if e and not was then
        task.spawn(function()
            while State.Alive and State.ChaosDamage do
                pcall(EquipChaosPack, "dano")
                task.wait(1.5)
            end
        end)
    end
end)
Btn(tabChaos, "Equipar Pack Vida una vez", function() EquipChaosPack("vida") end)
Btn(tabChaos, "Equipar Pack Daño una vez", function() EquipChaosPack("dano") end)

-- ============ 5. KILLS ============
local tabKills = Window:Tab({ Title = "Kills & Brawl", Icon = "skull" })
Sw(tabKills, "Auto Kill jugadores", false, function(e)
    State.AutoKill = e
    if e then StartAutoKill() end
end)
Sw(tabKills, "Proteger amigos automáticamente", true, function(e) State.AutoWhitelistFriends = e end)
Btn(tabKills, "Whitelist: agregar todos mis amigos", function()
    local n = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            local ok, f = pcall(function() return player:IsFriendsWith(plr.UserId) end)
            if ok and f and not State.AutoKillWhitelist[plr.UserId] then
                State.AutoKillWhitelist[plr.UserId] = true
                n = n + 1
            end
        end
    end
    Notify("Whitelist", n .. " amigos añadidos.")
end)
Inp(tabKills, "Whitelist: agregar jugador", "nombre", function(v) WhitelistPlayer(v, true) end)
Inp(tabKills, "Whitelist: quitar jugador", "nombre", function(v) WhitelistPlayer(v, false) end)
Btn(tabKills, "Whitelist: limpiar lista", function() State.AutoKillWhitelist = {} end)
Inp(tabKills, "Objetivo (Target Kill)", "nombre del jugador", function(v)
    local plr = FindPlayerByName(v)
    State.KillTarget = plr and plr.Name or nil
    if not plr and v ~= "" then Notify("Target Kill", "Jugador no encontrado.") end
end)
Sw(tabKills, "Target Kill (solo al objetivo)", false, function(e)
    State.KillTargetEnabled = e
    if e then StartAutoKill() end
end)
Btn(tabKills, "Matar al objetivo ahora (2 s)", function()
    if not State.KillTarget then return Notify("Target Kill", "Escribe primero un objetivo.") end
    State.KillTargetEnabled = true
    StartAutoKill()
    task.delay(2, function() State.KillTargetEnabled = false end)
end)
Sw(tabKills, "Fast Punch Kill (turbo en kills)", false, function(e) State.KillTurbo = e end)

-- ============ 6. BOSSES ============
local tabBoss = Window:Tab({ Title = "Bosses", Icon = "swords" })
Sw(tabBoss, "Auto Farm Bosses (playa + navideños)", false, function(e)
    if e then StartBossFarm() else StopBossFarm() end
end)
Sw(tabBoss, "Aparecer detrás del boss", false, function(e) State.BossBehind = e end)
Sld(tabBoss, "Tamaño de hitbox del boss", 6, 40, 12, function(v) State.BossHitbox = v end)
Sw(tabBoss, "Mostrar vida de bosses", false, function(e) State.ShowBossHP = e end)
local BOSS_LABELS = {
    { "Boss1", "Boss playa: Común" }, { "Boss2", "Boss playa: Raro" }, { "Boss3", "Boss playa: Épico" },
    { "Boss4", "Boss playa: Legendario" }, { "Boss5", "Boss playa: Mítico" }, { "RainbowBoss", "Boss playa: Rainbow" },
    { "Cookie Crusher", "Navidad: Cookie Crusher" }, { "Frostfang Yeti", "Navidad: Frostfang Yeti" },
    { "Peppermint Commander", "Navidad: Peppermint Commander" }, { "Krampus Warlord", "Navidad: Krampus Warlord" },
    { "North Star Titan", "Navidad: North Star Titan" },
}
for _, b in ipairs(BOSS_LABELS) do
    Sw(tabBoss, "Atacar " .. b[2], true, function(e) State.BossSelection[b[1]] = e end)
end
Sw(tabBoss, "Incluir otros jefes navideños (nombre desconocido)", true, function(e) State.XmasBossAll = e end)

-- ============ 7. TURBO PUNCH ============
local tabPunch = Window:Tab({ Title = "Turbo Punch", Icon = "zap" })
Sw(tabPunch, "⚡ FAST PUNCH REAL (ráfaga cada fotograma)", false, function(e)
    if e then StartFastPunch() else StopFastPunch() end
end)
Sld(tabPunch, "Golpes por fotograma (x2 manos)", 1, 60, 20, function(v) State.PunchBurst = v end)
Sw(tabPunch, "Modo turbo x3 (más agresivo)", false, function(e) State.PunchTurbo = e end)
Sw(tabPunch, "Congelar personaje al golpear", false, function(e)
    State.PunchFreeze = e
    EX.SetFreeze(e)
end)
Sw(tabPunch, "Anti-giro (evita que el golpe te haga girar)", false, function(e)
    State.TwistGuard = e
    if e then EX.GuardStart() end
end)
Drop(tabPunch, "Pack a equipar con spam", { "Daño (Wild Wizard)", "Vida (Mighty Monster)" }, "Daño (Wild Wizard)", function(o)
    State.SpamPackType = (o:find("Vida", 1, true)) and "vida" or "dano"
end)
Sw(tabPunch, "Spam de pack mientras golpeas", false, function(e)
    State.SpamPack = e
    if e then StartSpamPack() end
end)

-- ============ 8. GIMNASIO CERO GRADOS ============
local tabGym = Window:Tab({ Title = "Cero Grados", Icon = "snowflake" })
Drop(tabGym, "Máquina", { "Cualquiera", "Squat", "Lift" }, "Cualquiera", function(o)
    State.GymMachine = (o == "Squat" and "squat") or (o == "Lift" and "lift") or "any"
end)
Sw(tabGym, "AUTO MÁQUINA (usa la más cercana y hace reps)", false, function(e)
    State.GymAuto = e
    if e then GY.Run() end
end)
Btn(tabGym, "Usar la máquina más cercana (una vez)", function()
    task.spawn(function() GY.UseNearest(State.GymMachine) end)
end)
Btn(tabGym, "Ir al gimnasio Cero Grados", function() GY.GoModel(nil) end)
Btn(tabGym, "Ir a las mejoras de hielo", function() GY.GoModel("IceUpgrades") end)
local gymPara = tabGym:Paragraph({ Title = "Máquinas detectadas", Desc = "Pulsa «Escanear máquinas»." })
Btn(tabGym, "Escanear máquinas", function()
    local text = GY.Text()
    pcall(function() gymPara:SetDesc(text) end)
end)

-- ============ 9. NAVIDAD ============
local tabXmas = Window:Tab({ Title = "Navidad", Icon = "gift" })
local function XmasSwitch(key, title)
    Sw(tabXmas, title, false, function(e)
        State[key] = e
        if e then XM.Run() end
    end)
end
XmasSwitch("XmasBoss", "Auto jefe navideño (ataca y espera en su spawn)")
XmasSwitch("XmasChest", "Auto cofres (jefe + casa navideña)")
XmasSwitch("XmasKeys", "Auto llaves de la casa")
XmasSwitch("XmasGinger", "Auto gingerbreads")
XmasSwitch("XmasQuest", "Auto puntos de misión (27 spots)")
XmasSwitch("XmasDuel", "Auto duelo navideño (sin confirmar)")
Sw(tabXmas, "Auto reclamar adviento / recompensas (menús)", false, function(e)
    State.AdventClaim = e
    if e then XM.ClaimRun() end
end)
Sw(tabXmas, "Auto regalos gratis (remote)", false, function(e)
    State.FreeGifts = e
    if e then XM.ClaimRun() end
end)
Btn(tabXmas, "Ir al jefe navideño más cercano", function() XM.TP("ChristmasBoss") end)
Btn(tabXmas, "Ir al spawn de jefes", function() XM.TP("ChristmasBossSpawn") end)
Btn(tabXmas, "Ir al cofre de jefe", function() XM.TP("ChristmasBossChestSpot") end)
Btn(tabXmas, "Ir al cofre de la casa", function() XM.TP("ChristmasHouseChestSpot") end)
Btn(tabXmas, "Ir al spawn de gingerbreads", function() XM.TP("ChristmasGingerbreadSpawn") end)
Btn(tabXmas, "Ir al punto de misión más cercano", function() XM.TP("ChristmasQuestSpot") end)
Btn(tabXmas, "Ir al pad de duelo", function() XM.TP("ChristmasDuelPad") end)
Btn(tabXmas, "Ir al calendario de adviento", function() XM.TP("AdventCalendarPrompt") end)
local xmasPara = tabXmas:Paragraph({ Title = "Estado del evento", Desc = "Pulsa «Escanear evento»." })
Btn(tabXmas, "Escanear evento", function()
    local text = XM.ScanText()
    pcall(function() xmasPara:SetDesc(text) end)
end)

-- ============ 10. JUGADOR ============
local tabPlayer = Window:Tab({ Title = "Jugador", Icon = "user" })
Sld(tabPlayer, "Velocidad", 16, 250, 16, function(v) State.WalkSpeed = v; ApplyMovement() end)
Sld(tabPlayer, "Salto", 50, 300, 50, function(v) State.JumpPower = v; ApplyMovement() end)
Sw(tabPlayer, "Noclip", false, function(e) State.Noclip = e end)
Sw(tabPlayer, "Salto infinito", false, function(e) State.InfJump = e end)
Sw(tabPlayer, "Anti-AFK", true, function(e) State.AntiAFK = e end)
Sw(tabPlayer, "Volar (usa el joystick / WASD)", false, function(e)
    State.Fly = e
    if e then EX.FlyStart() else EX.FlyStop() end
end)
Sld(tabPlayer, "Velocidad de vuelo", 20, 300, 80, function(v) State.FlySpeed = v end)
Sw(tabPlayer, "Caminar sobre el agua", false, function(e) State.WaterWalk = e end)
Sw(tabPlayer, "Anti-ragdoll", false, function(e)
    State.AntiRagdoll = e
    EX.ApplyAntiRagdoll(e)
end)
Sw(tabPlayer, "Anti-fling", false, function(e) State.AntiFling = e end)
Btn(tabPlayer, "Guardar posición (portal)", function() EX.SavePos("PortalPos", "Portal") end)
Btn(tabPlayer, "Ir a la posición del portal", function() EX.GoPos("PortalPos", "Portal") end)
Btn(tabPlayer, "Guardar posición (gimnasio)", function() EX.SavePos("GymPos", "Gimnasio") end)
Btn(tabPlayer, "Ir a la posición del gimnasio", function() EX.GoPos("GymPos", "Gimnasio") end)

-- ============ 11. RENDIMIENTO ============
local tabPerf = Window:Tab({ Title = "Rendimiento", Icon = "activity" })
EX.paragraph = tabPerf:Paragraph({ Title = "FPS / ping / memoria", Desc = "Midiendo..." })
Sw(tabPerf, "FPS Boost (materiales y partículas)", false, function(e)
    State.FpsBoost = e
    if e then EX.FpsBoostStart() else EX.FpsBoostStop() end
end)
Sw(tabPerf, "Modo OLED (3D apagado, pantalla negra)", false, function(e)
    State.OledSaver = e
    EX.SetOled(e)
end)
Sw(tabPerf, "Quitar niebla", false, function(e)
    State.FogRemoved = e
    EX.SetFog(e)
end)
Sw(tabPerf, "Escudo de popups (+Strength...)", false, function(e)
    State.PopupShield = e
    if e then EX.ShieldStart() end
end)
Sw(tabPerf, "Anti Lag automático", false, function(e)
    State.AntiLag = e
    if e then EX.StartAntiLag() end
end)
Btn(tabPerf, "Optimizar gráficos", EX.Optimize)
Btn(tabPerf, "Restaurar gráficos", EX.Restore)
Btn(tabPerf, "Limpiar memoria", EX.Purge)
Drop(tabPerf, "Límite de FPS", { "30", "60", "120", "Sin límite" }, "60", function(o)
    EX.SetFpsCap(o == "Sin límite" and 0 or tonumber(o))
end)

-- ============ 12. EXTRAS ============
local tabExtra = Window:Tab({ Title = "Extras", Icon = "sparkles" })
Sw(tabExtra, "Barras de vida de jugadores", false, function(e)
    State.ShowHealth = e
    if not e then HP.Clear(HP.bars) end
end)
Sw(tabExtra, "Mostrar mi propia vida", true, function(e) State.ShowOwnHP = e end)
Sld(tabExtra, "Tamaño del personaje (x0.1)", 5, 30, 10, function(v)
    State.BodySize = v / 10
    EX.SetSize(State.BodySize)
end)
Sw(tabExtra, "Sin cabeza (visual)", false, function(e) State.Headless = e; EX.SetHeadless(e) end)
Sw(tabExtra, "Ocultar pierna derecha (visual)", false, function(e) State.HideLeg = e; EX.SetLeg(e) end)
Sw(tabExtra, "Ocultar mi nombre", false, function(e) State.HideName = e; EX.SetHideName(e) end)

-- ============ 13. ESCÁNER ============
local tabScan = Window:Tab({ Title = "Escáner", Icon = "search" })
EX.scanParagraph = tabScan:Paragraph({ Title = "Servidor", Desc = "Pulsa «Escanear servidor»." })
Btn(tabScan, "Escanear servidor", EX.ScanServer)

-- ============ 14. CALCULADORA ============
local tabCalc = Window:Tab({ Title = "Calculadora", Icon = "calculator" })
CALC.paragraph = tabCalc:Paragraph({ Title = "Ganancias estimadas", Desc = "Midiendo..." })
Btn(tabCalc, "Reiniciar medición", CALC.Reset)
Btn(tabCalc, "Mostrar en notificaciones", CALC.Notify)

-- ============ 15. AJUSTES ============
local tabSet = Window:Tab({ Title = "Ajustes", Icon = "settings" })
Drop(tabSet, "Color del menú", { "Demon (rojo)", "Azul", "Verde" }, "Demon (rojo)", function(c)
    if c == "Azul" then WindUI:SetTheme("Azul")
    elseif c == "Verde" then WindUI:SetTheme("Verde")
    else WindUI:SetTheme("Demon") end
end)

local function Destroy()
    State.Alive = false
    for k, v in pairs(State) do
        if type(v) == "boolean" and k ~= "Alive" then State[k] = false end
    end
    State.AutoSell.Enabled = false
    State.AutoEvo.Enabled = false
    pcall(StopAutoRep)
    pcall(StopFastPunch)
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    pcall(HP.Clear, HP.bars)
    pcall(HP.Clear, HP.boss)
    pcall(function() healthGui:Destroy() end)
    pcall(EX.Cleanup)
    env.IsaiasHubDestroy = nil
    pcall(function() Window:Destroy() end)
end
env.IsaiasHubDestroy = Destroy
Btn(tabSet, "❌ Cerrar y detener todo", Destroy)

uiReady = true
Notify("Isaías Hub Priv v3", "Cargado correctamente.")
print("[Isaías Hub Priv v3] Cargado correctamente.")
