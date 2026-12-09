local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local FastCastRedux = require(ReplicatedStorage.Util.FastCastRedux)
local WeaponBase = require(script.Parent.Parent.WeaponBase)

local DuelWieldPistol = setmetatable({}, { __index = WeaponBase })
DuelWieldPistol.__index = DuelWieldPistol

function DuelWieldPistol.new(config)
	local self = setmetatable(WeaponBase.new(config), DuelWieldPistol)
	self.overdriveLevel = 0
	self._guns = {}
	self._afterimagePool = nil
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
	if _G.StateManagerController and _G.StateManagerController.GetState("IsActing") then return false end
	if self._altFireCooldownTimer > 0 then return false end
	return true
end

function DuelWieldPistol:CanFire()
	if _G.StateManagerController and _G.StateManagerController.GetState("IsActing") then return false end
	return WeaponBase.CanFire(self)
end

function DuelWieldPistol:_buildAfterimage(character)
	local model = Instance.new("Model")
	model.Name = "Afterimage"

	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			local clone = part:Clone()
			clone:ClearAllChildren()
			clone.Anchored = true
			clone.CanCollide = false
			clone.Material = Enum.Material.Neon
			clone.Color = Color3.fromRGB(255, 60, 10)
			clone.Parent = model
		end
	end

	model.Parent = workspace.Terrain
	return model
end

function DuelWieldPistol:OnEquip(character)
	WeaponBase.OnEquip(self, character)

	table.clear(self._guns)
	self._afterimagePool = {}

	if self.viewmodel then
		local gunL = self.viewmodel:FindFirstChild("GunL")
		local gunR = self.viewmodel:FindFirstChild("GunR")

		if gunL then table.insert(self._guns, gunL) end
		if gunR then table.insert(self._guns, gunR) end
	end

	task.spawn(function()
		local equipTrack = self:PlayVMAnimation("Equip", false, Enum.AnimationPriority.Action)
		if equipTrack then
			equipTrack.Stopped:Wait()
		else
			task.wait(0.5)
		end
		if self.viewmodel and _G.WeaponController and _G.WeaponController.GetCurrentWeaponId() == self.weaponId then
			self:PlayVMAnimation("Idle", true, Enum.AnimationPriority.Idle)
		end
	end)
end

function DuelWieldPistol:OnUnequip(character)
	WeaponBase.OnUnequip(self, character)
	table.clear(self._guns)

	if self._afterimagePool then
		for _, model in ipairs(self._afterimagePool) do
			model:Destroy()
		end
		self._afterimagePool = nil
	end
end

