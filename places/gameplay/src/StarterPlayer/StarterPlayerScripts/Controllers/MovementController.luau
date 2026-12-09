local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MovementController = {}

local _player = Players.LocalPlayer
local _character = nil
local _humanoid = nil
local _hrp = nil

local BHOP_SPEED_MULTIPLIER = 1.15
local BHOP_MAX_SPEED = 60
local BHOP_WINDOW = 0.15 

local _lastJumpTime = 0
local _isHoldingJump = false
local _airVelocity = Vector3.zero
local _currentBhopSpeed = 24 

local _gameContainer = workspace:WaitForChild("Game", 10)

-- 🛡️ เพิ่มตัวแปรสำหรับเก็บ Connection เพื่อจัดการ Memory Leak
local _heartbeatConnection = nil
local _stateConnection = nil

local function _getBaseSpeed()
	if _character then
		return _character:GetAttribute("BaseWalkSpeed") or 24
	end
	return 24
end

local function _isGamePaused()
	return _gameContainer and _gameContainer:GetAttribute("IsPaused") == true
end

local function _onCharacterAdded(character)
	_character = character
	_humanoid = character:WaitForChild("Humanoid")
	_hrp = character:WaitForChild("HumanoidRootPart")

	_currentBhopSpeed = _getBaseSpeed()

	-- 🧹 เคลียร์ Connection เก่าทิ้งเสมอก่อนสร้างใหม่
	if _heartbeatConnection then
		_heartbeatConnection:Disconnect()
		_heartbeatConnection = nil
	end

	if _stateConnection then
		_stateConnection:Disconnect()
		_stateConnection = nil
	end

	-- 🎯 ผูก Connection ใหม่และเก็บไว้ในตัวแปร
	_heartbeatConnection = RunService.Heartbeat:Connect(function(dt)
		if not _hrp or not _humanoid then return end

		if _isGamePaused() then
			_hrp.AssemblyLinearVelocity = Vector3.zero
			return
		end

		local baseSpeed = _getBaseSpeed()
		local state = _humanoid:GetState()

		if state == Enum.HumanoidStateType.Freefall then
			local vel = _hrp.AssemblyLinearVelocity
			_airVelocity = Vector3.new(vel.X, 0, vel.Z)
		else
			if tick() - _lastJumpTime > BHOP_WINDOW then
				if _currentBhopSpeed > baseSpeed then
					_currentBhopSpeed = math.max(baseSpeed, _currentBhopSpeed - (120 * dt))
				end
			end
		end

		if _currentBhopSpeed > baseSpeed then
			_humanoid.WalkSpeed = _currentBhopSpeed
		else
			if _humanoid.WalkSpeed > baseSpeed then
				_humanoid.WalkSpeed = baseSpeed
			end
		end
	end)

	_stateConnection = _humanoid.StateChanged:Connect(function(oldState, newState)
		if _isGamePaused() then return end

		if newState == Enum.HumanoidStateType.Landed then
			if _isHoldingJump and (tick() - _lastJumpTime) > BHOP_WINDOW then
				_lastJumpTime = tick()

				local flatVelocity = _airVelocity

				if flatVelocity.Magnitude > 10 then
					_currentBhopSpeed = math.min(flatVelocity.Magnitude * BHOP_SPEED_MULTIPLIER, BHOP_MAX_SPEED)
					local newVelocity = flatVelocity.Unit * _currentBhopSpeed

					task.defer(function()
						if _hrp and _humanoid and not _isGamePaused() then
							_humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
							_hrp.AssemblyLinearVelocity = Vector3.new(newVelocity.X, _hrp.AssemblyLinearVelocity.Y, newVelocity.Z)
						end
					end)
				end
			end
		end
	end)
end

function MovementController.Init()
	_G.MovementController = MovementController

	_player.CharacterAdded:Connect(_onCharacterAdded)
	if _player.Character then
		_onCharacterAdded(_player.Character)
	end

	if _G.InputController then
		_G.InputController.Bind("ActionJump", function(isPressed)
			if _isGamePaused() then return end

			if isPressed then
				_isHoldingJump = true
				if _humanoid and _humanoid:GetState() ~= Enum.HumanoidStateType.Freefall and _humanoid:GetState() ~= Enum.HumanoidStateType.Jumping then
					_humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
					_lastJumpTime = tick()
				end
			else
				_isHoldingJump = false
			end
		end)
	end
end

return MovementController