local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local GameLoopConfig = require(ReplicatedStorage.Shared.GameLoopConfig)

local GameLoopService = {}

local LOBBY_PLACE_ID = 87933685109339
local GAMEOVER_DURATION = 60
local REVIVE_PRODUCT_ID = 3602992716

local _gameContainer = workspace:FindFirstChild("Game") or (function()
	local f = Instance.new("Folder")
	f.Name, f.Parent = "Game", workspace
	return f
end)()

local _gameState = "Waiting"
local _gameTime = 0
local _loopRoutine = nil
local _isPaused = false
local _isSlowMotion = false
local _matchStats = {}
local _gameLoopRemote = nil

local _targetRoomSize = 1
local _hostId = nil
local _mapName = "Crossroad"

local function _calcCoins(kills, time)
	return (kills * 12) + math.floor(time * 0.4)
end

local function _savePlayerStats(player, finalTime)
	local ms = _matchStats[player.UserId]
	if not ms or ms.saved then return end
	ms.saved = true
	if _G.ProfileStore then
		local prof = _G.ProfileStore.getProfile(player)
		if prof then
			local coinsEarned = _calcCoins(ms.kills, finalTime)
			prof.Data.currency.coins = prof.Data.currency.coins + coinsEarned
			local d = prof.Data.stats
			d.totalRuns = d.totalRuns + 1
			d.totalKills = d.totalKills + ms.kills
			d.totalUpgrades = d.totalUpgrades + #ms.upgrades
			if ms.highestLevel > d.highestLevel then
				d.highestLevel = ms.highestLevel
			end
			if finalTime > d.longestSurvivalTime then
				d.longestSurvivalTime = finalTime
			end
		end
	end
end

local function _pickMonster(difficulty)
	local total = 0
	local computed = {}
	for name, cfg in pairs(GameLoopConfig.SpawnWeights) do
		local w
		if cfg.growthPerLevel then
			w = math.min(cfg.max, cfg.base + cfg.growthPerLevel * difficulty)
		else
			w = math.max(cfg.min, cfg.base - cfg.decayPerLevel * difficulty)
		end
		computed[name] = w
		total = total + w
	end
	local roll = math.random() * total
	local cum = 0
	for name, w in pairs(computed) do
		cum = cum + w
		if roll <= cum then return name end
	end
	return next(GameLoopConfig.SpawnWeights)
end

local function _spawnMonsters(count, difficulty)
	if not _G.MonsterService or not _G.MapService then return end
	local current = _G.MonsterService.GetMonsterCount()
	local allowed = math.min(count, GameLoopConfig.MaxMonsters - current)
	if allowed <= 0 then return end
	for _ = 1, allowed do
		local pos = _G.MapService.GetRandomMonsterSpawn()
		local monsterType = _pickMonster(difficulty)
		_G.MonsterService.SpawnMonster(monsterType, pos + Vector3.new(0, 3, 0), difficulty)
	end
end

local function _gameLoop()
	local lastSpawn = tick()
	while _gameState == "Playing" do
		task.wait(0.25)
		local now = tick()
		local delta = now - lastSpawn
		lastSpawn = now
		if _isPaused then continue end
		if _isSlowMotion then delta = delta * 0.1 end
		_gameTime = _gameTime + delta
		_gameContainer:SetAttribute("PlayTime", _gameTime)
		local interval = GameLoopConfig.SpawnInterval
		if math.floor(_gameTime / interval) > math.floor((_gameTime - delta) / interval) then
			local difficulty = math.floor(_gameTime / GameLoopConfig.ScalingInterval)
			local spawnCount = GameLoopConfig.BaseSpawnPerWave + difficulty
			_spawnMonsters(spawnCount, difficulty)
		end
	end
end

local function _checkAllDead()
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("IsPlaying") then
			return false
		end
	end
	return true
end

local function _handlePlayerDeath(player)
	player:SetAttribute("IsPlaying", false)
	local ms = _matchStats[player.UserId]
	if ms then
		player:SetAttribute("FinalKills", ms.kills)
		local coinsEarned = _calcCoins(ms.kills, _gameTime)
		player:SetAttribute("FinalCoins", coinsEarned)
	end

	if _G.ProfileStore then
		local prof = _G.ProfileStore.getProfile(player)
		if prof then
			player:SetAttribute("ReviveTokens", prof.Data.currency.reviveTokens)
		end
	end

	if _gameState == "Playing" and _checkAllDead() then
		GameLoopService.EndGame()
	end
