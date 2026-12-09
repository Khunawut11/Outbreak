local Players = game:GetService("Players")

local StateManagerController = {}
local _localPlayer = Players.LocalPlayer

function StateManagerController.Init()
	_G.StateManagerController = StateManagerController
end

function StateManagerController.GetState(stateName)
	local character = _localPlayer.Character
	if not character then return false end

	return character:GetAttribute(stateName) or false
end

function StateManagerController.SetStateLocal(stateName, value)
	local character = _localPlayer.Character
	if not character then return end

	character:SetAttribute(stateName, value)
end

return StateManagerController