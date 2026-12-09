local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local GameLoopController = {}

local REVIVE_PRODUCT_ID = 3602992716

local _pauseCC = nil
local _slowMoCC = nil
local _gameContainer = workspace:WaitForChild("Game")
local _gameLoopRemote = nil

local function _SetupEffects()
	_pauseCC = Lighting:FindFirstChild("PauseColorCorrection")
	if not _pauseCC then
		_pauseCC = Instance.new("ColorCorrectionEffect")
		_pauseCC.Name = "PauseColorCorrection"
		_pauseCC.Saturation = 0
		_pauseCC.Parent = Lighting
	end

	_slowMoCC = Lighting:FindFirstChild("JoJoSlowMoEffect")
	if not _slowMoCC then
		_slowMoCC = Instance.new("ColorCorrectionEffect")
		_slowMoCC.Name = "JoJoSlowMoEffect"
		_slowMoCC.Contrast = 1.3
		_slowMoCC.Saturation = 1.5
		_slowMoCC.TintColor = Color3.fromRGB(220, 100, 255)
		_slowMoCC.Enabled = false
		_slowMoCC.Parent = Lighting
	end
end

local function _OnPauseChanged()
	local isPaused = _gameContainer:GetAttribute("IsPaused")
	local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
	TweenService:Create(_pauseCC, tweenInfo, { Saturation = isPaused and -1 or 0 }):Play()
end

local function _OnSlowMoChanged()
	local isSlowMo = _gameContainer:GetAttribute("IsSlowMotion")
	_slowMoCC.Enabled = isSlowMo or false
end

local function _OnStateChanged()
	local state = _gameContainer:GetAttribute("GameState")
	if _G.CharacterController then
		_G.CharacterController.AllowMouseLock(state == "Playing")
	end
end

function GameLoopController.PromptRevive()
	local tokens = Players.LocalPlayer:GetAttribute("ReviveTokens") or 0
	if tokens > 0 then
		if _gameLoopRemote then
			_gameLoopRemote:FireServer("UseTokenRevive")
		end
	else
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, REVIVE_PRODUCT_ID)
	end
end

function GameLoopController.ReturnToLobby()
	if _gameLoopRemote then
		_gameLoopRemote:FireServer("ReturnToLobby")
	end
end

function GameLoopController.Init()
	_G.GameLoopController = GameLoopController

	local remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
	_gameLoopRemote = remotes and remotes:WaitForChild("GameLoopRemote", 10)

	_SetupEffects()

	_gameContainer:GetAttributeChangedSignal("IsPaused"):Connect(_OnPauseChanged)
	_gameContainer:GetAttributeChangedSignal("IsSlowMotion"):Connect(_OnSlowMoChanged)
	_gameContainer:GetAttributeChangedSignal("GameState"):Connect(_OnStateChanged)

	_OnSlowMoChanged()
	_OnPauseChanged()
	_OnStateChanged()
end

return GameLoopController