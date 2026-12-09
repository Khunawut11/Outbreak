local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local WeaponManager = require(script.WeaponManager)

local WeaponController = {}

WeaponController.WeaponChanged = nil
WeaponController.AmmoChanged = nil
WeaponController.ReloadStarted = nil
WeaponController.WeaponFired = nil
WeaponController.AltFireUsed = nil
WeaponController.LoadoutChanged = nil

local _localPlayer = Players.LocalPlayer
local _character = nil
local _weaponRemote = nil
local _weaponFunction = nil
local _currentWeaponId = nil
local _mouseDown = false
local _gameContainer = workspace:WaitForChild("Game")

local function _fireServer(action, payload)
	_weaponRemote:FireServer(action, payload)
end

local function _invokeServer(action, payload)
	return _weaponFunction:InvokeServer(action, payload)
end

local function _updateCrosshair()
	if _G.CrosshairUIController then
		if _currentWeaponId then
			local activeWeapon = WeaponManager.GetActiveWeapon()
			local spread = activeWeapon and activeWeapon.spread or 0
			_G.CrosshairUIController.SetWeapon(_currentWeaponId, spread)
		else
			_G.CrosshairUIController.SetWeapon(nil)
		end
	end
end

local function _canInteractWeapon()
	if _gameContainer:GetAttribute("IsPaused") then return false end
	if not _currentWeaponId then return false end
	if not _character or not _character.Parent then return false end
	if _character:GetAttribute("IsReloading") or WeaponManager.IsReloadPending() then return false end

	if _G.StateManagerController and _G.StateManagerController.GetState then
		if _G.StateManagerController.GetState("IsDead") then return false end
		if _G.StateManagerController.GetState("IsStunned") then return false end
		if _G.StateManagerController.GetState("IsDashing") then return false end
		if _G.StateManagerController.GetState("IsActing") then return false end
	end

	return true
end

local function _triggerReload()
	if not _canInteractWeapon() then return end

	if not WeaponManager.CanReload(_currentWeaponId) then return end

	if _character then
		_character:SetAttribute("IsReloading", true)
	end
	WeaponManager.SetReloadPending(true)

	_fireServer("Reload", { weaponId = _currentWeaponId })

	if WeaponController.ReloadStarted then
		local activeWeapon = WeaponManager.GetActiveWeapon()
		local reloadTime = activeWeapon and activeWeapon.reloadTime or 0
		local isSlowMotion = _gameContainer:GetAttribute("IsSlowMotion") or false
		local reloadDuration = isSlowMotion and (reloadTime * 10) or reloadTime
		WeaponController.ReloadStarted(reloadDuration)
	end
end

local function _attemptFire()
	if not _canInteractWeapon() then return end

	local origin, direction = WeaponManager.GetFireOriginAndDirection()
	local spreadSeed = math.random(1, 16777215)

	local fired, seq, isSpecial = WeaponManager.AttemptFire(_currentWeaponId, origin, direction, spreadSeed)
	if not fired then return end

	_fireServer("Fire", { weaponId = _currentWeaponId, origin = origin, direction = direction, fireSequence = seq, spreadSeed = spreadSeed })

	if WeaponController.WeaponFired then
		local activeWeapon = WeaponManager.GetActiveWeapon()
		WeaponController.WeaponFired(math.max(1.5, activeWeapon and activeWeapon.spread or 0))
	end

	if WeaponController.AmmoChanged then
		local current, reserve = WeaponManager.GetAmmoState(_currentWeaponId)
		WeaponController.AmmoChanged(current, reserve)
		if current <= 0 and reserve > 0 then
			_triggerReload()
		end
	end
end

local function _equipSlot(slotIndex)
	if _G.StateManagerController and _G.StateManagerController.GetState then
		if _G.StateManagerController.GetState("IsActing") then return end
	end

	local loadoutIds = WeaponManager.GetLoadoutIds()
	local targetId = loadoutIds[slotIndex]
	if not targetId then return end

	WeaponManager.IncrementFireToken()

	if _character then _character:SetAttribute("IsReloading", false) end
	WeaponManager.SetReloadPending(false)

	if targetId == _currentWeaponId then
		_currentWeaponId = nil
		WeaponManager.ResetFireState()
		_fireServer("UnequipWeapon", {})

		WeaponManager.SetActiveWeapon(_character, nil)
		if WeaponController.WeaponChanged then
			WeaponController.WeaponChanged(nil)
		end
		_updateCrosshair()
	else
		_currentWeaponId = targetId
		WeaponManager.ResetFireState()
		_fireServer("SwitchWeapon", { weaponId = targetId })

		WeaponManager.SetActiveWeapon(_character, targetId)

		if WeaponController.WeaponChanged then
			WeaponController.WeaponChanged(_currentWeaponId)
		end
		_updateCrosshair()

		if WeaponController.AmmoChanged then
			local current, reserve = WeaponManager.GetAmmoState(_currentWeaponId)
			WeaponController.AmmoChanged(current, reserve)
		end
	end
