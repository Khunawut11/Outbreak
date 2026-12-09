local ShopManager = {
	_registry = {}
}

function ShopManager.Init()
	for _, module in ipairs(script.Classes:GetChildren()) do
		if module:IsA("ModuleScript") then
			local ok, handler = pcall(require, module)
			if ok and handler.HandlerClass then
				ShopManager._registry[handler.HandlerClass] = handler
			end
		end
	end
end

function ShopManager.ProcessPurchase(player, itemData, currencySpent)
	local productClass = ShopManager._registry[itemData.HandlerClass]
	if not productClass then return false end
	return productClass.New(player, itemData, currencySpent):Grant()
end

return ShopManager