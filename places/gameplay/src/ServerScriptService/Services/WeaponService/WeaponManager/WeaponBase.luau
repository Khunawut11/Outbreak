local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FastCastRedux = require(ReplicatedStorage.Util.FastCastRedux)

local WeaponBase = {}
WeaponBase.__index = WeaponBase

local _rng = Random.new()
local _tau = math.pi * 2

function WeaponBase.new(config)
	local self = setmetatable({}, WeaponBase)
	self.config = config
	self.weaponId = config.weaponId
	self.damage = config.damage
	self.pelletCount = config.pelletCount
	self.burstCount = config.burstCount or 1
	self.burstDelay = config.burstDelay or 0.08
	self.fireRate = config.fireRate
	self.reloadTime = config.reloadTime
	self.magazineSize = config.magazineSize
	self.maxAmmo = config.maxAmmo
	self.range = config.range
	self.spread = config.spread
	self.projectileSpeed = config.projectileSpeed
	self.isExplosive = config.isExplosive or false
	self.splashRadius = config.splashRadius or 0
	self.splashDamageMult = config.splashDamageMult or 0

	self._currentAmmo = config.magazineSize
	self._reserveAmmo = config.maxAmmo
	self._isReloading = false
	self._lastFireTime = 0
	self._altFireCooldownTimer = 0
	self._owner = nil
	self._reloadThread = nil

	self._onHitCallback = nil
	self._onReloadCallback = nil
	self._onReloadStartCallback = nil
	self._onVisualBulletCallback = nil

	self._behaviors = {}
	self._altFireKeys = {}

	self._caster = FastCastRedux.new()
	self._behavior = nil

	self:_setupCaster()
	return self
end

function WeaponBase:RegisterAltFireKey(key)
	self._altFireKeys[key] = true
end

function WeaponBase:GetAltFireKeys()
	return self._altFireKeys
end

function WeaponBase:AttachBehavior(key, modifiers)
	if self._behaviors[key] then return end
	if _G.WeaponBehaviorService and _G.WeaponBehaviorService.IsBehaviorKey(key) then
		local newBehavior = _G.WeaponBehaviorService.CreateBehavior(key, self, modifiers or {})
		if newBehavior then
			self._behaviors[key] = newBehavior
		end
	end
end

function WeaponBase:DetachBehavior(key)
	local b = self._behaviors[key]
	if b then
		if b.Destroy then b:Destroy() end
		self._behaviors[key] = nil
	end
end

function WeaponBase:HasBehavior(key)
	return self._behaviors[key] ~= nil
end

function WeaponBase:_callHook(hookName, ...)
	for _, behavior in pairs(self._behaviors) do
		if behavior[hookName] then
			behavior[hookName](behavior, ...)
		end
	end
end

function WeaponBase:ApplyModifiers(modifiers)
	if modifiers.damage then self.damage = self.damage + modifiers.damage end
	if modifiers.pelletCount then self.pelletCount = self.pelletCount + modifiers.pelletCount end
	if modifiers.burstCount then self.burstCount = self.burstCount + modifiers.burstCount end
	if modifiers.fireRateMult then self.fireRate = self.fireRate * modifiers.fireRateMult end
	if modifiers.magazineSize then
		self.magazineSize = self.magazineSize + modifiers.magazineSize
		self._currentAmmo = self._currentAmmo + modifiers.magazineSize
	end
	if modifiers.reloadTimeMult then self.reloadTime = self.reloadTime * modifiers.reloadTimeMult end
	if modifiers.spreadMult then self.spread = self.spread * modifiers.spreadMult end
	if modifiers.spread then self.spread = self.spread + modifiers.spread end
end

function WeaponBase:ApplyBehaviors(behaviors)
	for key, mods in pairs(behaviors) do
		if _G.WeaponBehaviorService and _G.WeaponBehaviorService.IsBehaviorKey(key) then
			self:AttachBehavior(key, mods)
		end
	end
end

