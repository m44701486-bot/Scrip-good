--[[
    MANU HUB - RAYFIELD EDITION
    Funciones: velocidad, suelo falso (salto infinito), noclip, auto win, ESP.
]]

local Players = game:GetService("Players")
local Player = Players.LocalPlayer
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

-- ========== CARGAR RAYFIELD ==========
local Rayfield = loadstring(game:HttpGet("https://raw.githubusercontent.com/shlexware/Rayfield/main/source"))()

-- ========== VARIABLES GLOBALES ==========
local Estados = {
    VelocidadExtra = 0,
    VelActivo = false,
    SueloFalso = false,   -- salto infinito
    NoclipActivo = false,
    AutoWinActivo = false,
    EspActivo = false
}

local ForzarCaida = false
local PlataformaSuelo = nil

-- ========== FUNCIONES ==========
local function controlarSuelo(activar)
    if activar and not ForzarCaida then
        if not PlataformaSuelo then
            PlataformaSuelo = Instance.new("Part")
            PlataformaSuelo.Name = "FakeFloor_" .. tostring(math.random(1000,9999))
            PlataformaSuelo.Size = Vector3.new(14, 0.8, 14)
            PlataformaSuelo.Transparency = 1
            PlataformaSuelo.Anchored = true
            PlataformaSuelo.CanCollide = true
            PlataformaSuelo.CustomPhysicalProperties = PhysicalProperties.new(1, 0.6, 0, 1, 1)
            PlataformaSuelo.Parent = Workspace
        end
    else
        if PlataformaSuelo then PlataformaSuelo:Destroy(); PlataformaSuelo = nil end
    end
end

-- Detectar etapa actual (leaderstats)
local function obtenerEtapa()
    local ls = Player:FindFirstChild("leaderstats")
    if ls then
        for _, stat in pairs(ls:GetChildren()) do
            local name = stat.Name:lower()
            if name == "stage" or name == "etapa" or name == "level" or name == "nivel" then
                return tonumber(stat.Value)
            end
        end
    end
    return nil
end

-- Buscar checkpoint o zona de victoria
local function buscarObjetivo(nombre)
    local carpetas = {"Checkpoints","Stages","Spawns","Zones","Levels","Map"}
    for _, carpeta in pairs(carpetas) do
        local f = Workspace:FindFirstChild(carpeta)
        if f then
            local obj = f:FindFirstChild(nombre) or f:FindFirstChild("Stage"..nombre) or f:FindFirstChild("Checkpoint"..nombre)
            if obj then return obj end
        end
    end
    return Workspace:FindFirstChild(nombre) or Workspace:FindFirstChild("Stage"..nombre) or Workspace:FindFirstChild("Checkpoint"..nombre)
end

local function escanearMeta()
    for _, obj in pairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            local n = obj.Name:lower()
            if n:find("win") or n:find("reward") or n:find("give") or n:find("pad") then
                if obj.Size.Magnitude > 3 and obj.Transparency < 1 then
                    return obj
                end
            end
        end
    end
    return nil
end

-- ========== THREAD DE AUTO WIN ==========
task.spawn(function()
    while task.wait(0.01) do
        if Estados.AutoWinActivo then
            pcall(function()
                local char = Player.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if not root then return end

                local etapa = obtenerEtapa()
                local objetivo = nil
                if etapa then
                    objetivo = buscarObjetivo(tostring(etapa+1)) or buscarObjetivo(tostring(etapa))
                end
                if not objetivo then
                    objetivo = escanearMeta() or Workspace:FindFirstChild("Wins")
                end

                if objetivo and objetivo:IsA("BasePart") then
                    local posActual = root.Position
                    local posMeta = Vector3.new(objetivo.Position.X, objetivo.Position.Y + 12, objetivo.Position.Z)
                    local distHor = (Vector3.new(posMeta.X,0,posMeta.Z) - Vector3.new(posActual.X,0,posActual.Z)).Magnitude
                    if distHor > 2.5 and not ForzarCaida then
                        local dir = (posMeta - posActual).Unit
                        root.CFrame = CFrame.new(posActual + dir*4.2, Vector3.new(posMeta.X, posActual.Y, posMeta.Z))
                        root.Velocity = dir * 80
                    else
                        ForzarCaida = true
                        root.Velocity = Vector3.new(0, -75, 0)
                        root.CFrame = CFrame.new(objetivo.Position.X, root.Position.Y, objetivo.Position.Z)
                        local etapaInicial = obtenerEtapa()
                        local timeout = 0
                        while obtenerEtapa() == etapaInicial and timeout < 20 and Estados.AutoWinActivo do
                            task.wait(0.02)
                            timeout = timeout + 1
                        end
                        ForzarCaida = false
                    end
                end
            end)
        else
            ForzarCaida = false
        end
    end
end)

