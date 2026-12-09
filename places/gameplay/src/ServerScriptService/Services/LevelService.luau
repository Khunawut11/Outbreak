local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UpgradeConfig = require(ReplicatedStorage.Shared.UpgradeConfig)

local LevelService = {}

local _levelRemote = nil
local _playerStats = {}
local _rng = Random.new()

local _sharedExp = 0
local _sharedLevel = 1
local _sharedMaxExp = 0
local _pendingSharedLevelUps = 0
local _pendingPlayers = {}
local _pendingOptions = {}

local _processSharedLevelUp
local _waitForAllPlayers

local function _getExpForLevel(level)
	return math.floor(UpgradeConfig.EXP_BASE + (level * UpgradeConfig.EXP_SCALE * UpgradeConfig.EXP_MULT))
end

_sharedMaxExp = _getExpForLevel(1)

local function _pickRandomCard(pool)
	local totalWeight = 0
	for _, card in ipairs(pool) do totalWeight = totalWeight + card.weight end

	local roll = _rng:NextInteger(1, totalWeight)
	local cumulative = 0
	for _, card in ipairs(pool) do
		cumulative = cumulative + card.weight
		if roll <= cumulative then return card end
	end
	return pool[1]
end

local function _hasRequirement(ownedUpgrades, req)
	if not req then return true end
	local function owns(id)
		for _, ownedId in ipairs(ownedUpgrades) do
			if ownedId == id then return true end
		end
		return false
	end
	if type(req) == "table" then
		for _, r in ipairs(req) do
			if not owns(r) then return false end
		end
		return true
	end
	return owns(req)
end

local function _getTransferableUpgrades(player, fromWeaponId, toWeaponId, ownedUpgradeIds)
	local fromUpgrades = UpgradeConfig.WeaponUpgrades[fromWeaponId]
	local toUpgrades = UpgradeConfig.WeaponUpgrades[toWeaponId]
	if not fromUpgrades or not toUpgrades then return {} end

	local ownedSet = {}
	for _, id in ipairs(ownedUpgradeIds) do ownedSet[id] = true end

	local fromWeapon = _G.WeaponService and _G.WeaponService.GetPlayerWeapon(player, fromWeaponId)
	local altFireKeys = fromWeapon and fromWeapon:GetAltFireKeys() or {}

	local modifierTotals = {}
	local behaviorSet = {}

	for _, upg in ipairs(fromUpgrades) do
		if ownedSet[upg.id] then
			if upg.modifiers then
				for key, val in pairs(upg.modifiers) do
					if not altFireKeys[key] then
						modifierTotals[key] = (modifierTotals[key] or 0) + (type(val) == "number" and val or 0)
					end
				end
			end
			if upg.behaviors then
				for key, _ in pairs(upg.behaviors) do
					behaviorSet[key] = true
				end
			end
		end
	end

	local toApply = {}
	local accumulated = {}

	for _, upg in ipairs(toUpgrades) do
		if (not upg.modifiers and not upg.behaviors) or upg.isEvolution then continue end

		local qualifies = false

		if upg.modifiers then
			for key, val in pairs(upg.modifiers) do
				if altFireKeys[key] then continue end
				if modifierTotals[key] then
					accumulated[key] = (accumulated[key] or 0) + (type(val) == "number" and val or 0)
					if accumulated[key] <= modifierTotals[key] then qualifies = true end
				end
			end
		end

		if upg.behaviors then
			for key, _ in pairs(upg.behaviors) do
				if behaviorSet[key] then qualifies = true end
			end
		end

		if qualifies then table.insert(toApply, upg) end
	end

	return toApply
end

function LevelService.GetPlayerUpgrades(player)
	local stats = _playerStats[player.UserId]
	return stats and stats.upgrades or {}
end

function LevelService.AddUpgradeRecord(player, upgradeId)
	local stats = _playerStats[player.UserId]
	if stats then table.insert(stats.upgrades, upgradeId) end
end

