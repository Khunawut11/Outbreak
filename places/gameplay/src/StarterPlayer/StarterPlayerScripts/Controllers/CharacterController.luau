local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterController = {}

local _player = Players.LocalPlayer
local _camera = workspace.CurrentCamera
local _character = nil
local _characterRemote = nil
local _camLODRemote = nil

local _fpsHeight = Vector3.new(0, 1.5, 0)
local _bobTime = 0
local _currentSpeedFactor = 0
local _baseFOV = 70
local _maxFOV = 95

local _registeredViewmodel = nil

local _currentTiltZ = 0
local _isMouseLocked = false
local _isThirdPerson = false
local _lockingAllowed = false

local _camTransitionAlpha = 0
local _tpsOffset = CFrame.new(0, 5, 8) * CFrame.Angles(math.rad(-20), 0, 0)

local _lodTimer = 0
local _LOD_REPORT_RATE = 0.2
local _FOV_MARGIN_PX = 20
local _isMobile = if _G.DeviceController then _G.DeviceController.IsMobile() else UserInputService.TouchEnabled

local function _isInViewport(worldPos)
	local vpPos, onScreen = _camera:WorldToViewportPoint(worldPos)
	if not onScreen or vpPos.Z <= 0 then return false end
	local vp = _camera.ViewportSize
	return vpPos.X >= -_FOV_MARGIN_PX
		and vpPos.X <= vp.X + _FOV_MARGIN_PX
		and vpPos.Y >= -_FOV_MARGIN_PX
		and vpPos.Y <= vp.Y + _FOV_MARGIN_PX
end

