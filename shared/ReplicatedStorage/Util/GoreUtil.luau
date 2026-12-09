local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local PartCache = require(ReplicatedStorage.Util.PartCache)

local GoreUtil = {}

local _bloodPoolCache = nil
local _goreChunkCache = nil
local _rng = Random.new()
local _tweenInfo = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
local _chunkFadeTween = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local LIMB_BASE_SIZE = {
	["Left Leg"] = Vector3.new(0.4, 0.8, 0.4),
	["Right Leg"] = Vector3.new(0.4, 0.8, 0.4),
	["Left Arm"] = Vector3.new(0.3, 0.7, 0.3),
	["Right Arm"] = Vector3.new(0.3, 0.7, 0.3),
	["Head"] = Vector3.new(0.6, 0.6, 0.6),
}

function GoreUtil.Init()
	local poolFolder = workspace:FindFirstChild("BloodPoolsFolder")
	if not poolFolder then
		poolFolder = Instance.new("Folder")
		poolFolder.Name = "BloodPoolsFolder"
		poolFolder.Parent = workspace
	end

	local poolTemplate = Instance.new("Part")
	poolTemplate.Shape = Enum.PartType.Block
	poolTemplate.Size = Vector3.new(1, 0.02, 1)
	poolTemplate.Color = Color3.fromRGB(90, 0, 0)
	poolTemplate.Material = Enum.Material.SmoothPlastic
	poolTemplate.Anchored = true
	poolTemplate.CanCollide = false
	poolTemplate.CanQuery = false
	poolTemplate.Massless = true
	poolTemplate.CastShadow = false

	local poolMesh = Instance.new("CylinderMesh")
	poolMesh.Parent = poolTemplate

	_bloodPoolCache = PartCache.new(poolTemplate, 150, poolFolder)

	local chunkFolder = workspace:FindFirstChild("GoreChunksFolder")
	if not chunkFolder then
		chunkFolder = Instance.new("Folder")
		chunkFolder.Name = "GoreChunksFolder"
		chunkFolder.Parent = workspace
	end

	local chunkTemplate = Instance.new("Part")
	chunkTemplate.Shape = Enum.PartType.Block
	chunkTemplate.Size = Vector3.new(0.4, 0.4, 0.4)
	chunkTemplate.Color = Color3.fromRGB(130, 20, 20)
	chunkTemplate.Material = Enum.Material.Foil
	chunkTemplate.Anchored = false
	chunkTemplate.CanCollide = true
	chunkTemplate.CanQuery = false
	chunkTemplate.Massless = true
	chunkTemplate.CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 1, 1)

	local chunkTrail = Instance.new("Trail")
	chunkTrail.Color = ColorSequence.new(Color3.fromRGB(150, 0, 0))
	chunkTrail.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
	chunkTrail.Lifetime = 0.3
	chunkTrail.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0)})

	local a1 = Instance.new("Attachment", chunkTemplate)
	a1.Position = Vector3.new(0, 0.2, 0)
	local a2 = Instance.new("Attachment", chunkTemplate)
	a2.Position = Vector3.new(0, -0.2, 0)
	chunkTrail.Attachment0 = a1
	chunkTrail.Attachment1 = a2
	chunkTrail.Parent = chunkTemplate

	_goreChunkCache = PartCache.new(chunkTemplate, 100, chunkFolder)
end

