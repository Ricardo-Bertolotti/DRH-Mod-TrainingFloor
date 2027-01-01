package mods.training_floor;

import actor.ActorGameObject;
import dBGlobals.DBGlobal;
import distributedObjects.DistributedDungeonFloor;
import distributedObjects.NPCGameObject;
import facade.DBFacade;
import generatedCode.CombatResult;
import haxe.Timer;
import openfl.geom.Vector3D;

/** One enemy: its health and, when it may fight back, what it does. How it moves and attacks comes from the game's table. */
class Foe {
	/** It stops this much before the end of its reach, for the hero may step back. */
	static inline final CLOSER = 0.85;

	/** One that is pulled stops this far from the hero, and any push or pull of a weapon's modifier takes this long. */
	static inline final BESIDE = 60;

	static inline final TOSS = 0.3;

	/** Two enemies closer than this step away from each other. */
	static inline final CROWD = 55;

	/** The words over it are written again at most this often, in seconds. */
	static inline final PAUSE = 0.15;

	public var npc:NPCGameObject;

	/** Its row in the game's table. */
	public var row:Dynamic;

	public var health = 0;

	/** All of it. */
	public var full = 0;

	/** Its melee, shooting and magic attack at its level. Kept apart, as a shot can land after the one who shot it is gone. */
	public var strength:Array<Float>;

	/** Its health bar, null for a pet and for what an attack places. */
	public var tag:Tag;

	/** When that may be written again, and whether it will be then. */
	var fresh = 0.0;

	var waiting = false;

	/** The buffs on it. */
	public var effects:Array<Effect> = [];

	var fight:Fight;

	var game:DBFacade;

	var floor:DistributedDungeonFloor;

	var skills:Array<Skill> = [];

	/** Its next attack, and the end of what it is doing now. */
	var next = 0.0;

	var busy = 0.0;

	/** Something carries it: an attack or a hit. */
	var carryX = 0.0;

	var carryY = 0.0;

	var carried = 0.0;

	var landing = 0.0;

	/** What carries it is its own attack. */
	var leaping = false;

	/** How fast it walks when nothing slows it. */
	var walks = 0.0;

	/** Teleporting ones only: when, and where to once it is out of sight. */
	var jump = 0.0;

	var goal:Vector3D;

	var running = false;

	/** Away from the others. */
	var asideX = 0.0;

	var asideY = 0.0;

	var beat = 0;

	public function new(fight:Fight, game:DBFacade, floor:DistributedDungeonFloor, row:Dynamic, npc:NPCGameObject) {
		this.fight = fight;
		this.game = game;
		this.floor = floor;
		this.row = row;
		this.npc = npc;
		strength = Scale.helping(row, npc.level);
	}

	/** Its attacks, from the game's table. */
	public function arm():Void {
		walks = npc.stats.values[DBGlobal.MOVEMENT];
		for (i in 1...8) {
			var constant:Dynamic = Reflect.field(row, "Attack" + i);
			var attack = constant == null ? null : fight.tables.byConstant("Attack", constant);
			if (attack == null)
				continue;
			// The bunnies only get angry with it: the leap that follows is what hits
			var leap = fight.tables.byConstant("Attack", constant + "_LUNGE");
			var reach = Skill.number(attack.Range, 80);
			if (leap != null)
				attack = leap;
			else if (Skill.number(attack.DamageMod, 0) >= 0)
				continue;
			var steps:Dynamic = game.timelineFactory.getTimelineJson(attack.AttackTimeline);
			if (steps == null || !Skill.hits(steps))
				continue;
			ready(attack, steps).farthest = reach;
		}
		var now = Timer.stamp();
		// Not all at the same moment
		next = now + 0.5 + Math.random();
		jump = now + 1 + 2 * Math.random();
		beat = Std.random(4);
	}

	/** An attack of the game's table, ready to be used. */
	function ready(attack:Dynamic, steps:Dynamic):Skill {
		var one = new Skill(attack, new Swing(this, npc.currentWeapon, npc, steps, game, floor), steps, game.gameClock.tickLength);
		skills.push(one);
		return one;
	}

	/** Its health or what burns it changed. */
	public function tell():Void {
		if (tag == null || npc.isDestroyed)
			return;
		tag.fill();
		if (waiting || !tag.shows)
			return;
		var now = Timer.stamp();
		var when = Math.max(fresh, fight.foes.whenToWrite(now));
		if (when <= now) {
			write();
			return;
		}
		waiting = true;
		fight.room.later(when - now, function() {
			waiting = false;
			write();
		});
	}