end

local function _spawnCharacter(player)
	if _G.CharacterService then _G.CharacterService.ResetPlayer(player) end

	local newCharacter = nil
	local connection = player.CharacterAdded:Connect(function(char)
		newCharacter = char
	end)

	player:LoadCharacter()
	connection:Disconnect()

	local character = newCharacter or player.Character or player.CharacterAdded:Wait()

	local hum = character:WaitForChild("Humanoid", 5)
	if hum then
		hum.Died:Connect(function()
			if _gameState == "Playing" then
				_handlePlayerDeath(player)
			end
		end)
	end

	local hrp = character:WaitForChild("HumanoidRootPart", 5)
	if hrp and _G.MapService then
		task.wait(0.1)
		local spawnPos = _G.MapService.GetRandomPlayerSpawn()
		if spawnPos then
			character:PivotTo(CFrame.new(spawnPos + Vector3.new(0, 5, 0)))
			task.delay(0.5, function()
				if not character or not character.Parent then return end
				if hrp.Position.Y < spawnPos.Y - 10 then
					character:PivotTo(CFrame.new(spawnPos + Vector3.new(0, 5, 0)))
				end
			end)
		end
	end

	if _G.CharacterService then _G.CharacterService.SetupCharacter(player, character) end
	if _G.WeaponService then
		local currentLoadout = _G.WeaponService.GetLoadoutIds(player)
		if not currentLoadout or #currentLoadout == 0 then
			_G.WeaponService.UpdateLoadout(player, WeaponConfig.DefaultLoadout)
		end
	end

	player:SetAttribute("IsPlaying", true)
end

local function _doRevivePlayer(player)
	if _gameState == "GameOver" then
		_gameState = "Playing"
		_gameContainer:SetAttribute("GameState", "Playing")
		_gameContainer:SetAttribute("GameOverCountdown", 0)
		if _loopRoutine then
			task.cancel(_loopRoutine)
			_loopRoutine = nil
		end
		_loopRoutine = task.spawn(_gameLoop)
	end

	player:SetAttribute("IsPlaying", true)
	task.spawn(_spawnCharacter, player)
end

function GameLoopService.AddKill(player)
	local s = _matchStats[player.UserId]
	if s then
		s.kills = s.kills + 1
		player:SetAttribute("Kills", s.kills)
	end
end

function GameLoopService.UpdateLevel(player, newLevel)
	if not player or not player.UserId then return end

	local s = _matchStats[player.UserId]
	if s and newLevel > s.highestLevel then
		s.highestLevel = newLevel
	end
end

function GameLoopService.AddUpgrade(player, upgradeId)
	local s = _matchStats[player.UserId]
	if s then table.insert(s.upgrades, upgradeId) end
end

function GameLoopService.IsPaused()
	return _isPaused
end

function GameLoopService.PauseGame()
	if _isPaused then return end
	_isPaused = true
	_gameContainer:SetAttribute("IsPaused", true)

	if _G.MonsterService then _G.MonsterService.PauseAllMonsters() end
	if _G.ComboService then _G.ComboService.SetPaused(true) end
	if _G.CharacterService then _G.CharacterService.PauseAll() end
end

function GameLoopService.ResumeGame()
	if not _isPaused then return end
	_isPaused = false
	_gameContainer:SetAttribute("IsPaused", false)

	if _G.MonsterService then
		if _isSlowMotion then
			_G.MonsterService.SlowAllMonsters(0.1)
		else
			_G.MonsterService.ResumeAllMonsters()
		end
	end
	if _G.ComboService then _G.ComboService.SetPaused(false) end
	if _G.CharacterService then _G.CharacterService.ResumeAll() end
end

function GameLoopService.SetSlowMotion(state)
	if _isSlowMotion == state then return end
	_isSlowMotion = state
	_gameContainer:SetAttribute("IsSlowMotion", state)
	if _G.MonsterService and not _isPaused then
		if state then
			_G.MonsterService.SlowAllMonsters(0.1)
		else
			_G.MonsterService.ResumeAllMonsters()
		end
	end
	if _G.WeaponService then
		_G.WeaponService.SetTimeStop(state)
	end
	if _G.ComboService then
		_G.ComboService.SetSlowMotion(state)
	end
