package mods.training_floor;

import dBGlobals.DBGlobal;
import distributedObjects.HeroGameObjectOwner;

/** The hero's mana, health and buster: always full when infinite, otherwise used and refilled as the server would. */
class Bars {
	/** As in every recorded dungeon: all the points of a refill at once, without decimals. */
	static inline final REFILL_SECONDS = 5;

	var hero:HeroGameObjectOwner;

	var choices:Choices;

	var room:Room;

	var mana:Float;

	var life:Float;

	var buster:Float;

	public function new(room:Room, choices:Choices, hero:HeroGameObjectOwner) {
		this.room = room;
		this.choices = choices;
		this.hero = hero;
		mana = hero.maxManaPoints;
		// When nothing hurts the hero, half gives something to heal
		life = endless("life") || choices.get("fight") == 1 ? hero.maxHitPoints : hero.maxHitPoints / 2;
		buster = hero.maxBusterPoints;
		add(0, 0, 0);
		if (!endless("mana") || !endless("life"))
			room.later(REFILL_SECONDS, rest);
	}

	function endless(bar:String):Bool
		return choices.get(bar) == 1;

	/** What an attack or a potion takes (below 0) or gives. */
	public function add(toMana:Float, toLife:Float, toBuster:Float):Void {
		mana = endless("mana") ? hero.maxManaPoints : within(mana + toMana, hero.maxManaPoints);
		life = endless("life") ? hero.maxHitPoints : within(life + toLife, hero.maxHitPoints);
		// Down and up again, or the game would not say that it is ready once more
		if (endless("buster") && toBuster < 0)
			hero.dungeonBusterPoints = 0;
		buster = endless("buster") ? hero.maxBusterPoints : within(buster + toBuster, hero.maxBusterPoints);
		if (hero.manaPoints != Std.int(mana))
			hero.manaPoints = Std.int(mana);
		if (hero.hitPoints != Std.int(life))
			hero.hitPoints = Std.int(life);
		if (hero.dungeonBusterPoints != Std.int(buster))
			hero.dungeonBusterPoints = Std.int(buster);
	}

	/** False when no health is left. */
	public function hurt(amount:Float):Bool {
		add(0, -amount, 0);
		return life >= 1;
	}

	function within(value:Float, most:Float):Float
		return Math.max(0, Math.min(most, value));

	function rest():Void {
		if (hero.isDestroyed)
			return;
		add(refill(DBGlobal.MP_REGEN), refill(DBGlobal.HP_REGEN), 0);
		room.later(REFILL_SECONDS, rest);
	}

	/** Points of a skill such as Fury or Spirit Energy give a hair less than the table says: 70 of Spirit Energy give 6 mana and not 7. */
	function refill(stat:Int):Int {
		var kind = hero.gMHero;
		var name:String = DBGlobal.StatNames[stat];
		var exact = [kind.StatUpgrade1, kind.StatUpgrade2, kind.StatUpgrade3, kind.StatUpgrade4].indexOf(name) >= 0;
		var points:Float = hero.stats.values[stat];
		return Std.int(exact ? points : Math.max(kind.BaseValues.values[stat], points - 0.001));
	}
}