	function write():Void {
		if (tag == null || npc.isDestroyed)
			return;
		fresh = Timer.stamp() + PAUSE;
		tag.write(fight.buffs.stacks(this));
	}

	/** Its bar goes. */
	public function bare():Void {
		if (tag != null)
			tag.end();
		tag = null;
	}

	public function landed(result:CombatResult):Void
		fight.struck(this, result);

	// ---- each step, only while it may fight back

	/** Against the hero, or for the hero's pet against an enemy. */
	public function step(now:Float, seconds:Float, hero:ActorGameObject, others:Array<Foe>):Void {
		if (now >= carried && now < landing) {
			move(carryX * seconds, carryY * seconds);
			return;
		}
		if (now < busy)
			return;
		if (goal != null) {
			// Out of sight since the jump started
			npc.position = goal;
			goal = null;
			npc.ReceiveTimelineAction(row.TeleportInTimeline);
			busy = now + 0.75;
			return;
		}
		if (fight.buffs.stunned(this)) {
			run(false);
			return;
		}
		var from = npc.position;
		var to = hero.position;
		var x = to.x - from.x;
		var y = to.y - from.y;
		var far = Math.sqrt(x * x + y * y);
		var front = Math.atan2(y, x) * 180 / Math.PI;
		if (now >= next) {
			var skill = choose(far, now);
			if (skill != null) {
				attack(skill, hero, front, now);
				return;
			}
		}
		// 1 when nothing slows it, 0 when something holds its feet
		var free:Float = npc.buffHandler.multiplier.values[DBGlobal.MOVEMENT];
		if (row.Aggro_AI_Type == "TELEPORT_AI") {
			npc.heading = front;
			if (now >= jump && free > 0)
				vanish(to, now);
			return;
		}
		if (skills.length == 0 || row.Aggro_AI_Type == "STATIONARY_AI") {
			npc.heading = front;
			return;
		}
		beat++;
		if (beat % 4 == 0)
			crowd(others);
		var pace = way(far) * walks * free * seconds;
		run(pace != 0);
		if (free == 0 || pace == 0 && asideX == 0 && asideY == 0) {
			if (Math.abs(npc.heading - front) > 3)
				npc.heading = front;
			return;
		}
		npc.heading = pace < 0 ? front + 180 : front;
		move(x / Math.max(1, far) * pace + asideX * free * seconds, y / Math.max(1, far) * pace + asideY * free * seconds);
	}

	/** Nearer (1), away (-1) or stay (0). Those that shoot keep their distance, the others come as close as their shortest reach. */
	function way(far:Float):Int {
		var reach = skills[0].farthest;
		for (skill in skills)
			reach = row.Aggro_AI_Type == "KITE_AI" ? Math.max(reach, skill.farthest) : Math.min(reach, skill.farthest);
		reach *= CLOSER;
		if (far > (running ? reach : reach * 1.1))
			return 1;
		if (row.Aggro_AI_Type == "KITE_AI" && far < reach * (Skill.number(row.MinFleeDistMult, 0.5)))
			return -1;
		return 0;
	}

	/** One of those that reach the hero and are ready, by chance. */
	function choose(far:Float, now:Float):Skill {
		var able = skills.filter(function(one) return now >= one.ready && far >= one.nearest && far <= one.farthest);
		return able.length == 0 ? null : able[Std.random(able.length)];
	}

	function attack(skill:Skill, hero:ActorGameObject, front:Float, now:Float):Void {
		run(false);
		npc.heading = front;
		used(skill);
		var slowed = npc.buffHandler.multiplier.values;
		var pace:Float = slowed[DBGlobal.MELEE_SPD + skill.side];
		npc.attack(skill.id, hero, skill.speed * pace, skill.swing);
		busy = now + skill.lasts / pace;
		next = busy + Skill.number(row.AttackTimer, 0) + Math.random() * Skill.number(row.AttackTimeRand, 0);
		skill.ready = busy + skill.rest;
		leaping = skill.leaps >= 0 && slowed[DBGlobal.MOVEMENT] > 0;
		if (leaping)
			carry(front + skill.turn, skill.far, skill.flight, now + skill.leaps / pace);
	}

