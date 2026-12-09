local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local Zone = require(ReplicatedStorage.Util.Zone)

local LobbyRoomService = {}

local _lobbyRemote = nil
local _rooms = {}
local GAME_PLACE_ID = 74666385595136

local function _getOrCreate(parent, name, className)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local obj = Instance.new(className)
	obj.Name = name
	obj.Parent = parent
	return obj
end

local function _setupRemotes()
	local remotesFolder = _getOrCreate(ReplicatedStorage, "Remotes", "Folder")
	_lobbyRemote = _getOrCreate(remotesFolder, "LobbyRemote", "RemoteEvent")
end

local function _warpToSpawn(player)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local spawnPoint = workspace:FindFirstChildOfClass("SpawnLocation")
	if spawnPoint then
		hrp.CFrame = spawnPoint.CFrame * CFrame.new(0, 3, 0)
	end
end

local function _startRoomCountdown(roomData)
	roomData.isStarting = true
	local timeLeft = 10

	while timeLeft > 0 do
		if not roomData.hostPlayer or not roomData.hostPlayer.Parent then
			roomData.isStarting = false
			return
		end

		if #roomData.members >= roomData.maxPlayers and timeLeft > 5 then
			timeLeft = 5
		end

		for _, member in ipairs(roomData.members) do
			if member and member.Parent then
				_lobbyRemote:FireClient(member, "UpdateTimer", { time = timeLeft })
			end
		end

		task.wait(1)
		timeLeft = timeLeft - 1
	end

	local finalMembers = {table.unpack(roomData.members)}

	for _, member in ipairs(finalMembers) do
		if member and member.Parent then
			_lobbyRemote:FireClient(member, "UpdateTimer", { time = "Teleporting..." })
		end
	end

	local accessCode = TeleportService:ReserveServer(GAME_PLACE_ID)
	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions.ReservedServerAccessCode = accessCode
	teleportOptions:SetTeleportData({
		RoomSize = roomData.maxPlayers,
		HostId = roomData.hostPlayer.UserId,
		MapName = "Crossroad"
	})

	local success, err = pcall(function()
		TeleportService:TeleportAsync(GAME_PLACE_ID, finalMembers, teleportOptions)
	end)

	if not success then
		roomData.isStarting = false
		for _, member in ipairs(finalMembers) do
			if member and member.Parent then
				_lobbyRemote:FireClient(member, "UpdateTimer", { time = "Failed!" })
			end
		end
	end
end

function LobbyRoomService.Init()
	_G.LobbyRoomService = LobbyRoomService
	_setupRemotes()

	local lobbyFolder = workspace:WaitForChild("Lobby"):WaitForChild("LobbyRoom")

	for _, roomFolder in ipairs(lobbyFolder:GetChildren()) do
		local teleportParts = roomFolder:FindFirstChild("TeleportParts")
		local posPart = roomFolder:FindFirstChild("PosPart")

		if teleportParts and posPart then
			local roomZone = Zone.new(teleportParts)

			local roomData = {
				zone = roomZone,
				posPart = posPart,
				hostPlayer = nil,
				maxPlayers = 1,
				members = {},
				isStarting = false
			}

			_rooms[roomFolder.Name] = roomData

			roomZone.playerEntered:Connect(function(player)
				if #roomData.members >= roomData.maxPlayers and roomData.hostPlayer then return end

				if not table.find(roomData.members, player) then
					table.insert(roomData.members, player)
				end

				local character = player.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")

				if hrp and humanoid then
					hrp.CFrame = posPart.CFrame * CFrame.new(0, 2, 0)
					humanoid.WalkSpeed = 0
					humanoid.JumpPower = 0
				end

				if roomData.hostPlayer == nil then
					roomData.hostPlayer = player
					_lobbyRemote:FireClient(player, "ShowLobbyUI", { roomName = roomFolder.Name })
				end
			end)

			roomZone.playerExited:Connect(function(player)
				if roomData.isStarting then return end

				local index = table.find(roomData.members, player)
				if index then
					table.remove(roomData.members, index)
				end

				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					local baseSpeed = character:GetAttribute("BaseWalkSpeed") or 24
					humanoid.WalkSpeed = baseSpeed
					humanoid.JumpPower = 50
				end

				if roomData.hostPlayer == player then
					roomData.hostPlayer = nil
					_lobbyRemote:FireClient(player, "HideLobbyUI")

					if #roomData.members > 0 then
						roomData.hostPlayer = roomData.members[1]
						_lobbyRemote:FireClient(roomData.hostPlayer, "ShowLobbyUI", { roomName = roomFolder.Name })
					end
				end
			end)
		end
	end

	_lobbyRemote.OnServerEvent:Connect(function(player, action, payload)
		if action == "StartRoom" then
			local roomName = payload.roomName
			local roomData = _rooms[roomName]

			if roomData and roomData.hostPlayer == player and not roomData.isStarting then
				roomData.maxPlayers = payload.roomSize or 1
				task.spawn(function()
					_startRoomCountdown(roomData)
				end)
			end

		elseif action == "LeaveRoom" then
			local roomName = payload.roomName
			local roomData = _rooms[roomName]

			if roomData and roomData.hostPlayer == player and not roomData.isStarting then
				_warpToSpawn(player)
			end
		end
	end)
end

return LobbyRoomService