end

local _clientActions = {}

_clientActions["EquipLoadout"] = function(loadout)
	WeaponManager.IncrementFireToken()

	if _currentWeaponId then
		WeaponManager.SetActiveWeapon(_character, nil)
		if WeaponController.WeaponChanged then
			WeaponController.WeaponChanged(nil)
		end
	end

	_currentWeaponId = nil
	WeaponManager.SetReloadPending(false)

	if not _character then
		_character = _localPlayer.Character or _localPlayer.CharacterAdded:Wait()
	end

	WeaponManager.RebuildAllBehaviors(_character, loadout)

	if WeaponController.LoadoutChanged then
		WeaponController.LoadoutChanged(loadout)
	end

	local result = _invokeServer("GetAllAmmoStates", { loadout = loadout })
	if type(result) == "table" then
		WeaponManager.SetAllAmmoStates(result)

		local firstId = loadout[1]
		if firstId then
			_currentWeaponId = firstId
			WeaponManager.SetActiveWeapon(_character, firstId)
			_fireServer("SwitchWeapon", { weaponId = firstId })
			if WeaponController.WeaponChanged then
				WeaponController.WeaponChanged(firstId)
			end
			if WeaponController.AmmoChanged then
				local cur, res = WeaponManager.GetAmmoState(firstId)
				WeaponController.AmmoChanged(cur, res)
			end
		end
	end

	_updateCrosshair()
end

_clientActions["SwitchWeapon"] = function(payload)
	local targetId = payload.weaponId
	if not targetId then return end

	WeaponManager.IncrementFireToken()
	if _character then _character:SetAttribute("IsReloading", false) end
	WeaponManager.SetReloadPending(false)

	_currentWeaponId = targetId

	if not _character then
		_character = _localPlayer.Character or _localPlayer.CharacterAdded:Wait()
	end

	WeaponManager.SetActiveWeapon(_character, targetId)

	if WeaponController.WeaponChanged then
		WeaponController.WeaponChanged(_currentWeaponId)
	end
	_updateCrosshair()

	if WeaponController.AmmoChanged then
		local current, reserve = WeaponManager.GetAmmoState(_currentWeaponId)
		WeaponController.AmmoChanged(current, reserve)
	end
end

_clientActions["AmmoChanged"] = function(payload)
	local targetId = payload.weaponId or _currentWeaponId
	if not targetId then return end

	if not payload.ackSequence then
		if _character then _character:SetAttribute("IsReloading", false) end
		WeaponManager.SetReloadPending(false)
	end

	WeaponManager.UpdateAmmoStateFromNetwork(payload)

	if targetId == _currentWeaponId and WeaponController.AmmoChanged then
		local current, reserve = WeaponManager.GetAmmoState(targetId)
		WeaponController.AmmoChanged(current, reserve)
	end
end

_clientActions["ReloadStart"] = function(payload)
	WeaponManager.PlayReloadAnim(payload.weaponId)
	if payload.weaponId == _currentWeaponId then
		if WeaponController.ReloadStarted then
			local isSlowMotion = _gameContainer:GetAttribute("IsSlowMotion") or false
			local reloadDuration = isSlowMotion and (payload.duration * 10) or payload.duration
			WeaponController.ReloadStarted(reloadDuration)
		end
	end
end

_clientActions["WeaponUpgraded"] = function(payload)
	if _character then _character:SetAttribute("IsReloading", false) end
	WeaponManager.SetReloadPending(false)
	WeaponManager.ApplyModifiers(payload.weaponId, payload.modifiers or {})

	if payload.behaviors then
		WeaponManager.ApplyBehaviors(payload.weaponId, payload.behaviors)
	end

	if payload.weaponId == _currentWeaponId then
		if WeaponController.WeaponChanged then
			WeaponController.WeaponChanged(_currentWeaponId)
		end
		if _G.CrosshairUIController then
			local activeWeapon = WeaponManager.GetActiveWeapon()
			if activeWeapon then
				_G.CrosshairUIController.UpdateBaseSpread(activeWeapon.spread)
			end
		end
	end
end

_clientActions["Response"] = function(fromPlayer, weaponId, extraData)
	local isLocalPlayer = (fromPlayer == _localPlayer)
	WeaponManager.HandleServerResponse(weaponId, extraData, isLocalPlayer)
end

local function _onClientEvent(param1, param2, param3, param4)
	local fromPlayer, action, weaponId, payload

	if typeof(param1) == "Instance" and param1:IsA("Player") then
		fromPlayer = param1
		action = param2
		weaponId = param3
		payload = param4
	else
		action = param1
		payload = param2
	end

	local handler = _clientActions[action]
	if not handler then return end

	if action == "Response" then
		handler(fromPlayer, weaponId, payload)
	else
		handler(payload)
	end