function DuelWieldPistol:OnAltFire()
	if not self:CanAltFire() then return end

	local character = game.Players.LocalPlayer.Character
	if not character then return end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local animObj = assets and assets.Gun.DuelWieldPistol.Animations:FindFirstChild("AltFire")
	if not animObj then return end

	self._altFireCooldownTimer = self.config.altFireCooldown or 15

	if _G.CharacterController and _G.CharacterController.SetThirdPerson then
		_G.CharacterController.SetThirdPerson(true)
	end

	local track = animator:LoadAnimation(animObj)
	track:Play()

	task.spawn(function()
		local function spawnAfterimage()
			if not self._afterimagePool then return end

			local model = table.remove(self._afterimagePool)
			if not model then
				model = self:_buildAfterimage(character)
			end

			local i = 0
			for _, part in ipairs(character:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
					i = i + 1
					local clone = model:GetChildren()[i]
					if clone then
						clone.CFrame = part.CFrame
						clone.Color = Color3.fromRGB(255, 60, 10)
						clone.Transparency = 0
					end
				end
			end

			local ti = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			for _, part in ipairs(model:GetChildren()) do
				TweenService:Create(part, ti, {Transparency = 1, Color = Color3.fromRGB(150, 0, 0)}):Play()
			end

			task.delay(0.4, function()
				if self._afterimagePool then
					table.insert(self._afterimagePool, model)
				else
					model:Destroy()
				end
			end)
		end

		local realMuzzles = {}
		for _, child in ipairs(character:GetChildren()) do
			if string.find(child.Name, "EquippedWeapon") then
				for _, obj in ipairs(child:GetDescendants()) do
					if obj.Name == "MuzzlePoint" and obj:IsA("Attachment") then
						table.insert(realMuzzles, obj)
					end
				end
			end
		end

		if #realMuzzles == 0 then
			for _, gun in ipairs(self._guns) do
				local mz = gun:FindFirstChild("MuzzlePoint", true)
				if mz then table.insert(realMuzzles, mz) end
			end
		end

		local flash = Instance.new("ParticleEmitter")
		flash.Color = ColorSequence.new(Color3.fromRGB(255, 200, 100))
		flash.LightEmission = 1
		flash.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0)})
		flash.Lifetime = NumberRange.new(0.04)
		flash.Speed = NumberRange.new(0)
		flash.Rate = 0

		local light = Instance.new("PointLight")
		light.Brightness = 0
		light.Range = 12
		light.Color = Color3.fromRGB(255, 150, 50)

		local tickCount = 0

		while track.IsPlaying do
			tickCount = tickCount + 1

			self:PlayLocalSound("Shoot", true)

			if #realMuzzles > 0 then
				local targetMuzzle = realMuzzles[(tickCount % #realMuzzles) + 1]

				flash.Parent = targetMuzzle
				flash:Emit(1)

				light.Parent = targetMuzzle
				light.Brightness = 6

				task.defer(function()
					if light and light.Parent then
						light.Brightness = 0
					end
				end)
			end

			if tickCount % 2 == 0 then
				spawnAfterimage()
			end

			task.wait(0.05)
		end

		flash:Destroy()
		light:Destroy()
	end)

	track.Stopped:Wait()

	task.wait(0.4)

	if _G.CharacterController and _G.CharacterController.SetThirdPerson then
		_G.CharacterController.SetThirdPerson(false)
	end

	self:PlayVMAnimation("Idle", true, Enum.AnimationPriority.Idle)
end

function DuelWieldPistol:GetFireOrigin(burstIndex, baseOrigin, direction)
	if not self.viewmodel then return baseOrigin end

	local targetName = (burstIndex % 2 == 1) and "GunL" or "GunR"
	local targetGun = self.viewmodel:FindFirstChild(targetName)

	if targetGun then
		local muzzle = targetGun:FindFirstChild("MuzzlePoint", true)
		if muzzle and muzzle:IsA("Attachment") then
			return muzzle.WorldPosition
		end
	end
	return baseOrigin
end

function DuelWieldPistol:GetBulletConfig(isSpecial)
	if isSpecial then
		return {
			size  = Vector3.new(0.08, 0.08, 2.5),
			color = Color3.fromRGB(255, 100, 50),
			trailColors = ColorSequence.new({
				ColorSequenceKeypoint.new(0,    Color3.fromRGB(255, 200, 100)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 100, 50)),
				ColorSequenceKeypoint.new(0.65, Color3.fromRGB(200, 50,  20)),
				ColorSequenceKeypoint.new(1,    Color3.fromRGB(100, 10,  10)),
			}),
			trailAlpha = NumberSequence.new({
				NumberSequenceKeypoint.new(0,    0),
				NumberSequenceKeypoint.new(0.35, 0.1),
				NumberSequenceKeypoint.new(0.8,  0.5),
				NumberSequenceKeypoint.new(1,    1),
			}),
			trailWidth = NumberSequence.new({
				NumberSequenceKeypoint.new(0,   5.0),
				NumberSequenceKeypoint.new(0.3, 2.5),
				NumberSequenceKeypoint.new(0.7, 1.0),
				NumberSequenceKeypoint.new(1,   0),
			}),
			trailLife = 0.15,
			dotColor = Color3.fromRGB(255, 150, 100),
			dotSize  = UDim2.new(0, 8, 0, 8),
		}
	else
		return {
			size  = Vector3.new(0.055, 0.055, 2.8),
			color = Color3.fromRGB(255, 245, 200),
			trailColors = ColorSequence.new({
				ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 245)),
				ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 210, 80)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(200, 100, 20)),
				ColorSequenceKeypoint.new(1,   Color3.fromRGB(80,  30,  5)),
			}),
			trailAlpha = NumberSequence.new({
				NumberSequenceKeypoint.new(0,   0),
				NumberSequenceKeypoint.new(0.3, 0.1),
				NumberSequenceKeypoint.new(0.7, 0.4),
				NumberSequenceKeypoint.new(1,   1),
			}),
			trailWidth = NumberSequence.new({
				NumberSequenceKeypoint.new(0,    2.4),
				NumberSequenceKeypoint.new(0.4,  1.2),
				NumberSequenceKeypoint.new(0.75, 0.4),
				NumberSequenceKeypoint.new(1,    0),
			}),
			trailLife = 0.08,
			dotColor  = nil,
		}
	end
end

