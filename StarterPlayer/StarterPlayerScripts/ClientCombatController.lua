-- ClientCombatController
-- Handles input, UI, and client VFX for the arena fighter.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer

local CharacterDefinitions = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CharacterDefinitions"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local castAbilityRemote = remotes:WaitForChild("CastAbility")
local lightAttackRemote = remotes:WaitForChild("LightAttack")
local blockRemote = remotes:WaitForChild("Block")
local dashRemote = remotes:WaitForChild("Dash")
local hitConfirmRemote = remotes:WaitForChild("HitConfirm")
local vfxRemote = remotes:WaitForChild("VFXEvent")
local roundRemote = remotes:WaitForChild("RoundState")
local updateStatsRemote = remotes:WaitForChild("UpdateStats")
local selectCharacterRemote = remotes:WaitForChild("SelectCharacter")
local requestDataRemote = remotes:WaitForChild("RequestPlayerData")

local settings = {
    ScreenShake = true,
    ReduceVFX = false,
}

local cooldowns = {}
local cooldownLabels = {}
local abilityCooldowns = {}
local currentCharacterKey = "StormRonin"

local ui = {}

local function createScreenGui(name)
    local gui = Instance.new("ScreenGui")
    gui.Name = name
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")
    return gui
end

local function buildHUD()
    local gui = createScreenGui("CombatHUD")
    ui.HUD = gui

    local hpBar = Instance.new("Frame")
    hpBar.Name = "HPBar"
    hpBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    hpBar.BorderSizePixel = 0
    hpBar.Size = UDim2.new(0.25, 0, 0.03, 0)
    hpBar.Position = UDim2.new(0.02, 0, 0.92, 0)
    hpBar.Parent = gui

    local hpFill = Instance.new("Frame")
    hpFill.Name = "Fill"
    hpFill.BackgroundColor3 = Color3.fromRGB(120, 255, 140)
    hpFill.BorderSizePixel = 0
    hpFill.Size = UDim2.new(1, 0, 1, 0)
    hpFill.Parent = hpBar

    local ultBar = Instance.new("Frame")
    ultBar.Name = "Ultimate"
    ultBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    ultBar.BorderSizePixel = 0
    ultBar.Size = UDim2.new(0.25, 0, 0.02, 0)
    ultBar.Position = UDim2.new(0.02, 0, 0.96, 0)
    ultBar.Parent = gui

    local ultFill = Instance.new("Frame")
    ultFill.Name = "Fill"
    ultFill.BackgroundColor3 = Color3.fromRGB(80, 140, 255)
    ultFill.BorderSizePixel = 0
    ultFill.Size = UDim2.new(0, 0, 1, 0)
    ultFill.Parent = ultBar

    ui.HPFill = hpFill
    ui.UltFill = ultFill

    local cooldownFrame = Instance.new("Frame")
    cooldownFrame.Name = "Cooldowns"
    cooldownFrame.BackgroundTransparency = 1
    cooldownFrame.Size = UDim2.new(0.2, 0, 0.08, 0)
    cooldownFrame.Position = UDim2.new(0.4, 0, 0.9, 0)
    cooldownFrame.Parent = gui

    local keys = { "Q", "E", "R", "F" }
    for index, key in ipairs(keys) do
        local label = Instance.new("TextLabel")
        label.Name = key
        label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        label.BorderSizePixel = 0
        label.Size = UDim2.new(0.23, 0, 1, 0)
        label.Position = UDim2.new((index - 1) * 0.25, 0, 0, 0)
        label.Text = key
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextScaled = true
        label.Parent = cooldownFrame
        cooldownLabels[key] = label
    end

    local infoLabel = Instance.new("TextLabel")
    infoLabel.Name = "Info"
    infoLabel.BackgroundTransparency = 1
    infoLabel.Position = UDim2.new(0.8, 0, 0.02, 0)
    infoLabel.Size = UDim2.new(0.18, 0, 0.05, 0)
    infoLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    infoLabel.TextScaled = true
    infoLabel.Text = "Ping: --  FPS: --"
    infoLabel.Parent = gui
    ui.InfoLabel = infoLabel

    local hitMarker = Instance.new("Frame")
    hitMarker.Name = "HitMarker"
    hitMarker.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hitMarker.Size = UDim2.new(0, 8, 0, 8)
    hitMarker.Position = UDim2.new(0.5, -4, 0.5, -4)
    hitMarker.Visible = false
    hitMarker.Parent = gui
    ui.HitMarker = hitMarker
end

