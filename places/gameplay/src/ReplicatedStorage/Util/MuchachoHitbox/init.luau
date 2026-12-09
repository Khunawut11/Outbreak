local rs = game:GetService("RunService")
local hs = game:GetService("HttpService")

local GoodSignal = require(script.GoodSignal)
local DictDiff = require(script.DictDiff)
local Types = require(script.Types)

local muchacho_hitbox = {}
muchacho_hitbox.__index = muchacho_hitbox

local adornment_form = {
	["Proportion"] = {
		[Enum.PartType.Ball] = "Radius",
		[Enum.PartType.Block] = "Size",
	},
	["Shape"] = {
		[Enum.PartType.Ball] = "SphereHandleAdornment",
		[Enum.PartType.Block] = "BoxHandleAdornment",
	},
}

local get_CFrame = {
	["Instance"] = function(point)
		return point.CFrame
	end,
	["CFrame"] = function(point)
		return point
	end,
}

local hitboxes = {}

function muchacho_hitbox.CreateHitbox()
	local self = setmetatable({}, muchacho_hitbox) :: Types.Hitbox
	self.DetectionMode = "Default"
	self.AutoDestroy = true

	self.Visualizer = true
	self.VisualizerColor = Color3.fromRGB(255,0,0)
	self.VisualizerTransparency = .8

	self.VelocityPrediction = false
	self.VelocityPredictionTime = 0.1

	self.OverlapParams = OverlapParams.new()

	self.Size = Vector3.new(0,0,0)
	self.Shape = Enum.PartType.Block
	self.CFrame = CFrame.new(0,0,0)
	self.Offset = CFrame.new(0,0,0)

	self.Key = hs:GenerateGUID(false)

	self.HitList = {}
	self.TouchingParts = {}

	self.Touched = GoodSignal.new()
	self.TouchEnded = GoodSignal.new()

	return self
end

function muchacho_hitbox:FindHitbox(key)
	if hitboxes[key] then
		return hitboxes[key]
	else
		return nil
	end
end

function muchacho_hitbox.Start(self: Types.Hitbox)
	if hitboxes[self.Key] then
		error("A hitbox with this Key has already been started. Change the key if you want to start this hitbox.")
	end

	hitboxes[self.Key] = self

	task.spawn(function()	
		self._Connection = rs.Heartbeat:Connect(function()
			self:_visualize()
			self:_cast()
		end)
	end)
end

function muchacho_hitbox.Stop(self: Types.Hitbox)
	local hitbox = muchacho_hitbox:FindHitbox(self.Key)

	if not hitbox then
		return
	end

	self:_clear()

	if not self.AutoDestroy then return end

	self.Touched:DisconnectAll()
	self.TouchEnded:DisconnectAll()
end

function muchacho_hitbox:Destroy()
	local hitbox: Types.Hitbox = muchacho_hitbox:FindHitbox(self.Key)

	if not hitbox then
		return
	end

	self:_clear()

	self.Touched:DisconnectAll()
	self.TouchEnded:DisconnectAll()
end

function muchacho_hitbox._CastSpatialQuery(self: Types.Hitbox) : {BasePart}?
	if not self.CFrame then return {} end
	if typeof(self.CFrame) == "Instance" and not self.CFrame.Parent then return {} end

	local point_type: CFrame | string = typeof(self.CFrame)
	local func = get_CFrame[point_type]
	if not func then return {} end

	local point_cframe: CFrame = self:_PredictVelocity() or func(self.CFrame)
	if not point_cframe then return {} end

	local parts
	local hitboxCFrame: CFrame = point_cframe * self.Offset

	if self.Shape == Enum.PartType.Block then
		parts = workspace:GetPartBoundsInBox(hitboxCFrame, self.Size, self.OverlapParams)
	elseif self.Shape == Enum.PartType.Ball then
		parts = workspace:GetPartBoundsInRadius(hitboxCFrame.Position, self.Size, self.OverlapParams)
	else
		error("Part type: " .. self.Shape .. " isn't compatible with muchachoHitbox")
	end

	return parts
end

