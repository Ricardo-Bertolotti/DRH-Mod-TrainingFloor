package mods.training_floor;

/** The weapons each hero has the first time, all at the highest level, by the game's numbers. */
class Presets {
	/** In each slot the weapon, its two modifiers, the legendary one, and its damage: 0 for the highest, 1 for the middle. */
	static final WEAPONS:Array<Array<Array<Int>>> = [
		// Berserker: War Scythe and two Heavier Hammers
		[[11003, 70155, 70165, 2, 1], [11502, 70015, 70165, 2, 1], [11502, 70015, 70185, 2, 1]],
		// Ranger: Long Bow, Short Bow and Speed Scroll
		[[16003, 70145, 70235, 3, 0], [16001, 70225, 70215, 3, 0], [24001, 70165, 70185, 3, 0]],
		// Sorcerer: Lightning Book, Thunderstorm Book and Heal Scroll
		[[19501, 70135, 70185, 2, 0], [19503, 70235, 70185, 2, 0], [24003, 70005, 70185, 2, 0]],
		// Battle Chef: Butcher's Knife, Buff Cooking Pot and Food Cooking Pot
		[[15001, 70165, 70155, 2, 0], [15502, 70165, 70185, 2, 0], [15501, 70165, 70185, 2, 0]],
		// Vampire Hunter: Heavy Crossbows, Firebombs and Mines
		[[16503, 70145, 70105, 2, 0], [17503, 70185, 70045, 2, 0], [17502, 70165, 70185, 2, 0]],
		// Ghost Samurai: Light Katana and two Regular Katanas
		[[12501, 70165, 70155, 2, 0], [12502, 70165, 70235, 2, 0], [12502, 70165, 70035, 2, 0]],
		// Pyromancer: two Flame Pulse Runes and a Flame Dive Rune
		[[30103, 70235, 70185, 2, 0], [30103, 70175, 70015, 2, 0], [30102, 70165, 70185, 2, 0]],
		// Dragon Knight: Snare Spear, Strike Spear and Homing Spear
		[[30422, 70145, 70225, 2, 0], [30421, 70165, 70055, 2, 0], [30423, 70185, 70055, 6, 0]]
	];

	static final PARTS = ["type", "first", "second", "legend", "roll"];

	public static function of(hero:Int, slot:Int, part:String):Int
		return WEAPONS[hero][slot][PARTS.indexOf(part)];
}
