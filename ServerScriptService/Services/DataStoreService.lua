-- DataStoreService wrapper

local DataStoreService = game:GetService("DataStoreService")

local PlayerDataStore = {}
PlayerDataStore.__index = PlayerDataStore

local STORE_NAME = "ArenaFighterData_v1"

function PlayerDataStore.new()
    local self = setmetatable({}, PlayerDataStore)
    self._store = DataStoreService:GetDataStore(STORE_NAME)
    return self
end

function PlayerDataStore:Load(userId)
    local success, data = pcall(function()
        return self._store:GetAsync(userId)
    end)
    if success and data then
        return data
    end
    return {
        Coins = 0,
        XP = 0,
        Unlocked = { "StormRonin" },
        Selected = "StormRonin",
        Matches = 0,
    }
end

function PlayerDataStore:Save(userId, data)
    local payload = {
        Coins = data.Coins or 0,
        XP = data.XP or 0,
        Unlocked = data.Unlocked or { "StormRonin" },
        Selected = data.Selected or "StormRonin",
        Matches = data.Matches or 0,
    }

    local success, err = pcall(function()
        self._store:SetAsync(userId, payload)
    end)

    if not success then
        warn("Failed to save data for", userId, err)
    end
    return success
end

return PlayerDataStore
