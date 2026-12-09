local WeaponConfig = {}

WeaponConfig.Weapons = {
	Pistol = {
		weaponId        = "Pistol",
		displayName     = "Combat Pistol",
		toolName        = "Pistol",
		gripOffset      = CFrame.new(),
		damage          = 50,
		pelletCount     = 1,
		burstCount      = 1,
		burstDelay      = 0.08,
		fireRate        = 0.4,
		reloadTime      = 1,
		magazineSize    = 12,
		maxAmmo         = 999,
		range           = 500,
		spread          = 1.5,   -- [BALANCE] เพิ่มจาก 0 → ทำให้ Laser Sight upgrade มีความหมาย
		projectileSpeed = 1500,
		recoilKick      = Vector3.new(1.5, 0.2, 0),
		cameraShake     = 0.5,
		altFireCooldown = 4,     -- [BALANCE] เพิ่มจาก 2 → ป้องกัน slow-mo spam
	},
	DuelWieldPistol = {
		weaponId        = "DuelWieldPistol",
		displayName     = "Duel Wield Pistol",
		toolName        = "Pistol",
		gripOffset      = CFrame.new(),
		damage          = 35,    -- [BALANCE] ลดจาก 50 → มี trade-off จาก Pistol
		pelletCount     = 1,
		burstCount      = 2,
		burstDelay      = 0.08,
		fireRate        = 0.4,
		reloadTime      = 1.6,   -- [BALANCE] เพิ่มจาก 1.0 → reload ช้ากว่าเพราะ 2 กระบอก
		magazineSize    = 24,
		maxAmmo         = 999,
		range           = 500,
		spread          = 3.0,   -- [BALANCE] เพิ่มจาก 1.5 → chaos gun ต้องใช้ Laser Sight ลด
		projectileSpeed = 1500,
		recoilKick      = Vector3.new(2.0, 0.3, 0.1),
		cameraShake     = 0.8,
		altFireCooldown = 5,
	},
	Shotgun = {
		weaponId        = "Shotgun",
		displayName     = "Super Shotgun",
		toolName        = "Shotgun",
		damage          = 18,
		pelletCount     = 8,
		burstCount      = 1,
		burstDelay      = 0.08,
		fireRate        = 0.75,
		reloadTime      = 2.0,   -- [BALANCE] ลดจาก 2.2 → mag ใหญ่ขึ้นแลกกับ reload เร็วขึ้นนิดหน่อย
		magazineSize    = 4,     -- [BALANCE] เพิ่มจาก 2 → ยิงได้ 2 รอบก่อน reload ลด frustration
		maxAmmo         = 32,
		range           = 250,
		spread          = 8,
		projectileSpeed = 1200,
		recoilKick      = Vector3.new(4.5, 0.8, 0.5),
		cameraShake     = 1.5,
	},
	Chaingun = {
		weaponId        = "Chaingun",
		displayName     = "Chaingun",
		toolName        = "Chaingun",
		damage          = 15,    -- [BALANCE] เพิ่มจาก 12 → DPS 187.5 แทน 150 สู้ Pistol ได้
		pelletCount     = 1,
		burstCount      = 1,
		burstDelay      = 0.08,
		fireRate        = 0.08,
		reloadTime      = 3.0,
		magazineSize    = 100,
		maxAmmo         = 300,
		range           = 600,
		spread          = 2.0,   -- [BALANCE] ลดจาก 3.0 → แม่นขึ้นนิดหน่อยให้ใช้งานได้จริง
		projectileSpeed = 2000,
		recoilKick      = Vector3.new(0.8, 0.5, 0.1),
		cameraShake     = 0.8,
	},
	RocketLauncher = {
		weaponId         = "RocketLauncher",
		displayName      = "Rocket Launcher",
		toolName         = "RocketLauncher",
		damage           = 150,  -- [BALANCE] เพิ่มจาก 120 → direct hit ต้องรู้สึกอิ่มใจ
		pelletCount      = 1,
		burstCount       = 1,
		burstDelay       = 0.08,
		fireRate         = 1.2,
		reloadTime       = 2.5,
		magazineSize     = 1,
		maxAmmo          = 20,
		range            = 1000,
		spread           = 0,
		projectileSpeed  = 350,  -- [BALANCE] เพิ่มจาก 200 → รู้สึก snappy กว่า hit ง่ายขึ้น
		isExplosive      = true,
		splashRadius     = 15,
		splashDamage     = 120,  -- [BALANCE] เพิ่มจาก 100
		splashDamageMult = 0.6,
		recoilKick       = Vector3.new(3.0, 0.5, 0),
		cameraShake      = 2.5,
	},
}

WeaponConfig.DefaultLoadout = {
	"Pistol",
}

WeaponConfig.FastCastParams = {
	maxDistance            = 1000,
	gravity                = Vector3.new(0, 0, 0),
	cosmeticBulletTemplate = "CosmeticBullet",
}

return WeaponConfig