local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local LevelUIController = {}

local _playerGui = nil
local _screenGui = nil
local _container = nil

local function _createUI()
	_screenGui = Instance.new("ScreenGui")
	_screenGui.Name = "UpgradeUI"
	_screenGui.ResetOnSpawn = false
	_screenGui.DisplayOrder = 15
	_screenGui.Parent = _playerGui

	_container = Instance.new("Frame")
	_container.Size = UDim2.new(1, 0, 1, 0)
	_container.BackgroundTransparency = 1
	_container.Visible = false
	_container.Parent = _screenGui

	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Horizontal
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	listLayout.Padding = UDim.new(0, 30)
	listLayout.Parent = _container
end

local function _createCard(cardData, onSelectCallback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 220, 0, 320)
	btn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = cardData.rarity == "Epic" and Color3.fromRGB(200, 100, 255) or Color3.fromRGB(100, 150, 255)
	stroke.Thickness = 3
	stroke.Parent = btn

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 50)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = cardData.name
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = btn

	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, -30, 0, 150)
	desc.Position = UDim2.new(0, 15, 0, 80)
	desc.BackgroundTransparency = 1
	desc.Text = cardData.desc or ""
	desc.TextColor3 = Color3.fromRGB(180, 180, 180)
	desc.TextWrapped = true
	desc.TextSize = 18
	desc.Font = Enum.Font.GothamMedium
	desc.TextYAlignment = Enum.TextYAlignment.Top
	desc.Parent = btn

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.2), { Size = UDim2.new(0, 230, 0, 330), BackgroundColor3 = Color3.fromRGB(40, 40, 45) }):Play()
	end)

	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.2), { Size = UDim2.new(0, 220, 0, 320), BackgroundColor3 = Color3.fromRGB(30, 30, 35) }):Play()
	end)

	local _canClick = false
	task.delay(1, function()
		_canClick = true
	end)

	btn.MouseButton1Click:Connect(function()
		if not _canClick then return end
		if onSelectCallback then
			onSelectCallback(cardData)
		end
	end)

	return btn
end

function LevelUIController.ShowCards(upgrades, onSelectCallback)
	for _, child in ipairs(_container:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end

	for _, cardData in ipairs(upgrades) do
		local card = _createCard(cardData, onSelectCallback)
		card.Parent = _container
	end

	_container.Visible = true
end

function LevelUIController.HideCards()
	_container.Visible = false
	for _, child in ipairs(_container:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
end

function LevelUIController.Init()
	_G.LevelUIController = LevelUIController
	_playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	_createUI()
end

return LevelUIController