local function buildSettings()
    local gui = ui.HUD
    local settingsFrame = Instance.new("Frame")
    settingsFrame.Name = "Settings"
    settingsFrame.Size = UDim2.new(0.16, 0, 0.12, 0)
    settingsFrame.Position = UDim2.new(0.82, 0, 0.82, 0)
    settingsFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    settingsFrame.BorderSizePixel = 0
    settingsFrame.Parent = gui

    local shakeToggle = Instance.new("TextButton")
    shakeToggle.Name = "ScreenShake"
    shakeToggle.Size = UDim2.new(1, 0, 0.45, 0)
    shakeToggle.Text = "Screen Shake: ON"
    shakeToggle.TextScaled = true
    shakeToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    shakeToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
    shakeToggle.Parent = settingsFrame

    local vfxToggle = Instance.new("TextButton")
    vfxToggle.Name = "ReduceVFX"
    vfxToggle.Size = UDim2.new(1, 0, 0.45, 0)
    vfxToggle.Position = UDim2.new(0, 0, 0.5, 0)
    vfxToggle.Text = "Reduce VFX: OFF"
    vfxToggle.TextScaled = true
    vfxToggle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    vfxToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
    vfxToggle.Parent = settingsFrame

    shakeToggle.MouseButton1Click:Connect(function()
        settings.ScreenShake = not settings.ScreenShake
        shakeToggle.Text = "Screen Shake: " .. (settings.ScreenShake and "ON" or "OFF")
    end)

    vfxToggle.MouseButton1Click:Connect(function()
        settings.ReduceVFX = not settings.ReduceVFX
        vfxToggle.Text = "Reduce VFX: " .. (settings.ReduceVFX and "ON" or "OFF")
    end)
end

local function getAbilityCooldowns(characterKey)
    local def = CharacterDefinitions[characterKey]
    if not def then
        return {}
    end
    local module = ReplicatedStorage.Modules.AbilityDefinitions:FindFirstChild(def.AbilityModule)
    if not module then
        return {}
    end
    local abilities = require(module)
    local map = {}
    for _, ability in ipairs(abilities) do
        map[ability.Keybind] = ability.Cooldown
    end
    return map
end

local function buildCharacterSelect(playerData)
    local gui = createScreenGui("CharacterSelect")
    ui.SelectGui = gui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0.6, 0, 0.6, 0)
    frame.Position = UDim2.new(0.2, 0, 0.2, 0)
    frame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    frame.BorderSizePixel = 0
    frame.Parent = gui

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0.1, 0)
    title.Text = "Select Character"
    title.TextScaled = true
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.BackgroundTransparency = 1
    title.Parent = frame

    local listFrame = Instance.new("Frame")
    listFrame.Size = UDim2.new(1, 0, 0.9, 0)
    listFrame.Position = UDim2.new(0, 0, 0.1, 0)
    listFrame.BackgroundTransparency = 1
    listFrame.Parent = frame

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0.02, 0)
    layout.Parent = listFrame

    local unlocked = playerData.Unlocked or {}
    currentCharacterKey = playerData.Selected or currentCharacterKey

    local function isUnlocked(key)
        return table.find(unlocked, key) ~= nil
    end

    for key, info in pairs(CharacterDefinitions) do
        local entry = Instance.new("Frame")
        entry.Size = UDim2.new(1, -20, 0.25, 0)
        entry.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        entry.BorderSizePixel = 0
        entry.Parent = listFrame

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(0.6, 0, 1, 0)
        nameLabel.Text = info.Name .. " - " .. info.Description
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLabel.TextScaled = true
        nameLabel.BackgroundTransparency = 1
        nameLabel.Parent = entry

        local button = Instance.new("TextButton")
        button.Size = UDim2.new(0.35, 0, 0.6, 0)
        button.Position = UDim2.new(0.62, 0, 0.2, 0)
        button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        button.TextColor3 = Color3.fromRGB(255, 255, 255)
        button.TextScaled = true
        button.Parent = entry

        if isUnlocked(key) then
            button.Text = "Select"
            button.MouseButton1Click:Connect(function()
                selectCharacterRemote:FireServer(key)
                currentCharacterKey = key
                abilityCooldowns = getAbilityCooldowns(key)
                gui.Enabled = false
            end)
        else
            button.Text = "Locked"
        end
    end
end

local function updateCooldownUI()
    for key, label in pairs(cooldownLabels) do
        local endTime = cooldowns[key]
        if endTime then
            local remaining = math.max(0, endTime - os.clock())
            if remaining <= 0 then
                label.Text = key
                cooldowns[key] = nil
            else
                label.Text = key .. "\n" .. string.format("%.1f", remaining)
            end
        end
    end
end