local function _updateVisibility(character)
	local isVisuallyTPS = _camTransitionAlpha > 0.05

	if character then
		for _, obj in ipairs(character:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
				obj.LocalTransparencyModifier = isVisuallyTPS and 0 or 1
				if not isVisuallyTPS then
					obj.CastShadow = true
				end
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				obj.LocalTransparencyModifier = isVisuallyTPS and 0 or 1
			end
		end
	end

	if _registeredViewmodel then
		if isVisuallyTPS then
			if _registeredViewmodel.Parent == _camera then
				_registeredViewmodel.Parent = ReplicatedStorage
			end
		else
			if _registeredViewmodel.Parent ~= _camera then
				_registeredViewmodel.Parent = _camera
			end
			for _, obj in ipairs(_registeredViewmodel:GetDescendants()) do
				if obj:IsA("BasePart") then
					if obj.Name ~= "HumanoidRootPart" and obj.Name ~= "RootPart"
						and obj.Name ~= "Camera" and obj.Transparency < 1 then
						obj.LocalTransparencyModifier = 0
					end
				elseif obj:IsA("Decal") or obj:IsA("Texture") then
					obj.LocalTransparencyModifier = 0
				end
			end
		end
	end
end

function CharacterController.LockMouse()
	_isMouseLocked = true
	if not _isMobile then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end
end

function CharacterController.UnlockMouse()
	_isMouseLocked = false
	if not _isMobile then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end

function CharacterController.AllowMouseLock(allowed)
	_lockingAllowed = allowed
	if not allowed then
		CharacterController.UnlockMouse()
	end
end

function CharacterController.RegisterViewmodel(vm)
	_registeredViewmodel = vm
end

function CharacterController.SetThirdPerson(active)
	_isThirdPerson = active
end

function CharacterController.GetAimPoint()
	local vp = _camera.ViewportSize
	local centerRay = _camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude

	local ignoreList = {}
	if _character then table.insert(ignoreList, _character) end
	if _registeredViewmodel then table.insert(ignoreList, _registeredViewmodel) end
	local cosmeticFolder = workspace:FindFirstChild("CosmeticBulletsFolder")
	if cosmeticFolder then table.insert(ignoreList, cosmeticFolder) end
	rp.FilterDescendantsInstances = ignoreList

	local result = workspace:Raycast(centerRay.Origin, centerRay.Direction * 1000, rp)
	return result and result.Position or (centerRay.Origin + centerRay.Direction * 1000)
end

function CharacterController.IsThirdPerson()
	return _isThirdPerson
end

function CharacterController.IsMouseLocked()
	return _isMouseLocked
end

function CharacterController.Init()
	_G.CharacterController = CharacterController

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 15)
	if remotesFolder then
		_characterRemote = remotesFolder:WaitForChild("CharacterRemote", 10)
		_camLODRemote = remotesFolder:WaitForChild("CameraLODRemote", 10)

		if _characterRemote then
			_characterRemote.OnClientEvent:Connect(function(action)
				if action == "ClearCamera" then
					_character = nil
					if _registeredViewmodel then
						_registeredViewmodel.Parent = ReplicatedStorage
					end
					CharacterController.UnlockMouse()
				end
			end)
		end
	end

	_player.CharacterAdded:Connect(function(character)
		_character = character
		_isThirdPerson = false
		_camTransitionAlpha = 0
		if _lockingAllowed then
			CharacterController.LockMouse()
		end
	end)
	_character = _player.Character

	RunService:BindToRenderStep("CustomCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if not _character then return end

		local hrp = _character:FindFirstChild("HumanoidRootPart")
		local humanoid = _character:FindFirstChildOfClass("Humanoid")
		if not hrp or not humanoid then return end

		local cameraRot = _camera.CFrame.Rotation

		local velocity = hrp.AssemblyLinearVelocity
		local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
		local speed = flatVelocity.Magnitude
		local isGrounded = humanoid.FloorMaterial ~= Enum.Material.Air

		local isDashing = false
		if _G.StateManagerController then
			isDashing = _G.StateManagerController.GetState("IsDashing")
		end

		local baseWalkSpeed = _character:GetAttribute("BaseWalkSpeed") or 24
		local maxSpeed = 60
		local speedRatio = math.clamp((speed - baseWalkSpeed) / (maxSpeed - baseWalkSpeed), 0, 1)

		local targetSpeedFactor = speedRatio
		if not isGrounded and speed > 5 then
			targetSpeedFactor = _currentSpeedFactor
		end

		_currentSpeedFactor = _currentSpeedFactor + (targetSpeedFactor - _currentSpeedFactor) * (dt * 5)

		local dashFovBoost = isDashing and 15 or 0
		local targetFOV = _baseFOV + ((_maxFOV - _baseFOV) * _currentSpeedFactor) + dashFovBoost
		local fovLerpSpeed = isDashing and 15 or 10
		_camera.FieldOfView = _camera.FieldOfView + (targetFOV - _camera.FieldOfView) * (dt * fovLerpSpeed)

		local recoilOffset = CFrame.new()
		if _G.WeaponController and _G.WeaponController.GetRecoilOffset then
			recoilOffset = _G.WeaponController.GetRecoilOffset(dt)
		end

		local targetAlpha = _isThirdPerson and 1 or 0
		_camTransitionAlpha = _camTransitionAlpha + (targetAlpha - _camTransitionAlpha) * (dt * 10)

		local bobIntensity = math.clamp(speed / baseWalkSpeed, 0, 1.5)
		if isGrounded then
			_bobTime = _bobTime + dt * (10 + (bobIntensity * 4))
		end
		local bobX = isGrounded and (math.sin(_bobTime) * 0.15 * bobIntensity) or 0
		local bobY = isGrounded and (math.abs(math.cos(_bobTime)) * 0.15 * bobIntensity) or 0
		local walkingTilt = isGrounded and (math.sin(_bobTime) * 0.015 * bobIntensity) or 0

		local rightVector = _camera.CFrame.RightVector
		local sidewaysSpeed = flatVelocity:Dot(rightVector)
		local dashTiltTarget = 0
		if isDashing then
			dashTiltTarget = math.clamp(-sidewaysSpeed * 0.0015, -0.12, 0.12)
		end
		_currentTiltZ = _currentTiltZ + ((walkingTilt + dashTiltTarget) - _currentTiltZ) * (dt * 12)

		if _isMouseLocked and not _isMobile then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			humanoid.AutoRotate = false
			local flatLook = Vector3.new(cameraRot.LookVector.X, 0, cameraRot.LookVector.Z)
			if flatLook.Magnitude > 0 then
				hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + flatLook.Unit)
			end
		end

		local pitch = select(1, cameraRot:ToEulerAnglesYXZ())
		local forwardMultiplier = math.clamp(-math.sin(pitch), 0, 1)
		local dynamicOffset = hrp.CFrame.LookVector * (forwardMultiplier * 0.8)
		local baseOffset = hrp.CFrame.LookVector * 0.2
		local finalPos = hrp.Position + _fpsHeight + baseOffset + dynamicOffset

		local fpsCFrame = (CFrame.new(finalPos) * cameraRot)
			* CFrame.new(bobX, bobY, 0)
			* CFrame.Angles(0, 0, _currentTiltZ)
			* recoilOffset

		local tpsPos = hrp.Position + _fpsHeight
		local camYaw = CFrame.Angles(0, select(2, cameraRot:ToEulerAnglesYXZ()), 0)
		local tpsCFrame = CFrame.new(tpsPos) * camYaw * _tpsOffset * recoilOffset

		_camera.CFrame = fpsCFrame:Lerp(tpsCFrame, _camTransitionAlpha)

		if _registeredViewmodel and _registeredViewmodel.PrimaryPart then
			_registeredViewmodel:PivotTo(fpsCFrame)
		end

		_updateVisibility(_character)

		_lodTimer += dt
		if _lodTimer >= _LOD_REPORT_RATE and _camLODRemote then
			_lodTimer = 0

			local activeFolder = workspace:FindFirstChild("ActiveMonsters")
			if activeFolder then
				local visible = {}
				for _, model in ipairs(activeFolder:GetChildren()) do
					local pp = model.PrimaryPart
					if pp and _isInViewport(pp.Position) then
						table.insert(visible, model)
					end
				end
				if #visible > 0 then
					_camLODRemote:FireServer(visible)
				end
			end
		end
	end)
end

return CharacterController