-- ServerBootstrap
-- Creates services and hooks player events.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataStoreWrapper = require(script.Services:WaitForChild("DataStoreService"))
local CharacterService = require(script.Services:WaitForChild("CharacterService"))
local AbilityService = require(script.Services:WaitForChild("AbilityService"))
local RoundManager = require(script.Services:WaitForChild("RoundManager"))

local dataStore = DataStoreWrapper.new()
local characterService = CharacterService.new()
local abilityService = AbilityService.new(characterService)
local roundManager = RoundManager.new(characterService, dataStore)

local function ensureLeaderstats(player)
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player

    local koStat = Instance.new("IntValue")
    koStat.Name = "KOs"
    koStat.Value = 0
    koStat.Parent = leaderstats

    local coins = Instance.new("IntValue")
    coins.Name = "Coins"
    coins.Value = 0
    coins.Parent = leaderstats

    local xp = Instance.new("IntValue")
    xp.Name = "XP"
    xp.Value = 0
    xp.Parent = leaderstats

    return leaderstats
end

local function onCharacterAdded(player, character)
    characterService:ApplyStats(player)

    local humanoid = character:WaitForChild("Humanoid")
    humanoid.Died:Connect(function()
        local creator = humanoid:FindFirstChild("creator")
        if creator and creator.Value and creator.Value:IsA("Player") then
            roundManager:RegisterKO(creator.Value)
        end
    end)
end

Players.PlayerAdded:Connect(function(player)
    local data = dataStore:Load(player.UserId)
    player:SetAttribute("PlayerData", data)

    characterService:SetSelected(player, data.Selected)
    local leaderstats = ensureLeaderstats(player)
    leaderstats.Coins.Value = data.Coins or 0
    leaderstats.XP.Value = data.XP or 0

    player.CharacterAdded:Connect(function(character)
        onCharacterAdded(player, character)
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    local data = player:GetAttribute("PlayerData")
    if data then
        dataStore:Save(player.UserId, data)
    end
    abilityService:Cleanup(player)
    characterService:Cleanup(player)
    roundManager:Cleanup(player)
end)

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if remotes then
    local selectCharacter = Instance.new("RemoteEvent")
    selectCharacter.Name = "SelectCharacter"
    selectCharacter.Parent = remotes
    selectCharacter.OnServerEvent:Connect(function(player, characterKey)
        local stored = player:GetAttribute("PlayerData")
        if not stored then
            return
        end
        if table.find(stored.Unlocked, characterKey) then
            if characterService:SetSelected(player, characterKey) then
                stored.Selected = characterKey
                if player.Character then
                    characterService:ApplyStats(player)
                end
            end
        end
    end)

    local requestData = Instance.new("RemoteFunction")
    requestData.Name = "RequestPlayerData"
    requestData.Parent = remotes
    requestData.OnServerInvoke = function(player)
        local stored = player:GetAttribute("PlayerData")
        if type(stored) ~= "table" then
            return {}
        end
        return stored
    end
end
