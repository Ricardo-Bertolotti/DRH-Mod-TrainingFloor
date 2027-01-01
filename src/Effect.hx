package mods.training_floor;

import actor.buffs.DistributedBuffGameObject;
import distributedObjects.HeroGameObjectOwner;
import facade.DBFacade;
import haxe.Timer;

/** A buff on the hero or an enemy, ended after its time as the server does, with its damage each second if it burns. */
class Effect {
	/** Its row in the game's table. */
	public var row:Dynamic;

	/** Null when it is on the hero. */
	public var foe:Foe;

	/** The one it is on can neither walk nor attack. */
	public var stops:Bool;

	/** Its damage each second, 0 for none. */
	public var burns:Int;

	/** The attack it came from. */
	public var cause:Blow;

	/** The player gave it to the hero on the page of buffs, and whether it ends by itself. */
	public var chosen = false;

	public var ends:Bool;

	var buffs:Buffs;

	var room:Room;

	var buff:DistributedBuffGameObject;

	/** How often it still burns. */
	var left:Int;

	/** The next time it burns, and its end. */
	var next:Timer;

	var last:Timer;

	/** `seconds` is below 0 for one that never ends. */
	public function new(buffs:Buffs, room:Room, game:DBFacade, row:Dynamic, foe:Foe, hero:HeroGameObjectOwner, stops:Bool, seconds:Float, burns:Int, cause:Blow) {
		this.buffs = buffs;
		this.room = room;
		this.row = row;
		this.foe = foe;
		this.stops = stops;
		this.burns = burns;
		this.cause = cause;
		ends = seconds >= 0;
		left = burns > 0 ? Std.int(seconds) : 0;
		buff = new DistributedBuffGameObject(game, 0);
		buff.type = row.Id;
		buff.effectedActor = foe == null ? hero.id : foe.npc.id;
		buff.attackerActor = hero.id;
		buff.postGenerate();
		if (left > 1)
			next = room.later(1, burn);
		if (ends)
			last = room.later(seconds, over);
	}

	function burn():Void {
		if (buff == null || left < 2)
			return;
		left--;
		// It may end here, with the last of the health
		if (left > 1)
			next = room.later(1, burn);
		buffs.burn(this);
	}

	/** The last of its damage comes with its end. */
	function over():Void {
		if (buff != null && left > 0)
			buffs.burn(this);
		end();
	}

	public function end():Void {
		if (buff == null)
			return;
		room.stop(next);
		room.stop(last);
		buff.destroy();
		buff = null;
		buffs.ended(this);
	}
}
