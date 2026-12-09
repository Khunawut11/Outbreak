local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)
local UpgradeConfig = require(ReplicatedStorage.Shared.UpgradeConfig)

local ClassesFolder = script.Classes
local WeaponManager = {}

local _playerLoadouts = {}
local _classRegistry = {}
local _gameContainer = workspace:FindFirstChild("Game") or workspace:WaitForChild("Game", 10)

local function _loadClassRegistry()
	for _, moduleScript in ipairs(ClassesFolder:GetChildren()) do
		if moduleScript:IsA("ModuleScript") then
			local success, weaponClass = pcall(require, moduleScript)
			if success then
				_classRegistry[moduleScript.Name] = weaponClass
			end
		end
	end
end

WeaponManager.OnHit = nil
WeaponManager.OnAmmoChanged = nil
WeaponManager.OnReloadStart = nil
WeaponManager.OnWeaponUpgraded = nil
WeaponManager.OnVisualBullet = nil

local function _createWeaponInstance(weaponId)
	local weaponClass = _classRegistry[weaponId]
	if not weaponClass then return nil end
	return weaponClass.new(WeaponConfig.Weapons[weaponId])
end

local function _attachCallbacks(player, weaponInstance, weaponId)
	weaponInstance._onHitCallback = function(hitContext)
		if WeaponManager.OnHit then
			WeaponManager.OnHit(hitContext)
		end
	end
	weaponInstance._onReloadCallback = function(owner, wId, currentAmmo, reserveAmmo)
		if WeaponManager.OnAmmoChanged then
			WeaponManager.OnAmmoChanged(owner, wId, currentAmmo, reserveAmmo)
		end
	end
	weaponInstance._onReloadStartCallback = function(owner, wId, reloadTime)
		if WeaponManager.OnReloadStart then
			WeaponManager.OnReloadStart(owner, wId, reloadTime)
		end
	end
	weaponInstance._onVisualBulletCallback = function(visualContext)
		if WeaponManager.OnVisualBullet then
			WeaponManager.OnVisualBullet(visualContext)
		end
	end
end

function WeaponManager.UpdateCooldowns(dt)
	if _gameContainer:GetAttribute("IsPaused") then return end

	local scaledDt = dt
	if _gameContainer:GetAttribute("IsSlowMotion") then
		scaledDt = dt * 0.1
	end

	for _, loadout in pairs(_playerLoadouts) do
		for _, weapon in pairs(loadout.weapons) do
			if weapon._altFireCooldownTimer and weapon._altFireCooldownTimer > 0 then
				weapon._altFireCooldownTimer = math.max(0, weapon._altFireCooldownTimer - scaledDt)
			end
		end
	end
end

function WeaponManager.ApplyUpgrade(player, weaponId, upgradeId)
	local loadout = _playerLoadouts[player]
	if not loadout then return end

	local weapon = loadout.weapons[weaponId]
	if not weapon then return end

	local upgrades = UpgradeConfig.WeaponUpgrades[weaponId]
	if not upgrades then return end

	local upgradeData = nil
	for _, upg in ipairs(upgrades) do
		if upg.id == upgradeId then
			upgradeData = upg
			break
		end
	end

	if not upgradeData then return end

	if upgradeData.modifiers then
		weapon:ApplyModifiers(upgradeData.modifiers)
	end

	if upgradeData.behaviors then
		weapon:ApplyBehaviors(upgradeData.behaviors)
	end

	if WeaponManager.OnWeaponUpgraded then
		WeaponManager.OnWeaponUpgraded(player, weaponId, upgradeData.modifiers, upgradeData.behaviors)
	end
end

function WeaponManager.GiveLoadout(player, loadout)
	local loadoutIds = loadout or WeaponConfig.DefaultLoadout
	if _playerLoadouts[player] then
		WeaponManager.RemoveLoadout(player)
	end

	local weapons = {}
	for _, weaponId in ipairs(loadoutIds) do
		local instance = _createWeaponInstance(weaponId)
		if instance then
			instance:SetOwner(player)
			_attachCallbacks(player, instance, weaponId)
			weapons[weaponId] = instance
		end
	end

	_playerLoadouts[player] = {
		weapons = weapons,
		activeWeaponId = nil,
	}
	return weapons
end

function WeaponManager.GetPlayerWeapon(player, weaponId)
	local loadout = _playerLoadouts[player]
	if not loadout then return nil end
	return loadout.weapons[weaponId]
end

function WeaponManager.GetActiveWeapon(player)
	local loadout = _playerLoadouts[player]
	if not loadout then return nil end
	return loadout.weapons[loadout.activeWeaponId]
end

function WeaponManager.SetActiveWeapon(player, weaponId)
	local loadout = _playerLoadouts[player]
	if not loadout then return false end

	local oldWeaponId = loadout.activeWeaponId
	if oldWeaponId and oldWeaponId ~= weaponId then
		local oldWeapon = loadout.weapons[oldWeaponId]
		if oldWeapon then
			oldWeapon:OnUnequip(player.Character)
		end
	end

	loadout.activeWeaponId = weaponId

	if weaponId == nil then return true end

	local newWeapon = loadout.weapons[weaponId]
	if newWeapon then
		newWeapon:OnEquip(player.Character)
	end

	return true