end

function WeaponController.Init()
	_G.WeaponController = WeaponController

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 15)
	if not remotesFolder then return end
	_weaponRemote = remotesFolder:WaitForChild("WeaponRemote", 10)
	_weaponFunction = remotesFolder:WaitForChild("WeaponFunction", 10)

	WeaponManager.Init()
	_weaponRemote.OnClientEvent:Connect(_onClientEvent)

	if _G.InputController then
		_G.InputController.Bind("WeaponShoot", function(isPressed)
			_mouseDown = isPressed

			if not (_G.DeviceController and (_G.DeviceController.IsMobile() or _G.DeviceController.IsConsole())) then
				if _G.CharacterController and not _G.CharacterController.IsMouseLocked() then
					_mouseDown = false
					return
				end
			end

			if _G.StateManagerController and _G.StateManagerController.GetState("IsActing") then
				_mouseDown = false
				return
			end

			if isPressed then
				local activeWeapon = WeaponManager.GetActiveWeapon()
				if not activeWeapon then return end

				_attemptFire()

				if activeWeapon.fireRate <= 0.15 then
					local token = WeaponManager.GetCurrentFireToken()
					task.spawn(function()
						while _mouseDown and token == WeaponManager.GetCurrentFireToken() do
							task.wait(activeWeapon.fireRate)
							if _G.StateManagerController and _G.StateManagerController.GetState("IsActing") then break end
							if _mouseDown and token == WeaponManager.GetCurrentFireToken() then
								_attemptFire()
							end
						end
					end)
				end
			end
		end)

		_G.InputController.Bind("WeaponReload", function(isPressed)
			if isPressed and _currentWeaponId then _triggerReload() end
		end)

		_G.InputController.Bind("WeaponAltFire", function(isPressed)
			if isPressed then
				if not _canInteractWeapon() then return end

				if WeaponManager.CanAltFire and not WeaponManager.CanAltFire(_currentWeaponId) then return end

				local origin, direction = WeaponManager.GetFireOriginAndDirection()
				_fireServer("AltFire", { weaponId = _currentWeaponId, origin = origin, direction = direction })
				WeaponManager.HandleAltFireRequestLocally(_currentWeaponId)

				if WeaponController.AltFireUsed then
					local activeWeapon = WeaponManager.GetActiveWeapon()
					local baseCooldown = activeWeapon and activeWeapon.config and activeWeapon.config.altFireCooldown or 15
					local isSlowMotion = _gameContainer:GetAttribute("IsSlowMotion") or false
					local cooldown = isSlowMotion and (baseCooldown * 10) or baseCooldown
					WeaponController.AltFireUsed(cooldown)
				end
			end
		end)

		_G.InputController.Bind("WeaponSlot1", function(isPressed) if isPressed then _equipSlot(1) end end)
		_G.InputController.Bind("WeaponSlot2", function(isPressed) if isPressed then _equipSlot(2) end end)
		_G.InputController.Bind("WeaponSlot3", function(isPressed) if isPressed then _equipSlot(3) end end)
		_G.InputController.Bind("WeaponSlot4", function(isPressed) if isPressed then _equipSlot(4) end end)
	end

	_localPlayer.CharacterAdded:Connect(function(character)
		_character = character
		_mouseDown = false
		WeaponManager.ResetFireState()
		WeaponManager.SetReloadPending(false)
		task.wait(1)
		WeaponManager.RebuildAllBehaviors(_character, WeaponManager.GetLoadoutIds())
	end)

	_character = _localPlayer.Character
end

function WeaponController.GetCurrentAmmo()
	if not _currentWeaponId then return 0, 0 end
	return WeaponManager.GetAmmoState(_currentWeaponId)
end

function WeaponController.GetCurrentWeaponId()
	return _currentWeaponId
end

function WeaponController.GetRecoilOffset(dt)
	return WeaponManager.GetRecoilAngles(dt)
end

function WeaponController.CancelReload()
	if _character and (_character:GetAttribute("IsReloading") or WeaponManager.IsReloadPending()) then
		_character:SetAttribute("IsReloading", false)
		WeaponManager.SetReloadPending(false)
		if _currentWeaponId then
			_fireServer("CancelReload", { weaponId = _currentWeaponId })
		end
		if WeaponController.AmmoChanged and _currentWeaponId then
			local current, reserve = WeaponManager.GetAmmoState(_currentWeaponId)
			WeaponController.AmmoChanged(current, reserve)
		end
	end
end

function WeaponController.HasAltFireUnlocked()
	local activeWeapon = WeaponManager.GetActiveWeapon()
	if activeWeapon and type(activeWeapon.HasAltFireUnlocked) == "function" then
		return activeWeapon:HasAltFireUnlocked() == true
	end
	return false
end

return WeaponController