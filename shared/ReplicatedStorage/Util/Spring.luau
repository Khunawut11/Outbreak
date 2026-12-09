local Spring = {}
Spring.__index = Spring

function Spring.new(mass, force, damping, speed)
	local self = setmetatable({}, Spring)
	self.Target = Vector3.zero
	self.Position = Vector3.zero
	self.Velocity = Vector3.zero

	self.Mass = mass or 5
	self.Force = force or 50
	self.Damping = damping or 4
	self.Speed = speed or 4

	return self
end

function Spring:Shove(force)
	self.Velocity = self.Velocity + force
end

function Spring:Update(dt)
	local scaledDeltaTime = dt * self.Speed
	local a = self.Force / self.Mass
	local b = self.Damping / self.Mass
	local c = math.sqrt(a - math.pow(b / 2, 2))
	local d = -b / 2
	local e = math.cos(c * scaledDeltaTime)
	local f = math.sin(c * scaledDeltaTime)

	local force = self.Target - self.Position
	local displacement = (force * e) + ((self.Velocity - (force * d)) / c) * f

	self.Position = self.Position + displacement
	self.Velocity = (displacement * d) - (force * e) - (((self.Velocity - (force * d)) / c) * f)

	return self.Position
end

return Spring