function LevelService.GenerateOptions(player, count)
	if not _G.WeaponService then return {} end

	local ownedUpgrades = LevelService.GetPlayerUpgrades(player)
	local loadoutIds = _G.WeaponService.GetLoadoutIds(player)
	local validPool = {}

	for _, newWep in ipairs(UpgradeConfig.NewWeapons or {}) do
		local hasWeapon = false
		for _, wId in ipairs(loadoutIds) do
			if wId == newWep.weaponId then hasWeapon = true; break end
		end
		if not hasWeapon then table.insert(validPool, newWep) end
	end

	for _, playerStat in ipairs(UpgradeConfig.PlayerUpgrades or {}) do
		local owned = false
		for _, ownedId in ipairs(ownedUpgrades) do
			if ownedId == playerStat.id then owned = true; break end
		end
		if not owned and _hasRequirement(ownedUpgrades, playerStat.req) then
			table.insert(validPool, playerStat)
		end
	end

	for _, weaponId in ipairs(loadoutIds) do
		local wUpgrades = UpgradeConfig.WeaponUpgrades[weaponId]
		if not wUpgrades then continue end
		for _, upg in ipairs(wUpgrades) do
			local owned = false
			for _, ownedId in ipairs(ownedUpgrades) do
				if ownedId == upg.id then owned = true; break end
			end
			if not owned and _hasRequirement(ownedUpgrades, upg.req) then
				local clone = table.clone(upg)
				clone.targetWeaponId = weaponId
				table.insert(validPool, clone)
			end
		end
	end

	local finalOptions = {}
	local needed = math.min(count, #validPool)
	for _ = 1, needed do
		local picked = _pickRandomCard(validPool)
		table.insert(finalOptions, picked)
		for idx, c in ipairs(validPool) do
			if c.id == picked.id then table.remove(validPool, idx); break end
		end
	end

	return finalOptions
end

local function _applyUpgrade(player, validCard)
	LevelService.AddUpgradeRecord(player, validCard.id)

	if _G.GameLoopService then
		_G.GameLoopService.AddUpgrade(player, validCard.id)
	end

	if validCard.isEvolution then
		if _G.WeaponService then
			local ownedUpgrades = LevelService.GetPlayerUpgrades(player)
			local transferable = _getTransferableUpgrades(player, validCard.targetWeaponId, validCard.weaponId, ownedUpgrades)

			local loadout = _G.WeaponService.GetLoadoutIds(player)
			local newLoadout = {}
			for _, wId in ipairs(loadout) do
				table.insert(newLoadout, wId == validCard.targetWeaponId and validCard.weaponId or wId)
			end
			_G.WeaponService.UpdateLoadout(player, newLoadout)

			for _, upg in ipairs(transferable) do
				LevelService.AddUpgradeRecord(player, upg.id)
				_G.WeaponService.ApplyUpgrade(player, validCard.weaponId, upg.id)
			end

			local fromWeapon = _G.WeaponService.GetPlayerWeapon(player, validCard.targetWeaponId)
			if fromWeapon and fromWeapon._behaviors then
				local behaviorsToTransfer = {}
				for key, behaviorInstance in pairs(fromWeapon._behaviors) do
					behaviorsToTransfer[key] = behaviorInstance._modifiers or {}
				end
				if next(behaviorsToTransfer) then
					_G.WeaponService.ApplyBehaviorsDirect(player, validCard.weaponId, behaviorsToTransfer)
				end
			end

			task.delay(0.2, function()
				_G.WeaponService.ForceEquipWeapon(player, validCard.weaponId)
			end)
		end

	elseif validCard.isWeapon then
		if _G.WeaponService then
			local loadout = _G.WeaponService.GetLoadoutIds(player)
			table.insert(loadout, validCard.weaponId)
			_G.WeaponService.GiveLoadout(player, loadout)
		end

	elseif validCard.isPlayerStat then
		if _G.CharacterService then
			_G.CharacterService.ApplyStatUpgrade(player, validCard.statModifiers)
		end

	else
		if _G.WeaponService then
			local targetWeapon = validCard.targetWeaponId or string.split(validCard.id, "_")[1]
			_G.WeaponService.ApplyUpgrade(player, targetWeapon, validCard.id)
		end
	end
end

_waitForAllPlayers = function()
	task.spawn(function()
		local elapsed = 0
		while next(_pendingPlayers) and elapsed < 20 do
			task.wait(0.2)
			elapsed = elapsed + 0.2
		end

		for userId, _ in pairs(_pendingPlayers) do
			local player = Players:GetPlayerByUserId(userId)
			if player then
				local options = _pendingOptions[userId]
				if options and #options > 0 then
					local picked = _pickRandomCard(options)
					_applyUpgrade(player, picked)
				end
				if _levelRemote then
					_levelRemote:FireClient(player, "CloseUpgrade", {})
				end
			end
		end

		table.clear(_pendingPlayers)
		table.clear(_pendingOptions)

		if _G.GameLoopService then _G.GameLoopService.ResumeGame() end

		if _pendingSharedLevelUps > 0 then
			_processSharedLevelUp()
		end
	end)
end

_processSharedLevelUp = function()
	if _pendingSharedLevelUps <= 0 then return end

	task.spawn(function()
		if _G.GameLoopService then
			while _G.GameLoopService.IsPaused() do task.wait(0.1) end
			_G.GameLoopService.PauseGame()
		end

		_pendingSharedLevelUps = _pendingSharedLevelUps - 1
		table.clear(_pendingPlayers)
		table.clear(_pendingOptions)

		for _, player in ipairs(Players:GetPlayers()) do
			if player:GetAttribute("IsPlaying") then
				if _G.WeaponService then _G.WeaponService.CancelPlayerReload(player) end

				local options = LevelService.GenerateOptions(player, 3)
				_pendingOptions[player.UserId] = options
				_pendingPlayers[player.UserId] = true

				if _levelRemote then
					_levelRemote:FireClient(player, "LevelUp", { upgrades = options })
				end
			end
		end

		_waitForAllPlayers()
	end)
end

function LevelService.ResetSharedState()
	_sharedExp = 0
	_sharedLevel = 1
	_sharedMaxExp = _getExpForLevel(1)
	_pendingSharedLevelUps = 0
	table.clear(_pendingPlayers)
	table.clear(_pendingOptions)
end

function LevelService.ResetPlayer(player)
	_playerStats[player.UserId] = {
		upgrades = {}
	}
end

function LevelService.AddExp(amount)
	_sharedExp = _sharedExp + amount
	local leveledUp = false

	while _sharedExp >= _sharedMaxExp do
		_sharedExp = _sharedExp - _sharedMaxExp
		_sharedLevel = _sharedLevel + 1
		_sharedMaxExp = _getExpForLevel(_sharedLevel)
		_pendingSharedLevelUps = _pendingSharedLevelUps + 1
		leveledUp = true

		if _G.GameLoopService then
			for _, player in ipairs(Players:GetPlayers()) do
				if player and player.Parent then
					_G.GameLoopService.UpdateLevel(player, _sharedLevel)
				end
			end
		end
	end

	if leveledUp then _processSharedLevelUp() end
end

function LevelService.ClearAllUpgrades(player)
	local stats = _playerStats[player.UserId]
	if stats then stats.upgrades = {} end
end

local function _onServerEvent(player, action, payload)
	if action ~= "SelectUpgrade" then return end
	if not _pendingPlayers[player.UserId] then return end

	local clientCardData = payload and payload.cardData
	if not clientCardData then return end

	local options = _pendingOptions[player.UserId]
	if not options then return end

	local validCard = nil
	for _, opt in ipairs(options) do
		if opt.id == clientCardData.id then
			validCard = opt
			break
		end
	end

	if not validCard then return end

	_applyUpgrade(player, validCard)
	_pendingPlayers[player.UserId] = nil

	if _levelRemote then
		_levelRemote:FireClient(player, "CloseUpgrade", {})
	end
end

function LevelService.Init()
	_G.LevelService = LevelService

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	_levelRemote = remotes:WaitForChild("LevelRemote")
	_levelRemote.OnServerEvent:Connect(_onServerEvent)

	Players.PlayerAdded:Connect(LevelService.ResetPlayer)
	for _, p in ipairs(Players:GetPlayers()) do LevelService.ResetPlayer(p) end

	Players.PlayerRemoving:Connect(function(player)
		_playerStats[player.UserId] = nil
		if _pendingPlayers[player.UserId] then
			_pendingPlayers[player.UserId] = nil
			_pendingOptions[player.UserId] = nil
			if not next(_pendingPlayers) and _G.GameLoopService then
				_G.GameLoopService.ResumeGame()
			end
		end
	end)
end

return LevelService