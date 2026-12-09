local BasePlayerClass = {}
BasePlayerClass.__index = BasePlayerClass

function BasePlayerClass.new(player: Player)
	local self = setmetatable({}, BasePlayerClass)
	self.Player = player
	return self
end

function BasePlayerClass:GetProfile()
	if not _G.ProfileStore then
		return nil
	end
	return _G.ProfileStore.getProfile(self.Player)
end

function BasePlayerClass:GetData()
	local profile = self:GetProfile()
	if profile then
		return profile.Data
	end
	return nil
end

return BasePlayerClass