local BasePlayerClass = require(script.Parent.Parent.BasePlayerClass)

local Gem = setmetatable({}, BasePlayerClass)
Gem.__index = Gem

function Gem.new(player: Player)
	local self = BasePlayerClass.new(player)
	return setmetatable(self, Gem)
end

function Gem:Get(): number
	local data = self:GetData()
	return data and data.currency and data.currency.gems or 0
end

function Gem:Set(amount: number)
	local data = self:GetData()
	if data and data.currency then
		data.currency.gems = math.max(0, math.floor(amount))
	end
end

function Gem:Add(amount: number)
	self:Set(self:Get() + amount)
end

function Gem:Subtract(amount: number)
	self:Set(self:Get() - amount)
end

return Gem