end

function WeaponManager.GetLoadoutIds(player)
	local loadout = _playerLoadouts[player]
	if not loadout then return {} end
	local ids = {}
	for weaponId in pairs(loadout.weapons) do
		table.insert(ids, weaponId)
	end
	return ids
end

function WeaponManager.RemoveLoadout(player)
	local loadout = _playerLoadouts[player]
	if not loadout then return end
	for _, weaponInstance in pairs(loadout.weapons) do
		weaponInstance:Destroy()
	end
	_playerLoadouts[player] = nil
end

function WeaponManager.OnCharacterRespawn(player, character)
	local loadout = _playerLoadouts[player]
	if not loadout then return end

	for _, weapon in pairs(loadout.weapons) do
		weapon:SetOwner(player)
	end

	local activeId = loadout.activeWeaponId
	if activeId and loadout.weapons[activeId] then
		loadout.weapons[activeId]:OnEquip(character)
	end
end

function WeaponManager.HandleFireRequest(player, weaponId, origin, direction, spreadSeed)
	local loadout = _playerLoadouts[player]
	if not loadout then return false, false end

	local weapon = loadout.weapons[weaponId]
	if not weapon then return false, false end

	return weapon:ValidateAndFire(origin, direction, spreadSeed)
end

function WeaponManager.HandleAltFireRequest(player, weaponId, origin, direction)
	local weapon = WeaponManager.GetPlayerWeapon(player, weaponId)
	if weapon and weapon.OnAltFire then
		weapon:OnAltFire(origin, direction)
	end
end

function WeaponManager.HandleReloadRequest(player, weaponId)
	local loadout = _playerLoadouts[player]
	if not loadout then return end
	local weapon = loadout.weapons[weaponId]
	if not weapon then return end
	task.spawn(function()
		weapon:Reload()
	end)
end

function WeaponManager.GetAmmoState(player, weaponId)
	local weapon = WeaponManager.GetPlayerWeapon(player, weaponId)
	if not weapon then return 0, 0 end
	return weapon:GetAmmoState()
end

function WeaponManager.GetAllAmmoStates(player, loadoutIds)
	local result = {}
	if type(loadoutIds) == "table" then
		for _, weaponId in ipairs(loadoutIds) do
			if type(weaponId) == "string" then
				local current, reserve = WeaponManager.GetAmmoState(player, weaponId)
				result[weaponId] = { current = current, reserve = reserve }
			end
		end
	end
	return result
end

function WeaponManager.CancelPlayerReload(player)
	local activeWeapon = WeaponManager.GetActiveWeapon(player)
	if activeWeapon then
		activeWeapon:CancelReload()
	end
end

function WeaponManager.SetTimeStop(state)
	for _, loadout in pairs(_playerLoadouts) do
		for _, weapon in pairs(loadout.weapons) do
			if weapon.SetTimeStop then
				weapon:SetTimeStop(state)
			end
		end
	end
end

function WeaponManager.ProcessHit(hitContext)
	local broadcasts = {}

	if hitContext.isOrbHit then
		if hitContext.result and hitContext.shooter then
			table.insert(broadcasts, {
				player = hitContext.shooter,
				weaponId = hitContext.weaponId,
				payload = {
					Phase = "OrbHit",
					position = hitContext.result.Position,
				}
			})
		end
		return broadcasts
	end

	if hitContext.hitCharacter then
		local hitPlayer = Players:GetPlayerFromCharacter(hitContext.hitCharacter)
		if hitPlayer then return broadcasts end

		local humanoid = hitContext.hitCharacter:FindFirstChildOfClass("Humanoid")
		local part = hitContext.result and hitContext.result.Instance

		if part and _G.MonsterService then
			local monster = _G.MonsterService.GetMonster(hitContext.hitCharacter)
			if monster and monster.OnHitPart then
				monster:OnHitPart(part, hitContext)
			end
		end

		if humanoid then
			humanoid:TakeDamage(hitContext.damage)
		end

		if hitContext.behaviorEffect and hitContext.shooter then
			table.insert(broadcasts, {
				player = hitContext.shooter,
				weaponId = hitContext.weaponId,
				payload = {
					Phase = "BehaviorEffect",
					effect = hitContext.behaviorEffect
				}
			})
		end
	end

	if hitContext.result and hitContext.shooter then
		local isSpecial = hitContext.skillTags and hitContext.skillTags.Overdrive or false
		table.insert(broadcasts, {
			player = hitContext.shooter,
			weaponId = hitContext.weaponId,
			payload = {
				Phase = "Impact",
				position = hitContext.result.Position,
				normal = hitContext.result.Normal,
				isHeadshot = hitContext.isHeadshot,
				isSpecial = isSpecial,
				hitEnemy = (hitContext.hitCharacter ~= nil),
				hitModel = hitContext.hitCharacter
			}
		})
	end

	return broadcasts
end

function WeaponManager.Init()
	_loadClassRegistry()
end

function WeaponManager.ApplyBehaviorsDirect(player, weaponId, behaviors)
	local loadout = _playerLoadouts[player]
	if not loadout then return end
	local weapon = loadout.weapons[weaponId]
	if not weapon then return end
	weapon:ApplyBehaviors(behaviors)
end

return WeaponManager