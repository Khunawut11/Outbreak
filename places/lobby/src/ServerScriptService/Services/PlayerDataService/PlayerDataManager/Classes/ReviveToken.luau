local BasePlayerClass = require(script.Parent.Parent.BasePlayerClass)

local ReviveToken = setmetatable({}, BasePlayerClass)
ReviveToken.__index = ReviveToken

function ReviveToken.new(player: Player)
	return setmetatable(BasePlayerClass.new(player), ReviveToken)
end

function ReviveToken:Get(): number
	local data = self:GetData()
	return data and data.currency and data.currency.reviveTokens or 0
end

function ReviveToken:Set(amount: number)
	local data = self:GetData()
	if data and data.currency then
		data.currency.reviveTokens = math.max(0, math.floor(amount))
	end
end

function ReviveToken:Add(amount: number)
	self:Set(self:Get() + amount)
end

function ReviveToken:Subtract(amount: number)
	self:Set(self:Get() - amount)
end

return ReviveToken