function WeaponBase:_setupCaster()
	self._activeCasts = {}
	self._isTimeStopped = false

	local oldFire = self._caster.Fire
	self._caster.Fire = function(c_self, ...)
		local cast = oldFire(c_self, ...)
		if cast then
			self._activeCasts[cast] = true
			if self._isTimeStopped then cast:Pause() end
		end
		return cast
	end

	self._caster.CastTerminating:Connect(function(cast)
		self._activeCasts[cast] = nil
		self:_callHook("OnCastTerminated", cast)
	end)

	self._caster.LengthChanged:Connect(function(cast, lastPoint, rayDir, rayDisplacement, segmentVelocity, cosmeticBullet)
		self:_callHook("OnLengthChanged", cast, lastPoint, rayDir, rayDisplacement, segmentVelocity)
	end)

	local function handleHit(cast, result, segmentVelocity, cosmeticBullet, isPierce)
		local hitPart = result.Instance
		if not hitPart then return end

		if self.OnHitSpecial then
			local handled = self:OnHitSpecial(hitPart, result, cast)
			if handled then return end
		end

		local hitCharacter = hitPart:FindFirstAncestorOfClass("Model")

		local hitContext = {
			shooter = self._owner,
			weaponId = self.weaponId,
			result = result,
			hitCharacter = hitCharacter,
			damage = self.damage,
			isHeadshot = false,
			skillTags = cast.UserData and cast.UserData.skillTags or {}
		}

		if not hitCharacter then
			if not isPierce and self.OnMissSpecial then self:OnMissSpecial() end
			if self._onHitCallback then
				task.defer(self._onHitCallback, hitContext)
			end
			self:_callHook("OnHit", hitContext)
			return
		end

		if not isPierce and self.OnMissSpecial then self:OnMissSpecial() end

		local humanoid = hitCharacter:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		hitContext.isHeadshot = hitPart.Name == "Head"
		hitContext.damage = self.damage

		if self.isExplosive then
			self:_resolveSplashDamage(hitContext)
		else
			if self._onHitCallback then
				task.defer(self._onHitCallback, hitContext)
			end
		end
		self:_callHook("OnHit", hitContext)
	end

	self._caster.RayHit:Connect(function(cast, result, segmentVelocity, cosmeticBullet)
		handleHit(cast, result, segmentVelocity, cosmeticBullet, false)
	end)

	self._caster.RayPierced:Connect(function(cast, result, segmentVelocity, cosmeticBullet)
		handleHit(cast, result, segmentVelocity, cosmeticBullet, true)
	end)
end

function WeaponBase:SetTimeStop(state)
	self._isTimeStopped = state
	if self._activeCasts then
		for cast in pairs(self._activeCasts) do
			if state then cast:Pause() else cast:Resume() end
		end
	end
end

function WeaponBase:_resolveSplashDamage(hitContext)
	local hitPosition = hitContext.result.Position
	local hitSphere = workspace:GetPartBoundsInRadius(hitPosition, self.splashRadius)
	local damagedChars = {}

	for _, part in ipairs(hitSphere) do
		local char = part:FindFirstAncestorOfClass("Model")
		if char and not damagedChars[char] then
			local humanoid = char:FindFirstChildOfClass("Humanoid")
			if humanoid then
				damagedChars[char] = true
				local dist = (hitPosition - part.Position).Magnitude
				local falloff = 1 - (dist / self.splashRadius)

				local splashCtx = table.clone(hitContext)
				splashCtx.hitCharacter = char
				splashCtx.damage = hitContext.damage * self.splashDamageMult * falloff

				if self._onHitCallback then
					task.defer(self._onHitCallback, splashCtx)
				end
			end
		end
	end
end

function WeaponBase:_buildBehavior()
	local behavior = FastCastRedux.newBehavior()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude

	local character = self._owner and self._owner.Character
	if character then
		rp.FilterDescendantsInstances = { character }
	end

	behavior.RaycastParams = rp
	behavior.MaxDistance = self.range
	behavior.Acceleration = Vector3.new(0, 0, 0)
	return behavior
end

function WeaponBase:SetOwner(player)
	self._owner = player
	self._behavior = self:_buildBehavior()
end

function WeaponBase:OnEquip(character)
	self:OnUnequip(character)

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local gunFolder = assets and assets:FindFirstChild("Gun")
	local weaponFolder = gunFolder and gunFolder:FindFirstChild(self.weaponId)
	local template = weaponFolder and weaponFolder:FindFirstChild(self.config.toolName)
	if not template then return end

	local weaponClone = template:Clone()
	weaponClone.Name = "EquippedWeapon"

	if weaponClone:IsA("Tool") then
		local newModel = Instance.new("Model")
		newModel.Name = "EquippedWeapon"
		for _, child in ipairs(weaponClone:GetChildren()) do
			child.Parent = newModel
		end
		weaponClone:Destroy()
		weaponClone = newModel
	end

	for _, obj in ipairs(weaponClone:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.CanCollide = false
			obj.CanTouch = false
			obj.CanQuery = false
			obj.Massless = true
		end
	end

	weaponClone.Parent = character
	local rightArm = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightHand")
	local handle = weaponClone:FindFirstChild("Handle")

	if rightArm and handle then
		local motor = Instance.new("Motor6D")
		motor.Name = "WeaponMotor"
		motor.Part0 = rightArm
		motor.Part1 = handle

		local rightGrip = rightArm:FindFirstChild("RightGripAttachment")
		if rightGrip then
			motor.C0 = rightGrip.CFrame
		else
			if rightArm.Name == "Right Arm" then
				motor.C0 = self.config.gripOffset or (CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0))
			end
		end
		motor.Parent = rightArm
	end
