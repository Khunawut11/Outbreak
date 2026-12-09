local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponBase = require(script.Parent.Parent.WeaponBase)

local DuelWieldPistol = setmetatable({}, { __index = WeaponBase })
DuelWieldPistol.__index = DuelWieldPistol

function DuelWieldPistol.new(config)
	local self = setmetatable(WeaponBase.new(config), DuelWieldPistol)
	self.overdriveLevel = 0
	self._serverGunIndex = 1
	self:RegisterAltFireKey("overdriveLevel")
	return self
end

function DuelWieldPistol:ApplyModifiers(modifiers)
	WeaponBase.ApplyModifiers(self, modifiers)
	if modifiers.overdriveLevel then
		self.overdriveLevel = self.overdriveLevel + modifiers.overdriveLevel
	end
end

function DuelWieldPistol:HasAltFireUnlocked()
	return self.overdriveLevel >= 1
end

function DuelWieldPistol:CanAltFire()
	if self.overdriveLevel < 1 then return false end
	if not self._owner or not self._owner.Character then return false end
	if _G.StateManagerService and _G.StateManagerService.GetState(self._owner.Character, "IsActing") then return false end
	return self._altFireCooldownTimer <= 0
end

function DuelWieldPistol:CanFire()
	if _G.StateManagerService and self._owner and self._owner.Character then
		if _G.StateManagerService.GetState(self._owner.Character, "IsActing") then return false end
	end
	return WeaponBase.CanFire(self)
end

function DuelWieldPistol:OnEquip(character)
	self:OnUnequip(character)
	if not character then return end

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local gunFolder = assets and assets:FindFirstChild("Gun")
	local weaponFolder = gunFolder and gunFolder:FindFirstChild(self.weaponId)
	local template = weaponFolder and weaponFolder:FindFirstChild(self.config.toolName)
	if not template then return end

	local armNames = {
		{ arm = "Right Arm", fallback = "RightHand", side = "Right" },
		{ arm = "Left Arm", fallback = "LeftHand", side = "Left" },
	}

	for _, info in ipairs(armNames) do
		local weaponClone = template:Clone()
		weaponClone.Name = "EquippedWeapon_" .. info.side

		if weaponClone:IsA("Tool") then
			local newModel = Instance.new("Model")
			newModel.Name = weaponClone.Name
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

		local arm = character:FindFirstChild(info.arm)
			or character:FindFirstChild(info.fallback)
		local handle = weaponClone:FindFirstChild("Handle")

		if arm and handle then
			local motor = Instance.new("Motor6D")
			motor.Name = "WeaponMotor_" .. info.side
			motor.Part0 = arm
			motor.Part1 = handle

			local gripName = info.side == "Right" and "RightGripAttachment"
				or "LeftGripAttachment"
			local grip = arm:FindFirstChild(gripName)
			if grip then
				motor.C0 = grip.CFrame
			else
				if info.side == "Right" then
					motor.C0 = self.config.gripOffset
						or (CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0))
				else
					motor.C0 = self.config.gripOffsetLeft
						or (CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), math.rad(180), 0))
				end
			end

			motor.Parent = arm
		end
	end
end

function DuelWieldPistol:OnUnequip(character)
	self:CancelReload()
	if not character then return end
	for _, name in ipairs({ "EquippedWeapon_Right", "EquippedWeapon_Left" }) do
		local existing = character:FindFirstChild(name)
		if existing then existing:Destroy() end
	end
	local old = character:FindFirstChild("EquippedWeapon")
	if old then old:Destroy() end
end

function DuelWieldPistol:OnAltFire(origin, direction)
	if not self:CanAltFire() then return end

	self:CancelReload()
	self._altFireCooldownTimer = self.config.altFireCooldown or 15

	if _G.StateManagerService then
		_G.StateManagerService.SetState(self._owner.Character, "IsActing", true)
		if _G.StateManagerService.SetInvincible then
			_G.StateManagerService.SetInvincible(self._owner.Character, true)
		else
			_G.StateManagerService.SetState(self._owner.Character, "IsInvincible", true)
		end
	end

	task.spawn(function()
		local waves = 3 + self.overdriveLevel
		local delayBetweenWaves = 0.2
		local attackRadius = 25 + (self.overdriveLevel * 2)
		local damageMultiplier = 1.0 + (0.5 * self.overdriveLevel)

		for w = 1, waves do
			if not self._owner or not self._owner.Character then break end
			local hrp = self._owner.Character:FindFirstChild("HumanoidRootPart")
			if not hrp then break end

			local centerPos = hrp.Position
			local damagedEnemies = {}

			local hitBoxSize = Vector3.new(attackRadius * 2, 100, attackRadius * 2)
			local hitSphere = workspace:GetPartBoundsInBox(CFrame.new(centerPos), hitBoxSize)

			for _, part in ipairs(hitSphere) do
				local flatDist = Vector3.new(part.Position.X - centerPos.X, 0, part.Position.Z - centerPos.Z).Magnitude
				if flatDist > attackRadius then continue end

				local char = part:FindFirstAncestorOfClass("Model")
				if char and char ~= self._owner.Character and not damagedEnemies[char] then
					local humanoid = char:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						damagedEnemies[char] = true

						local validParts = {}
						for _, p in ipairs(char:GetChildren()) do
							if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
								table.insert(validParts, p)
							end
						end

						local targetPart = part
						if #validParts > 0 then
							targetPart = validParts[math.random(1, #validParts)]
						end

						local dir = (centerPos - targetPart.Position)
						local hitNormal = dir.Magnitude > 0.001 and dir.Unit or Vector3.new(0, 1, 0)

						local hitContext = {
							shooter = self._owner,
							weaponId = self.weaponId,
							result = { Position = targetPart.Position, Normal = hitNormal, Instance = targetPart },
							hitCharacter = char,
							damage = self.damage * damageMultiplier,
							isHeadshot = (targetPart.Name == "Head"),
							skillTags = { Overdrive = true }
						}

						if self._onHitCallback then
							task.defer(self._onHitCallback, hitContext)
						end
					end
				end
			end

			task.wait(delayBetweenWaves)
		end

		task.wait(0.64)

		if _G.StateManagerService and self._owner and self._owner.Character then
			_G.StateManagerService.SetState(self._owner.Character, "IsActing", false)
			if _G.StateManagerService.SetInvincible then
				_G.StateManagerService.SetInvincible(self._owner.Character, false)
			else
				_G.StateManagerService.SetState(self._owner.Character, "IsInvincible", false)
			end
		end
	end)
end

return DuelWieldPistol