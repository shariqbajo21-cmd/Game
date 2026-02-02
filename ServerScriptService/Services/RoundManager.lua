-- RoundManager
-- Simple lobby -> round -> scoreboard loop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoundManager = {}
RoundManager.__index = RoundManager

local ROUND_TIME = 180
local INTERMISSION = 15

function RoundManager.new(characterService, dataStore)
    local self = setmetatable({}, RoundManager)
    self._characterService = characterService
    self._dataStore = dataStore
    self._roundActive = false
    self._scores = {}

    self._remotes = self:CreateRemotes()
    self:StartLoop()
    return self
end

function RoundManager:CreateRemotes()
    local folder = ReplicatedStorage:FindFirstChild("Remotes")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "Remotes"
        folder.Parent = ReplicatedStorage
    end

    local function ensureRemote(name)
        local existing = folder:FindFirstChild(name)
        if existing then
            return existing
        end
        local remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = folder
        return remote
    end

    return {
        RoundState = ensureRemote("RoundState"),
        UpdateStats = ensureRemote("UpdateStats"),
    }
end

function RoundManager:StartLoop()
    task.spawn(function()
        while true do
            self:RunIntermission()
            self:RunRound()
            self:RunScoreboard()
        end
    end)
end

function RoundManager:RunIntermission()
    self._roundActive = false
    self._scores = {}
    self._remotes.RoundState:FireAllClients("Intermission", INTERMISSION)
    for _ = 1, INTERMISSION do
        task.wait(1)
    end
end

function RoundManager:RunRound()
    self._roundActive = true
    self._remotes.RoundState:FireAllClients("RoundStart", ROUND_TIME)

    for _, player in ipairs(Players:GetPlayers()) do
        self._scores[player.UserId] = { KOs = 0, Assists = 0 }
    end

    for _ = 1, ROUND_TIME do
        task.wait(1)
    end

    self._roundActive = false
end

function RoundManager:RunScoreboard()
    local mvp, topScore = nil, -1
    for userId, data in pairs(self._scores) do
        local score = data.KOs * 2 + data.Assists
        if score > topScore then
            topScore = score
            mvp = userId
        end
    end

    self._remotes.RoundState:FireAllClients("Scoreboard", 12, mvp)

    for _ = 1, 12 do
        task.wait(1)
    end
end

function RoundManager:RegisterKO(killer, assistPlayers)
    if not self._roundActive then
        return
    end

    if killer then
        local entry = self._scores[killer.UserId] or { KOs = 0, Assists = 0 }
        entry.KOs += 1
        self._scores[killer.UserId] = entry
        self:AwardRewards(killer, 50, 30)
    end

    for _, assister in ipairs(assistPlayers or {}) do
        local entry = self._scores[assister.UserId] or { KOs = 0, Assists = 0 }
        entry.Assists += 1
        self._scores[assister.UserId] = entry
        self:AwardRewards(assister, 20, 15)
    end
end

function RoundManager:AwardRewards(player, coins, xp)
    local data = player:GetAttribute("PlayerData")
    if type(data) ~= "table" then
        return
    end

    local safeCoins = math.clamp(coins, 0, 200)
    local safeXP = math.clamp(xp, 0, 200)

    data.Coins = (data.Coins or 0) + safeCoins
    data.XP = (data.XP or 0) + safeXP

    local leaderstats = player:FindFirstChild("leaderstats")
    if leaderstats then
        local coinStat = leaderstats:FindFirstChild("Coins")
        local xpStat = leaderstats:FindFirstChild("XP")
        if coinStat then
            coinStat.Value = data.Coins
        end
        if xpStat then
            xpStat.Value = data.XP
        end
    end

    self._remotes.UpdateStats:FireClient(player, data)
end

function RoundManager:Cleanup(player)
    self._scores[player.UserId] = nil
end

return RoundManager