end

function WeaponBase:OnUnequip(character)
	local skipCancel = false
	for _, behavior in pairs(self._behaviors) do
		if behavior.OnUnequip then
			local result = behavior:OnUnequip(character)
			if result == "skipCancelReload" then
				skipCancel = true
			end
		end
	end
	if not skipCancel then
		self:CancelReload()
	end
	if not character then return end
	local existingWeapon = character:FindFirstChild("EquippedWeapon")
	if existingWeapon then
		existingWeapon:Destroy()
	end
end

function WeaponBase:HasAltFireUnlocked()
	return false
end

function WeaponBase:CanFire()
	local now = tick()
	return not self._isReloading
		and self._currentAmmo > 0
		and (now - self._lastFireTime) >= (self.fireRate - 0.05)
end

function WeaponBase:ValidateAndFire(origin, direction, spreadSeed)
	if not self:CanFire() then return false, false end
	if not self._behavior then return false, false end

	self._lastFireTime = tick()
	self._currentAmmo = self._currentAmmo - 1

	local rng = spreadSeed and Random.new(spreadSeed) or _rng

	task.spawn(function()
		for b = 1, self.burstCount do
			if b > 1 then task.wait(self.burstDelay) end

			local directionalCF = CFrame.new(Vector3.zero, direction)
			for _ = 1, self.pelletCount do
				local spreadDirection = direction
				if self.spread > 0 then
					local spreadCFrame = CFrame.fromOrientation(0, 0, rng:NextNumber(0, _tau))
						* CFrame.fromOrientation(math.rad(rng:NextNumber(0, self.spread)), 0, 0)
					spreadDirection = (directionalCF * spreadCFrame).LookVector
				end
				local modifiedVelocity = spreadDirection * self.projectileSpeed
				local cast = self._caster:Fire(origin, spreadDirection, modifiedVelocity, self._behavior)
				if cast then
					self:_callHook("OnFire", origin, spreadDirection, cast)
				end
			end
		end
	end)

	return true, false
end

function WeaponBase:Reload()
	local char = self._owner and self._owner.Character

	if self._isReloading or self._reserveAmmo <= 0 or self._currentAmmo >= self.magazineSize then
		if char and _G.StateManagerService then
			_G.StateManagerService.SetReloading(char, false)
		end
		if self._onReloadCallback then
			self._onReloadCallback(self._owner, self.weaponId, self._currentAmmo, self._reserveAmmo)
		end
		return
	end

	self._isReloading = true

	if self._onReloadStartCallback then
		self._onReloadStartCallback(self._owner, self.weaponId, self.reloadTime)
	end

	self._reloadThread = task.delay(self.reloadTime, function()
		self._reloadThread = nil
		self._isReloading = false

		if char and _G.StateManagerService then
			if _G.StateManagerService.GetState(char, "IsDead") or
				_G.StateManagerService.GetState(char, "IsStunned") then
				if self._onReloadCallback then
					self._onReloadCallback(self._owner, self.weaponId, self._currentAmmo, self._reserveAmmo)
				end
				return
			end

			if not _G.StateManagerService.GetState(char, "IsReloading") then
				if self._onReloadCallback then
					self._onReloadCallback(self._owner, self.weaponId, self._currentAmmo, self._reserveAmmo)
				end
				return
			end
		end

		local needed = self.magazineSize - self._currentAmmo
		local refill = math.min(needed, self._reserveAmmo)
		self._currentAmmo = self._currentAmmo + refill
		self._reserveAmmo = self._reserveAmmo - refill

		if self._onReloadCallback then
			self._onReloadCallback(self._owner, self.weaponId, self._currentAmmo, self._reserveAmmo)
		end
	end)
end

function WeaponBase:CancelReload()
	if self._isReloading then
		self._isReloading = false
		if self._reloadThread then
			task.cancel(self._reloadThread)
			self._reloadThread = nil
		end
		if self._owner and self._owner.Character and _G.StateManagerService then
			_G.StateManagerService.SetReloading(self._owner.Character, false)
		end
	end
end

function WeaponBase:GetAmmoState()
	return self._currentAmmo, self._reserveAmmo
end

function WeaponBase:Destroy()
	self:CancelReload()
	if self._owner and self._owner.Character then
		self:OnUnequip(self._owner.Character)
	end
	for key, _ in pairs(self._behaviors) do
		self:DetachBehavior(key)
	end
	table.clear(self._activeCasts)
	self._owner = nil
	self._onHitCallback = nil
	self._onReloadCallback = nil
	self._onReloadStartCallback = nil
	self._onVisualBulletCallback = nil
	self._behavior = nil
end

return WeaponBase