local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ComboController = {}

local _comboRemote = nil

local function _onClientEvent(action, payload)
	if typeof(action) ~= "string" then return end

	if action == "UpdateCombo" then
		if _G.ComboUIController then
			_G.ComboUIController.ShowCombo(payload.count, payload.timeout, payload.isSlowed)
		end
	elseif action == "DropCombo" then
		if _G.ComboUIController then
			_G.ComboUIController.HideCombo()
		end
	elseif action == "PauseCombo" then
		if _G.ComboUIController then
			_G.ComboUIController.PauseTimer()
		end
	elseif action == "ResumeCombo" then
		if _G.ComboUIController then
			_G.ComboUIController.ResumeTimer(payload.isSlowed)
		end
	elseif action == "FrenzyStart" then
		if _G.ComboUIController then
			_G.ComboUIController.PlayFrenzyEffect()
		end
	elseif action == "UpdateSlowState" then
		if _G.ComboUIController then
			_G.ComboUIController.UpdateSlowState(payload.isSlowed)
		end
	end
end

function ComboController.Init()
	_G.ComboController = ComboController

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
	if remotesFolder then
		_comboRemote = remotesFolder:WaitForChild("ComboRemote", 5)
		if _comboRemote then
			_comboRemote.OnClientEvent:Connect(_onClientEvent)
		end
	end
end

return ComboController