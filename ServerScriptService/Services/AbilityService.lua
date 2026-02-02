-- AbilityService
-- Server-authoritative ability validation, cooldown enforcement, and hit detection.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local HitboxModule = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("HitboxModule"))
local CooldownModule = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CooldownModule"))
local CharacterDefinitions = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CharacterDefinitions"))

local AbilityService = {}
AbilityService.__index = AbilityService

local COMBO_RESET_TIME = 1.2
local COMBO_ENDLAG = 0.6
local LIGHT_ATTACK_COOLDOWN = 0.25

function AbilityService.new(characterService)
    local self = setmetatable({}, AbilityService)
    self._characterService = characterService
    self._cooldowns = {}
    self._combo = {}

    self._remotes = self:CreateRemotes()
    self:HookRemotes()
    return self
end

function AbilityService:CreateRemotes()
    local folder = ReplicatedStorage:FindFirstChild("Remotes")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "Remotes"
        folder.Parent = ReplicatedStorage
    end

    local function ensureRemote(name, className)
        local existing = folder:FindFirstChild(name)
        if existing then
            return existing
        end
        local remote = Instance.new(className)
        remote.Name = name
        remote.Parent = folder
        return remote
    end

    return {
        CastAbility = ensureRemote("CastAbility", "RemoteEvent"),
        LightAttack = ensureRemote("LightAttack", "RemoteEvent"),
        Block = ensureRemote("Block", "RemoteEvent"),
        Dash = ensureRemote("Dash", "RemoteEvent"),
        HitConfirm = ensureRemote("HitConfirm", "RemoteEvent"),
        VFXEvent = ensureRemote("VFXEvent", "RemoteEvent"),
    }
end

function AbilityService:HookRemotes()
    self._remotes.CastAbility.OnServerEvent:Connect(function(player, abilityKey, targetPosition)
        self:HandleAbilityCast(player, abilityKey, targetPosition)
    end)

    self._remotes.LightAttack.OnServerEvent:Connect(function(player)
        self:HandleLightAttack(player)
    end)

    self._remotes.Block.OnServerEvent:Connect(function(player, isBlocking)
        self._characterService:SetBlocking(player, isBlocking)
    end)

    self._remotes.Dash.OnServerEvent:Connect(function(player, dashDirection)
        self:HandleDash(player, dashDirection)
    end)
end

function AbilityService:GetCooldownTracker(player)
    if not self._cooldowns[player] then
        self._cooldowns[player] = CooldownModule.new()
    end
    return self._cooldowns[player]
end

function AbilityService:GetAbilityList(characterKey)
    local def = CharacterDefinitions[characterKey]
    if not def then
        return {}
    end
    local module = ReplicatedStorage.Modules.AbilityDefinitions:FindFirstChild(def.AbilityModule)
    if not module then
        return {}
    end
    return require(module)
end

function AbilityService:FindAbility(characterKey, abilityKey)
    for _, ability in ipairs(self:GetAbilityList(characterKey)) do
        if ability.Keybind == abilityKey then
            return ability
        end
    end
    return nil
end

function AbilityService:HandleAbilityCast(player, abilityKey, targetPosition)
    local character = player.Character
    if not character or not character.Parent then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    if character:GetAttribute("Stunned") then
        return
    end

    local characterKey = self._characterService:GetSelected(player)
    local ability = self:FindAbility(characterKey, abilityKey)
    if not ability then
        return
    end

    local cooldowns = self:GetCooldownTracker(player)
    local cooldownKey = "Ability_" .. abilityKey
    if not cooldowns:IsReady(cooldownKey) then
        return
    end

    cooldowns:Set(cooldownKey, ability.Cooldown)

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    local aimPosition = targetPosition or (root.Position + root.CFrame.LookVector * ability.Range)
    local windup = ability.Windup or 0

    self._remotes.VFXEvent:FireAllClients("Windup", ability, root.Position)

    task.delay(windup, function()
        if humanoid.Health <= 0 then
            return
        end

        local hitTargets = self:ResolveHitTargets(character, ability, aimPosition)
        local landed = false
        for _, targetHumanoid in ipairs(hitTargets) do
            if targetHumanoid ~= humanoid then
                landed = true
                local killed = self._characterService:ApplyDamage(player, targetHumanoid, ability.Damage, ability.Knockback, ability.StunTime)
                if killed then
                    self._characterService:AddUltimate(player, 20)
                else
                    self._characterService:AddUltimate(player, 8)
                end
            end
        end

        self._remotes.VFXEvent:FireAllClients("Cast", ability, aimPosition)
        self._remotes.HitConfirm:FireClient(player, landed, ability.Damage)

        if not landed then
            cooldowns:Set(cooldownKey, ability.Cooldown + (ability.Endlag or 0))
        end
    end)
