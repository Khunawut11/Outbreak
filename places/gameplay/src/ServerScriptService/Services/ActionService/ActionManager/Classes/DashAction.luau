local ActionBase = require(script.Parent.Parent.ActionBase)

local DashAction = setmetatable({}, { __index = ActionBase })
DashAction.__index = DashAction

function DashAction.new(config)
	local self = setmetatable(ActionBase.new(config), DashAction)
	return self
end

function DashAction:Execute(direction)
	if not ActionBase.Execute(self) then return false end

	local character = self._owner.Character
	if character and _G.StateManagerService then
		_G.StateManagerService.SetDashing(character, true)
		_G.StateManagerService.SetInvincible(character, true)

		task.delay(self.config.duration, function()
			if character then
				_G.StateManagerService.SetDashing(character, false)
				_G.StateManagerService.SetInvincible(character, false)
			end
		end)
	end

	return true
end

return DashAction