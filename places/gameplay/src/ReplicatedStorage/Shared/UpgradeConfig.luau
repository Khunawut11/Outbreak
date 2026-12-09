local UpgradeConfig = {}

UpgradeConfig.EXP_BASE  = 15
UpgradeConfig.EXP_SCALE = 12
UpgradeConfig.EXP_MULT  = 1.15

UpgradeConfig.NewWeapons = {}

UpgradeConfig.PlayerUpgrades = {
	{ id = "Player_Speed_1", name = "Sprint Training I",        desc = "Increases movement speed by 5%.",  rarity = "Common",    weight = 100, isPlayerStat = true, statModifiers = { walkSpeedMult = 1.05 } },
	{ id = "Player_Speed_2", req = "Player_Speed_1", name = "Sprint Training II",       desc = "Increases movement speed by 5%.",  rarity = "Common",    weight = 80,  isPlayerStat = true, statModifiers = { walkSpeedMult = 1.05 } },
	{ id = "Player_Speed_3", req = "Player_Speed_2", name = "Sprint Training III",      desc = "Increases movement speed by 5%.",  rarity = "Rare",      weight = 60,  isPlayerStat = true, statModifiers = { walkSpeedMult = 1.05 } },
	{ id = "Player_Speed_4", req = "Player_Speed_3", name = "Sprint Training IV",       desc = "Increases movement speed by 5%.",  rarity = "Rare",      weight = 40,  isPlayerStat = true, statModifiers = { walkSpeedMult = 1.05 } },
	{ id = "Player_Speed_5", req = "Player_Speed_4", name = "Sprint Training V",        desc = "Increases movement speed by 5%.",  rarity = "Epic",      weight = 20,  isPlayerStat = true, statModifiers = { walkSpeedMult = 1.05 } },
	{ id = "Player_Speed_6", req = "Player_Speed_5", name = "Sprint Training VI (Max)", desc = "Increases movement speed by 10%.", rarity = "Legendary", weight = 10,  isPlayerStat = true, statModifiers = { walkSpeedMult = 1.10 } },

	{ id = "Player_Health_1", name = "Thick Skin I",        desc = "Increases max health by +25.", rarity = "Common",    weight = 100, isPlayerStat = true, statModifiers = { maxHealthAdd = 25 } },
	{ id = "Player_Health_2", req = "Player_Health_1", name = "Thick Skin II",       desc = "Increases max health by +25.", rarity = "Common",    weight = 80,  isPlayerStat = true, statModifiers = { maxHealthAdd = 25 } },
	{ id = "Player_Health_3", req = "Player_Health_2", name = "Thick Skin III",      desc = "Increases max health by +25.", rarity = "Rare",      weight = 60,  isPlayerStat = true, statModifiers = { maxHealthAdd = 25 } },
	{ id = "Player_Health_4", req = "Player_Health_3", name = "Thick Skin IV",       desc = "Increases max health by +25.", rarity = "Rare",      weight = 40,  isPlayerStat = true, statModifiers = { maxHealthAdd = 25 } },
	{ id = "Player_Health_5", req = "Player_Health_4", name = "Thick Skin V",        desc = "Increases max health by +25.", rarity = "Epic",      weight = 20,  isPlayerStat = true, statModifiers = { maxHealthAdd = 25 } },
	{ id = "Player_Health_6", req = "Player_Health_5", name = "Thick Skin VI (Max)", desc = "Increases max health by +50.", rarity = "Legendary", weight = 10,  isPlayerStat = true, statModifiers = { maxHealthAdd = 50 } },
}

