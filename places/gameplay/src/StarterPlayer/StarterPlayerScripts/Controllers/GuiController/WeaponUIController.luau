local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WeaponConfig = require(ReplicatedStorage.Shared.WeaponConfig)

local WeaponUIController = {}

local _playerGui = nil
local _screenGui = nil
local _mainFrame = nil
local _weaponLabel = nil
local _ammoLabel = nil
local _reloadBar = nil
local _reloadFill = nil
local _cooldownBar = nil
local _cooldownFill = nil

local _activeTween = nil
local _cooldownTween = nil

local _isGamePaused = false
local _isSlowMotion = false

local _reloadTimeLeft = 0
local _reloadStartTick = 0

local _cooldownTimeLeft = 0
local _cooldownStartTick = 0

local _slotFrames = {}
local _currentLoadout = {}

local function _createUI()
	_screenGui = Instance.new("ScreenGui")
	_screenGui.Name = "WeaponUI"
	_screenGui.ResetOnSpawn = false
	_screenGui.IgnoreGuiInset = true
	_screenGui.DisplayOrder = 5
	_screenGui.Parent = _playerGui

	_mainFrame = Instance.new("Frame")
	_mainFrame.Size = UDim2.new(0, 300, 0, 100)
	_mainFrame.Position = UDim2.new(1, -340, 1, -140)
	_mainFrame.BackgroundTransparency = 1
	_mainFrame.Visible = false
	_mainFrame.Parent = _screenGui

	_weaponLabel = Instance.new("TextLabel")
	_weaponLabel.Size = UDim2.new(1, 0, 0, 30)
	_weaponLabel.Position = UDim2.new(0, 0, 0, 0)
	_weaponLabel.BackgroundTransparency = 1
	_weaponLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
	_weaponLabel.TextScaled = true
	_weaponLabel.Font = Enum.Font.GothamBold
	_weaponLabel.TextXAlignment = Enum.TextXAlignment.Right
	_weaponLabel.Text = "UNARMED"
	_weaponLabel.Parent = _mainFrame

	local dropShadow = Instance.new("UIStroke")
	dropShadow.Transparency = 0.5
	dropShadow.Parent = _weaponLabel

	_ammoLabel = Instance.new("TextLabel")
	_ammoLabel.Size = UDim2.new(1, 0, 0, 60)
	_ammoLabel.Position = UDim2.new(0, 0, 0, 30)
	_ammoLabel.BackgroundTransparency = 1
	_ammoLabel.TextColor3 = Color3.fromRGB(255, 200, 50)
	_ammoLabel.TextScaled = true
	_ammoLabel.Font = Enum.Font.GothamBlack
	_ammoLabel.TextXAlignment = Enum.TextXAlignment.Right
	_ammoLabel.Text = "0 / 0"
	_ammoLabel.Parent = _mainFrame

	local ammoShadow = Instance.new("UIStroke")
	ammoShadow.Transparency = 0.3
	ammoShadow.Thickness = 2
	ammoShadow.Parent = _ammoLabel

	_reloadBar = Instance.new("Frame")
	_reloadBar.Size = UDim2.new(1, 0, 0, 6)
	_reloadBar.Position = UDim2.new(0, 0, 1, 5)
	_reloadBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	_reloadBar.BorderSizePixel = 0
	_reloadBar.BackgroundTransparency = 1
	_reloadBar.Parent = _mainFrame

	_reloadFill = Instance.new("Frame")
	_reloadFill.Size = UDim2.new(0, 0, 1, 0)
	_reloadFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	_reloadFill.BorderSizePixel = 0
	_reloadFill.Parent = _reloadBar

	_cooldownBar = Instance.new("Frame")
	_cooldownBar.Size = UDim2.new(1, 0, 0, 4)
	_cooldownBar.Position = UDim2.new(0, 0, 1, 15)
	_cooldownBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	_cooldownBar.BorderSizePixel = 0
	_cooldownBar.BackgroundTransparency = 0.2
	_cooldownBar.Visible = false
	_cooldownBar.Parent = _mainFrame

	_cooldownFill = Instance.new("Frame")
	_cooldownFill.Size = UDim2.new(1, 0, 1, 0)
	_cooldownFill.BackgroundColor3 = Color3.fromRGB(100, 150, 255)
	_cooldownFill.BorderSizePixel = 0
	_cooldownFill.Parent = _cooldownBar