-- ========== BUCLE DE FÍSICA ==========
RunService.PreRender:Connect(function()
    pcall(function()
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not (hum and hum.Health > 0 and root) then
            controlarSuelo(false)
            return
        end

        -- Velocidad
        if Estados.VelActivo then
            hum.WalkSpeed = 16 + Estados.VelocidadExtra
        end

        -- Noclip o AutoWin quitan colisiones
        if Estados.NoclipActivo or Estados.AutoWinActivo then
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end

        -- Suelo falso
        if (Estados.SueloFalso or Estados.AutoWinActivo) and not ForzarCaida then
            controlarSuelo(true)
            if PlataformaSuelo then
                PlataformaSuelo.CFrame = CFrame.new(root.Position.X, root.Position.Y - 3.02, root.Position.Z)
            end
            hum.FloorMaterial = Enum.Material.Plastic
            if hum:GetState() ~= Enum.HumanoidStateType.Running then
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end
            -- micro movimiento para que el juego detecte el suelo
            local freqX = math.sin(tick()*18)*0.16
            local freqZ = math.cos(tick()*18)*0.16
            root.CFrame = root.CFrame * CFrame.new(freqX, 0, freqZ)
        else
            if not Estados.AutoWinActivo or ForzarCaida then
                controlarSuelo(false)
            end
        end
    end)
end)

-- ========== ESP (resplandor) ==========
local espObjetos = {}
local function aplicarESP(jugador)
    if jugador == Player then return end
    local function crearGlow(personaje)
        if not personaje then return end
        if not Estados.EspActivo then return end
        local highlight = Instance.new("Highlight")
        highlight.Name = "ManuESP_" .. jugador.Name
        highlight.FillColor = Color3.fromRGB(234, 179, 8)
        highlight.OutlineColor = Color3.fromRGB(255,255,255)
        highlight.Parent = Workspace.CurrentCamera
        espObjetos[jugador] = highlight
    end
    jugador.CharacterAdded:Connect(crearGlow)
    if jugador.Character then crearGlow(jugador.Character) end
end

task.spawn(function()
    while task.wait(1) do
        if Estados.EspActivo then
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= Player and not espObjetos[p] then
                    aplicarESP(p)
                end
            end
        else
            for _, obj in pairs(espObjetos) do
                if obj then obj:Destroy() end
            end
            espObjetos = {}
            for _, v in pairs(Workspace.CurrentCamera:GetChildren()) do
                if v.Name:find("ManuESP") then v:Destroy() end
            end
        end
    end
end)

-- ========== CREAR INTERFAZ CON RAYFIELD ==========
local Window = Rayfield:CreateWindow({
    Name = "🔥 Manu Hub 🔥",
    Icon = nil,
    LoadingTitle = "Manu Hub",
    LoadingSubtitle = "by Manu helper",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "ManuHub",
        FileName = "Settings"
    },
    Discord = {
        Enabled = false,
        Invite = "",
        RememberJoins = false
    },
    KeySystem = false,
    KeySettings = {
        Title = "Key System",
        Subtitle = "Key Required",
        Note = "No key needed",
        FileName = "key",
        SaveKey = false,
        GrabKeyFromSite = false
    }
})

local PlayerTab = Window:CreateTab("🏃 Player", 4483362458) -- icono opcional
local MainTab = Window:CreateTab("✨ Main", 4483362458)    -- para info

-- Sección de velocidad
local VelSection = PlayerTab:CreateSection("🏎️ Velocidad")
local VelSlider = PlayerTab:CreateSlider({
    Name = "Velocidad extra",
    Range = {0, 400},
    Increment = 50,
    Suffix = "%",
    CurrentValue = 0,
    Flag = "VelExtra",
    Callback = function(v)
        Estados.VelocidadExtra = v
    end
})
local VelToggle = PlayerTab:CreateToggle({
    Name = "Activar velocidad",
    CurrentValue = false,
    Flag = "VelActivo",
    Callback = function(v)
        Estados.VelActivo = v
    end
})

-- Suelo falso (salto infinito)
local FloorToggle = PlayerTab:CreateToggle({
    Name = "🚀 Suelo falso (salto infinito)",
    CurrentValue = false,
    Flag = "SueloFalso",
    Callback = function(v)
        Estados.SueloFalso = v
    end
})

-- Noclip
local NoclipToggle = PlayerTab:CreateToggle({
    Name = "🧱 Noclip (atravesar paredes)",
    CurrentValue = false,
    Flag = "Noclip",
    Callback = function(v)
        Estados.NoclipActivo = v
    end
})

-- Auto Win
local AutoWinToggle = PlayerTab:CreateToggle({
    Name = "🏆 Auto Win por caída",
    CurrentValue = false,
    Flag = "AutoWin",
    Callback = function(v)
        Estados.AutoWinActivo = v
        if not v then ForzarCaida = false end
    end
})

-- ESP
local EspToggle = PlayerTab:CreateToggle({
    Name = "👁️ Ver jugadores (ESP)",
    CurrentValue = false,
    Flag = "ESP",
    Callback = function(v)
        Estados.EspActivo = v
    end
})

-- Info
local InfoLabel = MainTab:CreateLabel("Manu Hub - Rayfield Edition\nVelocidad ajustable, salto infinito, noclip, auto win y ESP.\nUsa click derecho para abrir/cerrar la UI.")
local CloseButton = MainTab:CreateButton({
    Name = "Cerrar UI",
    Callback = function()
        Rayfield:Destroy()
    end
})

-- Atajo con click derecho
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        if Rayfield.UIVisibility then
            Rayfield:Toggle()
        end
    end
end)

print("✅ Manu Hub Rayfield Edition cargado. Click derecho para abrir/cerrar.")
