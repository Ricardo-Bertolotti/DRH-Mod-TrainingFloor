package mods.training_floor;

import dBGlobals.DBGlobal;
import distributedObjects.DistributedDungeonFloor;
import doobers.DooberGameObject;
import facade.DBFacade;
import generatedCode.AttackChoreography;
import openfl.geom.Vector3D;

/**
 * What the hero's attacks place in the room: traps, blasts, helpers that fight along, and food. In a real dungeon the
 * server does it. What, where and for how long comes from the attack's own steps in the game's files.
 */
class Summons {
	/** The hero eats what is this close, and it is looked for this often, in seconds. */
	static inline final BITE = 60;

	static inline final LOOK = 0.1;

	/**
	 * The chef's pots make a dish for each so many levels of the pot, and half of the time one more. Counted in 323 casts of
	 * real dungeons for the Buff Pot. The Food Pot was only seen at one level, so its own number is a guess.
	 */
	static final POTS = ["FOOD_BUFF" => 25, "FOOD_COOK" => 30];

	/** So many of one kind stay, as in the game. The next one takes the place of the oldest. */
	static inline final MOST = 15;

	/** Without cooldowns a chef could fill the room. */
	static inline final DISHES = 60;

	/** How long a dish that an enemy dropped stays, in seconds. */
	static inline final STAYS = 30;

	var fight:Fight;

	var room:Room;

	var game:DBFacade;

	var floor:DistributedDungeonFloor;

	var choices:Choices;

	/** What each attack places, by the attack's number. */
	var known:Map<Int, Array<Call>> = new Map();

	var placed:Array<Foe> = [];

	var flying:Array<Call> = [];

	var food:Array<DooberGameObject> = [];

	/** How many times longer each dish lasts once it is eaten, by the dish's number. */
	var cooks:Map<Int, Float> = new Map();

	/** The look for food is going. */
	var watching = false;

	/** Counts the starts: what was on its way before the last one is no longer placed. */
	var turn = 0;

	public function new(fight:Fight, room:Room, game:DBFacade, floor:DistributedDungeonFloor, choices:Choices) {
		this.fight = fight;
		this.room = room;
		this.game = game;
		this.floor = floor;
		this.choices = choices;
	}

	/** An attack starts: what it places comes at its own moments. */
	public function launch(sent:AttackChoreography, row:Dynamic, blow:Blow):Void {
		for (one in calls(row))
			send(one.copy(), sent, blow);
	}

	function calls(row:Dynamic):Array<Call> {
		var all = known.get(row.Id);
		if (all == null) {
			all = read(row);
			known.set(row.Id, all);
		}
		return all;
	}

	/** An attack of a trap may leave something behind too, as a firebomb leaves its burning ground. */
	public function nested(by:Call, attack:Int, place:Vector3D):Void {
		var mine = turn;
		for (one in calls(fight.tables.byId("Attack", attack))) {
			var call = one.copy();
			call.attack = attack;
			call.slot = by.slot;
			call.potion = by.potion;
			call.blow = by.blow;
			call.from = by.power;
			call.heading = by.heading;
			room.later(call.after, function() if (mine == turn) land(call, place.x, place.y));
		}
	}

	function send(call:Call, sent:AttackChoreography, blow:Blow):Void {
		call.attack = sent.attack.attackType;
		call.slot = sent.attack.weaponSlot;
		call.potion = sent.attack.isConsumableWeapon != 0;
		call.blow = blow;
		var hero = fight.hero;
		call.heading = hero.heading;
		// What is thrown goes from where the hero stood
		var from = hero.position.clone();
		var mine = turn;
		var thrown = call.speed > 0;
		var after = call.after / (sent.playSpeed > 0 ? sent.playSpeed : 1);
		if (thrown) {
			flying.push(call);
			var weapon = choices.weaponOf(call.slot);
			// A longer charge throws it farther
			if (weapon != null && weapon.ScalingProjectileMaxDistance > 0 && blow != null && blow.charge >= 0)
				call.far = weapon.ScalingProjectileMinDistance
					+ blow.charge / 100 * (weapon.ScalingProjectileMaxDistance - weapon.ScalingProjectileMinDistance);
			after += call.far / call.speed;
		}
		room.later(after, function() {
			if (mine != turn || thrown && !flying.remove(call))
				return;
			var start = thrown ? from : fight.hero.position;
			var angle = (call.heading + call.turn) * Math.PI / 180;
			for (i in 0...many(call))
				land(call, start.x + Math.cos(angle) * call.far + (Math.random() * 2 - 1) * call.spreadX,
					start.y + Math.sin(angle) * call.far + (Math.random() * 2 - 1) * call.spreadY);
		});
	}

	/** How many of it an attack makes. */
	function many(call:Call):Int
		return POTS.exists(call.constant) ? Std.int(Math.max(1, Std.int(choices.get("power" + call.slot) / POTS.get(call.constant)) + Std.random(2))) : 1;

	/** Something thrown hit an enemy on its way: it lands there. */
	public function stopped(attack:Int, foe:Foe):Void {
		for (call in flying) {
			if (call.attack != attack)
				continue;
			flying.remove(call);
			land(call, foe.npc.position.x, foe.npc.position.y);
			return;
		}
	}