end

local function _createToolbar()
	local toolbarGui = Instance.new("ScreenGui")
	toolbarGui.Name = "WeaponToolbarUI"
	toolbarGui.ResetOnSpawn = false
	toolbarGui.IgnoreGuiInset = true
	toolbarGui.DisplayOrder = 5
	toolbarGui.Parent = _playerGui

	local toolbarFrame = Instance.new("Frame")
	toolbarFrame.Size = UDim2.new(0, 360, 0, 50)
	toolbarFrame.Position = UDim2.new(0.5, -180, 1, -70)
	toolbarFrame.BackgroundTransparency = 1
	toolbarFrame.Parent = toolbarGui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = toolbarFrame

	for i = 1, 4 do
		local slotFrame = Instance.new("Frame")
		slotFrame.Size = UDim2.new(0, 12, 0, 12) -- เริ่มต้นแบบจุดเล็กๆ
		slotFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
		slotFrame.BackgroundTransparency = 0.8
		slotFrame.BorderSizePixel = 0
		slotFrame.LayoutOrder = i
		slotFrame.Parent = toolbarFrame

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = slotFrame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Transparency = 0.9
		stroke.Thickness = 1
		stroke.Parent = slotFrame

		local numLabel = Instance.new("TextLabel")
		numLabel.Name = "NumLabel"
		numLabel.Size = UDim2.new(0, 15, 0, 15)
		numLabel.Position = UDim2.new(0, 4, 0, 2)
		numLabel.BackgroundTransparency = 1
		numLabel.Text = tostring(i)
		numLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		numLabel.Font = Enum.Font.GothamBold
		numLabel.TextSize = 11
		numLabel.TextXAlignment = Enum.TextXAlignment.Left
		numLabel.TextYAlignment = Enum.TextYAlignment.Top
		numLabel.Visible = false
		numLabel.Parent = slotFrame

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "NameLabel"
		nameLabel.Size = UDim2.new(1, -8, 1, -15)
		nameLabel.Position = UDim2.new(0, 4, 0, 15)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = ""
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.Font = Enum.Font.GothamMedium
		nameLabel.TextSize = 9
		nameLabel.TextWrapped = true
		nameLabel.TextXAlignment = Enum.TextXAlignment.Center
		nameLabel.TextYAlignment = Enum.TextYAlignment.Top
		nameLabel.Visible = false
		nameLabel.Parent = slotFrame

		_slotFrames[i] = slotFrame
	end
end

local function _updateToolbarLoadout(loadoutIds)
	_currentLoadout = loadoutIds or {}
	local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	for i = 1, 4 do
		local slotFrame = _slotFrames[i]
		if slotFrame then
			local nameLabel = slotFrame:FindFirstChild("NameLabel")
			local numLabel = slotFrame:FindFirstChild("NumLabel")
			local weaponId = _currentLoadout[i]

			if weaponId and WeaponConfig.Weapons[weaponId] then
				-- มีปืนใน Slot -> ขยายช่อง
				nameLabel.Text = string.upper(WeaponConfig.Weapons[weaponId].displayName)
				nameLabel.Visible = true
				numLabel.Visible = true

				TweenService:Create(slotFrame, tweenInfo, {Size = UDim2.new(0, 80, 0, 45)}):Play()
			else
				-- ไม่มีปืน -> หดเป็นจุด
				nameLabel.Text = ""
				nameLabel.Visible = false
				numLabel.Visible = false

				TweenService:Create(slotFrame, tweenInfo, {Size = UDim2.new(0, 12, 0, 12)}):Play()
			end
		end
	end
end