function DuelWieldPistol:OnFire(origin, direction, isSpecial)
	self:PlayVMAnimation("Shoot", false, Enum.AnimationPriority.Action)
	self:PlayLocalSound("Shoot", true)

	local att = Instance.new("Attachment")
	att.CFrame = CFrame.new(origin, origin + direction)
	att.Parent = workspace.Terrain

	local flash = Instance.new("ParticleEmitter")
	flash.Parent      = att
	flash.Color       = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 230)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 190, 60)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(200, 80,  20)),
	})
	flash.LightEmission  = 1
	flash.LightInfluence = 0
	flash.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0,    0.32),
		NumberSequenceKeypoint.new(0.25, 0.18),
		NumberSequenceKeypoint.new(1,    0),
	})
	flash.Transparency  = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	flash.Speed         = NumberRange.new(20, 32)
	flash.SpreadAngle   = Vector2.new(10, 10)
	flash.Lifetime      = NumberRange.new(0.02, 0.05)
	flash.RotSpeed      = NumberRange.new(-180, 180)
	flash.Rotation      = NumberRange.new(0, 360)
	flash.Rate          = 0
	flash:Emit(10)

	local smoke = Instance.new("ParticleEmitter")
	smoke.Parent         = att
	smoke.Color          = ColorSequence.new(Color3.fromRGB(115, 105, 95))
	smoke.LightEmission  = 0
	smoke.LightInfluence = 1
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.07),
		NumberSequenceKeypoint.new(1, 0.30),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Speed       = NumberRange.new(3, 8)
	smoke.SpreadAngle = Vector2.new(18, 18)
	smoke.Lifetime    = NumberRange.new(0.12, 0.28)
	smoke.Rate        = 0
	smoke:Emit(4)

	local light = Instance.new("PointLight")
	light.Brightness = 9
	light.Range      = 16
	light.Color      = Color3.fromRGB(255, 205, 100)
	light.Parent     = att
	task.defer(function() if light.Parent then light.Brightness = 0 end end)

	game:GetService("Debris"):AddItem(att, 0.4)
end

function DuelWieldPistol:OnImpact(position, normal)
	normal = normal or Vector3.new(0, 1, 0)
	local att = Instance.new("Attachment")
	att.CFrame = CFrame.new(position, position + normal)
	att.Parent = workspace.Terrain

	local sparks = Instance.new("ParticleEmitter")
	sparks.Parent        = att
	sparks.Color         = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 230)),
		ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 170, 40)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(90,  50,  10)),
	})
	sparks.LightEmission  = 1
	sparks.LightInfluence = 0
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0,   0.06),
		NumberSequenceKeypoint.new(0.2, 0.04),
		NumberSequenceKeypoint.new(1,   0),
	})
	sparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0,   0),
		NumberSequenceKeypoint.new(0.6, 0.2),
		NumberSequenceKeypoint.new(1,   1),
	})
	sparks.Speed       = NumberRange.new(12, 26)
	sparks.SpreadAngle = Vector2.new(50, 50)
	sparks.Lifetime    = NumberRange.new(0.07, 0.18)
	sparks.RotSpeed    = NumberRange.new(-360, 360)
	sparks.Rotation    = NumberRange.new(0, 360)
	sparks.Rate        = 0
	sparks:Emit(16)

	local dust = Instance.new("ParticleEmitter")
	dust.Parent         = att
	dust.Color          = ColorSequence.new(Color3.fromRGB(75, 70, 65))
	dust.LightEmission  = 0
	dust.LightInfluence = 1
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(1, 0.38),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Speed       = NumberRange.new(0.5, 2.5)
	dust.SpreadAngle = Vector2.new(28, 28)
	dust.Lifetime    = NumberRange.new(0.18, 0.42)
	dust.Rate        = 0
	dust:Emit(3)

	local light = Instance.new("PointLight")
	light.Brightness = 5
	light.Range      = 10
	light.Color      = Color3.fromRGB(255, 200, 100)
	light.Parent     = att
	task.defer(function() if light.Parent then light.Brightness = 0 end end)

	game:GetService("Debris"):AddItem(att, 0.6)
end

function DuelWieldPistol:OnSpecialImpact(position, normal)
	normal = normal or Vector3.new(0, 1, 0)
	local att = Instance.new("Attachment")
	att.CFrame = CFrame.new(position, position + normal)
	att.Parent = workspace.Terrain

	local burst = Instance.new("ParticleEmitter")
	burst.Parent        = att
	burst.Color         = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 200, 100)),
		ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 50,  50)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(100, 10,  10)),
	})
	burst.LightEmission  = 1
	burst.LightInfluence = 0
	burst.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0,   0.15),
		NumberSequenceKeypoint.new(0.3, 0.10),
		NumberSequenceKeypoint.new(1,   0),
	})
	burst.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0,   0),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1,   1),
	})
	burst.Speed       = NumberRange.new(10, 25)
	burst.SpreadAngle = Vector2.new(80, 80)
	burst.Lifetime    = NumberRange.new(0.1, 0.25)
	burst.RotSpeed    = NumberRange.new(-360, 360)
	burst.Rotation    = NumberRange.new(0, 360)
	burst.Rate        = 00
	burst:Emit(25)

	local light = Instance.new("PointLight")
	light.Brightness = 7
	light.Range      = 14
	light.Color      = Color3.fromRGB(255, 100, 50)
	light.Parent     = att
	task.defer(function() if light.Parent then light.Brightness = 0 end end)

	game:GetService("Debris"):AddItem(att, 0.7)
end

function DuelWieldPistol:OnReload()
	self:PlayVMAnimation("Reload", false, Enum.AnimationPriority.Action)
	self:PlayLocalSound("Reload", false)
end

return DuelWieldPistol