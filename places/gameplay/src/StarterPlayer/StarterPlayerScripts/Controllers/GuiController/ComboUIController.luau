local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local ComboUIController = {}

local _playerGui = nil
local _screenGui = nil
local _mainFrame = nil
local _comboLabel = nil
local _timerBar = nil
local _timerFill = nil
local _uiScale = nil

local _timerTween = nil
local _punchTween = nil
local _fadeTween = nil

local _currentTimeout = 0
local _timerStartTick = 0
local _isGamePaused = false
local _isSlowMotion = false

local function _createUI()
	_screenGui = Instance.new("ScreenGui")
	_screenGui.Name = "ComboUI"
	_screenGui.ResetOnSpawn = false
	_screenGui.DisplayOrder = 5
	_screenGui.Parent = _playerGui

	_mainFrame = Instance.new("Frame")
	_mainFrame.Size = UDim2.new(0, 350, 0, 130)
	_mainFrame.Position = UDim2.new(1, -370, 0, 20)
	_mainFrame.BackgroundTransparency = 1
	_mainFrame.Visible = false
	_mainFrame.Parent = _screenGui

	local canvasGroup = Instance.new("CanvasGroup")
	canvasGroup.Name = "Canvas"
	canvasGroup.Size = UDim2.new(1, 0, 1, 0)
	canvasGroup.BackgroundTransparency = 1
	canvasGroup.GroupTransparency = 1
	canvasGroup.BorderSizePixel = 0
	canvasGroup.Parent = _mainFrame

	_comboLabel = Instance.new("TextLabel")
	_comboLabel.Size = UDim2.new(1, -20, 0, 70) 

	_comboLabel.AnchorPoint = Vector2.new(1, 0.5) 
	_comboLabel.Position = UDim2.new(1, 0, 0.5, -10)

	_comboLabel.BackgroundTransparency = 1
	_comboLabel.TextColor3 = Color3.fromRGB(255, 200, 50)
	_comboLabel.TextScaled = true
	_comboLabel.Font = Enum.Font.GothamBlack
	_comboLabel.TextXAlignment = Enum.TextXAlignment.Right
	_comboLabel.Text = "0x COMBO!"
	_comboLabel.Parent = canvasGroup

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0, 0, 0)
	stroke.Thickness = 3
	stroke.Parent = _comboLabel

	_uiScale = Instance.new("UIScale")
	_uiScale.Parent = _comboLabel

	_timerBar = Instance.new("Frame")
	_timerBar.Size = UDim2.new(1, -20, 0, 8)
	_timerBar.Position = UDim2.new(0, 10, 1, -15)
	_timerBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	_timerBar.BorderSizePixel = 0
	_timerBar.Parent = canvasGroup

	_timerFill = Instance.new("Frame")
	_timerFill.Size = UDim2.new(1, 0, 1, 0)
	_timerFill.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
	_timerFill.BorderSizePixel = 0
	_timerFill.Parent = _timerBar
end

local function _getColorForCombo(count)
	if count >= 50 then return Color3.fromRGB(200, 50, 255) end 
	if count >= 20 then return Color3.fromRGB(255, 50, 50) end  
	if count >= 10 then return Color3.fromRGB(255, 120, 30) end 
	return Color3.fromRGB(255, 200, 50) 
end

local function _playPunchEffect(count)
	if _punchTween then _punchTween:Cancel() end

	local startPopScale = math.clamp(1.3 + (count * 0.01), 1.3, 1.8)
	_uiScale.Scale = startPopScale

	_punchTween = TweenService:Create(_uiScale, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Scale = 1 })
	_punchTween:Play()
end

local function _startTimerTween()
	if _timerTween then _timerTween:Cancel() end
	local duration = _isSlowMotion and (_currentTimeout * 10) or _currentTimeout
	_timerTween = TweenService:Create(_timerFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 1, 0) })
	_timerTween:Play()
end

function ComboUIController.PlayFrenzyEffect()
	local flash = Instance.new("Frame")
	flash.Size = UDim2.new(1, 0, 1, 0)
	flash.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
	flash.BackgroundTransparency = 0.5
	flash.BorderSizePixel = 0
	flash.Parent = _screenGui
	local tw = TweenService:Create(flash, TweenInfo.new(0.5), {BackgroundTransparency = 1})
	tw:Play()
	tw.Completed:Connect(function() flash:Destroy() end)
end

function ComboUIController.ShowCombo(count, timeout, isSlowed)
	if not _mainFrame then return end

	_isSlowMotion = isSlowed or false
	_mainFrame.Visible = true

	local canvas = _mainFrame:FindFirstChild("Canvas")
	if not canvas then return end

	if _fadeTween then _fadeTween:Cancel() end
	canvas.GroupTransparency = 0

	local comboColor = _getColorForCombo(count)
	_comboLabel.TextColor3 = comboColor
	_timerFill.BackgroundColor3 = comboColor

	if count >= 50 then
		_comboLabel.Text = count .. "x UNSTOPPABLE!"
	elseif count >= 20 then
		_comboLabel.Text = count .. "x FRENZY!"
	else
		_comboLabel.Text = count .. "x COMBO!"
	end

	_playPunchEffect(count)

	if _timerTween then _timerTween:Cancel() end
	_timerFill.Size = UDim2.new(1, 0, 1, 0)

	_currentTimeout = timeout
	_timerStartTick = tick()

	if not _isGamePaused then
		_startTimerTween()
	end
end

function ComboUIController.PauseTimer()
	if _isGamePaused then return end
	_isGamePaused = true

	if _timerTween then
		_timerTween:Pause()
		local elapsed = tick() - _timerStartTick
		if _isSlowMotion then elapsed = elapsed / 10 end
		_currentTimeout = math.max(0, _currentTimeout - elapsed)
	end
end

function ComboUIController.ResumeTimer(isSlowed)
	if not _isGamePaused then return end
	_isGamePaused = false
	if isSlowed ~= nil then _isSlowMotion = isSlowed end

	local canvas = _mainFrame:FindFirstChild("Canvas")
	if _currentTimeout > 0 and canvas and canvas.GroupTransparency < 1 then
		_timerStartTick = tick()
		_startTimerTween()
	end
end

function ComboUIController.UpdateSlowState(isSlowed)
	if _isSlowMotion == isSlowed then return end

	if _timerTween and not _isGamePaused then
		_timerTween:Pause()
		local elapsed = tick() - _timerStartTick
		if _isSlowMotion then elapsed = elapsed / 10 end
		_currentTimeout = math.max(0, _currentTimeout - elapsed)
	end

	_isSlowMotion = isSlowed

	if not _isGamePaused and _currentTimeout > 0 then
		_timerStartTick = tick()
		_startTimerTween()
	end
end

function ComboUIController.HideCombo()
	if not _mainFrame then return end
	local canvas = _mainFrame:FindFirstChild("Canvas")
	if not canvas then return end

	if _timerTween then _timerTween:Cancel() end

	_fadeTween = TweenService:Create(canvas, TweenInfo.new(0.3), {GroupTransparency = 1})
	_fadeTween:Play()

	_fadeTween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			_mainFrame.Visible = false
		end
	end)
end

function ComboUIController.Init()
	_G.ComboUIController = ComboUIController
	_playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	_createUI()
end

return ComboUIController