UpgradeConfig.WeaponUpgrades = {
	Pistol = {
		{ id = "Pistol_FireRate_1", name = "Pistol: Hair Trigger I",        desc = "Increases fire rate by 15%.\n[EVO Hint: Max out Hair Trigger & Burst Mod to Evolve!]", rarity = "Common",    weight = 100, modifiers = { fireRateMult = 0.85 } },
		{ id = "Pistol_FireRate_2", req = "Pistol_FireRate_1", name = "Pistol: Hair Trigger II",       desc = "Increases fire rate by 15%.\n[EVO Hint: Max out Hair Trigger & Burst Mod to Evolve!]", rarity = "Rare",      weight = 70,  modifiers = { fireRateMult = 0.85 } },
		{ id = "Pistol_FireRate_3", req = "Pistol_FireRate_2", name = "Pistol: Hair Trigger III",      desc = "Increases fire rate by 15%.\n[EVO Hint: Max out Hair Trigger & Burst Mod to Evolve!]", rarity = "Epic",      weight = 40,  modifiers = { fireRateMult = 0.85 } },
		{ id = "Pistol_FireRate_4", req = "Pistol_FireRate_3", name = "Pistol: Hair Trigger IV (Max)", desc = "Increases fire rate by 25%.\n[EVO Core: Needs Max 'Burst Mod' to Evolve!]",            rarity = "Legendary", weight = 15,  modifiers = { fireRateMult = 0.75 } },

		{ id = "Pistol_Burst_1", name = "Pistol: Burst Mod I",        desc = "Fires 1 extra round per burst.\n[EVO Hint: Max out Hair Trigger & Burst Mod to Evolve!]", rarity = "Common",    weight = 100, modifiers = { burstCount = 1 } },
		{ id = "Pistol_Burst_2", req = "Pistol_Burst_1", name = "Pistol: Burst Mod II",       desc = "Fires 1 extra round per burst.\n[EVO Hint: Max out Hair Trigger & Burst Mod to Evolve!]", rarity = "Rare",      weight = 70,  modifiers = { burstCount = 1 } },
		{ id = "Pistol_Burst_3", req = "Pistol_Burst_2", name = "Pistol: Burst Mod III",      desc = "Fires 1 extra round per burst.\n[EVO Hint: Max out Hair Trigger & Burst Mod to Evolve!]", rarity = "Epic",      weight = 40,  modifiers = { burstCount = 1 } },
		{ id = "Pistol_Burst_4", req = "Pistol_Burst_3", name = "Pistol: Burst Mod IV (Max)", desc = "Fires 2 extra rounds per burst.\n[EVO Core: Needs Max 'Hair Trigger' to Evolve!]",        rarity = "Legendary", weight = 15,  modifiers = { burstCount = 2 } },

		{ id = "Pistol_Mag_1", name = "Pistol: Extended Mag I",        desc = "Increases magazine capacity by +4.", rarity = "Common",    weight = 100, modifiers = { magazineSize = 4 } },
		{ id = "Pistol_Mag_2", req = "Pistol_Mag_1", name = "Pistol: Extended Mag II",       desc = "Increases magazine capacity by +4.", rarity = "Rare",      weight = 70,  modifiers = { magazineSize = 4 } },
		{ id = "Pistol_Mag_3", req = "Pistol_Mag_2", name = "Pistol: Extended Mag III",      desc = "Increases magazine capacity by +6.", rarity = "Epic",      weight = 40,  modifiers = { magazineSize = 6 } },
		{ id = "Pistol_Mag_4", req = "Pistol_Mag_3", name = "Pistol: Extended Mag IV (Max)", desc = "Increases magazine capacity by +8.", rarity = "Legendary", weight = 15,  modifiers = { magazineSize = 8 } },

		{ id = "Pistol_Reload_1", name = "Pistol: Sleight of Hand I",        desc = "Decreases reload time by 15%.", rarity = "Common",    weight = 100, modifiers = { reloadTimeMult = 0.85 } },
		{ id = "Pistol_Reload_2", req = "Pistol_Reload_1", name = "Pistol: Sleight of Hand II",       desc = "Decreases reload time by 15%.", rarity = "Rare",      weight = 70,  modifiers = { reloadTimeMult = 0.85 } },
		{ id = "Pistol_Reload_3", req = "Pistol_Reload_2", name = "Pistol: Sleight of Hand III",      desc = "Decreases reload time by 20%.", rarity = "Epic",      weight = 40,  modifiers = { reloadTimeMult = 0.80 } },
		{ id = "Pistol_Reload_4", req = "Pistol_Reload_3", name = "Pistol: Sleight of Hand IV (Max)", desc = "Decreases reload time by 30%.", rarity = "Legendary", weight = 15,  modifiers = { reloadTimeMult = 0.70 } },

		{ id = "Pistol_Accuracy_1", name = "Pistol: Laser Sight I",        desc = "Reduces bullet spread by 20%.", rarity = "Common",    weight = 100, modifiers = { spreadMult = 0.80 } },
		{ id = "Pistol_Accuracy_2", req = "Pistol_Accuracy_1", name = "Pistol: Laser Sight II",       desc = "Reduces bullet spread by 20%.", rarity = "Rare",      weight = 70,  modifiers = { spreadMult = 0.80 } },
		{ id = "Pistol_Accuracy_3", req = "Pistol_Accuracy_2", name = "Pistol: Laser Sight III",      desc = "Reduces bullet spread by 30%.", rarity = "Epic",      weight = 40,  modifiers = { spreadMult = 0.70 } },
		{ id = "Pistol_Accuracy_4", req = "Pistol_Accuracy_3", name = "Pistol: Laser Sight IV (Max)", desc = "100% pinpoint accuracy.",       rarity = "Legendary", weight = 15,  modifiers = { spreadMult = 0.0  } },

		{ id = "Pistol_SlowMo_1", name = "Deagle: The World I",       desc = "Unlocks Alt Fire: Slow Motion for 1 second.",      rarity = "Rare",      weight = 50, modifiers = { slowDuration = 1   } },
		{ id = "Pistol_SlowMo_2", req = "Pistol_SlowMo_1", name = "Deagle: The World II",      desc = "Increases Slow Motion duration by +0.5s.", rarity = "Rare",      weight = 40, modifiers = { slowDuration = 0.5 } },
		{ id = "Pistol_SlowMo_3", req = "Pistol_SlowMo_2", name = "Deagle: The World III",     desc = "Increases Slow Motion duration by +0.5s.", rarity = "Epic",      weight = 30, modifiers = { slowDuration = 0.5 } },
		{ id = "Pistol_SlowMo_4", req = "Pistol_SlowMo_3", name = "Deagle: The World IV",      desc = "Increases Slow Motion duration by +0.5s.", rarity = "Epic",      weight = 20, modifiers = { slowDuration = 0.5 } },
		{ id = "Pistol_SlowMo_5", req = "Pistol_SlowMo_4", name = "Deagle: The World V",       desc = "Increases Slow Motion duration by +1.0s.", rarity = "Legendary", weight = 15, modifiers = { slowDuration = 1   } },
		{ id = "Pistol_SlowMo_6", req = "Pistol_SlowMo_5", name = "Deagle: Chronos VI (Max)",  desc = "Increases Slow Motion duration by +2.0s.", rarity = "Legendary", weight = 5,  modifiers = { slowDuration = 2   } },

		{ id = "Pistol_Homing_1", name = "Pistol: Smart Bullet (Max)", desc = "Bullets lock on and perfectly track the nearest enemy.", rarity = "Legendary", weight = 20, behaviors = { homing = { homingStrength = 10.0, homingRange = 150 } } },

		{ id = "Pistol_Lifesteal_1", name = "Pistol: Vampiric Round I",   desc = "Killing an enemy restores 15% of damage dealt as HP.", rarity = "Rare",      weight = 50, behaviors = { lifesteal = { lifestealPercent = 0.15 } } },
		{ id = "Pistol_Lifesteal_2", req = "Pistol_Lifesteal_1", name = "Pistol: Vampiric Round II",  desc = "Increases lifesteal to 25%.", rarity = "Epic",      weight = 30, behaviors = { lifesteal = { lifestealPercent = 0.25 } } },
		{ id = "Pistol_Lifesteal_3", req = "Pistol_Lifesteal_2", name = "Pistol: Vampiric Round III (Max)", desc = "Increases lifesteal to 40%.", rarity = "Legendary", weight = 15, behaviors = { lifesteal = { lifestealPercent = 0.40 } } },

		{ id = "Pistol_Greed_1", name = "Pistol: Scavenger I",   desc = "Killing an enemy restores reserve ammo equal to 50% of damage dealt.", rarity = "Rare",      weight = 50, behaviors = { greed = { greedPercent = 0.50 } } },
		{ id = "Pistol_Greed_2", req = "Pistol_Greed_1", name = "Pistol: Scavenger II",  desc = "Increases ammo restore to 75% of damage.", rarity = "Epic",      weight = 30, behaviors = { greed = { greedPercent = 0.75 } } },
		{ id = "Pistol_Greed_3", req = "Pistol_Greed_2", name = "Pistol: Scavenger III (Max)", desc = "Increases ammo restore to 100% of damage.", rarity = "Legendary", weight = 15, behaviors = { greed = { greedPercent = 1.00 } } },

		{ id = "Pistol_Chain_1", name = "Pistol: Chain Shot I",   desc = "Killing an enemy chains 50% damage to the nearest enemy within 20 studs.", rarity = "Rare",      weight = 50, behaviors = { chainLightning = { chainDamagePercent = 0.50, chainRange = 20, chainCount = 1 } } },
		{ id = "Pistol_Chain_2", req = "Pistol_Chain_1", name = "Pistol: Chain Shot II",  desc = "Chain damage increases to 75%. Chains up to 2 enemies.", rarity = "Epic",      weight = 30, behaviors = { chainLightning = { chainDamagePercent = 0.75, chainRange = 25, chainCount = 2 } } },
		{ id = "Pistol_Chain_3", req = "Pistol_Chain_2", name = "Pistol: Chain Shot III (Max)", desc = "Chain damage increases to 100%. Chains up to 3 enemies.", rarity = "Legendary", weight = 15, behaviors = { chainLightning = { chainDamagePercent = 1.00, chainRange = 30, chainCount = 3 } } },

		{
			id             = "Pistol_Evolution_DualWield",
			req            = { "Pistol_FireRate_4", "Pistol_Burst_4" },
			name           = "EVOLUTION: Dual Wield Pistols",
			desc           = "Akimbo time! (Replaces current weapon). Unleash absolute madness with two guns.",
			rarity         = "Mythic",
			weight         = 50,
			isEvolution    = true,
			targetWeaponId = "Pistol",
			weaponId       = "DuelWieldPistol",
		},
	},

	DuelWieldPistol = {
		{ id = "DuelWieldPistol_FireRate_1", name = "Akimbo: Hair Trigger I",         desc = "Increases fire rate by 15%.",              rarity = "Common",    weight = 100, modifiers = { fireRateMult = 0.85 } },
		{ id = "DuelWieldPistol_FireRate_2", req = "DuelWieldPistol_FireRate_1", name = "Akimbo: Hair Trigger II",        desc = "Increases fire rate by 15%.",              rarity = "Rare",      weight = 70,  modifiers = { fireRateMult = 0.85 } },
		{ id = "DuelWieldPistol_FireRate_3", req = "DuelWieldPistol_FireRate_2", name = "Akimbo: Hair Trigger III",       desc = "Increases fire rate by 15%.",              rarity = "Epic",      weight = 40,  modifiers = { fireRateMult = 0.85 } },
		{ id = "DuelWieldPistol_FireRate_4", req = "DuelWieldPistol_FireRate_3", name = "Akimbo: Hair Trigger IV (Max)", desc = "Increases fire rate by 25%.",              rarity = "Legendary", weight = 15,  modifiers = { fireRateMult = 0.75 } },

		{ id = "DuelWieldPistol_Burst_1", name = "Akimbo: Burst Mod I",         desc = "Fires 1 extra round per burst.",  rarity = "Common",    weight = 100, modifiers = { burstCount = 1 } },
		{ id = "DuelWieldPistol_Burst_2", req = "DuelWieldPistol_Burst_1", name = "Akimbo: Burst Mod II",        desc = "Fires 1 extra round per burst.",  rarity = "Rare",      weight = 70,  modifiers = { burstCount = 1 } },
		{ id = "DuelWieldPistol_Burst_3", req = "DuelWieldPistol_Burst_2", name = "Akimbo: Burst Mod III",       desc = "Fires 1 extra round per burst.",  rarity = "Epic",      weight = 40,  modifiers = { burstCount = 1 } },
		{ id = "DuelWieldPistol_Burst_4", req = "DuelWieldPistol_Burst_3", name = "Akimbo: Burst Mod IV (Max)", desc = "Fires 2 extra rounds per burst.", rarity = "Legendary", weight = 15,  modifiers = { burstCount = 2 } },

		{ id = "DuelWieldPistol_Mag_1", name = "Akimbo: Extended Mag I",         desc = "Increases magazine capacity by +6.",  rarity = "Common",    weight = 100, modifiers = { magazineSize = 6  } },
		{ id = "DuelWieldPistol_Mag_2", req = "DuelWieldPistol_Mag_1", name = "Akimbo: Extended Mag II",        desc = "Increases magazine capacity by +6.",  rarity = "Rare",      weight = 70,  modifiers = { magazineSize = 6  } },
		{ id = "DuelWieldPistol_Mag_3", req = "DuelWieldPistol_Mag_2", name = "Akimbo: Extended Mag III",       desc = "Increases magazine capacity by +8.",  rarity = "Epic",      weight = 40,  modifiers = { magazineSize = 8  } },
		{ id = "DuelWieldPistol_Mag_4", req = "DuelWieldPistol_Mag_3", name = "Akimbo: Extended Mag IV (Max)", desc = "Increases magazine capacity by +12.", rarity = "Legendary", weight = 15,  modifiers = { magazineSize = 12 } },

		{ id = "DuelWieldPistol_Reload_1", name = "Akimbo: Sleight of Hand I",         desc = "Decreases reload time by 15%.", rarity = "Common",    weight = 100, modifiers = { reloadTimeMult = 0.85 } },
		{ id = "DuelWieldPistol_Reload_2", req = "DuelWieldPistol_Reload_1", name = "Akimbo: Sleight of Hand II",        desc = "Decreases reload time by 15%.", rarity = "Rare",      weight = 70,  modifiers = { reloadTimeMult = 0.85 } },
		{ id = "DuelWieldPistol_Reload_3", req = "DuelWieldPistol_Reload_2", name = "Akimbo: Sleight of Hand III",       desc = "Decreases reload time by 20%.", rarity = "Epic",      weight = 40,  modifiers = { reloadTimeMult = 0.80 } },
		{ id = "DuelWieldPistol_Reload_4", req = "DuelWieldPistol_Reload_3", name = "Akimbo: Sleight of Hand IV (Max)", desc = "Decreases reload time by 30%.", rarity = "Legendary", weight = 15,  modifiers = { reloadTimeMult = 0.70 } },

		{ id = "DuelWieldPistol_Accuracy_1", name = "Akimbo: Laser Sight I",         desc = "Reduces bullet spread by 20%.", rarity = "Common",    weight = 100, modifiers = { spreadMult = 0.80 } },
		{ id = "DuelWieldPistol_Accuracy_2", req = "DuelWieldPistol_Accuracy_1", name = "Akimbo: Laser Sight II",        desc = "Reduces bullet spread by 20%.", rarity = "Rare",      weight = 70,  modifiers = { spreadMult = 0.80 } },
		{ id = "DuelWieldPistol_Accuracy_3", req = "DuelWieldPistol_Accuracy_2", name = "Akimbo: Laser Sight III",       desc = "Reduces bullet spread by 30%.", rarity = "Epic",      weight = 40,  modifiers = { spreadMult = 0.70 } },
		{ id = "DuelWieldPistol_Accuracy_4", req = "DuelWieldPistol_Accuracy_3", name = "Akimbo: Laser Sight IV (Max)", desc = "100% pinpoint accuracy.",       rarity = "Legendary", weight = 15,  modifiers = { spreadMult = 0.0  } },

		{ id = "DuelWieldPistol_Overdrive_1", name = "Gunslinger: Death Blossom I",       desc = "Unlocks Alt Fire: Death Blossom.",    rarity = "Epic",      weight = 40, modifiers = { overdriveLevel = 1 } },
		{ id = "DuelWieldPistol_Overdrive_2", req = "DuelWieldPistol_Overdrive_1", name = "Gunslinger: Death Blossom II",      desc = "Increases skill intensity +1.",  rarity = "Epic",      weight = 30, modifiers = { overdriveLevel = 1 } },
		{ id = "DuelWieldPistol_Overdrive_3", req = "DuelWieldPistol_Overdrive_2", name = "Gunslinger: Death Blossom III",     desc = "Increases skill intensity +1.",  rarity = "Epic",      weight = 20, modifiers = { overdriveLevel = 1 } },
		{ id = "DuelWieldPistol_Overdrive_4", req = "DuelWieldPistol_Overdrive_3", name = "Gunslinger: Death Blossom IV",      desc = "Increases skill intensity +1.",  rarity = "Legendary", weight = 15, modifiers = { overdriveLevel = 1 } },
		{ id = "DuelWieldPistol_Overdrive_5", req = "DuelWieldPistol_Overdrive_4", name = "Gunslinger: Death Blossom V",       desc = "Increases skill intensity +1.",  rarity = "Legendary", weight = 10, modifiers = { overdriveLevel = 1 } },
		{ id = "DuelWieldPistol_Overdrive_6", req = "DuelWieldPistol_Overdrive_5", name = "Gunslinger: Hellfire VI (Max)",     desc = "Maximizes skill to absolute hellfire.", rarity = "Legendary", weight = 5, modifiers = { overdriveLevel = 2 } },

		{ id = "DuelWieldPistol_Homing_1", name = "Akimbo: Smart Bullet (Max)", desc = "Bullets lock on and perfectly track the nearest enemy.", rarity = "Legendary", weight = 20, behaviors = { homing = { homingStrength = 10.0, homingRange = 150 } } },

		{ id = "DuelWieldPistol_Lifesteal_1", name = "Akimbo: Vampiric Round I",   desc = "Killing an enemy restores 15% of damage dealt as HP.", rarity = "Rare",      weight = 50, behaviors = { lifesteal = { lifestealPercent = 0.15 } } },
		{ id = "DuelWieldPistol_Lifesteal_2", req = "DuelWieldPistol_Lifesteal_1", name = "Akimbo: Vampiric Round II",  desc = "Increases lifesteal to 25%.", rarity = "Epic",      weight = 30, behaviors = { lifesteal = { lifestealPercent = 0.25 } } },
		{ id = "DuelWieldPistol_Lifesteal_3", req = "DuelWieldPistol_Lifesteal_2", name = "Akimbo: Vampiric Round III (Max)", desc = "Increases lifesteal to 40%.", rarity = "Legendary", weight = 15, behaviors = { lifesteal = { lifestealPercent = 0.40 } } },

		{ id = "DuelWieldPistol_Greed_1", name = "Akimbo: Scavenger I",   desc = "Killing an enemy restores reserve ammo equal to 50% of damage dealt.", rarity = "Rare",      weight = 50, behaviors = { greed = { greedPercent = 0.50 } } },
		{ id = "DuelWieldPistol_Greed_2", req = "DuelWieldPistol_Greed_1", name = "Akimbo: Scavenger II",  desc = "Increases ammo restore to 75% of damage.", rarity = "Epic",      weight = 30, behaviors = { greed = { greedPercent = 0.75 } } },
		{ id = "DuelWieldPistol_Greed_3", req = "DuelWieldPistol_Greed_2", name = "Akimbo: Scavenger III (Max)", desc = "Increases ammo restore to 100% of damage.", rarity = "Legendary", weight = 15, behaviors = { greed = { greedPercent = 1.00 } } },

		{ id = "DuelWieldPistol_Chain_1", name = "Akimbo: Chain Shot I",   desc = "Killing an enemy chains 50% damage to the nearest enemy within 20 studs.", rarity = "Rare",      weight = 50, behaviors = { chainLightning = { chainDamagePercent = 0.50, chainRange = 20, chainCount = 1 } } },
		{ id = "DuelWieldPistol_Chain_2", req = "DuelWieldPistol_Chain_1", name = "Akimbo: Chain Shot II",  desc = "Chain damage increases to 75%. Chains up to 2 enemies.", rarity = "Epic",      weight = 30, behaviors = { chainLightning = { chainDamagePercent = 0.75, chainRange = 25, chainCount = 2 } } },
		{ id = "DuelWieldPistol_Chain_3", req = "DuelWieldPistol_Chain_2", name = "Akimbo: Chain Shot III (Max)", desc = "Chain damage increases to 100%. Chains up to 3 enemies.", rarity = "Legendary", weight = 15, behaviors = { chainLightning = { chainDamagePercent = 1.00, chainRange = 30, chainCount = 3 } } },
	},
}

return UpgradeConfig