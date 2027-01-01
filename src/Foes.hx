package mods.training_floor;

import dBGlobals.DBGlobal;
import distributedObjects.DistributedDungeonFloor;
import distributedObjects.NPCGameObject;
import facade.DBFacade;
import generatedCode.WeaponDetails;
import haxe.Timer;
import openfl.geom.Vector3D;

/** The enemies in the room, from the player's choices: where each stands, who is left and when the next ones come. */
class Foes {
	/** Often enough for their steps to look smooth. */
	public static inline final STEP = 0.033;

	/** How long a beaten one stays on the ground. */
	static inline final BODY = 4;

	static inline final APART = 85;

	/** The words over all of them that are written in a second, at most: each time is a new picture for the game. */
	static inline final WORDS = 30;

	public var all:Array<Foe> = [];

	/** The last turn that was given to write them. */
	var turned = 0.0;

	var fight:Fight;

	var room:Room;

	var game:DBFacade;

	var floor:DistributedDungeonFloor;

	var choices:Choices;

	var bodies:Array<NPCGameObject> = [];

	/** Counts the times they were made: what was set for the ones before is no longer done. */
	var turn = 0;

	var last = 0.0;

	public function new(fight:Fight, room:Room, game:DBFacade, floor:DistributedDungeonFloor, choices:Choices) {
		this.fight = fight;
		this.room = room;
		this.game = game;
		this.floor = floor;
		this.choices = choices;
	}

	/** Around the middle of the room, or farther when that is too close to the hero. */
	public function begin():Void {
		turn++;
		var many = 0;
		for (group in 0...Choices.GROUPS)
			if (choices.get("mob" + group) != 0)
				many += choices.get("count" + group);
		var hero = fight.hero.position;
		var x = Ground.MIDDLE_X - hero.x;
		// Never 0: there is always a direction
		var y = Ground.MIDDLE_Y - hero.y - 0.5;
		var far = Math.sqrt(x * x + y * y);
		var away = Math.max(far, 250 + APART * Math.sqrt(many));
		x = hero.x + x / far * away;
		y = hero.y + y / far * away;
		for (group in 0...Choices.GROUPS) {
			var type = choices.get("mob" + group);
			if (type == 0)
				continue;
			for (i in 0...choices.get("count" + group)) {
				// Each a little farther out than the one before, all around
				var out = APART * Math.sqrt(all.length);
				var angle = all.length * 2.4;
				make(type, Ground.within(x + Math.cos(angle) * out, y + Math.sin(angle) * out));
			}
		}
		if (choices.get("fight") == 0 || all.length == 0)
			return;
		var mine = turn;
		last = Timer.stamp();
		room.later(STEP, function() step(mine));
	}

	function make(type:Int, place:Vector3D):Void {
		var row = fight.tables.byId("Npc", type);
		var npc = create(row, Scale.LEVEL, place, DBGlobal.TEAM_2, 0);
		var foe = new Foe(fight, game, floor, row, npc);
		var chosen = choices.get("health");
		foe.full = chosen > 0 ? chosen : choices.health(row);
		foe.strength = Scale.attacks(row);
		var stats = npc.stats;
		stats.values[DBGlobal.HP_BOOST] = foe.full;
		npc.stats = stats;
		all.push(foe);
		foe.tag = new Tag(game, foe, choices.get("bars") == 1);
		fill(foe);
		// The bar's art may come a little later, the first time
		for (seconds in [0.5, 2])
			room.later(seconds, foe.tell);
		if (choices.get("fight") == 1)
			foe.arm();
	}

	/** The hero's pet, at the hero's level. Null without one. */
	public function pet():Pet {
		var type = choices.get("pet");
		if (type == 0)
			return null;
		var row = fight.tables.byId("Npc", type);
		var hero = fight.hero;
		var npc = create(row, Std.int(Math.min(Scale.LEVEL, choices.get("level"))), Ground.within(hero.position.x + 90, hero.position.y + 60), DBGlobal.TEAM_1, hero.id);
		npc.hitPoints = Std.int(npc.maxHitPoints);
		var one = new Pet(fight, room, game, floor, row, npc, null);
		one.power = fight.armed(row);
		return one;
	}

	public function create(row:Dynamic, level:Int, place:Vector3D, team:Int, master:Int):NPCGameObject {
		var npc = new NPCGameObject(game, 0);
		npc.type = row.Id;
		npc.level = level;
		npc.position = place;
		npc.heading = 90;
		npc.scale = 1;
		npc.flip = 0;
		var weapons:Array<Dynamic> = [];
		for (constant in [row.Weapon1, row.Weapon2]) {
			var weapon = constant == null ? null : fight.tables.byConstant("WeaponItem", constant);
			if (weapon == null)
				continue;
			var one = new WeaponDetails();
			one.type = weapon.Id;
			one.power = 1;
			one.requiredlevel = level;
			one.rarity = 1;
			weapons.push(one);
		}
		npc.weaponDetails = Lists.of(weapons);
		npc.state = "";
		npc.team = team;
		npc.masterId = master;
		npc.postGenerate();
		floor.newNetworkChild(npc);
		return npc;
	}

	function fill(foe:Foe):Void {
		foe.health = foe.full;
		foe.npc.hitPoints = foe.health;
		foe.tell();
	}

	function step(mine:Int):Void {
		if (mine != turn)
			return;
		var now = Timer.stamp();
		// After a stop of the game they do not leap ahead
		var seconds = Math.min(0.1, now - last);
		last = now;
		// They wait while the player is choosing
		if (!room.choosing())
			for (foe in all.copy())
				foe.step(now, seconds, fight.hero, all);
		room.later(STEP, function() step(mine));
	}

	public function find(id:Int):Foe {
		for (foe in all)
			if (foe.npc.id == id)
				return foe;
		return null;
	}

	/** One has no health left. True when it was the last one. */
	public function beaten(foe:Foe):Bool {
		if (choices.get("stand") == 1) {
			fill(foe);
			return all.length == 1;
		}
		all.remove(foe);
		fight.buffs.forget(foe);
		foe.end(true);
		var body = foe.npc;
		bodies.push(body);
		room.later(BODY, function() bury(body));
		if (all.length > 0)
			return false;
		turn++;
		var mine = turn;
		room.later(choices.get("wave"), function() if (mine == turn) begin());
		return true;
	}

	function bury(body:NPCGameObject):Void {
		bodies.remove(body);
		if (!body.isDestroyed)
			body.destroy();
	}

	/** When an enemy may write its words, so that a full room takes turns. */
	public function whenToWrite(now:Float):Float {
		turned = Math.max(turned + 1 / WORDS, now);
		// Four at once: the game draws that many in a frame, and then sends a whole page of them to the graphics card
		return turned == now ? now : Math.ceil(turned * WORDS / 4) * 4 / WORDS;
	}

	public function clear():Void {
		turn++;
		for (foe in all) {
			fight.buffs.forget(foe);
			foe.end(false);
		}
		all = [];
		for (body in bodies.copy())
			bury(body);
	}
}
