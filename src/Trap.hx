package mods.training_floor;

import distributedObjects.DistributedDungeonFloor;
import distributedObjects.NPCGameObject;
import facade.DBFacade;
import generatedCode.CombatResult;
import haxe.Timer;

/** Something placed that does not walk. A trap goes off when an enemy comes close, a blast when its time is over. */
class Trap extends Foe {
	/** How often it looks for enemies. */
	static inline final LOOK = 0.1;

	var room:Room;

	var call:Call;

	/** What it does to an enemy that is close, and at its end. Null for nothing. */
	var near:Skill;

	var last:Skill;

	/** Seconds until it is ready, and until its end. They stand still while the player is choosing. */
	var waits:Float;

	var stays:Float;

	var looked = 0.0;

	public function new(fight:Fight, room:Room, game:DBFacade, floor:DistributedDungeonFloor, row:Dynamic, npc:NPCGameObject, call:Call) {
		super(fight, game, floor, row, npc);
		this.room = room;
		this.call = call;
		waits = call.waits;
		stays = call.lasts;
	}

	public function begin():Void {
		near = skillOf(row.Attack1);
		last = skillOf(row.DeathAttack);
		looked = Timer.stamp();
		look();
	}

	function skillOf(constant:Dynamic):Skill {
		var attack = constant == null ? null : fight.tables.byConstant("Attack", constant);
		var steps:Dynamic = attack == null ? null : game.timelineFactory.getTimelineJson(attack.AttackTimeline);
		return steps == null ? null : ready(attack, steps);
	}

	function look():Void {
		if (npc.isDestroyed)
			return;
		var now = Timer.stamp();
		if (!room.choosing()) {
			waits -= now - looked;
			stays -= now - looked;
		}
		looked = now;
		if (stays <= 0) {
			go(last);
			return;
		}
		if (near != null && waits <= 0 && touched()) {
			if (near.dies >= 0) {
				go(near);
				return;
			}
			npc.attack(near.id, null, near.speed, near.swing);
			fight.nested(this, call, near.id);
			waits = near.lasts + Skill.number(row.AttackTimer, 0);
		}
		room.later(Math.max(0.01, Math.min(LOOK, stays)), look);
	}

	/** Its last attack, and it is gone with it. */
	function go(skill:Skill):Void {
		if (skill == null) {
			end(false);
			return;
		}
		npc.attack(skill.id, null, skill.speed, skill.swing);
		fight.nested(this, call, skill.id);
		room.later(skill.dies >= 0 ? skill.dies : skill.lasts, function() end(false));
	}

	/** An enemy is at its edge. */
	function touched():Bool {
		var here = npc.position;
		for (one in fight.foes.all) {
			var there = one.npc.position;
			var x = there.x - here.x;
			var y = there.y - here.y;
			if (Math.sqrt(x * x + y * y) < Skill.number(row.AggroRadius, 60) + Skill.number(one.row.CollisionSize, 0))
				return true;
		}
		return false;
	}

	override public function landed(result:CombatResult):Void
		fight.placed(this, call, result);
}
