local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ComboService = {}

local _playerCombos = {}
local _comboTimeout = 3.0
local _updateConnection = nil
local _isPaused = false
local _isSlowMotion = false
local _comboRemote = ReplicatedStorage:FindFirstChild("Remotes"):FindFirstChild("ComboRemote")

local function _setupPlayerCombo(player)
	_playerCombos[player.UserId] = {
		count = 0,
		timeLeft = 0,
		isFrenzy = false
	}
end

local function _checkComboMilestones(player, comboCount)
	local stats = _playerCombos[player.UserId]
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")

	if comboCount == 10 and humanoid then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 15)
	elseif comboCount == 20 then
		if stats then stats.isFrenzy = true end
		if _comboRemote then _comboRemote:FireClient(player, "FrenzyStart") end
		if humanoid then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 25)
		end
	elseif comboCount == 50 and humanoid then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 50)
	end
end

local function _onComboDropped(player, finalCombo)
	local stats = _playerCombos[player.UserId]
	if stats then
		stats.count = 0
		stats.timeLeft = 0
		stats.isFrenzy = false

		if _comboRemote then
			_comboRemote:FireClient(player, "DropCombo", {})
		end
	end
end

local function _update(dt)
	if _isPaused then return end

	local dtScale = _isSlowMotion and 0.1 or 1
	local scaledDt = dt * dtScale

	for userId, stats in pairs(_playerCombos) do
		if stats.count > 0 then
			stats.timeLeft = stats.timeLeft - scaledDt
			if stats.timeLeft <= 0 then
				local player = Players:GetPlayerByUserId(userId)
				if player then
					_onComboDropped(player, stats.count)
				else
					stats.count = 0
					stats.timeLeft = 0
					stats.isFrenzy = false
				end
			end
		end
	end
end

function ComboService.AddCombo(player)
	local stats = _playerCombos[player.UserId]
	if not stats then
		_setupPlayerCombo(player)
		stats = _playerCombos[player.UserId]
	end

	stats.count = stats.count + 1
	stats.timeLeft = _comboTimeout

	_checkComboMilestones(player, stats.count)

	if _comboRemote then
		_comboRemote:FireClient(player, "UpdateCombo", { count = stats.count, timeout = _comboTimeout, isSlowed = _isSlowMotion })
	end
end

function ComboService.SetPaused(state)
	_isPaused = state
	if _comboRemote then
		if _isPaused then
			_comboRemote:FireAllClients("PauseCombo", {})
		else
			_comboRemote:FireAllClients("ResumeCombo", { isSlowed = _isSlowMotion })
		end
	end
end

function ComboService.SetSlowMotion(state)
	_isSlowMotion = state
	if _comboRemote then
		_comboRemote:FireAllClients("UpdateSlowState", { isSlowed = state })
	end
end

function ComboService.GetCombo(player)
	local stats = _playerCombos[player.UserId]
	return stats and stats.count or 0
end

function ComboService.IsFrenzy(player)
	local stats = _playerCombos[player.UserId]
	return stats and stats.isFrenzy or false
end

function ComboService.Init()
	_G.ComboService = ComboService

	if not _updateConnection then
		_updateConnection = RunService.Heartbeat:Connect(_update)
	end

	Players.PlayerRemoving:Connect(function(player)
		_playerCombos[player.UserId] = nil
	end)
end

return ComboService