end

function GameLoopService.StartGame(mapName)
	if _gameState == "Playing" then return end
	if not _G.MapService then return end

	_gameState = "Playing"
	_gameTime = 0
	_isPaused = false
	_isSlowMotion = false

	_gameContainer:SetAttribute("GameState", "Playing")
	_gameContainer:SetAttribute("IsPaused", false)
	_gameContainer:SetAttribute("IsSlowMotion", false)
	_gameContainer:SetAttribute("PlayTime", 0)
	table.clear(_matchStats)

	if not _G.MapService.LoadMap(mapName) then
		_gameState = "Waiting"
		_gameContainer:SetAttribute("GameState", "Waiting")
		return
	end

	if _G.LevelService then _G.LevelService.ResetSharedState() end

	for _, player in ipairs(Players:GetPlayers()) do
		_matchStats[player.UserId] = { kills = 0, highestLevel = 1, upgrades = {}, saved = false }
		player:SetAttribute("Kills", 0)

		if _G.ProfileStore then
			local prof = _G.ProfileStore.getProfile(player)
			if prof then
				player:SetAttribute("ReviveTokens", prof.Data.currency.reviveTokens)
			end
		end

		if _G.LevelService then _G.LevelService.ResetPlayer(player) end

		task.spawn(_spawnCharacter, player)
	end

	_loopRoutine = task.spawn(_gameLoop)
end

function GameLoopService.ProcessRevivePurchase(player)
	if not (_G.ProfileStore and _G.ProfileStore.getProfile(player)) then
		return false
	end

	if player:GetAttribute("IsPlaying") then
		local prof = _G.ProfileStore.getProfile(player)
		if prof then
			prof.Data.currency.coins = prof.Data.currency.coins + 150
		end
		return true
	end

	if _gameState ~= "Playing" and _gameState ~= "GameOver" then
		return false
	end

	_doRevivePlayer(player)
	return true
end

function GameLoopService.ProcessTokenRevive(player)
	if player:GetAttribute("IsPlaying") then return end
	if _gameState ~= "Playing" and _gameState ~= "GameOver" then return end

	local prof = _G.ProfileStore and _G.ProfileStore.getProfile(player)
	if not prof then return end

	if prof.Data.currency.reviveTokens > 0 then
		prof.Data.currency.reviveTokens = prof.Data.currency.reviveTokens - 1
		player:SetAttribute("ReviveTokens", prof.Data.currency.reviveTokens)
		_doRevivePlayer(player)
	end
end

function GameLoopService.EndGame()
	if _gameState == "GameOver" then return end
	_gameState = "GameOver"

	if _isPaused then GameLoopService.ResumeGame() end
	if _isSlowMotion then GameLoopService.SetSlowMotion(false) end

	if _loopRoutine then
		task.cancel(_loopRoutine)
		_loopRoutine = nil
	end

	local finalTime = _gameTime
	_gameContainer:SetAttribute("GameState", "GameOver")
	_gameContainer:SetAttribute("FinalTime", finalTime)

	for _, player in ipairs(Players:GetPlayers()) do
		player:SetAttribute("IsPlaying", false)
		local ms = _matchStats[player.UserId]
		if ms then
			player:SetAttribute("FinalKills", ms.kills)
			local coinsEarned = _calcCoins(ms.kills, finalTime)
			player:SetAttribute("FinalCoins", coinsEarned)
		end
	end

	task.spawn(function()
		for i = GAMEOVER_DURATION, 1, -1 do
			if _gameState ~= "GameOver" then return end
			_gameContainer:SetAttribute("GameOverCountdown", i)
			task.wait(1)
		end

		if _gameState ~= "GameOver" then return end

		_gameState = "Teleporting"
		_gameContainer:SetAttribute("GameState", "Teleporting")

		for _, player in ipairs(Players:GetPlayers()) do
			if _G.CharacterService and _G.CharacterService.ClearCamera then
				_G.CharacterService.ClearCamera(player)
			end
			if _G.WeaponService and _G.WeaponService.UpdateLoadout then
				_G.WeaponService.UpdateLoadout(player, {})
			end
		end

		if _G.MonsterService and _G.MonsterService.ClearAllMonsters then
			_G.MonsterService.ClearAllMonsters()
		else
			local activeFolder = workspace:FindFirstChild("ActiveMonsters")
			if activeFolder then activeFolder:ClearAllChildren() end
		end

		if _G.MapService then _G.MapService.UnloadMap() end

		local remaining = {}
		for _, p in ipairs(Players:GetPlayers()) do
			_savePlayerStats(p, finalTime)
			table.insert(remaining, p)
		end

		if #remaining > 0 then
			local ok, err = pcall(function()
				TeleportService:TeleportAsync(LOBBY_PLACE_ID, remaining)
			end)
		end
	end)