function muchacho_hitbox._cast(self: Types.Hitbox, part: BasePart)
	if not self.CFrame then return end
	if typeof(self.CFrame) == "Instance" and not self.CFrame.Parent then return end

	local mode = self.DetectionMode
	local parts = self:_CastSpatialQuery()
	if not parts then return end

	local hitsData = {}
	local currentTouchingParts = {}

	for _, hit in pairs(parts) do
		local character: Model = hit:FindFirstAncestorOfClass("Model") or hit.Parent
		local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")

		local passes = false
		if mode == "Default" then
			passes = humanoid ~= nil and not self.HitList[humanoid]
		elseif mode == "ConstantDetection" or mode == "HitOnce" then
			passes = humanoid ~= nil
		elseif mode == "HitParts" then
			passes = true
		end

		if passes then
			currentTouchingParts[hit] = hit
			table.insert(hitsData, { hit = hit, humanoid = humanoid })
		end
	end

	self:_FindTouchEnded(currentTouchingParts)

	for _, data in pairs(hitsData) do
		local hit, humanoid = data.hit, data.humanoid

		if mode == "Default" then
			self.HitList[humanoid] = humanoid
			self:_InsertTouchingParts(hit)
			self.Touched:Fire(hit, humanoid)
		elseif mode == "ConstantDetection" then
			self:_InsertTouchingParts(hit)
			self.Touched:Fire(hit, humanoid)
		elseif mode == "HitOnce" then
			self:_InsertTouchingParts(hit)
			self.Touched:Fire(hit, humanoid)
			self.TouchEnded:Fire(hit)
			self:Destroy()
			break
		elseif mode == "HitParts" then
			self:_InsertTouchingParts(hit)
			self.Touched:Fire(hit, nil)
		end
	end
end

function muchacho_hitbox._visualize(self: Types.Hitbox)
	if not self.Visualizer then return end
	if not self.CFrame then return end
	if typeof(self.CFrame) == "Instance" and not self.CFrame.Parent then return end

	local predictedCFrame = self:_PredictVelocity()

	local point_type: string = typeof(self.CFrame)
	local func = get_CFrame[point_type]
	if not func then return end

	local point_cframe: CFrame = predictedCFrame or func(self.CFrame)
	if not point_cframe then return end

	local proportion = adornment_form.Proportion[self.Shape]

	if not self._Box then
		local newBox = Instance.new(adornment_form.Shape[self.Shape])
		newBox.Name = "Visualizer"
		newBox.Adornee = workspace.Terrain
		newBox[proportion] = self.Size
		newBox.CFrame = point_cframe * self.Offset
		newBox.Color3 = self.VisualizerColor
		newBox.Transparency = self.VisualizerTransparency
		newBox.Parent = workspace.Terrain
		self._Box = newBox
	else
		self._Box.CFrame = point_cframe * self.Offset
		self._Box[proportion] = self.Size
		self._Box.Color3 = self.VisualizerColor
		self._Box.Transparency = self.VisualizerTransparency
	end
end

function muchacho_hitbox._PredictVelocity(self: Types.Hitbox): CFrame | nil
	if self.VelocityPrediction then
		local PredictionTime: number = self.VelocityPredictionTime
		local part: BasePart = self.CFrame
		local constant: number = 1/PredictionTime

		if PredictionTime > 0 and typeof(part) == "Instance" and part.Parent then
			local Velocity = part.AssemblyLinearVelocity 
			local PredictedPosition = part.Position + Velocity * PredictionTime
			local PredictedCFrame = CFrame.new(PredictedPosition) * (part.CFrame - part.Position)

			return PredictedCFrame
		end
	end

	return nil
end

function muchacho_hitbox:_clear()
	self.HitList = {}

	if self._Connection then
		self._Connection:Disconnect()
		self._Connection = nil
	end

	if self.Key then
		hitboxes[self.Key] = nil
	end

	if self._Box then
		self._Box:Destroy()
		self._Box = nil
	end
end

function muchacho_hitbox._InsertTouchingParts(self: Types.Hitbox, part)
	if self.TouchingParts[part] then return end

	self.TouchingParts[part] = part
end

function muchacho_hitbox._FindTouchEnded(self: Types.Hitbox, parts: {[BasePart]: boolean}?)
	if not next(self.TouchingParts) then return end

	local mode = self.DetectionMode
	local differences = DictDiff.difference(self.TouchingParts, parts)

	if next(differences) then
		for _, diff in ipairs(differences) do
			self.TouchEnded:Fire(diff)
			self.TouchingParts[diff] = nil
		end
	end
end

return muchacho_hitbox