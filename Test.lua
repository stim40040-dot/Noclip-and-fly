-- Noclip & Fly Script for Roblox Executor
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local character, humanoid, rootPart
local noclipEnabled = false
local flyEnabled = false
local flySpeed = 50
local boostMultiplier = 2
local flyGyro, flyVelocity, flyLoopConnection

-- Уведомления на экран
local function notify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title;
            Text = text;
            Duration = 2;
        })
    end)
end

-- Цикл обработки Noclip (проход сквозь стены)
RunService.Stepped:Connect(function()
    if noclipEnabled and character and character.Parent then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end
end)

local function toggleNoclip()
    noclipEnabled = not noclipEnabled
    notify("Noclip", noclipEnabled and "Enabled" or "Disabled")
end

-- Настройка и удаление компонентов полёта
local function setupFly()
    if not character or not rootPart then return end
    if flyGyro then flyGyro:Destroy() end
    if flyVelocity then flyVelocity:Destroy() end

    flyGyro = Instance.new("BodyGyro")
    flyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    flyGyro.CFrame = rootPart.CFrame
    flyGyro.Parent = rootPart

    flyVelocity = Instance.new("BodyVelocity")
    flyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    flyVelocity.Velocity = Vector3.zero
    flyVelocity.Parent = rootPart

    humanoid.PlatformStand = true  -- отключаем стандартную физику персонажа
end

local function destroyFly()
    if flyGyro then flyGyro:Destroy() end
    if flyVelocity then flyVelocity:Destroy() end
    flyGyro, flyVelocity = nil, nil
    if humanoid then humanoid.PlatformStand = false end
    if flyLoopConnection then
        flyLoopConnection:Disconnect()
        flyLoopConnection = nil
    end
end

-- Основной цикл управления полётом
local function flyControlLoop()
    local camera = workspace.CurrentCamera
    flyLoopConnection = RunService.RenderStepped:Connect(function()
        if not flyEnabled or not character or not rootPart or not flyVelocity or not flyGyro then return end
        local moveDir = Vector3.zero
        local speed = flySpeed

        -- WASD для движения по горизонтали относительно камеры
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= camera.CFrame.RightVector end

        -- Space / LeftShift для вертикали (можно также E / Q)
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then
            moveDir += Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then
            moveDir -= Vector3.new(0, 1, 0)
        end

        -- Ускорение на LeftControl
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            speed *= boostMultiplier
        end

        flyVelocity.Velocity = (moveDir.Magnitude > 0) and (moveDir.Unit * speed) or Vector3.zero
        flyGyro.CFrame = camera.CFrame  -- персонаж всегда смотрит туда же, куда и камера
    end)
end

local function toggleFly()
    flyEnabled = not flyEnabled
    if flyEnabled then
        setupFly()
        flyControlLoop()
        notify("Fly", "Enabled (WASD, Space/Shift, Ctrl boost)")
    else
        destroyFly()
        notify("Fly", "Disabled")
    end
end

-- Переподключение при возрождении персонажа
local function onCharacterAdded(newCharacter)
    character = newCharacter
    humanoid = newCharacter:WaitForChild("Humanoid")
    rootPart = newCharacter:WaitForChild("HumanoidRootPart")

    if flyEnabled then
        destroyFly()
        flyEnabled = true
        setupFly()
        flyControlLoop()
    end
    if noclipEnabled then
        for _, part in ipairs(newCharacter:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
    onCharacterAdded(player.Character)
end

-- Обработка горячих клавиш
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.N then
        toggleNoclip()
    elseif input.KeyCode == Enum.KeyCode.F then
        toggleFly()
    end
end)

notify("Loaded", "N - Noclip, F - Fly")
