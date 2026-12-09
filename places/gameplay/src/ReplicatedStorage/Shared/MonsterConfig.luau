local MonsterConfig = {
	Monsters = {
		["Zombie"] = {
			maxHealth  = 100,
			damage     = 15,
			walkSpeed  = 16,  -- [BALANCE] เพิ่มจาก 14 → ไม่ช้าเกินไป พอไล่ player ได้บ้าง
			attackRate = 1.5,
			expReward  = 10,
			limbHealth = {
				["Left Arm"]  = 20,
				["Right Arm"] = 20,
				["Left Leg"]  = 30,
				["Right Leg"] = 30,
				["Head"]      = 40,
			},
		},
		["Crawler"] = {
			maxHealth  = 60,  -- [BALANCE] ลดจาก 75 → glass cannon ตายไวตามธีม
			damage     = 10,
			walkSpeed  = 22,
			attackRate = 1.2,
			expReward  = 12,  -- [BALANCE] ลดจาก 15 → ฆ่าง่ายกว่า Zombie ควร reward น้อยกว่า
			limbHealth = {
				["Left Arm"]  = 12,
				["Right Arm"] = 12,
				["Left Leg"]  = 20,
				["Right Leg"] = 20,
				["Head"]      = 25,
			},
		},
		["Charger"] = {
			maxHealth  = 400,
			damage     = 10,
			walkSpeed  = 10,  -- [BALANCE] เพิ่มจาก 8 → น่ากลัวขึ้น kite ยากขึ้น
			attackRate = 2.0, -- [BALANCE] ลดจาก 3.0 → โจมตีบ่อยขึ้น
			expReward  = 70,
			limbHealth = {
				["Left Arm"]  = 80,
				["Right Arm"] = 80,
				["Left Leg"]  = 120,
				["Right Leg"] = 120,
				["Head"]      = 150,
			},
		},
		["Trickster"] = {
			maxHealth  = 120,
			damage     = 18,  -- [BALANCE] เพิ่มจาก 12 → กดดันมากขึ้น
			walkSpeed  = 16,
			attackRate = 1.0,
			expReward  = 20,  -- [BALANCE] ลดจาก 30 → HP ใกล้ Zombie ไม่ควร reward สูงกว่ามาก
			limbHealth = {
				["Left Arm"]  = 25,
				["Right Arm"] = 25,
				["Left Leg"]  = 35,
				["Right Leg"] = 35,
				["Head"]      = 45,
			},
		},
	},
}

return MonsterConfig