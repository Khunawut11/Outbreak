local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local ShopController = {}

local _shopEvent

local _actionHandlers = {
	UpdateShopUI = function(itemsData)
		if _G.ShopUIController then
			_G.ShopUIController.LoadShopItems(itemsData)
		end
	end
}

function ShopController.Init()
	_G.ShopController = ShopController
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	_shopEvent = remotes:WaitForChild("ShopEvent")

	_shopEvent.OnClientEvent:Connect(function(action, arg1)
		local handler = _actionHandlers[action]
		if handler then handler(arg1) end
	end)
end

function ShopController.RequestShopData()
	if _shopEvent then
		_shopEvent:FireServer("RequestData")
	end
end

function ShopController.PromptPurchase(itemData)
	if not itemData then return end
	if itemData.Type == "DevProduct" then
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, itemData.ProductId)
	elseif itemData.Type == "GamePass" then
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, itemData.ProductId)
	end
end

return ShopController