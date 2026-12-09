local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local ShopUIController = {}

local _mainFrame
local _scrollingFrame
local _frameTemplate
local _inspectFrame
local _tabContainer
local _cachedItems = {}
local _currentTab = "Misc"
local _inspectBuyConnection

local function _getUIScale(guiObj)
	local scale = guiObj:FindFirstChildWhichIsA("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = guiObj
	end
	return scale
end

local function _addHoverClickEffect(button)
	if not button then return end
	local scale = _getUIScale(button)
	local tEnter = TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1.05})
	local tLeave = TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1})
	local tDown = TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 0.95})

	button.MouseEnter:Connect(function() tEnter:Play() end)
	button.MouseLeave:Connect(function() tLeave:Play() end)
	button.MouseButton1Down:Connect(function() tDown:Play() end)
	button.MouseButton1Up:Connect(function() tEnter:Play() end)
end

local function _playOpen(guiObj)
	if not guiObj then return end
	local scale = _getUIScale(guiObj)
	scale.Scale = 0.8
	guiObj.Visible = true
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
end

local function _playClose(guiObj)
	if not guiObj or not guiObj.Visible then return end
	local scale = _getUIScale(guiObj)
	local tween = TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.8})
	tween:Play()
	tween.Completed:Once(function()
		guiObj.Visible = false
	end)
end

local function _clearScrollingFrame()
	for _, child in ipairs(_scrollingFrame:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
end

local function _toggleInspectFrame(isVisible, itemData)
	if not _inspectFrame then return end

	if isVisible then
		if itemData then
			_inspectFrame.NameText.Text = itemData.Name
			_inspectFrame.DescriptionText.Text = itemData.Description
			_inspectFrame.BuyButton.PriceText.Text = itemData.PriceText

			if _inspectBuyConnection then
				_inspectBuyConnection:Disconnect()
				_inspectBuyConnection = nil
			end

			_inspectBuyConnection = _inspectFrame.BuyButton.Activated:Connect(function()
				if _G.ShopController then
					_G.ShopController.PromptPurchase(itemData)
				end
			end)
		end
		_playOpen(_inspectFrame)
	else
		_playClose(_inspectFrame)
	end
end

local function _fetchRealPriceAsync(itemData, priceLabel)
	if itemData._hasRealPrice then
		if priceLabel and priceLabel.Parent then
			priceLabel.Text = itemData.PriceText
		end
		return
	end

	task.spawn(function()
		local infoType
		if itemData.Type == "GamePass" then
			infoType = Enum.InfoType.GamePass
		elseif itemData.Type == "DevProduct" then
			infoType = Enum.InfoType.Product
		else
			infoType = Enum.InfoType.Asset
		end

		local success, result = pcall(function()
			return MarketplaceService:GetProductInfo(itemData.ProductId, infoType)
		end)

		if success and result and result.PriceInRobux then
			local realPriceText = result.PriceInRobux == 0 and "Free" or (tostring(result.PriceInRobux) .. " R$")

			itemData.PriceText = realPriceText
			itemData._hasRealPrice = true

			if priceLabel and priceLabel.Parent then
				priceLabel.Text = realPriceText
			end

			if _inspectFrame.Visible and _inspectFrame.NameText.Text == itemData.Name then
				_inspectFrame.BuyButton.PriceText.Text = realPriceText
			end
		end
	end)
end

local function _setTabActive(button, isActive)
	if not button then return end

	local targetColor = isActive and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 150, 150)
	local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local textLabel = button:FindFirstChildWhichIsA("TextLabel")
	if textLabel then
		TweenService:Create(textLabel, tweenInfo, {TextColor3 = targetColor}):Play()
	end
end

local function _updateTabsVisuals()
	_setTabActive(_tabContainer.GamepassButton, _currentTab == "Gamepass")
	_setTabActive(_tabContainer.ProductButton, _currentTab == "Product")
	_setTabActive(_tabContainer.MiscButton, _currentTab == "Misc")
end

