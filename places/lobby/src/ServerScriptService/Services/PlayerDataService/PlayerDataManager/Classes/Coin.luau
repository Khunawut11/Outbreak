local BasePlayerClass = require(script.Parent.Parent.BasePlayerClass)

local Coin = setmetatable({}, BasePlayerClass)
Coin.__index = Coin

function Coin.new(player: Player)
	local self = BasePlayerClass.new(player)
	return setmetatable(self, Coin)
end

function Coin:Get(): number
	local data = self:GetData()
	return data and data.currency and data.currency.coins or 0
end

function Coin:Set(amount: number)
	local data = self:GetData()
	if data and data.currency then
		data.currency.coins = math.max(0, math.floor(amount))
	end
end

function Coin:Add(amount: number)
	self:Set(self:Get() + amount)
end

function Coin:Subtract(amount: number)
	self:Set(self:Get() - amount)
end

return Coin