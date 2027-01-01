package mods.training_floor;

import openfl.geom.Vector3D;

/** One attack of the hero: a line of the full log. */
class Blow extends Sum {
	public var slot:Int;

	/** The game's number for the attack. */
	public var attack:Int;

	public var at:Float;

	/** All attacks like this one: a line of the summary. */
	public var sum:Sum;

	/** In percent, -1 for an attack that was not charged. */
	public var charge = -1;

	/** What a full charge adds to the damage, 1 when it adds nothing. */
	public var most = 1.0;

	/** How long it takes with its charge, without its cooldown. */
	public var busy = 0.0;

	public var lastHit = 0.0;

	/** Where the hero was when it started. */
	public var from:Vector3D;

	/** For a dash: so many seconds after its start the hero has arrived. */
	public var arrives = 0.0;

	public function new(slot:Int, attack:Int, at:Float, name:String) {
		super(name);
		this.slot = slot;
		this.attack = attack;
		this.at = at;
		// What it shoots at once: each can hit
		shots = 1;
	}
}
