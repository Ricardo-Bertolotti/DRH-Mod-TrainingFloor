package mods.training_floor;

import facade.DBFacade;

/** The buffs on the hero and on the enemies: which ones they get, and what those do to them. */
class Buffs {
	/** Whoever has one of these can neither walk nor attack. */
	static final STOPS = ["STUN", "SHOCK", "DISABLE_CONTROLS", "PARALYZED"];

	var fight:Fight;

	var room:Room;

	var game:DBFacade;

	/** On the hero. Each enemy has its own. */
	var own:Array<Effect> = [];

	/** What the player was already told about an enemy. */
	var told:Array<String> = [];

	public function new(fight:Fight, room:Room, game:DBFacade) {
		this.fight = fight;
		this.room = room;
		this.game = game;
	}

	function on(foe:Foe):Array<Effect>
		return foe == null ? own : foe.effects;

	public function clear():Void {
		for (one in own.copy())
			one.end();
		told = [];
	}

	/** What an attack leaves on the one it hits: an enemy, or the hero for null. `power` is the weapon's, without its modifiers. */
	public function from(row:Dynamic, foe:Foe, power:Float, longer:Float, cause:Blow):Void {
		if (row.TargetBuff1 != null)
			give(row.TargetBuff1, foe, power, longer, cause);
		if (row.TargetBuff2 != null)
			give(row.TargetBuff2, foe, power, longer, cause);
	}

	/** Puts a buff of the game's table on an enemy, or on the hero for null, up to its own number of stacks. */
	public function give(constant:String, foe:Foe, power:Float, longer:Float, cause:Blow):Void {
		var row = fight.tables.byConstant("Buff", constant);
		// The one that only holds the feet has no name for what it does
		if (row == null || foe != null && immune(foe, row.Ability1 == null && row.MOVEMENT == 0 ? "ROOT" : row.Ability1))
			return;
		put(row, foe, power, Skill.number(row.Duration, 1) * longer, cause);
	}

	/** The player's own choice of buffs for the hero, from the start again. */
	public function boost(choices:Choices):Void {
		var old = own.filter(function(one) return one.chosen);
		var seconds = choices.lasting();
		// Those that never end need no new start
		if (seconds < 0 && old.length > 0)
			return;
		for (key in choices.boosts()) {
			var row = choices.buff(key);
			for (i in 0...choices.get(key)) {
				var one = put(row, null, 0, seconds == 0 ? Skill.number(row.Duration, 1) : seconds, null);
				if (one != null)
					one.chosen = true;
			}
		}
		// Last, as in `put`
		for (one in old)
			one.end();
	}

	function put(row:Dynamic, foe:Foe, power:Float, seconds:Float, cause:Blow):Effect {
		var all = on(foe);
		var same = all.filter(function(one) return one.row == row);
		var stops = STOPS.indexOf(row.Ability1) >= 0 || row.Ability2 == "DISABLE_CONTROLS";
		var old:Effect = null;
		if (same.length >= Skill.number(row.MaxStacks, 1)) {
			// The oldest makes room, but not one that the player wants forever
			for (one in same)
				if (old == null && one.ends)
					old = one;
			if (old == null)
				return null;
			if (foe != null || stops)
				old.end();
		}
		var burns = row.BuffType == "DAMAGE_OVER_TIME" && power > 0 ? burning(row, foe, power) : 0;
		var one = new Effect(this, room, game, row, foe, fight.hero, stops, seconds, burns, cause);
		all.push(one);
		// Only now: the game's icons of the hero's buffs would begin one place further right, with the old one's place empty
		if (old != null)
			old.end();
		if (foe != null) {
			if (stops || row.MOVEMENT == 0)
				foe.halt(stops);
			if (burns > 0)
				foe.tell();
		}
		return one;
	}

	/** Each stack of the Dragon Knight's bleeding charm makes the enemy that the hero hits bleed. */
	public function impart(foe:Foe, power:Float, cause:Blow):Void
		for (one in own.copy())
			if (one.row.BuffImpartedOnHit != null)
				give(one.row.BuffImpartedOnHit, foe, power, 1, cause);

	/** The burns and poisons on an enemy and how many of each, for its bar. */
	public function stacks(foe:Foe):String {
		var names:Array<String> = [];
		var many:Array<Int> = [];
		var most:Array<Int> = [];
		for (one in foe.effects) {
			if (one.burns == 0)
				continue;
			var kind:String = one.row.Constant;
			var name = kind.indexOf("FIRE") >= 0 ? "Fire" : kind.indexOf("POISON") >= 0 ? "Poison" : kind == "BLEEDING" ? "Bleeding" : "Shadow";
			var at = names.indexOf(name);
			if (at < 0) {
				names.push(name);
				many.push(1);
				most.push(Std.int(Skill.number(one.row.MaxStacks, 1)));
			} else
				many[at] = many[at] + 1;
		}
		return [for (i in 0...names.length) "   " + names[i] + " " + many[i] + "/" + most[i]].join("");
	}

	/**
	 * What a burn or a poison does each second, for each of its stacks: a part of the weapon's power, twice as much on an enemy
	 * that is weak to it. The hero's attack, the buffs and the defense do not count.
	 */
	function burning(row:Dynamic, foe:Foe, power:Float):Int {
		var times = foe == null ? 1 : has(foe, "WEAK_" + row.Ability1) ? 2 : has(foe, "RESIST_" + row.Ability1) ? 0.5 : 1;
		var kind:String = row.Constant;
		return Math.ceil(Math.fround(power * row.PercentDamage * times * 10000) / 10000 + (kind.indexOf("PYROFIRE") == 0 ? fight.flames() : 0));
	}

	/** Whether its row in the game's table has this word. */
	function has(foe:Foe, ability:String):Bool {
		for (i in 1...6)
			if (Reflect.field(foe.row, "Ability" + i) == ability)
				return true;
		return false;
	}

	/** With a shroom every hit counts as on an enemy's weak side. */
	public function pierces():Bool {
		for (one in own)
			if (one.row.IgnoreResistances == true)
				return true;
		return false;
	}

	/** Whether the game's table keeps this from it. The player is told once, or it would look as if the weapon did nothing. */
	public function immune(foe:Foe, ability:Dynamic):Bool {
		if (ability == null)
			return false;
		if (!has(foe, ability + "_IMMUNE"))
			return false;
		var kind:String = ability;
		var words = foe.row.Name + " is immune to " + Mobs.plain(kind.toLowerCase());
		if (told.indexOf(words) < 0) {
			told.push(words);
			room.say(words);
		}
		return true;
	}

	public function stunned(foe:Foe):Bool {
		for (one in foe.effects)
			if (one.stops)
				return true;
		return false;
	}

	/** It is gone, and what was on it too. */
	public function forget(foe:Foe):Void {
		// First its bar, or that would be written again for each of them
		foe.bare();
		for (one in foe.effects.copy())
			one.end();
	}

	public function burn(effect:Effect):Void
		// The color of its numbers: one that the game does not know stops it, so those without get the one for bleeding
		fight.burn(effect.foe, Std.int(Skill.number(effect.row.BuffColorTypeId, 14)), effect.burns, effect.cause);

	public function ended(effect:Effect):Void {
		on(effect.foe).remove(effect);
		if (effect.foe != null && effect.burns > 0)
			effect.foe.tell();
	}
}
