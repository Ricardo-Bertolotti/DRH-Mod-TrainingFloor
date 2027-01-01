package mods.training_floor;

/** What one attack did, or several together: all those of a weapon, or all with the same name. */
class Sum {
	/** The game's colors for the numbers of a burn. */
	static inline final POISON = 11;

	static inline final FIRE = 12;

	public var name:String;

	/** What it was made with. */
	public var build:Build;

	/** Melee, Range, Magic, or Power for a hit with only the weapon's power. More than one when its hits are of different types. */
	public var kinds:Array<String> = [];

	public var attacks = 0;

	/** All that it shoots: one for a swing. */
	public var shots = 0;

	public var hits = 0;

	public var criticals = 0;

	public var best = 0;

	public var damage = 0.0;

	/** What it left on the enemies did later. */
	public var fire = 0.0;

	public var poison = 0.0;

	/** Bleeding, shadow and the rest. */
	public var other = 0.0;

	/** How long it took with charges, and until the same could start again. Never how long the player waits. */
	public var seconds = 0.0;

	/** The farthest an enemy was when a shot hit it, and how far the shots can fly. In the game's own measure, 0 for none. */
	public var range = 0.0;

	public var reach = 0.0;

	/** The farthest it moved the hero. */
	public var dash = 0.0;

	public function new(name:String) {
		this.name = name;
	}

	public function total():Float
		return damage + fire + poison + other;

	/** Damage for each of those seconds, 0 when that is not known. */
	public function speed():Float
		return seconds <= 0 ? 0 : total() / seconds;

	/** Shots or swings in each of those seconds. */
	public function rate():Float
		return seconds <= 0 ? 0 : shots / seconds;

	public function add(one:Blow):Void {
		attacks++;
		shots += one.shots;
		seconds += one.seconds;
		reach = Math.max(reach, one.reach);
		typed(one.kinds[0]);
	}

	function typed(kind:String):Void
		if (kinds.indexOf(kind) < 0)
			kinds.push(kind);

	public function land(kind:String, amount:Int, critical:Bool):Void {
		typed(kind);
		hits++;
		if (critical)
			criticals++;
		damage += amount;
		if (amount > best)
			best = amount;
	}

	public function burn(color:Int, amount:Int):Void {
		if (color == FIRE)
			fire += amount;
		else if (color == POISON)
			poison += amount;
		else
			other += amount;
	}
}
