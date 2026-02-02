-- Training Dummy NPC setup

local Workspace = game:GetService("Workspace")

local function createDummy()
    local dummy = Instance.new("Model")
    dummy.Name = "TrainingDummy"

    local root = Instance.new("Part")
    root.Name = "HumanoidRootPart"
    root.Size = Vector3.new(2, 2, 1)
    root.Position = Vector3.new(0, 5, 0)
    root.Anchored = true
    root.Parent = dummy

    local head = Instance.new("Part")
    head.Name = "Head"
    head.Size = Vector3.new(2, 1, 1)
    head.Position = root.Position + Vector3.new(0, 3, 0)
    head.Anchored = true
    head.Parent = dummy

    local humanoid = Instance.new("Humanoid")
    humanoid.MaxHealth = 1000
    humanoid.Health = 1000
    humanoid.Parent = dummy

    dummy.PrimaryPart = root
    dummy.Parent = Workspace
end

if not Workspace:FindFirstChild("TrainingDummy") then
    createDummy()
end
