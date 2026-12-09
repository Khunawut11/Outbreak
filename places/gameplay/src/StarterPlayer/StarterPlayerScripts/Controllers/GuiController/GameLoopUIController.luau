local Players     = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local GameLoopUIController = {}

local _player        = Players.LocalPlayer
local _playerGui     = _player:WaitForChild("PlayerGui")
local _gameContainer = workspace:WaitForChild("Game")

local function _FormatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function _NewCorner(radius, parent)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function _BuildUI()
	local gui = Instance.new("ScreenGui")
	gui.Name              = "GameLoopUI"
	gui.ResetOnSpawn      = false
	gui.ZIndexBehavior    = Enum.ZIndexBehavior.Sibling
	gui.IgnoreGuiInset    = true
	gui.DisplayOrder      = 10
	gui.Parent            = _playerGui

	local hud = Instance.new("Frame")
	hud.Name                  = "HUD"
	hud.Size                  = UDim2.new(1, 0, 0, 58)
	hud.BackgroundColor3      = Color3.fromRGB(8, 8, 12)
	hud.BackgroundTransparency = 0.35
	hud.BorderSizePixel       = 0
	hud.Visible               = false
	hud.Active				  = false
	hud.Parent                = gui

	local hudGrad = Instance.new("UIGradient")
	hudGrad.Color    = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 10, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 8, 12)),
	})
	hudGrad.Rotation = 90
	hudGrad.Parent   = hud

	local timerPill = Instance.new("Frame")
	timerPill.Size                  = UDim2.new(0, 180, 0, 40)
	timerPill.Position              = UDim2.new(0.5, -90, 0.5, -20)
	timerPill.BackgroundColor3      = Color3.fromRGB(25, 20, 45)
	timerPill.BackgroundTransparency = 0.15
	timerPill.BorderSizePixel       = 0
	timerPill.Parent                = hud
	_NewCorner(10, timerPill)

	local timerLabel = Instance.new("TextLabel")
	timerLabel.Name                  = "TimerLabel"
	timerLabel.Size                  = UDim2.new(1, 0, 1, 0)
	timerLabel.BackgroundTransparency = 1
	timerLabel.Text                  = "TIME  00:00"
	timerLabel.TextColor3            = Color3.fromRGB(220, 210, 255)
	timerLabel.TextStrokeTransparency = 0.4
	timerLabel.TextStrokeColor3      = Color3.fromRGB(0, 0, 0)
	timerLabel.TextSize              = 22
	timerLabel.Font                  = Enum.Font.GothamBold
	timerLabel.Parent                = timerPill

	local killsPill = Instance.new("Frame")
	killsPill.Size                  = UDim2.new(0, 140, 0, 40)
	killsPill.Position              = UDim2.new(1, -155, 0.5, -20)
	killsPill.BackgroundColor3      = Color3.fromRGB(120, 20, 20)
	killsPill.BackgroundTransparency = 0.15
	killsPill.BorderSizePixel       = 0
	killsPill.Parent                = hud
	_NewCorner(10, killsPill)

	local killsLabel = Instance.new("TextLabel")
	killsLabel.Name                  = "KillsLabel"
	killsLabel.Size                  = UDim2.new(1, 0, 1, 0)
	killsLabel.BackgroundTransparency = 1
	killsLabel.Text                  = "KILLS  0"
	killsLabel.TextColor3            = Color3.fromRGB(255, 190, 190)
	killsLabel.TextStrokeTransparency = 0.4
	killsLabel.TextStrokeColor3      = Color3.fromRGB(0, 0, 0)
	killsLabel.TextSize              = 20
	killsLabel.Font                  = Enum.Font.GothamBold
	killsLabel.Parent                = killsPill

	local overlay = Instance.new("Frame")
	overlay.Name                  = "GameOverOverlay"
	overlay.Size                  = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3      = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel       = 0
	overlay.Active                = false
	overlay.Visible               = false
	overlay.Parent                = gui

	local panel = Instance.new("Frame")
	panel.Name                  = "Panel"
	panel.Size                  = UDim2.new(0, 420, 0, 460)
	panel.Position              = UDim2.new(0.5, -210, 0.6, -230)
	panel.BackgroundColor3      = Color3.fromRGB(10, 10, 18)
	panel.BackgroundTransparency = 1
	panel.BorderSizePixel       = 0
	panel.Parent                = overlay
	_NewCorner(20, panel)

	local stroke = Instance.new("UIStroke")
	stroke.Color       = Color3.fromRGB(180, 50, 50)
	stroke.Thickness   = 1.5
	stroke.Transparency = 0.5
	stroke.Parent      = panel

	local accent = Instance.new("Frame")
	accent.Size             = UDim2.new(1, 0, 0, 5)
	accent.BackgroundColor3 = Color3.fromRGB(210, 45, 45)
	accent.BorderSizePixel  = 0
	accent.Parent           = panel
	_NewCorner(20, accent)

	local title = Instance.new("TextLabel")
	title.Size                  = UDim2.new(1, 0, 0, 70)
	title.Position              = UDim2.new(0, 0, 0, 10)
	title.BackgroundTransparency = 1
	title.Text                  = "GAME OVER"
	title.TextColor3            = Color3.fromRGB(230, 55, 55)
	title.TextStrokeTransparency = 0.55
	title.TextStrokeColor3      = Color3.fromRGB(80, 0, 0)
	title.TextSize              = 44
	title.Font                  = Enum.Font.GothamBlack
	title.Parent                = panel

	local div = Instance.new("Frame")
	div.Size             = UDim2.new(0.82, 0, 0, 1)
	div.Position         = UDim2.new(0.09, 0, 0, 92)
	div.BackgroundColor3 = Color3.fromRGB(70, 60, 100)
	div.BorderSizePixel  = 0
	div.Parent           = panel

	local statsCard = Instance.new("Frame")
	statsCard.Size                  = UDim2.new(0.82, 0, 0, 150)
	statsCard.Position              = UDim2.new(0.09, 0, 0, 105)
	statsCard.BackgroundColor3      = Color3.fromRGB(18, 16, 28)
	statsCard.BackgroundTransparency = 0.2
	statsCard.BorderSizePixel       = 0
	statsCard.Parent                = panel
	_NewCorner(12, statsCard)

	local function _MakeStatRow(labelText, yOffset)
		local key = Instance.new("TextLabel")
		key.Size                  = UDim2.new(0.52, -10, 0.33, 0)
		key.Position              = UDim2.new(0, 18, yOffset, 0)
		key.BackgroundTransparency = 1
		key.Text                  = labelText
		key.TextColor3            = Color3.fromRGB(150, 145, 170)
		key.TextXAlignment        = Enum.TextXAlignment.Left
		key.TextSize              = 16
		key.Font                  = Enum.Font.Gotham
		key.Parent                = statsCard

		local val = Instance.new("TextLabel")
		val.Size                  = UDim2.new(0.48, -18, 0.33, 0)
		val.Position              = UDim2.new(0.52, 0, yOffset, 0)
		val.BackgroundTransparency = 1
		val.Text                  = "—"
		val.TextColor3            = Color3.fromRGB(255, 255, 255)
		val.TextXAlignment        = Enum.TextXAlignment.Right
		val.TextSize              = 22
		val.Font                  = Enum.Font.GothamBold
		val.Parent                = statsCard
		return val
	end

	local timeVal = _MakeStatRow("TIME SURVIVED", 0)
	local killVal = _MakeStatRow("KILLS", 0.33)
	local coinVal = _MakeStatRow("COINS EARNED", 0.66)
	coinVal.TextColor3 = Color3.fromRGB(255, 215, 0)

	local countdown = Instance.new("TextLabel")
	countdown.Name                  = "Countdown"
	countdown.Size                  = UDim2.new(1, 0, 0, 34)
	countdown.Position              = UDim2.new(0, 0, 0, 260)
	countdown.BackgroundTransparency = 1
	countdown.Text                  = "Returning in 30s..."
	countdown.TextColor3            = Color3.fromRGB(130, 125, 150)
	countdown.TextSize              = 18
	countdown.Font                  = Enum.Font.Gotham
	countdown.Parent                = panel

	local reviveBtn = Instance.new("TextButton")
	reviveBtn.Name                  = "ReviveBtn"
	reviveBtn.Size                  = UDim2.new(0, 280, 0, 54)
	reviveBtn.Position              = UDim2.new(0.5, -140, 0, 300)
	reviveBtn.BackgroundColor3      = Color3.fromRGB(40, 180, 80)
	reviveBtn.BorderSizePixel       = 0
	reviveBtn.Text                  = "Revive"
	reviveBtn.TextColor3            = Color3.fromRGB(255, 255, 255)
	reviveBtn.TextStrokeTransparency = 0.7
	reviveBtn.TextSize              = 22
	reviveBtn.Font                  = Enum.Font.GothamBold
	reviveBtn.AutoButtonColor        = true
	reviveBtn.Parent                = panel
	_NewCorner(12, reviveBtn)

	local returnBtn = Instance.new("TextButton")
	returnBtn.Name                  = "ReturnBtn"
	returnBtn.Size                  = UDim2.new(0, 280, 0, 54)
	returnBtn.Position              = UDim2.new(0.5, -140, 0, 370)
	returnBtn.BackgroundColor3      = Color3.fromRGB(210, 45, 45)
	returnBtn.BorderSizePixel       = 0
	returnBtn.Text                  = "Return to Lobby"
	returnBtn.TextColor3            = Color3.fromRGB(255, 255, 255)
	returnBtn.TextStrokeTransparency = 0.7
	returnBtn.TextSize              = 22
	returnBtn.Font                  = Enum.Font.GothamBold
	returnBtn.AutoButtonColor        = true
	returnBtn.Parent                = panel
	_NewCorner(12, returnBtn)

	return {
		hud        = hud,
		timerLabel = timerLabel,
		killsLabel = killsLabel,
		overlay    = overlay,
		panel      = panel,
		timeVal    = timeVal,
		killVal    = killVal,
		coinVal    = coinVal,
		countdown  = countdown,
		reviveBtn  = reviveBtn,
		returnBtn  = returnBtn,
	}
