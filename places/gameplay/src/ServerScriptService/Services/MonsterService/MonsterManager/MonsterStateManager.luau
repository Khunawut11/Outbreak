local MonsterStateManager = {}

function MonsterStateManager.SetState(model, stateName, value)
	if not model then return end
	model:SetAttribute(stateName, value)
end

function MonsterStateManager.GetState(model, stateName)
	if not model then return false end
	return model:GetAttribute(stateName) or false
end

function MonsterStateManager.SetStunned(model, value)
	if not model then return end
	MonsterStateManager.SetState(model, "IsStunned", value)
	if value then
		MonsterStateManager.SetState(model, "IsAttacking", false)
	end
end

function MonsterStateManager.SetDead(model, value)
	if not model then return end
	MonsterStateManager.SetState(model, "IsDead", value)
	if value then
		MonsterStateManager.SetState(model, "IsStunned", false)
		MonsterStateManager.SetState(model, "IsAttacking", false)
		MonsterStateManager.SetState(model, "IsCrawling", false)
		MonsterStateManager.SetState(model, "IsCharging", false)
		MonsterStateManager.SetState(model, "IsRecovering", false)
		MonsterStateManager.SetState(model, "IsChasing", false)
		MonsterStateManager.SetState(model, "IsIdle", false)
	end
end

function MonsterStateManager.SetAttacking(model, value)
	if not model then return end
	MonsterStateManager.SetState(model, "IsAttacking", value)
end

function MonsterStateManager.SetCrawling(model, value)
	if not model then return end
	MonsterStateManager.SetState(model, "IsCrawling", value)
end

function MonsterStateManager.SetIdle(model, value)
	MonsterStateManager.SetState(model, "IsIdle", value)
end

function MonsterStateManager.SetChasing(model, value)
	MonsterStateManager.SetState(model, "IsChasing", value)
end

function MonsterStateManager.SetCharging(model, value)
	MonsterStateManager.SetState(model, "IsCharging", value)
	if value then
		MonsterStateManager.SetState(model, "IsChasing", false)
	end
end

function MonsterStateManager.SetRecovering(model, value)
	MonsterStateManager.SetState(model, "IsRecovering", value)
	if value then
		MonsterStateManager.SetState(model, "IsAttacking", false)
	end
end

return MonsterStateManager