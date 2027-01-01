package mods.training_floor;

import facade.DBFacade;
import gameMasterDictionary.GMAttack;

/** The game's enemies to choose from, and the hordes of its own dungeons. From the game's file, as its tables leave out who lives where. */
class Mobs {
	/** A horde has this many of each of its small ones, its middle ones and its big ones. */
	static final CROWD = ["F" => 3, "B" => 2, "M" => 1];

	/**
	 * The rooms of Ultimate Rampage with a kill gate, which opens once all of these are beaten: the place, then the game's
	 * number of each kind and how many. From the game's level files, which a mod cannot read, and the same in recorded runs.
	 * New ones go at the end, as favorites know them by their place here.
	 */
	static final GATES:Array<Array<Dynamic>> = [
		["Arena", 321, 12], ["Arena", 321, 10, 317, 6, 319, 6],
		["Catacombs", 345, 4], ["Catacombs", 335, 12], ["Catacombs", 335, 6, 310, 6], ["Catacombs", 309, 5, 304, 5, 345, 1],
		["Prison", 327, 3, 324, 5, 322, 5], ["Prison", 324, 7, 322, 7, 304, 6], ["Prison", 304, 10, 327, 2],
		["Aztech", 335, 4, 336, 2, 337, 2, 338, 2], ["Aztech", 305, 6, 902, 6, 909, 2], ["Aztech", 909, 14], ["Aztech", 305, 5, 902, 5, 336, 2],
		["Dino", 904, 12], ["Dino", 327, 3, 301, 3],
		["Tribal", 307, 4], ["Tribal", 901, 6, 903, 4, 307, 2], ["Tribal", 901, 14, 903, 5], ["Tribal", 903, 12],
		["Ice Caves", 1205, 3], ["Ice Caves", 1217, 3], ["Ice Caves", 1206, 8, 1201, 4, 1205, 2], ["Ice Caves", 1201, 12, 1217, 2],
		["Ice Caves", 1201, 10, 1208, 8], ["Ice Caves", 1206, 15],
		["Temple", 1211, 3], ["Temple", 1214, 8, 1209, 5],
		["Village", 1204, 10, 1212, 10], ["Village", 1213, 2, 1204, 6, 1210, 2]
	];

	/** Above it come traps, helpers and copies of heroes. */
	static inline final LAST = 1751;

	public static function options(tables:Dynamic):Array<Option> {
		var all:Array<Option> = [];
		var names:Array<String> = [];
		var rows:Array<Dynamic> = tables.Npc;
		for (row in rows) {
			// One is a wall of its own dungeon, not something that walks
			if (row.CharType != "ENEMY" || row.Id > LAST || row.AssetType != "SPRITE_SHEET")
				continue;
			var name:String = row.Name;
			// Some have the same name: the game's own word for them tells them apart
			if (names.indexOf(name) >= 0)
				name = spoken(row.Constant);
			names.push(name);
			all.push(new Option(row.Id, name, about(row), null, null, row.Constant + " " + row.Species + " " + row.ClassType));
		}
		return all;
	}

	public static function pets(tables:Dynamic):Array<Option> {
		var rows:Array<Dynamic> = tables.Npc;
		var all:Array<Option> = [];
		for (row in rows) {
			if (row.CharType != "PET" || row.UsePetUI != true)
				continue;
			var one = new Option(row.Id, row.Name, row.Description, row.IconSwfFilepath, row.IconName);
			var constant:String = row.Constant;
			one.kind = ["WOLF", "DRAGON", "RHINO", "BUNNY"].filter(function(family) return constant.indexOf(family) >= 0)[0];
			all.push(one);
		}
		return all;
	}

	/** "Shooting, stays back. Weak to melee. Resists magic." */
	static function about(row:Dynamic):String {
		var kind:String = row.ClassType;
		var way = switch (row.Aggro_AI_Type) {
			case "KITE_AI": "stays back";
			case "TELEPORT_AI": "teleports";
			default: row.BaseMove >= 300 ? "fast" : "walks";
		}
		var weak = sides(row, -1);
		var strong = sides(row, 1);
		var text = kind.charAt(0) + kind.substr(1).toLowerCase() + ", " + way + ".";
		if (weak.length > 0)
			text += " Weak to " + weak.join(" and ") + ".";
		if (strong.length > 0)
			text += " Resists " + strong.join(" and ") + ".";
		return text;
	}