local function _updateToolbarHighlight(weaponId)
	for i = 1, 4 do
		local slotFrame = _slotFrames[i]
		if slotFrame then
			local stroke = slotFrame:FindFirstChildOfClass("UIStroke")
			local hasWeapon = _currentLoadout[i] ~= nil
			local isEquipped = (weaponId ~= nil and _currentLoadout[i] == weaponId)

			if isEquipped then
				-- ช่องที่กำลังใช้อยู่
				slotFrame.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
				slotFrame.BackgroundTransparency = 0.2
				if stroke then
					stroke.Color = Color3.fromRGB(255, 200, 50)
					stroke.Transparency = 0
					stroke.Thickness = 2
				end
			else
				-- ช่องที่ไม่ได้ถือ
				slotFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
				slotFrame.BackgroundTransparency = hasWeapon and 0.5 or 0.8
				if stroke then
					stroke.Color = Color3.fromRGB(255, 255, 255)
					stroke.Transparency = hasWeapon and 0.8 or 0.9
					stroke.Thickness = 1
				end
			end
		end
	end
end

local function _updateTimeLeft()
	local now = tick()
	if _activeTween and _activeTween.PlaybackState == Enum.PlaybackState.Playing then
		local elapsed = now - _reloadStartTick
		if _isSlowMotion then elapsed = elapsed / 10 end
		_reloadTimeLeft = math.max(0, _reloadTimeLeft - elapsed)
	end
	if _cooldownTween and _cooldownTween.PlaybackState == Enum.PlaybackState.Playing then
		local elapsed = now - _cooldownStartTick
		if _isSlowMotion then elapsed = elapsed / 10 end
		_cooldownTimeLeft = math.max(0, _cooldownTimeLeft - elapsed)
	end
end

local function _startReloadTween()
	if _activeTween then _activeTween:Cancel() end
	local duration = _isSlowMotion and (_reloadTimeLeft * 10) or _reloadTimeLeft
	_activeTween = TweenService:Create(_reloadFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 1, 0) })

	_activeTween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			_reloadFill.BackgroundColor3 = Color3.fromRGB(100, 255, 100)
			task.wait(0.15)
			_reloadBar.BackgroundTransparency = 1
			_reloadFill.Size = UDim2.new(0, 0, 1, 0)
			_reloadTimeLeft = 0
		end
	end)

	_activeTween:Play()
end

local function _startCooldownTween()
	if _cooldownTween then _cooldownTween:Cancel() end
	local duration = _isSlowMotion and (_cooldownTimeLeft * 10) or _cooldownTimeLeft
	_cooldownTween = TweenService:Create(_cooldownFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 0, 1, 0) })

	_cooldownTween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			_cooldownFill.BackgroundColor3 = Color3.fromRGB(100, 150, 255)
			_cooldownTimeLeft = 0
		end
	end)

	_cooldownTween:Play()
end

local function _setPaused(paused)
	if _isGamePaused == paused then return end
	_isGamePaused = paused

	if paused then
		_updateTimeLeft()
		if _activeTween then _activeTween:Pause() end
		if _cooldownTween then _cooldownTween:Pause() end
	else
		_reloadStartTick = tick()
		_cooldownStartTick = tick()
		if _reloadTimeLeft > 0 and _reloadFill.Size.X.Scale < 1 then 
			_startReloadTween() 
		end
		if _cooldownTimeLeft > 0 and _cooldownFill.Size.X.Scale < 1 then 
			_startCooldownTween() 
		end
	end
end

local function _setSlowMotion(slowed)
	if _isSlowMotion == slowed then return end

	if not _isGamePaused then
		_updateTimeLeft()
		if _activeTween then _activeTween:Cancel() end
		if _cooldownTween then _cooldownTween:Cancel() end
	end

	_isSlowMotion = slowed

	if not _isGamePaused then
		_reloadStartTick = tick()
		_cooldownStartTick = tick()
		if _reloadTimeLeft > 0 and _reloadFill.Size.X.Scale < 1 then 
			_startReloadTween() 
		end
		if _cooldownTimeLeft > 0 and _cooldownFill.Size.X.Scale < 1 then 
			_startCooldownTween() 
		end
	end
end

