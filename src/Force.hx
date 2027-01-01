package mods.training_floor;

import openfl.geom.Vector3D;

/** What a hit of the hero's side is made of, before the enemy's defense. */
class Force {
	/** The weapon whose modifiers count, by its slot, -1 for none. */
	public var slot = -1;

	/** Its place in the log, as the game numbers it. */
	public var place = 0;

	public var power = 0.0;

	/** For melee, shooting and magic: what is added to the power, and what buffs multiply both by. */
	public var stats:Array<Float> = [0, 0, 0];

	public var times:Array<Float> = [1, 1, 1];

	/** Whether it can be a critical hit. */
	public var lucky = false;

	/** The attack in the log when it is known. */
	public var by:Blow;

	/** Where it came from. */
	public var from:Vector3D;

	public function new(power:Float, place:Int, from:Vector3D) {
		this.power = power;
		this.place = place;
		this.from = from;
	}
}
