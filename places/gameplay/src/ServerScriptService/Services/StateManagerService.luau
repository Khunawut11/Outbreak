local StateManagerService = {}

function StateManagerService.Init()
	_G.StateManagerService = StateManagerService
end

function StateManagerService.SetState(character, stateName, value)
	if not character then return end
	character:SetAttribute(stateName, value)
end

function StateManagerService.GetState(character, stateName)
	if not character then return nil end
	return character:GetAttribute(stateName)
end

-- ==========================================
-- 🔴 ระดับ 1: สูงสุด (ตัดจบทุกอย่าง)
-- ==========================================
function StateManagerService.SetDead(character, value)
	if not character then return end
	character:SetAttribute("IsDead", value)
	if value then
		character:SetAttribute("IsActing", false)
		character:SetAttribute("IsDashing", false)
		character:SetAttribute("IsReloading", false)
		character:SetAttribute("IsInteracting", false)
		character:SetAttribute("IsInvincible", false)
		character:SetAttribute("IsStunned", false)
	end
end

function StateManagerService.SetStunned(character, value)
	if not character then return end
	character:SetAttribute("IsStunned", value)
	if value then
		character:SetAttribute("IsActing", false)
		character:SetAttribute("IsDashing", false)
		character:SetAttribute("IsReloading", false)
		character:SetAttribute("IsInteracting", false)
	end
end

-- ==========================================
-- 🟠 ระดับ 2: ควบคุมตัวละคร (Animation Lock)
-- ==========================================
function StateManagerService.SetActing(character, value)
	if not character then return end
	character:SetAttribute("IsActing", value)
	if value then
		character:SetAttribute("IsDashing", false)
		character:SetAttribute("IsReloading", false) -- เตะปุ๊บ ยกเลิก Reload
		character:SetAttribute("IsInteracting", false)
	end
end

function StateManagerService.SetDashing(character, value)
	if not character then return end
	character:SetAttribute("IsDashing", value)
	if value then
		character:SetAttribute("IsReloading", false) -- พุ่งหลบปุ๊บ ยกเลิก Reload
		character:SetAttribute("IsInteracting", false)
	end
end

-- ==========================================
-- 🟡 ระดับ 3: สถานะรอง และ 🟢 ระดับ 4: บัฟ
-- ==========================================
function StateManagerService.SetReloading(character, value)
	if not character then return end
	character:SetAttribute("IsReloading", value)
end

function StateManagerService.SetInteracting(character, value)
	if not character then return end
	character:SetAttribute("IsInteracting", value)
end

function StateManagerService.SetInvincible(character, value)
	if not character then return end
	character:SetAttribute("IsInvincible", value)
end

return StateManagerService