local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WeaponManager = require(script.WeaponManager)

local WeaponService = {}

local _weaponRemote = nil
local _weaponFunction = nil
local _hitQueue = {}
local _visualQueue = {}

local MAX_HITS_PER_FRAME = 4

local _gameContainer = workspace:FindFirstChild("Game") or workspace:WaitForChild("Game", 10)

local function _broadcast(fromPlayer, weaponId, extraData)
	_weaponRemote:FireAllClients(fromPlayer, "Response", weaponId, extraData)
end

local function _broadcastTo(toPlayer, fromPlayer, weaponId, extraData)
	_weaponRemote:FireClient(toPlayer, fromPlayer, "Response", weaponId, extraData)
end

local function _canUseWeapon(player)
	if not player.Character then return false end
	if _gameContainer:GetAttribute("IsPaused") then return false end

	if not _G.StateManagerService then return true end

	local char = player.Character

	if _G.StateManagerService.GetState(char, "IsDead") then return false end
	if _G.StateManagerService.GetState(char, "IsStunned") then return false end
	if _G.StateManagerService.GetState(char, "IsActing") then return false end
	if _G.StateManagerService.GetState(char, "IsDashing") then return false end

	return true
end

local _serverActions = {}

_serverActions["Fire"] = function(player, payload)
	if not _canUseWeapon(player) then
		if typeof(payload.weaponId) == "string" then
			local current, reserve = WeaponManager.GetAmmoState(player, payload.weaponId)
			_weaponRemote:FireClient(player, "AmmoChanged", {
				weaponId = payload.weaponId,
				current = current,
				reserve = reserve,
				ackSequence = payload.fireSequence
			})
		end
		return
	end

	local weaponId = payload.weaponId
	local origin = payload.origin
	local direction = payload.direction
	local spreadSeed = payload.spreadSeed

	if typeof(weaponId) ~= "string"
		or typeof(origin) ~= "Vector3"
		or typeof(direction) ~= "Vector3"
	then return end

	local fired, isSpecial = WeaponManager.HandleFireRequest(player, weaponId, origin, direction, spreadSeed)

	local current, reserve = WeaponManager.GetAmmoState(player, weaponId)
	_weaponRemote:FireClient(player, "AmmoChanged", {
		weaponId = weaponId,
		current = current,
		reserve = reserve,
		ackSequence = payload.fireSequence
	})

	if not fired then return end

	_broadcast(player, weaponId, {
		Phase = "Fire",
		origin = origin,
		direction = direction,
		isSpecial = isSpecial or false,
		spreadSeed = spreadSeed
	})
end

_serverActions["AltFire"] = function(player, payload)
	if not _canUseWeapon(player) then return end
	if typeof(payload.weaponId) ~= "string" then return end
	WeaponManager.HandleAltFireRequest(player, payload.weaponId, payload.origin, payload.direction)
end

_serverActions["Reload"] = function(player, payload)
	if not _canUseWeapon(player) then return end
	if typeof(payload.weaponId) ~= "string" then return end
	WeaponManager.HandleReloadRequest(player, payload.weaponId)
end

_serverActions["SwitchWeapon"] = function(player, payload)
	if not _canUseWeapon(player) then return end
	if typeof(payload.weaponId) ~= "string" then return end
	WeaponManager.SetActiveWeapon(player, payload.weaponId)
end

_serverActions["UnequipWeapon"] = function(player, _payload)
	WeaponManager.SetActiveWeapon(player, nil)
end

_serverActions["CancelReload"] = function(player, payload)
	if typeof(payload.weaponId) ~= "string" then return end
	WeaponManager.CancelPlayerReload(player)
end

local _functionActions = {}

_functionActions["GetAmmoState"] = function(player, payload)
	if typeof(payload.weaponId) ~= "string" then return { current = 0, reserve = 0 } end
	local current, reserve = WeaponManager.GetAmmoState(player, payload.weaponId)
	return { current = current, reserve = reserve }
end

_functionActions["GetAllAmmoStates"] = function(player, payload)
	return WeaponManager.GetAllAmmoStates(player, payload.loadout)
end

local function _onServerEvent(player, action, payload)
	if typeof(action) ~= "string" then return end
	if typeof(payload) ~= "table" then payload = {} end
	local handler = _serverActions[action]
	if handler then handler(player, payload) end
end

local function _onServerInvoke(player, action, payload)
	if typeof(action) ~= "string" then return nil end
	if typeof(payload) ~= "table" then payload = {} end
	local handler = _functionActions[action]
	if handler then return handler(player, payload) end
end

