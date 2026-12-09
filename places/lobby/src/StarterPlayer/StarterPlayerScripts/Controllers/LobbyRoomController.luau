local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyRoomController = {}
local _lobbyRemote = nil
local _currentRoomName = nil

local function _onClientEvent(action, payload)
	if action == "ShowLobbyUI" then
		_currentRoomName = payload.roomName
		if _G.LobbyRoomUIController then
			_G.LobbyRoomUIController.ShowUI(_currentRoomName)
		end

	elseif action == "HideLobbyUI" then
		_currentRoomName = nil
		if _G.LobbyRoomUIController then
			_G.LobbyRoomUIController.HideUI()
		end

	elseif action == "UpdateTimer" then
		if _G.LobbyRoomUIController then
			_G.LobbyRoomUIController.UpdateTimer(payload.time)
		end
	end
end

function LobbyRoomController.StartGame(selectedSize)
	if not _currentRoomName then return end
	if _lobbyRemote then
		_lobbyRemote:FireServer("StartRoom", {
			roomName = _currentRoomName,
			roomSize = selectedSize
		})
	end
end

function LobbyRoomController.LeaveRoom()
	if not _currentRoomName then return end
	if _lobbyRemote then
		_lobbyRemote:FireServer("LeaveRoom", {
			roomName = _currentRoomName
		})
	end
end

function LobbyRoomController.Init()
	_G.LobbyRoomController = LobbyRoomController

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
	if remotesFolder then
		_lobbyRemote = remotesFolder:WaitForChild("LobbyRemote", 5)
		if _lobbyRemote then
			_lobbyRemote.OnClientEvent:Connect(_onClientEvent)
		end
	end
end

return LobbyRoomController