local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeaderboardController = {}
local _leaderboardEvent
local _snapshot = {}

local _actionHandlers = {
	UpdateLeaderboard = function(snapshot)
		_snapshot = snapshot
		if _G.LeaderboardUIController then
			_G.LeaderboardUIController.OnSnapshotUpdated()
		end
	end,
}

function LeaderboardController.GetSnapshot()
	return _snapshot
end

function LeaderboardController.Init()
	_G.LeaderboardController = LeaderboardController
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	_leaderboardEvent = remotes:WaitForChild("LeaderboardEvent")
	_leaderboardEvent.OnClientEvent:Connect(function(action, arg1)
		local handler = _actionHandlers[action]
		if handler then handler(arg1) end
	end)
end

return LeaderboardController