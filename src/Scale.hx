package mods.training_floor;

import dBGlobals.DBGlobal;
import gameMasterDictionary.GameMaster;
import haxe.io.FPHelper;

/**
 * How strong the game makes its enemies, and what has a weapon of its own. Each rule fits what the players' own recorded
 * dungeons show, to the last point: in Ultimate Rampage only the floor counts, in the other dungeons only how many heroes are there.
 */
class Scale {
	/** The last floor of Ultimate Rampage. */
	public static inline final FLOORS = 55;

	public static inline final HEROES = 4;

	/** Of the enemies on every floor of Ultimate Rampage, and the last level at which helpers and traps still get stronger. */
	public static inline final LEVEL = 100;

	/** All the health of an enemy, from its row in the game's table. */
	public static function health(master:GameMaster, row:Dynamic, rampage:Bool, heroes:Int, floor:Int):Int {
		var part = DBGlobal.HP_BOOST;
		var own = Skill.number(row.HP, 0) + master.stat_bias.values[part];
		var grown = (Skill.number(row.HP_BOOST, 0) + Skill.number(row.LV_HP_BOOST, 0) * Math.pow(LEVEL, 1.5)) * master.stat_BonusMultiplier.values[part];
		var tables = master.mGameMasterJson;
		if (!rampage)
			return Std.int((own + grown) * times(tables, heroes)[0]);
		// The server counts in single precision, which takes one point away on some floors
		var floors = tables.InfiniteDungeons[0];
		return Std.int(own + single(grown * Math.min(floors.HealthMax, single(1 + single(single(floors.HealthGrowth) * floor)))));
	}

	static function single(value:Float):Float
		return FPHelper.i32ToFloat(FPHelper.floatToI32(value));

	/** An enemy's melee, shooting and magic attack, without the floor or the heroes. It grows evenly with the level. */
	public static function attacks(row:Dynamic):Array<Float>
		return grown(row, LEVEL);

	/** The same of a pet, a helper or a trap at the hero's level: theirs grows much faster. The game on this side has the two the other way around. */
	public static function helping(row:Dynamic, level:Int):Array<Float>
		return grown(row, Math.pow(Math.min(LEVEL, level), 1.5));

	static function grown(row:Dynamic, times:Float):Array<Float>
		return [for (kind in ["MELEE_ATK", "SHOOT_ATK", "MAGIC_ATK"]) Skill.number(Reflect.field(row, kind), 0)
			+ Skill.number(Reflect.field(row, "LV_" + kind), 0) * times];

	/** What multiplies the melee (0), shooting (1) or magic (2) attack of an enemy. */
	public static function damage(tables:Dynamic, rampage:Bool, heroes:Int, floor:Int, against:Int):Float
		return rampage ? floorTimes(tables, floor)[1] : times(tables, heroes)[1 + against];

	/** The power of a weapon that is not the player's: a helper's, a booster's or the buster's, at the hero's level. */
	public static function armed(power:Float, level:Int):Float
		return power * (1 + Math.pow(Math.min(LEVEL, level), 1.5) * 0.05);

	static function party(tables:Dynamic, heroes:Int):Dynamic {
		var rows:Array<Dynamic> = tables.PlayerScale;
		for (row in rows)
			if (row.Players == heroes)
				return row;
		return rows[0];
	}

	/** What so many heroes multiply: the enemies' health, and their melee, shooting and magic damage. */
	public static function times(tables:Dynamic, heroes:Int):Array<Float> {
		var row = party(tables, heroes);
		return [for (part in ["HP_BOOST", "MELEE_ATK", "SHOOT_ATK", "MAGIC_ATK"]) Skill.number(Reflect.field(row, part), 1)];
	}

	/** The same in words. */
	public static function partyWords(tables:Dynamic, heroes:Int):String {
		if (heroes < 2)
			return "Nothing is added";
		var row = party(tables, heroes);
		return row.HP_BOOST + " times the health, " + row.MELEE_ATK + " times the melee damage, " + row.SHOOT_ATK + " times the shooting and magic damage";
	}

	/** What a floor of Ultimate Rampage multiplies: the enemies' health and their damage. */
	public static function floorTimes(tables:Dynamic, floor:Int):Array<Float> {
		// Every one of these dungeons uses the same row
		var row = tables.InfiniteDungeons[0];
		return [Math.min(row.HealthMax, 1 + row.HealthGrowth * floor), Math.min(row.DamageMax, 1 + row.DamageGrowth * floor)];
	}
}
