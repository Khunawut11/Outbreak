local ActionConfig = {}

ActionConfig.Actions = {
	Dash = {
		actionId = "Dash",
		cooldown = 1.2,
		duration = 0.25,
		speed = 60,
	},
	Shove = {
		actionId = "Shove",
		cooldown = 2.0,
		range = 4.5,
		hitboxSize = Vector3.new(4, 5, 4),
		damage = 15,
		knockbackForce = 45,
	}
}

return ActionConfig