function GoreUtil.SpawnBloodPool(origin, ignoreModel)
	if not _bloodPoolCache then return end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	local ignoreList = {}
	if ignoreModel then table.insert(ignoreList, ignoreModel) end

	local cosmeticFolder = workspace:FindFirstChild("CosmeticBulletsFolder")
	if cosmeticFolder then table.insert(ignoreList, cosmeticFolder) end

	local activeMonstersFolder = workspace:FindFirstChild("ActiveMonsters")
	if activeMonstersFolder then table.insert(ignoreList, activeMonstersFolder) end
	local chunksFolder = workspace:FindFirstChild("GoreChunksFolder")
	if chunksFolder then table.insert(ignoreList, chunksFolder) end

	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(ignoreList, p.Character) end
	end

	rayParams.FilterDescendantsInstances = ignoreList

	local hit = workspace:Raycast(origin, Vector3.new(0, -50, 0), rayParams)

	if hit then
		local pool = _bloodPoolCache:GetPart()
		local dropSize = _rng:NextNumber(0.6, 1.8)
		local randomYaw = _rng:NextNumber(0, math.pi * 2)

		local mesh = pool:FindFirstChildOfClass("CylinderMesh")
		if mesh then
			mesh.Scale = Vector3.new(dropSize, 1, dropSize)
		end

		local up = hit.Normal
		local right = Vector3.new(0, 1, 0):Cross(up)
		if right.Magnitude < 0.001 then
			right = Vector3.new(1, 0, 0)
		end
		local fwd = up:Cross(right).Unit

		pool.CFrame = CFrame.fromMatrix(hit.Position + (up * 0.02), right, up, fwd) * CFrame.Angles(0, randomYaw, 0)

		task.delay(3, function()
			if not (pool and mesh and pool.Parent) then return end
			local tween = TweenService:Create(mesh, _tweenInfo, {Scale = Vector3.new(0, 1, 0)})
			local connection
			connection = tween.Completed:Connect(function()
				connection:Disconnect()
				if mesh and mesh.Parent then mesh.Scale = Vector3.new(1, 1, 1) end
				if pool and pool.Parent then _bloodPoolCache:ReturnPart(pool) end
			end)
			tween:Play()
		end)
	end
end

function GoreUtil.SpawnGoreChunks(origin, count, limbName)
	if not _goreChunkCache then return end

	local baseSize = LIMB_BASE_SIZE[limbName] or Vector3.new(0.4, 0.4, 0.4)

	for i = 1, count do
		local chunk = _goreChunkCache:GetPart()

		chunk.Anchored = false

		-- color variation เล็กน้อย
		local r = _rng:NextInteger(100, 150)
		local g = _rng:NextInteger(0, 25)
		chunk.Color = Color3.fromRGB(r, g, g)

		local randomOffset = Vector3.new(_rng:NextNumber(-0.5, 0.5), _rng:NextNumber(0, 1), _rng:NextNumber(-0.5, 0.5))
		chunk.CFrame = CFrame.new(origin + randomOffset)

		local scaleMult = _rng:NextNumber(0.6, 1.1)
		local finalSize = baseSize * scaleMult
		chunk.Size = finalSize

		chunk.AssemblyLinearVelocity = Vector3.new(_rng:NextNumber(-20, 20), _rng:NextNumber(20, 40), _rng:NextNumber(-20, 20))
		chunk.AssemblyAngularVelocity = Vector3.new(_rng:NextNumber(-30, 30), _rng:NextNumber(-30, 30), _rng:NextNumber(-30, 30))

		-- หา attachment ทั้งสองอันอย่าง safe
		local trail = chunk:FindFirstChildOfClass("Trail")
		if trail then
			local attachments = {}
			for _, c in ipairs(chunk:GetChildren()) do
				if c:IsA("Attachment") then table.insert(attachments, c) end
			end
			if attachments[1] then attachments[1].Position = Vector3.new(0, finalSize.Y / 2, 0) end
			if attachments[2] then attachments[2].Position = Vector3.new(0, -finalSize.Y / 2, 0) end
			trail.Enabled = true
		end

		task.delay(2.5, function()
			if not (chunk and chunk.Parent) then return end
			if trail then trail.Enabled = false end
			chunk.Anchored = true
			-- fade size → 0 แล้วค่อย return
			local tween = TweenService:Create(chunk, _chunkFadeTween, {
				Size = Vector3.new(0.01, 0.01, 0.01),
				Transparency = 1,
			})
			local conn
			conn = tween.Completed:Connect(function()
				conn:Disconnect()
				if chunk and chunk.Parent then
					chunk.Size = baseSize
					chunk.Transparency = 0
					_goreChunkCache:ReturnPart(chunk)
				end
			end)
			tween:Play()
		end)
	end
end

return GoreUtil