local function _updateWeapon(weaponId)
	_updateToolbarHighlight(weaponId)

	if not weaponId then
		_mainFrame.Visible = false
		return
	end

	_mainFrame.Visible = true
	local config = WeaponConfig.Weapons[weaponId]
	if config then
		_weaponLabel.Text = string.upper(config.displayName)

		local weaponController = _G.WeaponController

		if weaponController then
			local isUnlocked = weaponController.HasAltFireUnlocked()

			if config.altFireCooldown and isUnlocked then
				_cooldownBar.Visible = true
				if not _cooldownTween or _cooldownTween.PlaybackState ~= Enum.PlaybackState.Playing then
					_cooldownFill.Size = UDim2.new(1, 0, 1, 0)
					_cooldownFill.BackgroundColor3 = Color3.fromRGB(100, 150, 255)
					_cooldownTimeLeft = 0
				end
			else
				_cooldownBar.Visible = false
				if _cooldownTween then _cooldownTween:Cancel() end
				_cooldownTimeLeft = 0
			end
		end
	end

	if _activeTween then
		_activeTween:Cancel()
	end
	_reloadTimeLeft = 0
	_reloadBar.BackgroundTransparency = 1
	_reloadFill.Size = UDim2.new(0, 0, 1, 0)
end

local function _updateAmmo(current, reserve)
	_ammoLabel.Text = tostring(current) .. " / " .. tostring(reserve)
	if current == 0 then
		_ammoLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
	else
		_ammoLabel.TextColor3 = Color3.fromRGB(255, 200, 50)
	end

	if _activeTween then
		_activeTween:Cancel()
		_activeTween = nil
		_reloadTimeLeft = 0
		_reloadBar.BackgroundTransparency = 1
		_reloadFill.Size = UDim2.new(0, 0, 1, 0)
	end
end

local function _playReloadUI(duration)
	local baseDuration = _isSlowMotion and (duration / 10) or duration
	_reloadTimeLeft = baseDuration
	_reloadStartTick = tick()

	_reloadBar.BackgroundTransparency = 0.2
	_reloadFill.Size = UDim2.new(0, 0, 1, 0)
	_reloadFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)

	if not _isGamePaused then
		_startReloadTween()
	end
end

local function _playCooldownUI(duration)
	if _cooldownTween and _cooldownTween.PlaybackState == Enum.PlaybackState.Playing then
		return
	end

	local baseDuration = _isSlowMotion and (duration / 10) or duration
	_cooldownTimeLeft = baseDuration
	_cooldownStartTick = tick()

	_cooldownFill.Size = UDim2.new(0, 0, 1, 0)
	_cooldownFill.BackgroundColor3 = Color3.fromRGB(255, 100, 100)

	if not _isGamePaused then
		_startCooldownTween()
	end
end

local function _onWeaponFired(spreadAmount)
	if _G.CrosshairUIController then
		_G.CrosshairUIController.Expand(spreadAmount)
	end
end

function WeaponUIController.Init()
	_playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	_createUI()
	_createToolbar()

	task.spawn(function()
		local weaponController = nil
		while not weaponController do
			weaponController = _G.WeaponController
			task.wait()
		end

		weaponController.WeaponChanged = _updateWeapon
		weaponController.AmmoChanged   = _updateAmmo
		weaponController.ReloadStarted = _playReloadUI
		weaponController.WeaponFired   = _onWeaponFired
		weaponController.AltFireUsed   = _playCooldownUI
		weaponController.LoadoutChanged = _updateToolbarLoadout

		local currentWeapon = weaponController.GetCurrentWeaponId()
		_updateWeapon(currentWeapon)

		if currentWeapon then
			local cur, res = weaponController.GetCurrentAmmo()
			_updateAmmo(cur, res)
		end
	end)

	task.spawn(function()
		local gameFolder = workspace:WaitForChild("Game", 10)
		if gameFolder then
			gameFolder:GetAttributeChangedSignal("IsPaused"):Connect(function()
				_setPaused(gameFolder:GetAttribute("IsPaused") or false)
			end)
			gameFolder:GetAttributeChangedSignal("IsSlowMotion"):Connect(function()
				_setSlowMotion(gameFolder:GetAttribute("IsSlowMotion") or false)
			end)
			_isGamePaused = gameFolder:GetAttribute("IsPaused") or false
			_isSlowMotion = gameFolder:GetAttribute("IsSlowMotion") or false
		end
	end)
end

return WeaponUIController