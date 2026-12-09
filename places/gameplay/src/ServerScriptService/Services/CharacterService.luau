local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterService = {}

local _defaultWalkSpeed = 24
local _defaultJumpPower = 60
local _characterRemote = nil

local _playerBaseStats = {}
local _gameContainer = workspace:FindFirstChild("Game") or workspace:WaitForChild("Game", 10)

function CharacterService.ClearCamera(player)
	if _characterRemote then
		_characterRemote:FireClient(player, "ClearCamera")
	end
end

function CharacterService.ResetPlayer(player)
	_playerBaseStats[player.UserId] = {
		walkSpeedMult = 1,
		maxHealthAdd = 0
	}
end

function CharacterService.SetupCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end

	local stats = _playerBaseStats[player.UserId]
	if not stats then
		CharacterService.ResetPlayer(player)
		stats = _playerBaseStats[player.UserId]
	end

	humanoid.MaxHealth = 150 + stats.maxHealthAdd
	humanoid.Health = humanoid.MaxHealth

	local finalWalkSpeed = _defaultWalkSpeed * stats.walkSpeedMult

	if not _gameContainer:GetAttribute("IsPaused") then
		humanoid.WalkSpeed = finalWalkSpeed
		humanoid.JumpPower = _defaultJumpPower
	else
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
	end

	humanoid.AutoRotate = true

	character:SetAttribute("BaseWalkSpeed", finalWalkSpeed)
end

function CharacterService.ApplyStatUpgrade(player, modifiers)
	local stats = _playerBaseStats[player.UserId]
	if not stats then return end

	if modifiers.walkSpeedMult then
		stats.walkSpeedMult = stats.walkSpeedMult * modifiers.walkSpeedMult
	end

	if modifiers.maxHealthAdd then
		stats.maxHealthAdd = stats.maxHealthAdd + modifiers.maxHealthAdd
	end

	if player.Character then
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local oldMaxHealth = humanoid.MaxHealth
			humanoid.MaxHealth = 150 + stats.maxHealthAdd

			if humanoid.MaxHealth > oldMaxHealth then
				humanoid.Health = humanoid.Health + (humanoid.MaxHealth - oldMaxHealth)
			end

			local finalWalkSpeed = _defaultWalkSpeed * stats.walkSpeedMult
			player.Character:SetAttribute("BaseWalkSpeed", finalWalkSpeed)

			if not _gameContainer:GetAttribute("IsPaused") then
				humanoid.WalkSpeed = finalWalkSpeed
			end
		end
	end
end

function CharacterService.GetWalkSpeed(player)
	local stats = _playerBaseStats[player.UserId]
	if stats then
		return _defaultWalkSpeed * stats.walkSpeedMult
	end
	return _defaultWalkSpeed
end

function CharacterService.PauseAll()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 0
			hum.JumpPower = 0
		end
	end
end

function CharacterService.ResumeAll()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = CharacterService.GetWalkSpeed(player)
			hum.JumpPower = _defaultJumpPower
		end
	end
end

function CharacterService.Init()
	_G.CharacterService = CharacterService
end

return CharacterService