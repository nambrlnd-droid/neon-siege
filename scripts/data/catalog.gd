extends RefCounted
class_name GameCatalog

const TOWERS := {
	"PULSE": {"cost": 100, "damage": 16.0, "rate": 0.62, "range": 150.0, "color": "#32e6ff", "projectile_speed": 520.0, "description": "Balanced rapid fire"},
	"CRYO": {"cost": 145, "damage": 8.0, "rate": 0.78, "range": 145.0, "color": "#9beaff", "projectile_speed": 430.0, "slow": 1.8, "description": "Slows targets"},
	"PLASMA": {"cost": 185, "damage": 42.0, "rate": 1.35, "range": 175.0, "color": "#bd83ff", "projectile_speed": 350.0, "splash": 34.0, "description": "Heavy splash damage"},
	"RAIL": {"cost": 230, "damage": 88.0, "rate": 1.9, "range": 245.0, "color": "#ffcf70", "projectile_speed": 900.0, "pierce": 2, "description": "Long-range armor piercer"},
	"TESLA": {"cost": 210, "damage": 25.0, "rate": 1.1, "range": 155.0, "color": "#70a5ff", "projectile_speed": 720.0, "chain": 2, "description": "Chains between enemies"},
	"ARTILLERY": {"cost": 250, "damage": 72.0, "rate": 2.3, "range": 255.0, "color": "#ff8c69", "projectile_speed": 260.0, "splash": 62.0, "description": "Area bombardment"},
	"SINGULARITY": {"cost": 285, "damage": 18.0, "rate": 2.6, "range": 165.0, "color": "#e17bff", "projectile_speed": 240.0, "slow": 2.0, "splash": 72.0, "description": "Gravity field and slow"},
	"DRONE": {"cost": 265, "damage": 12.0, "rate": 0.32, "range": 205.0, "color": "#8bffbf", "projectile_speed": 620.0, "description": "Rapid autonomous fire"}
}

const ENEMIES := {
	"RUNNER": {"hp": 42.0, "speed": 104.0, "reward": 14, "damage": 7.0, "radius": 9.0, "color": "#ff875f", "armor": 0.0},
	"CRAWLER": {"hp": 78.0, "speed": 67.0, "reward": 18, "damage": 9.0, "radius": 12.0, "color": "#ff5f86", "armor": 0.0},
	"BRUTE": {"hp": 260.0, "speed": 39.0, "reward": 34, "damage": 19.0, "radius": 17.0, "color": "#d66bff", "armor": 0.22},
	"PHANTOM": {"hp": 105.0, "speed": 76.0, "reward": 27, "damage": 12.0, "radius": 11.0, "color": "#9e8cff", "armor": 0.0, "stealth": true},
	"WRAITH": {"hp": 125.0, "speed": 88.0, "reward": 29, "damage": 13.0, "radius": 12.0, "color": "#69dfff", "armor": 0.0, "flying": true},
	"LEECH": {"hp": 150.0, "speed": 58.0, "reward": 32, "damage": 22.0, "radius": 13.0, "color": "#a6ff78", "armor": 0.05},
	"SPLITTER": {"hp": 170.0, "speed": 54.0, "reward": 25, "damage": 12.0, "radius": 14.0, "color": "#ffb45f", "armor": 0.0, "split": true},
	"SHIELDBEARER": {"hp": 210.0, "speed": 46.0, "reward": 36, "damage": 14.0, "radius": 15.0, "color": "#69aaff", "armor": 0.12, "shield": true}
}

const BOSSES := {
	"HARVESTER": {"hp": 1850.0, "speed": 33.0, "reward": 260, "damage": 28.0, "radius": 29.0, "color": "#ff5c83", "phases": 3},
	"IRON_DEVOURER": {"hp": 2950.0, "speed": 25.0, "reward": 390, "damage": 38.0, "radius": 34.0, "color": "#ff9b55", "phases": 3},
	"NULL_EMPRESS": {"hp": 3600.0, "speed": 37.0, "reward": 520, "damage": 34.0, "radius": 31.0, "color": "#c18aff", "phases": 3},
	"FROST_COLOSSUS": {"hp": 4700.0, "speed": 22.0, "reward": 650, "damage": 45.0, "radius": 38.0, "color": "#7be8ff", "phases": 3},
	"VOID_TITAN": {"hp": 6800.0, "speed": 28.0, "reward": 1000, "damage": 58.0, "radius": 44.0, "color": "#ff496f", "phases": 3}
}

const BOSS_NAMES := ["HARVESTER", "IRON_DEVOURER", "NULL_EMPRESS", "FROST_COLOSSUS", "VOID_TITAN"]