end

function AbilityService:ResolveHitTargets(character, ability, aimPosition)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then
        return {}
    end

    local ignoreList = { character }
    local range = ability.Range or 10

    if ability.HitboxType == "Ray" then
        local direction = (aimPosition - root.Position)
        return HitboxModule.Raycast(root.Position, direction, range, ignoreList)
    elseif ability.HitboxType == "Sphere" then
        return HitboxModule.Sphere(aimPosition, range * 0.5, ignoreList)
    end

    local size = Vector3.new(4, 4, range)
    local cframe = root.CFrame * CFrame.new(0, 0, -range * 0.5)
    return HitboxModule.Box(cframe, size, ignoreList)
end

function AbilityService:HandleLightAttack(player)
    local character = player.Character
    if not character then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return
    end

    if character:GetAttribute("Stunned") then
        return
    end

    local cooldowns = self:GetCooldownTracker(player)
    if not cooldowns:IsReady("LightAttack") then
        return
    end

    local state = self._combo[player] or { Index = 0, LastTime = 0, LockedUntil = 0 }
    if os.clock() < state.LockedUntil then
        return
    end

    if os.clock() - state.LastTime > COMBO_RESET_TIME then
        state.Index = 0
    end

    state.Index = math.clamp(state.Index + 1, 1, 4)
    state.LastTime = os.clock()

    cooldowns:Set("LightAttack", LIGHT_ATTACK_COOLDOWN)

    local damage = 8 + (state.Index * 2)
    local ability = {
        Name = "LightAttack",
        Damage = damage,
        Range = 8,
        HitboxType = "Box",
        Knockback = state.Index == 4 and 35 or 18,
        StunTime = 0.2 + (state.Index * 0.05),
    }

    local hitTargets = self:ResolveHitTargets(character, ability, nil)
    local landed = false
    for _, targetHumanoid in ipairs(hitTargets) do
        if targetHumanoid ~= humanoid then
            landed = true
            self._characterService:ApplyDamage(player, targetHumanoid, damage, ability.Knockback, ability.StunTime)
            self._characterService:AddUltimate(player, 4)
        end
    end

    if not landed then
        state.LockedUntil = os.clock() + COMBO_ENDLAG
    end

    self._combo[player] = state
    self._remotes.HitConfirm:FireClient(player, landed, damage)
    self._remotes.VFXEvent:FireAllClients("Light", ability, character.HumanoidRootPart.Position)
end

function AbilityService:HandleDash(player, dashDirection)
    local character = player.Character
    if not character then
        return
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root then
        return
    end

    local cooldowns = self:GetCooldownTracker(player)
    if not cooldowns:IsReady("Dash") then
        return
    end

    cooldowns:Set("Dash", 2)

    local dashVector = dashDirection
    if dashVector.Magnitude <= 0 then
        dashVector = root.CFrame.LookVector
    end

    root.AssemblyLinearVelocity = dashVector.Unit * 70 + Vector3.new(0, 12, 0)
    self._remotes.VFXEvent:FireAllClients("Dash", nil, root.Position)
end

function AbilityService:Cleanup(player)
    self._cooldowns[player] = nil
    self._combo[player] = nil
end

return AbilityService
