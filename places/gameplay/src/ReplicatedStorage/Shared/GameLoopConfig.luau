return {
	ScalingInterval  = 15,
	MaxMonsters      = 200,
	SpawnInterval    = 2,
	BaseSpawnPerWave = 2,

	SpawnWeights = {
		Zombie    = { base = 60, min = 15, decayPerLevel  = 2.5 },
		Crawler   = { base = 25, min = 10, decayPerLevel  = 1.0 },
		Charger   = { base =  8, max = 35, growthPerLevel = 1.5 },
		Trickster = { base =  7, max = 40, growthPerLevel = 2.0 },
	},

	StatScale = {
		Zombie = {
			maxHealth  = { base = 100, perLevel =  10,    max = 200 },
			walkSpeed  = { base =  16, perLevel =   0.3,  max =  22 }, -- [BALANCE] base ตรงกับ MonsterConfig
			damage     = { base =  15, perLevel =   1,    max =  20 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 10)
			attackRate = { base = 1.5, perLevel =  -0.04, min = 0.7 }, -- [BALANCE] min เพิ่มจาก 0.6 → ไม่ attack spam เกินไป
		},
		Crawler = {
			maxHealth   = { base =  60, perLevel =   6,    max =  90 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 80)
			walkSpeed   = { base =  22, perLevel =   0.4,  max =  30 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 16)
			damage      = { base =  10, perLevel =   1.5,  max =  20 }, -- [BALANCE] base ตรงกับ MonsterConfig
			attackRate  = { base = 1.2, perLevel =  -0.03, min = 0.5 },
			attackRange = { base =  18, perLevel =   0.5,  max =  20 },
		},
		Charger = {
			maxHealth       = { base = 400, perLevel =  30,    max = 700 }, -- [BALANCE] base/max ตรงกับ MonsterConfig (จาก 200/350)
			walkSpeed       = { base =  10, perLevel =   0.2,  max =  16 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 10 → เท่าเดิม)
			damage          = { base =  20, perLevel =   2,    max =  45 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 20/40)
			attackRate      = { base = 2.0, perLevel =  -0.1,  min = 1.0 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 5.0)
			chargeSpeedMult = { base = 3.0, perLevel =   0.1,  max = 5.5 },
			stunDuration    = { base = 3.0, perLevel =  -0.1,  min = 1.0 },
			chargeRange     = { base =  25, perLevel =   0.5,  max =  40 },
			maxGrabs        = { base =   3, perLevel =   0.2,  max =   6 }, -- [BALANCE] perLevel เพิ่มจาก 0.1 → ถึง max ไวขึ้น (ยังควร floor() ตอนใช้)
		},
		Trickster = {
			maxHealth      = { base = 120, perLevel =  12,    max = 200 }, -- [BALANCE] max เพิ่มจาก 160
			walkSpeed      = { base =  16, perLevel =   0.3,  max =  24 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 14)
			damage         = { base =  18, perLevel =   1,    max =  28 }, -- [BALANCE] base ตรงกับ MonsterConfig (จาก 8/10)
			attackRate     = { base = 2.5, perLevel =  -0.06, min = 1.0 },
			attackRange    = { base =  45, perLevel =   2,    max =  90 },
			idealRange     = { base =  35, perLevel =   1,    max =  55 },
			retreatRange   = { base =  20, perLevel =   0.5,  max =  32 },
			poisonRadius   = { base =   8, perLevel =   0.4,  max =  18 },
			poisonDuration = { base = 6.0, perLevel =   0.3,  max =  10 }, -- [BALANCE] max ลดจาก 15 → 10s ป้องกัน late game OP
		},
	},
}