	/** Everything about one, for its card. */
	public static function tell(game:DBFacade, id:Int, choices:Choices):String {
		var master = game.gameMaster;
		var tables = master.mGameMasterJson;
		var rows:Array<Dynamic> = tables.Npc;
		var row:Dynamic = null;
		for (one in rows)
			if (one.Id == id)
				row = one;
		var text = switch (row.ClassType) {
			case "SHOOTING": "Shoots";
			case "MAGIC": "Casts magic";
			default: "Hits up close";
		}
		text += switch (row.Aggro_AI_Type) {
			case "KITE_AI": " and stays back.";
			case "TELEPORT_AI": " and teleports around.";
			default: row.BaseMove >= 300 ? " and comes at you fast." : " and walks to you.";
		}
		var weak = sides(row, -1);
		var strong = sides(row, 1);
		var immune:Array<String> = [];
		for (i in 1...6) {
			var ability:String = Reflect.field(row, "Ability" + i);
			if (ability == null)
				continue;
			var parts = ability.toLowerCase().split("_");
			if (parts[0] == "weak")
				weak.push(parts[1]);
			else if (parts[0] == "resist")
				strong.push(parts[1]);
			else if (parts[1] == "immune")
				immune.push(plain(parts[0]));
		}
		if (weak.length > 0)
			text += "\nWeak to " + list(weak) + ".";
		if (strong.length > 0)
			text += "\nResists " + list(strong) + ".";
		if (immune.length > 0)
			text += "\nImmune to " + list(immune) + ".";
		var attacks:Array<String> = [];
		for (i in 1...8) {
			var constant:String = Reflect.field(row, "Attack" + i);
			var attack:GMAttack = constant == null ? null : master.attackByConstant.itemFor(constant);
			if (attack != null && attacks.indexOf(attack.Name) < 0)
				attacks.push(attack.Name);
		}
		if (attacks.length > 0)
			text += "\nAttacks with " + list(attacks) + ".";
		// Of an attack that does its plain damage: some do a part of it, others more
		var against = row.ClassType == "SHOOTING" ? 1 : row.ClassType == "MAGIC" ? 2 : 0;
		var hit = Math.ceil(Scale.attacks(row)[against] * choices.fury(against) + 1);
		return text + "\nHealth " + Choices.amount(choices.health(row)) + ". A plain hit does " + Choices.amount(hit) + " before your defense.";
	}

	/** What an enemy can be immune to, by the game's word for it. */
	public static function plain(kind:String):String {
		return switch (kind) {
			case "suffer": "being stopped by a hit";
			case "root": "being held in place";
			case "cripple": "slower attacks";
			case "chill": "cold";
			case "pull": "being pulled";
			case "knockback": "being pushed back";
			default: kind;
		}
	}

	static function list(words:Array<String>):String
		return words.length == 1 ? words[0] : words.slice(0, words.length - 1).join(", ") + " and " + words[words.length - 1];

	/** Against what its defense is below (-1) or above (1) nothing. */
	static function sides(row:Dynamic, sign:Int):Array<String> {
		var parts = ["MELEE_DEF", "SHOOT_DEF", "MAGIC_DEF"];
		var names = ["melee", "shooting", "magic"];
		return [for (i in 0...parts.length) if (Skill.number(Reflect.field(row, parts[i]), 0) * sign > 0) names[i]];
	}

	static function spoken(constant:String):String
		return [for (word in constant.split("_")) word.charAt(0) + word.substr(1).toLowerCase()].join(" ");

	/** One of each place, as in the game's endless dungeons, and the kill gates, with numbers below 0. */
	public static function hordes(tables:Dynamic):Array<Option> {
		var all:Array<Option> = [];
		for (row in places(tables)) {
			var name:String = row.Name;
			all.push(new Option(row.Id, StringTools.replace(name, "Infinite ", ""), crowd(members(tables, row))));
		}
		var names:Map<Int, String> = new Map();
		var rows:Array<Dynamic> = tables.Npc;
		for (row in rows)
			names.set(row.Id, row.Name);
		var which = 0;
		for (i in 0...GATES.length) {
			var place:String = GATES[i][0];
			which = i > 0 && GATES[i - 1][0] == place ? which + 1 : 1;
			all.push(new Option(-1 - i, place + " kill gate " + which, crowd(gate(i, names))));
		}
		return all;
	}

	static function crowd(mobs:Array<Array<Dynamic>>):String
		return [for (mob in mobs) mob[1] + " " + mob[2]].join(", ");

	static function gate(at:Int, names:Map<Int, String>):Array<Array<Dynamic>> {
		var one = GATES[at];
		return [for (i in 0...Std.int(one.length / 2)) [one[1 + 2 * i], one[2 + 2 * i], names.get(one[1 + 2 * i])]];
	}

	/** Who is in a horde: the game's number for it, how many and its name. */
	public static function horde(tables:Dynamic, id:Int):Array<Array<Dynamic>> {
		if (id < 0)
			return gate(-1 - id, new Map());
		for (row in places(tables))
			if (row.Id == id)
				return members(tables, row);
		return [];
	}

	static function places(tables:Dynamic):Array<Dynamic> {
		var rows:Array<Dynamic> = tables.DungeonEnemy;
		return rows.filter(function(row) {
			var constant:String = row.Constant;
			return StringTools.endsWith(constant, "_INFINITE");
		});
	}

	static function members(tables:Dynamic, row:Dynamic):Array<Array<Dynamic>> {
		var all:Array<Array<Dynamic>> = [];
		var rows:Array<Dynamic> = tables.Npc;
		for (npc in rows) {
			var kind:Dynamic = Reflect.field(row, npc.Constant);
			if (kind != null && CROWD.exists(kind))
				all.push([npc.Id, CROWD.get(kind), npc.Name]);
		}
		return all;
	}
}