	function land(call:Call, x:Float, y:Float):Void {
		var place = Ground.within(x, y);
		if (call.food) {
			serve(call.constant, call.lasts, fight.hero.position, place, call.potion ? 1 : fight.cooked(call.slot));
			return;
		}
		var row = fight.tables.byConstant("Npc", call.constant);
		if (row == null)
			return;
		var npc = fight.foes.create(row, Std.int(Math.min(Scale.LEVEL, choices.get("level"))), place, DBGlobal.TEAM_1, fight.hero.id);
		npc.heading = call.heading;
		npc.hitPoints = Std.int(Math.max(1, npc.maxHitPoints));
		placed = placed.filter(function(one) return !one.npc.isDestroyed);
		var helps = Skill.number(row.IsMover, 0) == 1;
		call.power = helps ? fight.armed(row) : might(call, row);
		if (helps) {
			var helper = new Pet(fight, room, game, floor, row, npc, call);
			placed.push(helper);
			helper.begin();
		} else {
			var trap = new Trap(fight, room, game, floor, row, npc, call);
			placed.push(trap);
			trap.begin();
		}
		var same = placed.filter(function(one) return one.npc.type == row.Id);
		if (same.length > MOST) {
			placed.remove(same[0]);
			same[0].end(false);
		}
	}

	/** A trap hits with the power of the hero's weapon, what a trap leaves with the trap's. Those of a booster or the buster have their own. */
	function might(call:Call, row:Dynamic):Float {
		var power = call.from > 0 ? call.from : fight.own(call.slot, call.potion) ? choices.power(call.slot) : fight.armed(row);
		return Std.int(power * fight.traps());
	}

	// ---- what an attack's steps say

	function read(row:Dynamic):Array<Call> {
		var all:Array<Call> = [];
		var steps:Dynamic = game.timelineFactory.getTimelineJson(row.AttackTimeline);
		if (steps == null)
			return all;
		var frames:Array<Dynamic> = steps.frames;
		for (frame in frames) {
			var actions:Array<Dynamic> = frame.actions;
			for (action in actions) {
				var one:Call = null;
				if (action.type == "spawnnpc" || action.type == "spawnNpcForAttack" || action.type == "spawndoober")
					one = place(action);
				else if (action.type == "projectile" && row.Projectile != null)
					one = throwing(fight.tables.byConstant("Projectile", row.Projectile));
				if (one == null)
					continue;
				one.after += frame.frame * game.gameClock.tickLength;
				all.push(one);
			}
		}
		return all;
	}

	function place(action:Dynamic):Call {
		var one = new Call();
		one.constant = action.spawnname;
		one.food = action.type == "spawndoober";
		one.far = Skill.number(action.offset, 0);
		one.turn = Skill.number(action.angleOffset, Skill.number(action.headingOffsetAngle, 0));
		one.spreadX = Skill.number(action.randomXoffset, 0);
		one.spreadY = Skill.number(action.randomYoffset, 0);
		one.waits = Skill.number(action.delayattack, 0);
		one.lasts = Skill.number(action.timetolive, 60);
		return one;
	}

	/** Null for a shot that leaves nothing where it ends. */
	function throwing(shot:Dynamic):Call {
		if (shot == null || shot.OnDeathNPC == null)
			return null;
		var one = new Call();
		one.constant = shot.OnDeathNPC;
		one.speed = Skill.number(shot.ProjSpeed, 500);
		one.far = Skill.number(shot.Range, 350);
		one.waits = 1;
		one.lasts = 60;
		return one;
	}

	// ---- food

	/** An enemy left a dish behind. */
	public function drop(dish:String, place:Vector3D):Void
		serve(dish, STAYS, place, Ground.within(place.x + Std.random(120) - 60, place.y + 40 + Std.random(40)), 1);

	/** Some name one dish, the chef's pots any of their kind. */
	function serve(dish:String, lasts:Float, from:Vector3D, place:Vector3D, longer:Float):Void {
		var rows:Array<Dynamic> = fight.tables.rows("Doobers");
		var able = rows.filter(function(row) return row.Constant == dish || row.DooberType == dish);
		if (able.length == 0)
			return;
		var one = new DooberGameObject(game, 0);
		one.type = able[Std.random(able.length)].Id;
		one.position = place;
		one.postGenerate();
		floor.newNetworkChild(one);
		one.spawnFrom(from);
		food.push(one);
		if (food.length > DISHES)
			food.shift().destroy();
		cooks.set(one.id, longer);
		if (!watching) {
			watching = true;
			watch();
		}
		room.later(lasts, function() if (food.remove(one)) one.destroy());
	}

	/** Only while there is something to eat. */
	function watch():Void {
		if (food.length == 0) {
			watching = false;
			cooks = new Map();
			return;
		}
		var here = fight.hero.position;
		for (one in food.copy()) {
			var x = one.position.x - here.x;
			var y = one.position.y - here.y;
			if (x * x + y * y > BITE * BITE)
				continue;
			food.remove(one);
			// The game shows it and ends it
			one.takeOwnership(true, fight.hero.id);
			fight.eat(fight.tables.byId("Doobers", one.type), cooks.get(one.id));
		}
		room.later(LOOK, watch);
	}

	/** The dishes on the ground stay, unless it is `all`. */
	public function clear(all:Bool):Void {
		turn++;
		flying = [];
		known = new Map();
		for (one in placed)
			one.end(false);
		placed = [];
		if (!all)
			return;
		for (one in food)
			one.destroy();
		food = [];
	}
}
