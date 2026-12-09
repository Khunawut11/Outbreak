local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponBase = require(script.Parent.Parent.WeaponBase)

local Pistol = setmetatable({}, { __index = WeaponBase })
Pistol.__index = Pistol

function Pistol.new(config)
	local self = setmetatable(WeaponBase.new(config), Pistol)
	self.slowDuration = 0
	self:RegisterAltFireKey("slowDuration")
	return self
end

function Pistol:ApplyModifiers(modifiers)
	WeaponBase.ApplyModifiers(self, modifiers)
	if modifiers.slowDuration then
		self.slowDuration = self.slowDuration + modifiers.slowDuration
	end
end

function Pistol:HasAltFireUnlocked()
	return self.slowDuration >= 1
end

function Pistol:CanAltFire()
	if self.slowDuration < 1 then return false end
	if _G.StateManagerService and self._owner and self._owner.Character then
		if _G.StateManagerService.GetState(self._owner.Character, "IsActing") then return false end
	end
	return self._altFireCooldownTimer <= 0
end

function Pistol:OnAltFire(origin, direction)
	if not self:CanAltFire() then return end

	self._altFireCooldownTimer = self.config.altFireCooldown or 15

	if _G.GameLoopService then
		_G.GameLoopService.SetSlowMotion(true)

		task.spawn(function()
			task.wait(self.slowDuration)
			_G.GameLoopService.SetSlowMotion(false)
		end)
	end
end

return Pistol