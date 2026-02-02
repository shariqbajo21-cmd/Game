-- CharacterDefinitions
-- Data-driven character catalog for selection and unlocks.

local CharacterDefinitions = {
    StormRonin = {
        Name = "Storm Ronin",
        Description = "A blade dancer who rides lightning and pressure waves.",
        Thumbnail = "rbxassetid://0",
        MaxHealth = 300,
        WalkSpeed = 18,
        DashSpeed = 70,
        GuardMax = 100,
        UltimateMax = 100,
        AbilityModule = "StormRonin",
    },
    VoidScholar = {
        Name = "Void Scholar",
        Description = "A mystic who bends space and pulls foes into traps.",
        Thumbnail = "rbxassetid://0",
        MaxHealth = 280,
        WalkSpeed = 17,
        DashSpeed = 65,
        GuardMax = 110,
        UltimateMax = 100,
        AbilityModule = "VoidScholar",
    },
    BlazingMechanist = {
        Name = "Blazing Mechanist",
        Description = "An inventor who launches scorched gadgets and boosters.",
        Thumbnail = "rbxassetid://0",
        MaxHealth = 320,
        WalkSpeed = 16,
        DashSpeed = 60,
        GuardMax = 120,
        UltimateMax = 100,
        AbilityModule = "BlazingMechanist",
    },
}

return CharacterDefinitions
