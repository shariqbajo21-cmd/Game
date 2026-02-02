-- HitboxModule
-- Server-authoritative hit detection utilities.

local HitboxModule = {}

local function getHumanoidFromPart(part)
    if not part then
        return nil
    end
    local model = part:FindFirstAncestorOfClass("Model")
    if not model then
        return nil
    end
    return model:FindFirstChildOfClass("Humanoid")
end

local function collectTargets(parts, ignoreHumanoids)
    local targets = {}
    local seen = {}
    for _, part in ipairs(parts) do
        local humanoid = getHumanoidFromPart(part)
        if humanoid and humanoid.Health > 0 and not ignoreHumanoids[humanoid] and not seen[humanoid] then
            seen[humanoid] = true
            table.insert(targets, humanoid)
        end
    end
    return targets
end

function HitboxModule.Box(originCFrame, size, ignoreList)
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignoreList or {}
    params.RespectCanCollide = false

    local parts = workspace:GetPartBoundsInBox(originCFrame, size, params)
    local ignoreHumanoids = {}
    for _, inst in ipairs(ignoreList or {}) do
        local humanoid = inst:FindFirstChildOfClass("Humanoid")
        if humanoid then
            ignoreHumanoids[humanoid] = true
        end
    end
    return collectTargets(parts, ignoreHumanoids)
end

function HitboxModule.Sphere(position, radius, ignoreList)
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignoreList or {}
    params.RespectCanCollide = false

    local parts = workspace:GetPartBoundsInRadius(position, radius, params)
    local ignoreHumanoids = {}
    for _, inst in ipairs(ignoreList or {}) do
        local humanoid = inst:FindFirstChildOfClass("Humanoid")
        if humanoid then
            ignoreHumanoids[humanoid] = true
        end
    end
    return collectTargets(parts, ignoreHumanoids)
end

function HitboxModule.Raycast(origin, direction, distance, ignoreList)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignoreList or {}
    params.IgnoreWater = true

    local result = workspace:Raycast(origin, direction.Unit * distance, params)
    if result then
        local humanoid = getHumanoidFromPart(result.Instance)
        if humanoid and humanoid.Health > 0 then
            return { humanoid }, result
        end
    end
    return {}, nil
end

return HitboxModule
