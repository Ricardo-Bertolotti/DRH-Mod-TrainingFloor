package mods.training_floor;

/** One thing an attack of the hero places in the room, from a step of that attack. */
class Call {
	/** Its name in the game's tables. */
	public var constant:String;

	/** Food for the hero, not a trap or a helper. */
	public var food = false;

	/** Seconds after the attack starts. */
	public var after = 0.0;

	/** Where from the hero: how far, turned how much from the front, and moved at random up to this. */
	public var far = 0.0;

	public var turn = 0.0;

	public var spreadX = 0.0;

	public var spreadY = 0.0;

	/** Seconds before it may go off, and how long it stays. */
	public var waits = 0.0;

	public var lasts = 1.0;

	/** How fast it is thrown there, 0 for what is put down. It lands earlier on an enemy in its way. */
	public var speed = 0.0;

	// ---- of one attack

	/** The attack it came from: its number, its weapon's place, whether a booster made it, and its line in the log. */
	public var attack = 0;

	public var slot = 0;

	public var potion = false;

	public var blow:Blow;

	public var heading = 0.0;

	/** The power it hits with, and for what a trap leaves behind the trap's own, 0 otherwise. */
	public var power = 0.0;

	public var from = 0.0;

	public function new() {}

	/** The same thing for another attack. */
	public function copy():Call {
		var one = new Call();
		one.constant = constant;
		one.food = food;
		one.after = after;
		one.far = far;
		one.turn = turn;
		one.spreadX = spreadX;
		one.spreadY = spreadY;
		one.waits = waits;
		one.lasts = lasts;
		one.speed = speed;
		return one;
	}
}
