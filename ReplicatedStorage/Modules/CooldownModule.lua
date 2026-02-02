-- CooldownModule
-- Shared utility for tracking cooldowns on server or client.

local CooldownModule = {}
CooldownModule.__index = CooldownModule

function CooldownModule.new()
    local self = setmetatable({}, CooldownModule)
    self._cooldowns = {}
    return self
end

function CooldownModule:Set(key, duration)
    self._cooldowns[key] = os.clock() + duration
end

function CooldownModule:IsReady(key)
    local expires = self._cooldowns[key]
    return not expires or os.clock() >= expires
end

function CooldownModule:TimeLeft(key)
    local expires = self._cooldowns[key]
    if not expires then
        return 0
    end
    return math.max(0, expires - os.clock())
end

function CooldownModule:Clear(key)
    self._cooldowns[key] = nil
end

return CooldownModule
