local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LevelController = {}

local _levelRemote = nil

local function _onCardSelected(cardData)
	if _G.LevelUIController then
		_G.LevelUIController.HideCards()
	end

	if _levelRemote then
		_levelRemote:FireServer("SelectUpgrade", { cardData = cardData })
	end
end

local function _onClientEvent(action, payload)
	if typeof(action) ~= "string" then return end

	if action == "LevelUp" then
		if not Players.LocalPlayer:GetAttribute("IsPlaying") then
			return
		end

		if _G.CharacterController then
			_G.CharacterController.UnlockMouse()
		end

		if _G.LevelUIController then
			_G.LevelUIController.ShowCards(payload.upgrades, _onCardSelected)
		end

	elseif action == "CloseUpgrade" then
		if _G.CharacterController then
			_G.CharacterController.LockMouse()
		end

		if _G.LevelUIController then
			_G.LevelUIController.HideCards()
		end

	elseif action == "ClearUpgrades" then
		if _G.LevelUIController then
			_G.LevelUIController.HideCards()
		end
		if _G.CharacterController then
			_G.CharacterController.LockMouse()
		end
	end
end

function LevelController.Init()
	_G.LevelController = LevelController

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
	if remotesFolder then
		_levelRemote = remotesFolder:WaitForChild("LevelRemote", 5)
		if _levelRemote then
			_levelRemote.OnClientEvent:Connect(_onClientEvent)
		end
	end

	local localPlayer = Players.LocalPlayer
	localPlayer:GetAttributeChangedSignal("IsPlaying"):Connect(function()
		if not localPlayer:GetAttribute("IsPlaying") then
			_onClientEvent("CloseUpgrade", {})
		end
	end)
end

return LevelController