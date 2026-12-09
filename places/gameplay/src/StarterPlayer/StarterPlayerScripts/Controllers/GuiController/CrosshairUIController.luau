local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local CrosshairUIController = {}

local _gui = nil
local _lines = {}
local _hitLines = {}
local _currentSpread = 0
local _targetSpread = 0
local _baseSpread = 0
local _hasWeapon = false

local _hitTweens = {}

function CrosshairUIController.Init()
	--if UserInputService.TouchEnabled then return end

	_G.CrosshairUIController = CrosshairUIController

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	_gui = Instance.new("ScreenGui")
	_gui.Name = "CrosshairGui"
	_gui.ResetOnSpawn = false
	_gui.IgnoreGuiInset = true
	_gui.DisplayOrder = 5
	_gui.Parent = playerGui

	local function createLine(name, size, pos)
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		frame.BorderSizePixel = 0
		frame.Size = size
		frame.Position = pos
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Visible = false
		frame.Active = false
		frame.Parent = _gui

		local uiCorner = Instance.new("UICorner")
		uiCorner.CornerRadius = UDim.new(1, 0)
		uiCorner.Parent = frame

		return frame
	end

	_lines.Top = createLine("Top", UDim2.new(0, 2, 0, 8), UDim2.new(0.5, 0, 0.5, 0))
	_lines.Bottom = createLine("Bottom", UDim2.new(0, 2, 0, 8), UDim2.new(0.5, 0, 0.5, 0))
	_lines.Left = createLine("Left", UDim2.new(0, 8, 0, 2), UDim2.new(0.5, 0, 0.5, 0))
	_lines.Right = createLine("Right", UDim2.new(0, 8, 0, 2), UDim2.new(0.5, 0, 0.5, 0))

	local function createHitLine(name, rot)
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		frame.BorderSizePixel = 0
		frame.Size = UDim2.new(0, 2, 0, 12)
		frame.Position = UDim2.new(0.5, 0, 0.5, 0)
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Rotation = rot
		frame.BackgroundTransparency = 1
		frame.Parent = _gui
		return frame
	end

	_hitLines.Line1 = createHitLine("Hit1", 45)
	_hitLines.Line2 = createHitLine("Hit2", -45)

	RunService.RenderStepped:Connect(function(dt)
		if not _hasWeapon then 
			UserInputService.MouseIconEnabled = true
			for _, line in pairs(_lines) do line.Visible = false end
			return 
		end

		if _G.CharacterController and not _G.CharacterController.IsMouseLocked() then
			UserInputService.MouseIconEnabled = true
			for _, line in pairs(_lines) do line.Visible = false end
			return
		end

		UserInputService.MouseIconEnabled = false

		local isThirdPersonActive = false
		if _G.CharacterController and _G.CharacterController.IsThirdPerson then
			isThirdPersonActive = _G.CharacterController.IsThirdPerson()
		end

		for _, line in pairs(_lines) do 
			line.Visible = not isThirdPersonActive 
		end

		_currentSpread = _currentSpread + (_targetSpread - _currentSpread) * (dt * 15)
		_targetSpread = _targetSpread + (_baseSpread - _targetSpread) * (dt * 10)

		local offset = 8 + _currentSpread

		_lines.Top.Position = UDim2.new(0.5, 0, 0.5, -offset)
		_lines.Bottom.Position = UDim2.new(0.5, 0, 0.5, offset)
		_lines.Left.Position = UDim2.new(0.5, -offset, 0.5, 0)
		_lines.Right.Position = UDim2.new(0.5, offset, 0.5, 0)
	end)
end

function CrosshairUIController.SetWeapon(weaponId, baseSpread)
	if not weaponId then
		_hasWeapon = false
		for _, line in pairs(_lines) do line.Visible = false end
		return
	end

	_baseSpread = (baseSpread or 0) * 3
	_targetSpread = _baseSpread
	_currentSpread = _baseSpread
	_hasWeapon = true
	for _, line in pairs(_lines) do line.Visible = true end
end

function CrosshairUIController.UpdateBaseSpread(baseSpread)
	_baseSpread = (baseSpread or 0) * 3
end

function CrosshairUIController.Expand(amount)
	_targetSpread = _targetSpread + (amount * 15)
end

function CrosshairUIController.ShowHitMarker(isHeadshot)
	local hitColor = isHeadshot and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(255, 255, 255)

	for _, tween in ipairs(_hitTweens) do
		tween:Cancel()
	end
	table.clear(_hitTweens)

	for _, line in pairs(_hitLines) do
		line.BackgroundColor3 = hitColor
		line.BackgroundTransparency = 0

		local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local tween = TweenService:Create(line, tweenInfo, { BackgroundTransparency = 1 })
		table.insert(_hitTweens, tween)
		tween:Play()
	end
end

return CrosshairUIController