local function _setupManagerCallbacks()
	WeaponManager.OnHit = function(hitContext)
		table.insert(_hitQueue, hitContext)
	end

	WeaponManager.OnAmmoChanged = function(owner, weaponId, currentAmmo, reserveAmmo)
		if _G.StateManagerService and owner.Character then
			_G.StateManagerService.SetReloading(owner.Character, false)
		end
		_weaponRemote:FireClient(owner, "AmmoChanged", { weaponId = weaponId, current = currentAmmo, reserve = reserveAmmo })
	end

	WeaponManager.OnReloadStart = function(owner, weaponId, reloadTime)
		if _G.StateManagerService and owner.Character then
			_G.StateManagerService.SetReloading(owner.Character, true)
		end
		_weaponRemote:FireClient(owner, "ReloadStart", { weaponId = weaponId, duration = reloadTime })
	end

	WeaponManager.OnWeaponUpgraded = function(owner, weaponId, modifiers, behaviors)
		_weaponRemote:FireClient(owner, "WeaponUpgraded", { weaponId = weaponId, modifiers = modifiers, behaviors = behaviors })
	end

	WeaponManager.OnVisualBullet = function(visualContext)
		table.insert(_visualQueue, visualContext)
	end
end

local function _onHeartbeat(dt)
	if #_hitQueue > 0 then
		local count = math.min(#_hitQueue, MAX_HITS_PER_FRAME)
		for i = #_hitQueue, #_hitQueue - count + 1, -1 do
			local ctx = table.remove(_hitQueue)
			local broadcasts = WeaponManager.ProcessHit(ctx)
			if broadcasts then
				for _, data in ipairs(broadcasts) do
					_broadcast(data.player, data.weaponId, data.payload)
				end
			end
		end
	end

	if #_visualQueue > 0 then
		for _, vCtx in ipairs(_visualQueue) do
			local fromPlayer = Players:GetPlayerByUserId(vCtx.shooterId)
			if fromPlayer then
				_broadcast(fromPlayer, vCtx.weaponId, {
					Phase = "Fire",
					origin = vCtx.origin,
					direction = vCtx.direction,
					isSpecial = true,
				})
			end
		end
		table.clear(_visualQueue)
	end

	WeaponManager.UpdateCooldowns(dt)
end

function WeaponService.SetActiveWeapon(player, weaponId)
	WeaponManager.SetActiveWeapon(player, weaponId)
end

function WeaponService.ForceEquipWeapon(player, weaponId)
	WeaponManager.SetActiveWeapon(player, weaponId)
	if _weaponRemote then
		_weaponRemote:FireClient(player, "SwitchWeapon", { weaponId = weaponId })
	end
end

function WeaponService.UpdateLoadout(player, loadoutIds)
	WeaponManager.GiveLoadout(player, loadoutIds)
	_weaponRemote:FireClient(player, "EquipLoadout", loadoutIds)
end

function WeaponService.ApplyUpgrade(player, weaponId, upgradeId)
	WeaponManager.CancelPlayerReload(player)
	WeaponManager.ApplyUpgrade(player, weaponId, upgradeId)
end

function WeaponService.GetLoadoutIds(player)
	return WeaponManager.GetLoadoutIds(player)
end

function WeaponService.GiveLoadout(player, loadout)
	return WeaponManager.GiveLoadout(player, loadout)
end

function WeaponService.CancelPlayerReload(player)
	WeaponManager.CancelPlayerReload(player)
end

function WeaponService.SetTimeStop(state)
	WeaponManager.SetTimeStop(state)
end

function WeaponService.GetPlayerWeapon(player, weaponId)
	return WeaponManager.GetPlayerWeapon(player, weaponId)
end

function WeaponService.Init()
	_G.WeaponService = WeaponService
	WeaponManager.Init()

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	_weaponRemote = remotes:WaitForChild("WeaponRemote")
	_weaponFunction = remotes:WaitForChild("WeaponFunction")

	_setupManagerCallbacks()

	_weaponRemote.OnServerEvent:Connect(_onServerEvent)
	_weaponFunction.OnServerInvoke = _onServerInvoke

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			task.wait(0.1)
			WeaponManager.OnCharacterRespawn(player, character)
		end)
	end)

	for _, p in ipairs(Players:GetPlayers()) do
		p.CharacterAdded:Connect(function(character)
			task.wait(0.1)
			WeaponManager.OnCharacterRespawn(p, character)
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		WeaponManager.RemoveLoadout(player)
	end)

	RunService.Heartbeat:Connect(_onHeartbeat)
end

function WeaponService.ApplyBehaviorsDirect(player, weaponId, behaviors)
	WeaponManager.CancelPlayerReload(player)
	WeaponManager.ApplyBehaviorsDirect(player, weaponId, behaviors)
	if _weaponRemote then
		_weaponRemote:FireClient(player, "WeaponUpgraded", { weaponId = weaponId, behaviors = behaviors })
	end
end

return WeaponService