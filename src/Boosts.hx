package mods.training_floor;

/** The buffs a hero can have, by the game's own names for them: what heroes and power-ups give. */
class Boosts {
	/** In the order of the page, each group under its name. */
	public static final GROUPS:Array<Array<String>> = [
		["Heroes", "BERSERK_DB", "BERSERK", "CHEF_BEEFY_BUFF", "CHEF_SPEEDY_BUFF", "CHEF_DEFENSE_BUFF", "ATTACK_CHARM_BUFF", "DEFENSE_CHARM_BUFF", "FURY_CHARM_BUFF",
			"DOT_CHARM_BUFF", "SPEED_BOOSTER_L3"],
		["Power-ups", "CONSUMABLE_ATTACK_BUFF", "CONSUMABLE_ATTACKSPEED_BUFF", "CONSUMABLE_MOVEMENT_BUFF", "CONSUMABLE_DEFENSE_BUFF", "CONSUMABLE_STAR_MUSHROOM_BUFF",
			"CONSUMABLE_SMALL_MUSHROOM_BUFF"]
	];

	/** What gives a buff in the game: its table and its name there. Players know it by that one's name. Null where the buff has a good name itself. */
	public static function giver(constant:String):Array<String> {
		return switch (constant) {
			case "CHEF_BEEFY_BUFF": ["Doobers", "FOOD_BUFF_BEEFY"];
			case "CHEF_SPEEDY_BUFF": ["Doobers", "FOOD_BUFF_SPEED"];
			case "CHEF_DEFENSE_BUFF": ["Doobers", "FOOD_BUFF_DEFENSE"];
			case "ATTACK_CHARM_BUFF": ["WeaponItem", "HERO_ATTACK_CHARM"];
			case "DEFENSE_CHARM_BUFF": ["WeaponItem", "HERO_DEFENSE_CHARM"];
			case "FURY_CHARM_BUFF": ["WeaponItem", "HERO_FURY_CHARM"];
			case "DOT_CHARM_BUFF": ["WeaponItem", "HERO_DOT_CHARM"];
			case "CONSUMABLE_ATTACK_BUFF": ["Stackables", "CONSUMABLE_STAT_ATTACK_POTION"];
			case "CONSUMABLE_ATTACKSPEED_BUFF": ["Stackables", "CONSUMABLE_STAT_ATTACKSPEED_POTION"];
			case "CONSUMABLE_MOVEMENT_BUFF": ["Stackables", "CONSUMABLE_STAT_MOVEMENT_POTION"];
			case "CONSUMABLE_DEFENSE_BUFF": ["Stackables", "CONSUMABLE_STAT_DEFENSE_POTION"];
			case "CONSUMABLE_STAR_MUSHROOM_BUFF": ["Stackables", "CONSUMABLE_STAR_MUSHROOM_POTION"];
			case "CONSUMABLE_SMALL_MUSHROOM_BUFF": ["Stackables", "CONSUMABLE_SMALL_MUSHROOM_POTION"];
			default: null;
		}
	}

	/** As the choices keep them. New ones go to the end, or saved choices would move. */
	public static function kept():Array<String> {
		var all:Array<String> = [];
		for (group in GROUPS)
			for (one in group.slice(1))
				all.push("buff:" + one);
		// It was the last one before it moved to the heroes
		all.remove("buff:SPEED_BOOSTER_L3");
		all.push("buff:SPEED_BOOSTER_L3");
		return all;
	}

	/** What one does, in words, from its row in the game's table. `stacks` of it multiply or add up. */
	public static function tell(row:Dynamic, stacks:Int):String {
		var all:Array<String> = [];
		both(all, row, "ATK", stacks, function(value) return "x" + short(Math.pow(value, stacks)) + " damage");
		both(all, row, "SPD", stacks, function(value) return "x" + short(Math.pow(value, stacks)) + " attack speed");
		both(all, row, "DEF", stacks, function(value) return Math.round(Math.min(Fight.ARMOR, value * stacks) * 100) + "% less damage taken");
		if (Skill.number(row.MOVEMENT, 1) != 1)
			all.push("x" + short(Math.pow(row.MOVEMENT, stacks)) + " running speed");
		if (row.IgnoreResistances == true)
			all.push("every hit counts as on a weak side");
		if (row.BuffImpartedOnHit == "BLEEDING")
			all.push("hits make enemies bleed");
		var text = all.join(", ");
		return text == "" ? "" : text.charAt(0).toUpperCase() + text.substr(1) + ".";
	}

	/** The same for melee, shooting and magic in few words, or each with its name. */
	static function both(all:Array<String>, row:Dynamic, part:String, stacks:Int, words:Float->String):Void {
		var nothing = part == "DEF" ? 0 : 1;
		var values = [for (kind in ["MELEE_", "SHOOT_", "MAGIC_"]) Skill.number(Reflect.field(row, kind + part), nothing)];
		if (values[0] == values[1] && values[1] == values[2]) {
			if (values[0] != nothing)
				all.push(words(values[0]));
			return;
		}
		for (i in 0...3)
			if (values[i] != nothing)
				all.push(words(values[i]) + " with " + ["melee", "shooting", "magic"][i]);
	}

	static function short(value:Float):Float
		return Math.round(value * 100) / 100;
}
