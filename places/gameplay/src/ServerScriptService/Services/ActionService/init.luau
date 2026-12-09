local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionManager = require(script.ActionManager)

local ActionService = {}
local _actionRemote = nil
local _gameContainer = workspace:FindFirstChild("Game") or workspace:WaitForChild("Game", 10)

local function _onServerEvent(player, actionId, payload)
	if typeof(actionId) ~= "string" then return end
	if typeof(payload) ~= "table" then payload = {} end

	if _gameContainer and _gameContainer:GetAttribute("GameState") ~= "Playing" then return end
	if _gameContainer and _gameContainer:GetAttribute("IsPaused") then return end
	if not player:GetAttribute("IsPlaying") then return end

	if _G.StateManagerService then
		if _G.StateManagerService.GetState(player.Character, "IsDead") then return end
	end

	local success, extraData = ActionManager.HandleActionRequest(player, actionId, payload)

	if success then
		_actionRemote:FireAllClients(player, actionId, extraData or payload)
	end
end

function ActionService.Init()
	_G.ActionService = ActionService
	ActionManager.Init()

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	_actionRemote = remotes:WaitForChild("ActionRemote")

	_actionRemote.OnServerEvent:Connect(_onServerEvent)

	Players.PlayerAdded:Connect(function(player)
		ActionManager.AssignActions(player, {"Dash", "Shove"})
	end)

	Players.PlayerRemoving:Connect(function(player)
		ActionManager.RemoveActions(player)
	end)
end

return ActionService