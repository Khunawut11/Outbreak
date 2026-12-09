local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActionManager = require(script.ActionManager)

local ActionController = {}

local _localPlayer = Players.LocalPlayer
local _character = nil
local _actionRemote = nil
local _gameContainer = workspace:WaitForChild("Game")

local function _canAct()
	if _gameContainer:GetAttribute("GameState") ~= "Playing" then return false end
	if _gameContainer:GetAttribute("IsPaused") then return false end
	if not _character or not _character.Parent then return false end
	if _G.StateManagerController then
		if _G.StateManagerController.GetState("IsDead") then return false end
		if _G.StateManagerController.GetState("IsActing") then return false end
	end
	return true
end

local function _getDashDirection()
	if not _character then return Vector3.zero end

	local humanoid = _character:FindFirstChildOfClass("Humanoid")
	local hrp = _character:FindFirstChild("HumanoidRootPart")

	if humanoid and hrp then
		if humanoid.MoveDirection.Magnitude > 0.1 then
			return humanoid.MoveDirection.Unit
		else
			return hrp.CFrame.LookVector
		end
	end

	return Vector3.zero
end

local function _fireAction(actionId, payload)
	if not _canAct() then return end

	payload = payload or {}
	payload.clientTime = tick() 

	local predicted = ActionManager.ExecuteAction(actionId, _character, payload)
	if predicted then
		_actionRemote:FireServer(actionId, payload)
	end
end

local function _onClientEvent(caster, actionId, payload)
	if caster == _localPlayer then return end
	ActionManager.PlayReplicatedAction(caster, actionId, payload)
end

function ActionController.Init()
	_G.ActionController = ActionController
	ActionManager.Init()

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 15)
	if remotesFolder then
		_actionRemote = remotesFolder:WaitForChild("ActionRemote", 10)
		_actionRemote.OnClientEvent:Connect(_onClientEvent)
	end

	if _G.InputController then
		_G.InputController.Bind("ActionDash", function(isPressed)
			if isPressed then
				local dashDir = _getDashDirection()
				if dashDir ~= Vector3.zero then
					_fireAction("Dash", { direction = dashDir })
				end
			end
		end)

		_G.InputController.Bind("ActionShove", function(isPressed)
			if isPressed then
				_fireAction("Shove", {})
			end
		end)
	end

	_localPlayer.CharacterAdded:Connect(function(character)
		_character = character
	end)
	_character = _localPlayer.Character
end

return ActionController