local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")

local MAX_DISTANCE     = 50

local WHITE_DELAY      = 0.30
local WHITE_TWEEN_INFO = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RED_TWEEN_INFO   = TweenInfo.new(0.08, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

local MonsterHealthBar = {}
MonsterHealthBar.__index = MonsterHealthBar

function MonsterHealthBar.new(monsterModel)
	local self = setmetatable({}, MonsterHealthBar)

	self.model          = monsterModel
	self._whiteTween    = nil
	self._redTween      = nil
	self._delayToken    = nil
	self._displayedRatio = 1
	self._whiteRatio    = 1

	local primaryPart = monsterModel.PrimaryPart or monsterModel:FindFirstChild("HumanoidRootPart")
	if not primaryPart then
		task.spawn(function()
			primaryPart = monsterModel:WaitForChild("HumanoidRootPart", 10)
			if primaryPart and self.ui then
				self.ui.Adornee = primaryPart
			end
		end)
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name           = "MonsterHealthUI"
	billboard.Size           = UDim2.new(4, 0, 0, 14)
	billboard.StudsOffset    = Vector3.new(0, 3.2, 0)
	billboard.AlwaysOnTop    = false
	billboard.LightInfluence = 0
	billboard.Adornee        = primaryPart
	billboard.Enabled        = false

	local canvasGroup = Instance.new("CanvasGroup")
	canvasGroup.Name                 = "CanvasGroup"
	canvasGroup.Size                 = UDim2.new(1, 0, 1, 0)
	canvasGroup.BackgroundTransparency = 1
	canvasGroup.GroupTransparency    = 0
	canvasGroup.Parent               = billboard

	local barContainer = Instance.new("Frame")
	barContainer.Name              = "BarContainer"
	barContainer.Size              = UDim2.new(1, 0, 0.65, 0)
	barContainer.Position          = UDim2.new(0, 0, 0.35, 0)
	barContainer.BackgroundTransparency = 1
	barContainer.BorderSizePixel   = 0
	barContainer.Parent            = canvasGroup

	local bgFrame = Instance.new("Frame")
	bgFrame.Name              = "Background"
	bgFrame.Size              = UDim2.new(1, 0, 1, 0)
	bgFrame.BackgroundColor3  = Color3.fromRGB(15, 15, 15)
	bgFrame.BorderSizePixel   = 0
	bgFrame.Parent            = barContainer

	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(1, 0)
	bgCorner.Parent       = bgFrame

	local whiteFill = Instance.new("Frame")
	whiteFill.Name             = "WhiteFill"
	whiteFill.Size             = UDim2.new(1, 0, 1, 0)
	whiteFill.BackgroundColor3 = Color3.fromRGB(240, 220, 100)
	whiteFill.BorderSizePixel  = 0
	whiteFill.ZIndex           = 2
	whiteFill.Parent           = bgFrame

	local whiteCorner = Instance.new("UICorner")
	whiteCorner.CornerRadius = UDim.new(1, 0)
	whiteCorner.Parent       = whiteFill

	local healthFill = Instance.new("Frame")
	healthFill.Name             = "HealthFill"
	healthFill.Size             = UDim2.new(1, 0, 1, 0)
	healthFill.BackgroundColor3 = Color3.fromRGB(210, 35, 35)
	healthFill.BorderSizePixel  = 0
	healthFill.ZIndex           = 3
	healthFill.Parent           = bgFrame

	local healthCorner = Instance.new("UICorner")
	healthCorner.CornerRadius = UDim.new(1, 0)
	healthCorner.Parent       = healthFill

	local shine = Instance.new("Frame")
	shine.Name             = "Shine"
	shine.Size             = UDim2.new(1, 0, 0.4, 0)
	shine.Position         = UDim2.new(0, 0, 0, 0)
	shine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	shine.BackgroundTransparency = 0.82
	shine.BorderSizePixel  = 0
	shine.ZIndex           = 4
	shine.Parent           = healthFill

	local shineCorner = Instance.new("UICorner")
	shineCorner.CornerRadius = UDim.new(1, 0)
	shineCorner.Parent       = shine

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name                  = "NameLabel"
	nameLabel.Size                  = UDim2.new(1, 0, 0.4, 0)
	nameLabel.Position              = UDim2.new(0, 0, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text                  = monsterModel.Name
	nameLabel.TextColor3            = Color3.fromRGB(255, 255, 255)
	nameLabel.TextScaled            = true
	nameLabel.Font                  = Enum.Font.GothamBold
	nameLabel.TextXAlignment        = Enum.TextXAlignment.Center
	nameLabel.ZIndex                = 5
	nameLabel.Parent                = canvasGroup

	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color     = Color3.fromRGB(0, 0, 0)
	nameStroke.Thickness = 1.5
	nameStroke.Parent    = nameLabel

	billboard.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	self.ui          = billboard
	self.canvasGroup = canvasGroup
	self.healthFill  = healthFill
	self.whiteFill   = whiteFill
	self.nameLabel   = nameLabel

	task.spawn(function()
		local humanoid = monsterModel:FindFirstChildOfClass("Humanoid") or monsterModel:WaitForChild("Humanoid", 10)
		if not humanoid then return end
		self.humanoid = humanoid

		task.wait()

		if not self.healthFill then return end

		local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		self.healthFill.Size    = UDim2.new(ratio, 0, 1, 0)
		self.whiteFill.Size     = UDim2.new(ratio, 0, 1, 0)
		self._displayedRatio    = ratio
		self._whiteRatio        = ratio

		self._healthConn = humanoid.HealthChanged:Connect(function(newHealth)
			local maxHp = math.max(humanoid.MaxHealth, 1)
			local newRatio = math.clamp(newHealth / maxHp, 0, 1)
			self:_onHealthChanged(newRatio)
		end)
	end)

	return self
end

function MonsterHealthBar:_onHealthChanged(newRatio)
	if not self.healthFill or not self.whiteFill then return end

	if self._redTween then
		self._redTween:Cancel()
		self._redTween = nil
	end
	if self._whiteTween then
		self._whiteTween:Cancel()
		self._whiteTween = nil
	end
	if self._delayToken then
		task.cancel(self._delayToken)
		self._delayToken = nil
	end

	self._displayedRatio = newRatio
	self._redTween = TweenService:Create(
		self.healthFill,
		RED_TWEEN_INFO,
		{ Size = UDim2.new(newRatio, 0, 1, 0) }
	)
	self._redTween:Play()

	self.whiteFill.Size = UDim2.new(self._whiteRatio, 0, 1, 0)

	self._delayToken = task.delay(WHITE_DELAY, function()
		self._delayToken = nil
		if not self.whiteFill or not self.whiteFill.Parent then return end
		self._whiteTween = TweenService:Create(
			self.whiteFill,
			WHITE_TWEEN_INFO,
			{ Size = UDim2.new(newRatio, 0, 1, 0) }
		)
		self._whiteTween:Play()
		self._whiteRatio = newRatio
	end)
end

function MonsterHealthBar:UpdateVisibility(playerPosition)
	if not self.ui or not self.model then return end

	local rootPart = self.model.PrimaryPart or self.model:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end

	local distance = (playerPosition - rootPart.Position).Magnitude

	if distance <= MAX_DISTANCE then
		self.ui.Enabled = true
	else
		self.ui.Enabled = false
	end
end

function MonsterHealthBar:Destroy()
	if self._healthConn then
		self._healthConn:Disconnect()
		self._healthConn = nil
	end
	if self._redTween then
		self._redTween:Cancel()
		self._redTween = nil
	end
	if self._whiteTween then
		self._whiteTween:Cancel()
		self._whiteTween = nil
	end
	if self._delayToken then
		task.cancel(self._delayToken)
		self._delayToken = nil
	end
	if self.ui then
		self.ui:Destroy()
	end
	table.clear(self)
end

local MonsterUIController = {}

local _activeBars = {}
local _updateConnection = nil
local _localPlayer = Players.LocalPlayer

function MonsterUIController.AddMonster(monsterModel)
	if not _activeBars[monsterModel] then
		_activeBars[monsterModel] = MonsterHealthBar.new(monsterModel)
	end
end

function MonsterUIController.RemoveMonster(monsterModel)
	if _activeBars[monsterModel] then
		_activeBars[monsterModel]:Destroy()
		_activeBars[monsterModel] = nil
	end
end

function MonsterUIController.Init()
	_G.MonsterUIController = MonsterUIController

	local activeMonstersFolder = workspace:WaitForChild("ActiveMonsters")

	for _, model in ipairs(activeMonstersFolder:GetChildren()) do
		MonsterUIController.AddMonster(model)
	end

	activeMonstersFolder.ChildAdded:Connect(function(model)
		MonsterUIController.AddMonster(model)
	end)

	activeMonstersFolder.ChildRemoved:Connect(function(model)
		MonsterUIController.RemoveMonster(model)
	end)

	_updateConnection = RunService.RenderStepped:Connect(function()
		local character = _localPlayer.Character
		if not character or not character.PrimaryPart then return end

		local playerPosition = character.PrimaryPart.Position

		for model, healthBar in pairs(_activeBars) do
			if model.Parent then
				healthBar:UpdateVisibility(playerPosition)
			end
		end
	end)
end

return MonsterUIController