	/** Something holds it: a leap of its own ends here, and for one that can do nothing at all (`whole`) its attack too. */
	public function halt(whole:Bool):Void {
		if (leaping)
			landing = 0;
		// One that is out of sight comes back first
		if (!whole || goal != null || Timer.stamp() >= busy)
			return;
		busy = 0;
		npc.stateMachine.enterNavigationState();
	}

	/** The log has the pet's attacks, not the enemies'. */
	function used(skill:Skill):Void {}

	function vanish(hero:Vector3D, now:Float):Void {
		var turn = Math.random() * 2 * Math.PI;
		var far = Skill.number(row.TeleportRange, 450) * (0.4 + 0.6 * Math.random());
		goal = Ground.within(hero.x + Math.cos(turn) * far, hero.y + Math.sin(turn) * far);
		npc.ReceiveTimelineAction(row.TeleportOutTimeline);
		busy = now + 0.85;
		// Not before it had the time for an attack where it arrives
		jump = now + Math.max(2.2, Skill.number(row.TeleportRecurT, 2) + Skill.number(row.PostTeleportAttack, 0)) + Math.random() * Skill.number(row.TeleportRecurRand, 0);
		next = Math.max(next, busy + 1);
	}

	/** Steps away from the ones too close, so that a horde does not become one enemy. */
	function crowd(others:Array<Foe>):Void {
		asideX = 0;
		asideY = 0;
		var here = npc.position;
		for (one in others) {
			if (one == this)
				continue;
			var there = one.npc.position;
			var x = here.x - there.x;
			if (x > CROWD || x < -CROWD)
				continue;
			var y = here.y - there.y;
			var far = Math.sqrt(x * x + y * y);
			if (far >= CROWD)
				continue;
			// Two in the same place have no direction between them
			asideX += far < 1 ? Math.random() * 100 - 50 : x / far * 90;
			asideY += far < 1 ? Math.random() * 100 - 50 : y / far * 90;
		}
	}

	function move(x:Float, y:Float):Void {
		var here = npc.position;
		npc.position = Ground.within(here.x + x, here.y + y);
	}

	/** At many frames each second the game takes steps this small for standing still, so it is told to show the run. */
	function run(on:Bool):Void {
		if (on == running)
			return;
		running = on;
		if (on) {
			npc.stopRunIdleMonitoring();
			npc.actorView.playAnim("run");
		} else
			npc.startRunIdleMonitoring();
	}

	function carry(angle:Float, far:Float, seconds:Float, from:Float):Void {
		carryX = Math.cos(angle * Math.PI / 180) * far / seconds;
		carryY = Math.sin(angle * Math.PI / 180) * far / seconds;
		carried = from;
		landing = from + seconds;
	}

	/** A hit stops what it was doing and may throw it away from where it came, `more` (below 0 closer) by the weapon's modifiers. */
	public function stagger(result:CombatResult, attack:Dynamic, from:Vector3D, more:Float):Void {
		var far = 0.0;
		var flight = Skill.number(attack.KnockbackDur, 0);
		if (result.knockback != 0 && flight > 0 && npc.canBeKnockedBack && !fight.buffs.immune(this, "KNOCKBACK"))
			far = Skill.number(attack.Knockback, 0);
		if (more != 0) {
			far += more;
			flight = Math.max(flight, TOSS);
		}
		var x = npc.position.x - from.x;
		var y = npc.position.y - from.y;
		far = Math.max(far, Math.min(0, BESIDE - Math.sqrt(x * x + y * y)));
		var thrown = far != 0;
		if (!thrown && (result.suffer != 1 || !npc.canSuffer))
			return;
		var now = Timer.stamp();
		running = false;
		busy = Math.max(goal == null ? 0 : busy, now + Skill.number(attack.HitStunDur, 0.42));
		if (thrown) {
			leaping = false;
			carry(Math.atan2(y, x) * 180 / Math.PI, far, flight, now);
		}
	}

	// ---- its end

	/** Its attacks are over; `fallen` when it was beaten and its body stays a while. */
	public function end(fallen:Bool):Void {
		if (npc.isDestroyed)
			return;
		bare();
		// Either stops an attack that is still going
		if (fallen)
			npc.state = "dead";
		else
			npc.stateMachine.enterNavigationState();
		for (skill in skills)
			skill.swing.destroy();
		skills = [];
		if (!fallen)
			npc.destroy();
	}
}
