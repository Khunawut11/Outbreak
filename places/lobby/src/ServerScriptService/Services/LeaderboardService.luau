local Players           = game:GetService("Players")
local DataStoreService  = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants         = require(ReplicatedStorage.Shared.LeaderboardConstants)

local LeaderboardService = {}
local _leaderboardEvent
local _stores     = {}
local _nameStore  = DataStoreService:GetDataStore("LB_DisplayNames")

local function _getStore(key)
	if not _stores[key] then
		_stores[key] = DataStoreService:GetOrderedDataStore("LB_" .. key)
	end
	return _stores[key]
end

function LeaderboardService.UpdateStat(player, key, value)
	pcall(function()
		_getStore(key):SetAsync(tostring(player.UserId), math.floor(value))
	end)
end

local function _fetchCategory(key)
	local results = {}
	local ok, pages = pcall(function()
		return _getStore(key):GetSortedAsync(false, Constants.TopN)
	end)

	if not ok then return results end

	local page = pages:GetCurrentPage()
	for rank, entry in ipairs(page) do
		local ok2, name = pcall(function()
			return Players:GetNameFromUserIdAsync(entry.key)
		end)
		local ok3, displayName = pcall(function()
			return _nameStore:GetAsync(tostring(entry.key))
		end)
		table.insert(results, {
			Rank        = rank,
			Name        = ok2 and name or "[unknown]",
			DisplayName = (ok3 and displayName) or (ok2 and name) or "[unknown]",
			Value       = entry.value,
		})
	end
	return results
end

local function _buildSnapshot()
	local snapshot = {}
	for _, cat in ipairs(Constants.Categories) do
		snapshot[cat.Key] = _fetchCategory(cat.Key)
	end
	return snapshot
end

local function _fireOne(player, snapshot)
	_leaderboardEvent:FireClient(player, "UpdateLeaderboard", snapshot)
end

local function _fireAll(snapshot)
	for _, p in ipairs(Players:GetPlayers()) do
		_fireOne(p, snapshot)
	end
end

function LeaderboardService.Refresh()
	task.spawn(function()
		_fireAll(_buildSnapshot())
	end)
end

function LeaderboardService.Init()
	_G.LeaderboardService = LeaderboardService

	local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder", ReplicatedStorage)
	remotes.Name = "Remotes"

	_leaderboardEvent = remotes:FindFirstChild("LeaderboardEvent") or Instance.new("RemoteEvent", remotes)
	_leaderboardEvent.Name = "LeaderboardEvent"

	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			local startTime = os.clock()
			while not _G.ProfileStore and (os.clock() - startTime) < 20 do
				task.wait(0.1)
			end

			if not _G.ProfileStore then return end

			pcall(function()
				_nameStore:SetAsync(tostring(player.UserId), player.DisplayName)
			end)

			local profile = _G.ProfileStore.getProfile(player)
			if profile and profile.Data and profile.Data.stats then
				local stats = profile.Data.stats
				for _, cat in ipairs(Constants.Categories) do
					local value = stats[cat.Key]
					if value and value > 0 then
						pcall(function()
							_getStore(cat.Key):SetAsync(tostring(player.UserId), math.floor(value))
						end)
					end
				end
			end

			local snap = _buildSnapshot()
			_fireOne(player, snap)
		end)
	end)

	Players.PlayerRemoving:Connect(function()
		task.wait(0.5)
		LeaderboardService.Refresh()
	end)

	task.spawn(function()
		while true do
			task.wait(Constants.RefreshInterval)
			LeaderboardService.Refresh()
		end
	end)
end

return LeaderboardService