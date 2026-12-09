local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FastCastRedux = require(ReplicatedStorage.Util.FastCastRedux)
local WeaponBase = require(script.Parent.Parent.WeaponBase)

local _rng = Random.new()
local _tau = math.pi * 2

local Pistol = setmetatable({}, { __index = WeaponBase })
Pistol.__index = Pistol

function Pistol.new(config)
	local self = setmetatable(WeaponBase.new(config), Pistol)
	self.slowDuration = 0
	return self
end

function Pistol:ApplyModifiers(modifiers)
	WeaponBase.ApplyModifiers(self, modifiers)
	if modifiers.slowDuration then
		self.slowDuration = (self.slowDuration or 0) + modifiers.slowDuration
	end
end

function Pistol:HasAltFireUnlocked()
	return self.slowDuration >= 1
end

function Pistol:CanAltFire()
	if self.slowDuration < 1 then return false end
	if _G.StateManagerController and _G.StateManagerController.GetState("IsActing") then return false end
	if self._altFireCooldownTimer > 0 then return false end
	return true
end

function Pistol:OnEquip(character)
	WeaponBase.OnEquip(self, character)

	task.spawn(function()
		local equipTrack = self:PlayVMAnimation("Equip", false, Enum.AnimationPriority.Action)
		if equipTrack then
			equipTrack.Stopped:Wait()
		else
			task.wait(0.5)
		end
		if self.viewmodel
			and _G.WeaponController
			and _G.WeaponController.GetCurrentWeaponId() == self.weaponId
		then
			self:PlayVMAnimation("Idle", true, Enum.AnimationPriority.Idle)
		end
	end)
end

function Pistol:OnAltFire()
	if not self:CanAltFire() then return end
	self._altFireCooldownTimer = self.config.altFireCooldown or 15

	local sfx = Instance.new("Sound")
	sfx.SoundId = "rbxassetid://821439273"
	sfx.Volume = 2
	sfx.Parent = workspace
	sfx:Play()
	game:GetService("Debris"):AddItem(sfx, 4)
end

function Pistol:GetBulletConfig(isSpecial)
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

function Pistol:OnFire(origin, direction, isSpecial)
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

function Pistol:OnImpact(position, normal)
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

function Pistol:OnReload()
	self:PlayVMAnimation("Reload", false, Enum.AnimationPriority.Action)
	self:PlayLocalSound("Reload", false)
end

return Pistol