-- CharacterService
-- Manages character selection, stats, blocking, and applying damage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local CharacterDefinitions = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CharacterDefinitions"))

local CharacterService = {}
CharacterService.__index = CharacterService

function CharacterService.new()
    local self = setmetatable({}, CharacterService)
    self._selected = {}
    self._guard = {}
    self._ultimate = {}
    self._stun = {}
    return self
end

function CharacterService:SetSelected(player, characterKey)
    if not CharacterDefinitions[characterKey] then
        return false
    end
    self._selected[player] = characterKey
    return true
end

function CharacterService:GetSelected(player)
    return self._selected[player] or "StormRonin"
end

function CharacterService:ApplyStats(player)
    local characterKey = self:GetSelected(player)
    local def = CharacterDefinitions[characterKey]
    if not def then
        return
    end

    local character = player.Character
    if not character then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return
    end

    humanoid.MaxHealth = def.MaxHealth
    humanoid.Health = def.MaxHealth
    humanoid.WalkSpeed = def.WalkSpeed

    self._guard[player] = def.GuardMax
    self._ultimate[player] = 0

    character:SetAttribute("GuardMax", def.GuardMax)
    character:SetAttribute("Guard", def.GuardMax)
    character:SetAttribute("Ultimate", 0)
end

function CharacterService:SetBlocking(player, isBlocking)
    local character = player.Character
    if not character then
        return
    end
    character:SetAttribute("Blocking", isBlocking)
end

function CharacterService:IsBlocking(player)
    local character = player.Character
    if not character then
        return false
    end
    return character:GetAttribute("Blocking") == true
end

function CharacterService:ApplyDamage(attacker, targetHumanoid, amount, knockback, stunTime)
    if not targetHumanoid or targetHumanoid.Health <= 0 then
        return false
    end

    local targetCharacter = targetHumanoid.Parent
    local targetPlayer = Players:GetPlayerFromCharacter(targetCharacter)

    local finalDamage = amount
    if targetPlayer and self:IsBlocking(targetPlayer) then
        local guard = self._guard[targetPlayer] or 0
        local reduced = math.floor(amount * 0.35)
        finalDamage = reduced
        guard = math.max(0, guard - amount)
        self._guard[targetPlayer] = guard
        targetCharacter:SetAttribute("Guard", guard)
        if guard <= 0 then
            self:SetBlocking(targetPlayer, false)
            targetCharacter:SetAttribute("GuardBroken", true)
        end
    end

    targetHumanoid:TakeDamage(finalDamage)

    if attacker then
        local tag = targetHumanoid:FindFirstChild("creator")
        if not tag then
            tag = Instance.new("ObjectValue")
            tag.Name = "creator"
            tag.Parent = targetHumanoid
        end
        tag.Value = attacker
    end

    if stunTime and stunTime > 0 then
        self._stun[targetHumanoid] = os.clock() + stunTime
        targetCharacter:SetAttribute("Stunned", true)
        task.delay(stunTime, function()
            if self._stun[targetHumanoid] and os.clock() >= self._stun[targetHumanoid] then
                targetCharacter:SetAttribute("Stunned", false)
            end
        end)
    end

    if knockback and knockback > 0 then
        local root = targetCharacter:FindFirstChild("HumanoidRootPart")
        local attackerRoot = attacker and attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart")
        if root and attackerRoot then
            local direction = (root.Position - attackerRoot.Position).Unit
            root.AssemblyLinearVelocity = direction * knockback + Vector3.new(0, knockback * 0.5, 0)
        end
    end

    if targetPlayer and targetHumanoid.Health <= 0 then
        return true
    end
    return false
end

function CharacterService:AddUltimate(player, amount)
    local current = self._ultimate[player] or 0
    local nextValue = math.clamp(current + amount, 0, 100)
    self._ultimate[player] = nextValue
    if player.Character then
        player.Character:SetAttribute("Ultimate", nextValue)
    end
end

function CharacterService:Cleanup(player)
    self._selected[player] = nil
    self._guard[player] = nil
    self._ultimate[player] = nil
end

return CharacterService