local function _renderShopItems()
	_clearScrollingFrame()
	local layoutOrderIndex = 0

	for _, itemData in ipairs(_cachedItems) do
		if itemData.Category ~= _currentTab then continue end

		layoutOrderIndex = layoutOrderIndex + 1

		local slot = _frameTemplate:Clone()
		slot.LayoutOrder = layoutOrderIndex
		slot.Name = itemData.Id
		slot.NameText.Text = itemData.Name
		slot.PriceText.Text = itemData.PriceText
		slot.ImageLabel.Image = itemData.IconId
		slot.Visible = true
		slot.Parent = _scrollingFrame

		_addHoverClickEffect(slot.BuyButton)
		_addHoverClickEffect(slot.InspectButton)

		_fetchRealPriceAsync(itemData, slot.PriceText)

		slot.BuyButton.Activated:Connect(function()
			if _G.ShopController then
				_G.ShopController.PromptPurchase(itemData)
			end
		end)

		slot.InspectButton.Activated:Connect(function()
			_toggleInspectFrame(true, itemData)
		end)
	end
end

local function _switchTab(tabName)
	if _currentTab == tabName then return end
	_currentTab = tabName
	_updateTabsVisuals()
	_toggleInspectFrame(false)
	_renderShopItems()
end

local function _setupConnections()
	_addHoverClickEffect(_tabContainer.GamepassButton)
	_addHoverClickEffect(_tabContainer.ProductButton)
	_addHoverClickEffect(_tabContainer.MiscButton)

	_addHoverClickEffect(_mainFrame.CloseButton)
	_addHoverClickEffect(_inspectFrame.CloseButton)
	_addHoverClickEffect(_inspectFrame.BuyButton)

	_tabContainer.GamepassButton.Activated:Connect(function() _switchTab("Gamepass") end)
	_tabContainer.ProductButton.Activated:Connect(function() _switchTab("Product") end)
	_tabContainer.MiscButton.Activated:Connect(function() _switchTab("Misc") end)

	_mainFrame.CloseButton.Activated:Connect(function()
		ShopUIController.CloseShop()
	end)

	_inspectFrame.CloseButton.Activated:Connect(function()
		_toggleInspectFrame(false)
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.B then
			if _mainFrame.Visible then
				ShopUIController.CloseShop()
			else
				ShopUIController.OpenShop()
			end
		end
	end)
end

function ShopUIController.Init()
	_G.ShopUIController = ShopUIController

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local shopScreenGui = playerGui:WaitForChild("ShopScreenGui")

	_mainFrame = shopScreenGui:WaitForChild("MainFrame")
	local mainContainer = _mainFrame:WaitForChild("MainContainer")
	_scrollingFrame = mainContainer:WaitForChild("ScrollingFrame")
	_frameTemplate = mainContainer:WaitForChild("TemplateFolder"):WaitForChild("FrameTemplate")
	_inspectFrame = _mainFrame:WaitForChild("InspectFrame")
	_tabContainer = _mainFrame:WaitForChild("TabContainer")

	local uiLayout = _scrollingFrame:FindFirstChildWhichIsA("UIGridLayout") or _scrollingFrame:FindFirstChildWhichIsA("UIListLayout")
	if uiLayout then
		uiLayout.SortOrder = Enum.SortOrder.LayoutOrder
	end

	_mainFrame.Visible = false
	_inspectFrame.Visible = false
	_frameTemplate.Visible = false

	_updateTabsVisuals()
	_setupConnections()

	if _G.ShopController then
		_G.ShopController.RequestShopData()
	end
end

function ShopUIController.LoadShopItems(itemsList)
	if not itemsList then return end
	_cachedItems = itemsList
	if _mainFrame.Visible then
		_renderShopItems()
	end
end

function ShopUIController.OpenShop()
	_updateTabsVisuals()
	_playOpen(_mainFrame)
	_toggleInspectFrame(false)
	_renderShopItems()
end

function ShopUIController.CloseShop()
	_playClose(_mainFrame)
	_playClose(_inspectFrame)
end

return ShopUIController