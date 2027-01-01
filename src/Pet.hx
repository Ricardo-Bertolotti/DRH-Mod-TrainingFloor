package mods.training_floor;

import distributedObjects.DistributedDungeonFloor;
import distributedObjects.HeroGameObjectOwner;
import distributedObjects.NPCGameObject;
import facade.DBFacade;
import generatedCode.CombatResult;
import haxe.Timer;

/** The hero's pet, or a helper that an attack called for a while. It stays near the hero and attacks the enemies that come close. Nothing hurts it here. */
class Pet extends Foe {
	/** An attack that reaches farther than this is a shot. */
	static inline final SHOT = 300;

	/** It has no enemy to follow, only its hero. */
	var calm = true;

	/** Too far from the hero: it comes back before anything else. */
	var back = false;

	var lastStep = 0.0;

	var room:Room;

	/** What called it, null for the pet. */
	var call:Call;

	/** Of its own weapon, for the pet. */
	public var power = 0.0;

	/** How long a helper stays. */
	var stays = 0.0;

	public function new(fight:Fight, room:Room, game:DBFacade, floor:DistributedDungeonFloor, row:Dynamic, npc:NPCGameObject, call:Call) {
		super(fight, game, floor, row, npc);
		this.room = room;
		this.call = call;
		if (call != null)
			stays = call.lasts;
	}

	public function begin():Void {
		arm();
		lastStep = Timer.stamp();
		follow();
	}

	function follow():Void {
		if (npc.isDestroyed)
			return;
		var now = Timer.stamp();
		var seconds = Math.min(0.1, now - lastStep);
		lastStep = now;
		if (!room.choosing()) {
			stays -= seconds;
			if (call != null && stays <= 0) {
				end(false);
				return;
			}
			act(now, seconds, fight.hero);
		}
		room.later(Foes.STEP, follow);
	}

	function act(now:Float, seconds:Float, hero:HeroGameObjectOwner):Void {
		var far = apart(this, hero.position.x, hero.position.y);
		if (far > Skill.number(row.DisengageDist, 1600)) {
			npc.position = Ground.within(hero.position.x + 70, hero.position.y + 50);
			npc.ReceiveTimelineAction(row.TeleportInTimeline);
			return;
		}
		if (far > Skill.number(row.TetherDist, 400))
			back = true;
		else if (far < Skill.number(row.ReturnDist, 150))
			back = false;
		var prey = back ? null : near(hero);
		calm = prey == null;
		if (!calm)
			step(now, seconds, prey.npc, []);
		else if (row.Aggro_AI_Type != "TELEPORT_AI" || back || now < busy || goal != null)
			step(now, seconds, hero, []);
	}

	/** The enemy closest to it, of those near the hero. */
	function near(hero:HeroGameObjectOwner):Foe {
		var reach = Skill.number(row.AggroRadius, 600);
		var best:Foe = null;
		var least = 0.0;
		for (one in fight.foes.all) {
			if (apart(one, hero.position.x, hero.position.y) > reach)
				continue;
			var far = apart(one, npc.position.x, npc.position.y);
			if (best != null && far >= least)
				continue;
			best = one;
			least = far;
		}
		return best;
	}

	static function apart(one:Foe, x:Float, y:Float):Float {
		var place = one.npc.position;
		return Math.sqrt((place.x - x) * (place.x - x) + (place.y - y) * (place.y - y));
	}

	override function way(far:Float):Int {
		if (calm)
			return far > Skill.number(row.ReturnDist, 150) ? 1 : 0;
		// The dragons breathe from afar, and bite only what is close already
		for (skill in skills)
			if (skill.farthest > SHOT && far > skill.nearest && far < skill.farthest)
				return 0;
		return super.way(far);
	}

	override function choose(far:Float, now:Float):Skill
		return calm ? null : super.choose(far, now);

	/** A helper's hits belong to the attack that called it. */
	override function used(skill:Skill):Void
		if (call == null)
			fight.blows.bite(npc.type, row.Name, skill);

	override public function landed(result:CombatResult):Void
		if (call == null)
			fight.bitten(this, result);
		else
			fight.placed(this, call, result);
}
