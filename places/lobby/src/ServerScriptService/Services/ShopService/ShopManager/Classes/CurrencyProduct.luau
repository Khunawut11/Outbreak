local BaseProduct = require(script.Parent.Parent.BaseProduct)

local CurrencyProduct = setmetatable({}, { __index = BaseProduct })
CurrencyProduct.__index = CurrencyProduct
CurrencyProduct.HandlerClass = "Currency"

function CurrencyProduct.New(player, itemData, currencySpent)
	return setmetatable(BaseProduct.New(player, itemData, currencySpent), CurrencyProduct)
end

function CurrencyProduct:Grant()
	local grant = self.itemData.GrantData
	if not grant or not grant.Class or not grant.Amount then return false end
	if not _G.PlayerDataService then return false end
	_G.PlayerDataService.Add(self.player, grant.Class, grant.Amount)
	return true
end

return CurrencyProduct