local function showHitMarker()
    if not ui.HitMarker then
        return
    end
    ui.HitMarker.Visible = true
    ui.HitMarker.BackgroundTransparency = 0
    TweenService:Create(ui.HitMarker, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
    task.delay(0.2, function()
        ui.HitMarker.Visible = false
    end)
end

local function showDamageNumber(amount)
    local gui = ui.HUD
    local label = Instance.new("TextLabel")
    label.Text = tostring(amount)
    label.TextColor3 = Color3.fromRGB(255, 120, 120)
    label.TextScaled = true
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(0, 80, 0, 40)
    label.Position = UDim2.new(0.5, -40, 0.45, 0)
    label.Parent = gui

    local tween = TweenService:Create(label, TweenInfo.new(0.6), { Position = UDim2.new(0.5, -40, 0.4, 0), TextTransparency = 1 })
    tween:Play()
    tween.Completed:Connect(function()
        label:Destroy()
    end)
end

local function spawnVFX(effectType, ability, position)
    if settings.ReduceVFX then
        return
    end

    local part = Instance.new("Part")
    part.Anchored = true
    part.CanCollide = false
    part.Size = Vector3.new(1, 1, 1)
    part.Transparency = 1
    part.CFrame = CFrame.new(position)
    part.Parent = workspace

    local emitter = Instance.new("ParticleEmitter")
    emitter.Lifetime = NumberRange.new(0.2, 0.4)
    emitter.Speed = NumberRange.new(5, 12)
    emitter.Rate = 120
    emitter.Texture = "rbxassetid://0"
    emitter.Color = ColorSequence.new(ability and ability.VFX and ability.VFX.Color or Color3.fromRGB(255, 255, 255))
    emitter.Parent = part

    Debris:AddItem(part, 1)
end

local function updateHUDStats()
    local character = player.Character
    if not character then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid and ui.HPFill then
        ui.HPFill.Size = UDim2.new(humanoid.Health / humanoid.MaxHealth, 0, 1, 0)
    end

    local ultValue = character:GetAttribute("Ultimate") or 0
    if ui.UltFill then
        ui.UltFill.Size = UDim2.new(ultValue / 100, 0, 1, 0)
    end
end

local function updateInfoLabel(deltaTime)
    if not ui.InfoLabel then
        return
    end

    local fps = math.floor(1 / deltaTime)
    local ping = "--"
    local network = Stats:FindFirstChild("Network")
    if network then
        local pingItem = network:FindFirstChild("ServerStatsItem")
        if pingItem and pingItem:FindFirstChild("Data Ping") then
            local ok, value = pcall(function()
                return pingItem["Data Ping"]:GetValueString()
            end)
            if ok then
                ping = value
            end
        end
    end

    ui.InfoLabel.Text = string.format("Ping: %s  FPS: %d", ping, fps)
end

local function bindInputs()
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            lightAttackRemote:FireServer()
        elseif input.KeyCode == Enum.KeyCode.Q then
            castAbilityRemote:FireServer("Q", player:GetMouse().Hit.Position)
            cooldowns.Q = os.clock() + (abilityCooldowns.Q or 0)
        elseif input.KeyCode == Enum.KeyCode.E then
            castAbilityRemote:FireServer("E", player:GetMouse().Hit.Position)
            cooldowns.E = os.clock() + (abilityCooldowns.E or 0)
        elseif input.KeyCode == Enum.KeyCode.R then
            castAbilityRemote:FireServer("R", player:GetMouse().Hit.Position)
            cooldowns.R = os.clock() + (abilityCooldowns.R or 0)
        elseif input.KeyCode == Enum.KeyCode.F then
            castAbilityRemote:FireServer("F", player:GetMouse().Hit.Position)
            cooldowns.F = os.clock() + (abilityCooldowns.F or 0)
        elseif input.KeyCode == Enum.KeyCode.LeftShift then
            local moveDir = player.Character and player.Character:FindFirstChildOfClass("Humanoid") and player.Character:FindFirstChildOfClass("Humanoid").MoveDirection or Vector3.new()
            dashRemote:FireServer(moveDir)
        elseif input.KeyCode == Enum.KeyCode.G then
            blockRemote:FireServer(true)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.G then
            blockRemote:FireServer(false)
        end
    end)
end

hitConfirmRemote.OnClientEvent:Connect(function(landed, damage)
    if landed then
        showHitMarker()
        showDamageNumber(damage)
    end
end)

vfxRemote.OnClientEvent:Connect(function(effectType, ability, position)
    if effectType == "Dash" and settings.ScreenShake then
        local camera = workspace.CurrentCamera
        if camera then
            local original = camera.CFrame
            TweenService:Create(camera, TweenInfo.new(0.1), { CFrame = original * CFrame.new(0.2, 0, 0) }):Play()
        end
    end
    spawnVFX(effectType, ability, position)
end)

roundRemote.OnClientEvent:Connect(function(state, timeLeft, mvp)
    if ui.InfoLabel then
        if state == "Scoreboard" and mvp then
            ui.InfoLabel.Text = "MVP: " .. tostring(mvp)
        else
            ui.InfoLabel.Text = state .. " - " .. tostring(timeLeft)
        end
    end
end)

updateStatsRemote.OnClientEvent:Connect(function(data)
    -- Update client-side data display if needed.
end)

local function init()
    buildHUD()
    buildSettings()

    local playerData = requestDataRemote:InvokeServer()
    abilityCooldowns = getAbilityCooldowns(playerData.Selected or currentCharacterKey)
    buildCharacterSelect(playerData)

    bindInputs()

    RunService.RenderStepped:Connect(function(delta)
        updateHUDStats()
        updateCooldownUI()
        updateInfoLabel(delta)
    end)
end

init()