end

function GameLoopService.Init()
	_G.GameLoopService = GameLoopService

	_gameContainer:SetAttribute("GameState", "Waiting")
	_gameContainer:SetAttribute("IsPaused", false)
	_gameContainer:SetAttribute("IsSlowMotion", false)
	_gameContainer:SetAttribute("PlayTime", 0)
	_gameContainer:SetAttribute("GameOverCountdown", 0)

	local remotes = ReplicatedStorage:FindFirstChild("Remotes") or (function()
		local f = Instance.new("Folder")
		f.Name, f.Parent = "Remotes", ReplicatedStorage
		return f
	end)()

	_gameLoopRemote = remotes:FindFirstChild("GameLoopRemote")
	if not _gameLoopRemote then
		_gameLoopRemote = Instance.new("RemoteEvent")
		_gameLoopRemote.Name = "GameLoopRemote"
		_gameLoopRemote.Parent = remotes
	end

	_gameLoopRemote.OnServerEvent:Connect(function(player, action)
		if action == "ReturnToLobby" then
			if player:GetAttribute("IsPlaying") then return end
			if _gameState ~= "Playing" and _gameState ~= "GameOver" then return end
			_savePlayerStats(player, _gameTime)
			pcall(function()
				TeleportService:TeleportAsync(LOBBY_PLACE_ID, { player })
			end)
		elseif action == "UseTokenRevive" then
			GameLoopService.ProcessTokenRevive(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		if _gameState == "Playing" or _gameState == "GameOver" or _gameState == "Teleporting" then
			_savePlayerStats(player, _gameTime)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		_matchStats[player.UserId] = { kills = 0, highestLevel = 1, upgrades = {}, saved = false }
		player:SetAttribute("Kills", 0)

		if _G.ProfileStore then
			local prof = _G.ProfileStore.getProfile(player)
			if prof then
				player:SetAttribute("ReviveTokens", prof.Data.currency.reviveTokens)
			end
		end

		if _gameState == "Playing" then
			if _G.LevelService then _G.LevelService.ResetPlayer(player) end
			task.spawn(_spawnCharacter, player)
		end
	end)

	task.spawn(function()
		while not _G.MarketplaceService do task.wait(0.1) end
		_G.MarketplaceService.OnPurchaseFinished(REVIVE_PRODUCT_ID, GameLoopService.ProcessRevivePurchase, "DevProduct")
	end)

	task.spawn(function()
		local teleportDataFound = false
		local retryElapsed = 0

		while not teleportDataFound and retryElapsed < 10 do
			for _, p in ipairs(Players:GetPlayers()) do
				local joinData = p:GetJoinData()
				local tData = joinData and joinData.TeleportData

				if tData and tData.RoomSize then
					_targetRoomSize = tData.RoomSize or 1
					_hostId = tData.HostId
					_mapName = tData.MapName or "Crossroad"
					teleportDataFound = true
					break
				end
			end

			if not teleportDataFound then
				task.wait(1)
				retryElapsed = retryElapsed + 1
			end
		end

		if not teleportDataFound then
			_targetRoomSize = 1
			_mapName = "Crossroad"
		end

		local waitElapsed = 0
		while #Players:GetPlayers() < _targetRoomSize and waitElapsed < 30 do
			task.wait(1)
			waitElapsed = waitElapsed + 1
		end

		GameLoopService.StartGame(_mapName)
	end)
end

return GameLoopService