end

function GameLoopUIController.Init()
	_G.GameLoopUIController = GameLoopUIController

	local ui      = _BuildUI()
	local returned = false

	local function _UpdateReviveButtonText()
		local tokens = _player:GetAttribute("ReviveTokens") or 0
		if tokens > 0 then
			ui.reviveBtn.Text = "Revive (" .. tostring(tokens) .. " Token" .. (tokens > 1 and "s" or "") .. ")"
		else
			ui.reviveBtn.Text = "Revive"
		end
	end

	local function _ShowHUD(visible)
		ui.hud.Visible = visible
	end

	local function _ShowGameOver(visible)
		if visible then
			ui.panel.Position              = UDim2.new(0.5, -210, 0.6, -230)
			ui.panel.BackgroundTransparency = 1
			ui.overlay.BackgroundTransparency = 1
			ui.overlay.Active              = false
		ui.overlay.Visible             = true

			TweenService:Create(
				ui.overlay,
				TweenInfo.new(0.45, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
				{ BackgroundTransparency = 0.42 }
			):Play()

			TweenService:Create(
				ui.panel,
				TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Position = UDim2.new(0.5, -210, 0.5, -230), BackgroundTransparency = 0.05 }
			):Play()
		else
			returned = false
			ui.returnBtn.Active = true
			ui.returnBtn.Text   = "Return to Lobby"
			ui.reviveBtn.Active = true
			_UpdateReviveButtonText()
			ui.overlay.Active   = false
		ui.overlay.Visible  = false
		end
	end

	local function _UpdateUI()
		local state     = _gameContainer:GetAttribute("GameState")
		local isPlaying = _player:GetAttribute("IsPlaying")
		local playTime  = _gameContainer:GetAttribute("PlayTime") or 0

		if state == "Playing" and isPlaying then
			_ShowGameOver(false)
			_ShowHUD(true)

		elseif (state == "Playing" and isPlaying == false and playTime > 0) or state == "GameOver" then
			local isGameOver = (state == "GameOver")

			local displayTime
			if isGameOver then
				displayTime = _gameContainer:GetAttribute("FinalTime") or 0
			else
				displayTime = playTime
			end

			local finalKills = _player:GetAttribute("FinalKills") or 0
			local finalCoins = _player:GetAttribute("FinalCoins") or 0

			ui.timeVal.Text = _FormatTime(displayTime)
			ui.killVal.Text = tostring(finalKills)
			ui.coinVal.Text = "+ " .. tostring(finalCoins)

			if not isGameOver then
				ui.countdown.Text = "Others are still fighting..."
			end

			ui.reviveBtn.Active = true
			_UpdateReviveButtonText()

			ui.returnBtn.Active = true
			ui.returnBtn.Text   = "Return to Lobby"

			_ShowHUD(false)
			_ShowGameOver(true)

		elseif state == "Teleporting" or state == "Waiting" or (state == "Playing" and isPlaying == nil) then
			_ShowHUD(false)
			_ShowGameOver(false)
		end
	end

	_gameContainer:GetAttributeChangedSignal("PlayTime"):Connect(function()
		if _gameContainer:GetAttribute("GameState") == "Playing" then
			ui.timerLabel.Text = "TIME  " .. _FormatTime(_gameContainer:GetAttribute("PlayTime") or 0)
		end
	end)

	_gameContainer:GetAttributeChangedSignal("GameOverCountdown"):Connect(function()
		local state = _gameContainer:GetAttribute("GameState")
		if state == "GameOver" then
			local cd = _gameContainer:GetAttribute("GameOverCountdown") or 0
			if cd > 0 then
				ui.countdown.Text = "Returning in " .. tostring(cd) .. "s..."
			end
		end
	end)

	_player:GetAttributeChangedSignal("Kills"):Connect(function()
		local k = _player:GetAttribute("Kills") or 0
		ui.killsLabel.Text = "KILLS  " .. tostring(k)
		TweenService:Create(ui.killsLabel, TweenInfo.new(0.08), { TextSize = 25 }):Play()
		task.delay(0.1, function()
			TweenService:Create(ui.killsLabel, TweenInfo.new(0.18), { TextSize = 20 }):Play()
		end)
	end)

	_player:GetAttributeChangedSignal("ReviveTokens"):Connect(function()
		if ui.overlay.Visible then
			_UpdateReviveButtonText()
		end
	end)

	_player:GetAttributeChangedSignal("IsPlaying"):Connect(_UpdateUI)
	_gameContainer:GetAttributeChangedSignal("GameState"):Connect(_UpdateUI)

	ui.reviveBtn.MouseButton1Click:Connect(function()
		if _G.GameLoopController and _G.GameLoopController.PromptRevive then
			_G.GameLoopController.PromptRevive()
		end
	end)

	ui.returnBtn.MouseButton1Click:Connect(function()
		if returned then return end
		returned = true
		ui.returnBtn.Active = false
		ui.returnBtn.Text   = "Returning..."
		ui.countdown.Text   = "Connecting..."
		if _G.GameLoopController and _G.GameLoopController.ReturnToLobby then
			_G.GameLoopController.ReturnToLobby()
		end
	end)

	_UpdateUI()
	ui.timerLabel.Text = "TIME  " .. _FormatTime(_gameContainer:GetAttribute("PlayTime") or 0)
	ui.killsLabel.Text = "KILLS  " .. tostring(_player:GetAttribute("Kills") or 0)
end

return GameLoopUIController