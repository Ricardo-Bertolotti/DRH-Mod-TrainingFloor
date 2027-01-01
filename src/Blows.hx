package mods.training_floor;

import combat.weapon.WeaponGameObject;
import distributedObjects.HeroGameObjectOwner;
import facade.DBFacade;
import gameMasterDictionary.GMAttack;
import gameMasterDictionary.GMProjectile;
import gameMasterDictionary.GMWeaponItem;
import generatedCode.AttackChoreography;
import haxe.Timer;
import openfl.geom.Vector3D;

/** The hero's attacks and what they did, for the log. */
class Blows {
	static inline final KEPT = 500;

	/** A hit belongs to one of this many last ones. */
	static inline final RECENT = 60;

	/** Stands for the pet where an attack's weapon has its slot. */
	public static inline final PET = 90;

	/** After a rest this long, the next attack starts a new count. */
	static inline final REST = 5;

	/** The game starts to charge this long after the key goes down. */
	static inline final PRESS = 0.2;

	/** Two hits this close belong to the same shots. */
	static inline final TOGETHER = 0.3;

	/** A shorter step is part of a swing, not a dash. */
	static inline final DASH = 90;

	/** A dash is over this long after the game's own time for it. */
	static inline final SETTLED = 0.15;

	/** More different weapons than this are not told apart by eye. */
	static inline final BUILDS = 20;

	/** Newest first. */
	public var list:Array<Blow> = [];

	/** Every weapon that attacked since the log was cleared, with what was on it. */
	public var builds:Array<Build> = [];

	/** Every kind of attack since then: the same one with another weapon is another kind. */
	public var sums:Array<Sum> = [];

	/** Since the last rest. */
	public var count = 0;

	public var damage = 0.0;

	public var hits = 0;

	public var criticals = 0;

	/** How long the hero's attacks took with their charges, and each weapon's with its cooldowns too. */
	var busy = 0.0;

	var waits:Array<Float> = [];

	/** All that they shot, and what the pet did meanwhile. */
	public var shots = 0;

	public var pets = 0.0;

	/** The last attack or hit. */
	var ended = 0.0;

	/** What the hero took, and how long the last enemies stood. */
	public var taken = 0.0;

	public var stood = 0.0;

	/** Told after each change, and whether it was in the attacks and not only in what stands under them. */
	public var changed:Bool->Void;

	var game:DBFacade;

	var choices:Choices;

	var art:Art;

	/** What is on the hero's weapons, the boosters and the pet, by their keys. */
	var worn:Map<String, Option> = new Map();

	/** The weapon that is being charged (-1 for none), since when, and how long a full charge takes. */
	var held = -1;

	var heldAt = 0.0;

	var heldFor = 1.0;

	public function new(game:DBFacade, choices:Choices, art:Art) {
		this.game = game;
		this.choices = choices;
		this.art = art;
	}

	/** A new hero comes. Once for all its attacks, as the lists these come from are long. */
	public function dress():Void {
		for (key in ["booster0", "booster1", "pet"])
			worn.set(key, choices.now(key));
		for (i in 0...Choices.WEAPONS)
			for (kind in ["first", "second", "legend"])
				worn.set(kind + i, choices.now(kind + i));
		choices.forget();
	}

	/** A charge that was broken off does not count for what comes after it. */
	public function release():Void
		held = -1;

	public function clear():Void {
		list = [];
		for (build in builds)
			build.free();
		builds = [];
		sums = [];
		ended = 0;
		stood = 0;
		rest();
	}

	/** A new fight starts counting. */
	function rest():Void {
		count = 0;
		damage = 0;
		hits = 0;
		criticals = 0;
		taken = 0;
		busy = 0;
		waits = [for (i in 0...Choices.WEAPONS) 0.0];
		shots = 0;
		pets = 0;
	}

	/** The least time the hero needs for these attacks: another weapon can fill a cooldown, the same one cannot. */
	public function time():Float {
		var least = busy;
		for (one in waits)
			least = Math.max(least, one);
		return least;
	}

	/** Of the hero, for each of those seconds. */
	public function speed():Float
		return busy == 0 ? 0 : (damage - pets) / time();

	/** The type of an attack or a hit, in the log's words. */
	static function type(attack:GMAttack):String
		return attack.AttackType == "MELEE" ? "Melee" : attack.AttackType == "SHOOTING" ? "Range" : attack.AttackType == "MAGIC" ? "Magic" : "Power";

	public function take(amount:Int):Void {
		taken += amount;
		changed(false);
	}

	/** The last enemy fell, so many seconds after the first hit. */
	public function beaten(seconds:Float):Void {
		stood = seconds;
		changed(false);
	}

	/** An attack starts. The game sends the charging itself as one too: null for that. */
	public function begin(sent:AttackChoreography, hero:HeroGameObjectOwner, from:Vector3D):Blow {
		var now = Timer.stamp();
		var slot = sent.attack.weaponSlot;
		var attack:GMAttack = game.gameMaster.attackById.itemFor(sent.attack.attackType);
		var one = new Blow(slot, attack.Id, now, attack.Name);
		one.kinds = [type(attack)];
		one.from = from;
		var steps:Dynamic = game.timelineFactory.getTimelineJson(attack.AttackTimeline);
		if (steps != null) {
			one.busy = steps.totalFrames / sent.playSpeed * game.gameClock.tickLength;
			one.seconds = one.busy;
			one.shots = shooting(steps);
		}
		var potion = sent.attack.isConsumableWeapon != 0;
		if (potion) {
			var booster = worn.get("booster" + slot);
			one.name = booster.label;
			one.build = build("booster" + booster.id, booster.label, null, [booster]);
		} else if (attack.CrowdCost > 0)
			one.build = build("buster" + attack.Id, attack.Name, null, []);
		else {
			var weapon = choices.weaponOf(slot);
			var made = object(hero, slot);
			if (weapon == null || made == null || !swing(one, attack, weapon, made, sent.playSpeed, hero.attackCooldownMultiplier))
				return null;
			var parts = [for (kind in ["first", "second", "legend"]) worn.get(kind + slot)].filter(function(part) return part.id != 0);
			var power = choices.power(slot);
			var level = choices.get("power" + slot);
			one.build = build([weapon.Id, power, level].concat([for (part in parts) part.id]).join(" "), Choices.named(weapon), weapon, parts);
			one.build.power = power;
			one.build.level = level;
		}
		if (sent.scalingMaxProjectiles > 1)
			one.shots *= Std.int(sent.scalingMaxProjectiles);
		aim(one, attack, steps, sent.playSpeed);
		// It may start a new count
		enter(one);
		shots += one.shots;
		busy += one.busy;
		if (one.build.weapon != null)
			waits[slot] = waits[slot] + one.seconds;
		if (!potion)
			count++;
		changed(true);
		return one;
	}

	/** The pet attacks. */
	public function bite(pet:Int, name:String, skill:Skill):Void {
		var attack:GMAttack = game.gameMaster.attackById.itemFor(skill.id);
		var one = new Blow(PET, attack.Id, Timer.stamp(), name);
		one.kinds = [type(attack)];
		one.seconds = skill.lasts;
		one.build = build("pet" + pet, name, null, [worn.get("pet")]);
		enter(one);
		changed(true);
	}

	function enter(one:Blow):Void {
		one.sum = sum(one);
		one.sum.add(one);
		one.build.add(one);
		list.unshift(one);
		if (list.length > KEPT)
			list.pop();
		if (one.at - ended > REST)
			rest();
		ended = one.at;
	}

	function sum(one:Blow):Sum {
		for (other in sums)
			if (other.build == one.build && other.name == one.name)
				return other;
		var made = new Sum(one.name);
		made.build = one.build;
		sums.push(made);
		return made;
	}

	function build(key:String, name:String, weapon:GMWeaponItem, parts:Array<Option>):Build {
		for (one in builds)
			if (one.key == key)
				return one;
		var made = new Build(key, name, weapon);
		made.parts = parts;
		made.draw(art, choices);
		builds.push(made);
		if (builds.length > BUILDS) {
			var old = builds.shift();
			list = list.filter(function(one) return one.build != old);
			sums = sums.filter(function(one) return one.build != old);
			old.free();
		}
		return made;
	}

	/** How far its shots can go, and when its dash is over. What the game's table has for a dash is more than the hero can move in that time. */
	function aim(one:Blow, attack:GMAttack, steps:Dynamic, speed:Float):Void {
		// With some weapons a longer charge makes them go farther
		var weapon = one.build.weapon;
		if (weapon != null && weapon.ChargeAttack != attack.Constant)
			weapon = null;
		if (attack.Projectile != null && attack.AttackType != "MELEE") {
			var shot:GMProjectile = game.gameMaster.projectileByConstant.itemFor(attack.Projectile);
			// Some stay where they are made, or circle the hero
			if (shot.ProjSpeedF > 0 && shot.FlightPattern != "ORBITER")
				one.reach = weapon != null && weapon.ScalingProjectileMaxDistance > 0 ? weapon.ScalingProjectileMaxDistance : shot.Range;
		}
		var leap = weapon != null && weapon.ScalingHeroMaxDistance > 0 ? weapon.ScalingHeroMaxDistance : attack.MoveAmount;
		var at = frame(steps, "attackautomove");
		if (leap >= DASH && at >= 0)
			one.arrives = at * game.gameClock.tickLength / speed + Math.max(attack.MoveDuration, weapon == null ? 0.0 : weapon.ScalingDistanceTime) + SETTLED;
	}

	/** When an attack has a step of this kind, -1 for never. */
	static function frame(steps:Dynamic, kind:String):Int {
		if (steps == null)
			return -1;
		var frames:Array<Dynamic> = steps.frames;
		for (one in frames) {
			var actions:Array<Dynamic> = one.actions;
			for (action in actions)
				if (action.type == kind)
					return one.frame;
		}
		return -1;
	}

	/** A dash is over, and the hero is here now. */
	public function arrive(one:Blow, at:Vector3D):Void {
		var far = Vector3D.distance(one.from, at);
		for (part in parts(one))
			part.dash = Math.max(part.dash, far);
		changed(true);
	}

	/** What an attack shoots, 1 for a swing. */
	static function shooting(steps:Dynamic):Int {
		var many = 0;
		var frames:Array<Dynamic> = steps.frames;
		for (frame in frames) {
			var actions:Array<Dynamic> = frame.actions;
			for (action in actions)
				if (action.type == "projectile")
					many++;
		}
		return many == 0 ? 1 : many;
	}

	function object(hero:HeroGameObjectOwner, slot:Int):WeaponGameObject {
		for (controller in hero.weaponControllers)
			if (controller != null && controller.weapon != null && controller.weapon.slot == slot)
				return controller.weapon;
		return null;
	}

	/** Fills in an attack with a weapon. False when it is only the start of a charge. */
	function swing(one:Blow, attack:GMAttack, weapon:GMWeaponItem, made:WeaponGameObject, speed:Float, rested:Float):Bool {
		var charges = weapon.WeaponController == "CHARGE_UP";
		var repeats = weapon.WeaponController == "REPEATER";
		if (attack.Constant == weapon.HoldingAttack) {
			held = one.slot;
			heldAt = one.at;
			heldFor = weapon.ControllerTimeTillEnd * (charges ? made.chargeReduction() : 1);
			return false;
		}
		one.most = weapon.ScalingMaxPowerMultiplier;
		// The next attack may start a little before this one is over
		var frames = Std.int(made.getAttackTimeline(attack.Id).totalFrames * attack.ComboWindow);
		one.busy = Math.ceil(frames / speed) * game.gameClock.tickLength;
		// As the game counts it: what the weapon and the hero take off a cooldown
		var wait = choices.get("cooldown") == 1 ? 0 : Skill.number(attack.CooldownLength, 0) * (made.cooldownReduction() - rested);
		one.seconds = Math.max(one.busy, wait);
		var full = attack.Constant == weapon.ChargeAttack;
		// A repeater's is only the last of its row of hits
		if (full && !repeats && Choices.hold(weapon) != "")
			one.name = Choices.hold(weapon);
		if (held == one.slot) {
			// The first kind lets its charged attack go only when full
			var share = charges && full ? 1 : Math.min(1, (one.at - heldAt) / heldFor);
			one.charge = Std.int(share * 100);
			// Only what the charge needs: the player may hold it for longer
			var charging = share * heldFor + PRESS;
			one.busy += charging;
			one.seconds += charging;
		} else if (choices.get("charge") == 1 && !repeats && (full || weapon.WeaponController == "SCALING"))
			one.charge = 100;
		held = -1;
		return true;
	}

	/**
	 * A hit on the target, `power` what its charge multiplied, `from` the attack it came from when that is known, and `at` where
	 * the enemy is. Returns that attack, null if it is gone.
	 */
	public function land(slot:Int, attack:GMAttack, amount:Int, critical:Bool, power:Float, from:Blow, at:Vector3D):Blow {
		var one = from != null ? from : source(slot, attack);
		if (one == null)
			return null;
		// To the middle of the enemy. A shot that only touches its edge has not gone farther than it can
		var far = one.reach == 0 || at == null ? 0.0 : Math.min(one.reach, Vector3D.distance(one.from, at));
		for (part in parts(one)) {
			part.land(type(attack), amount, critical);
			part.range = Math.max(part.range, far);
		}
		hits++;
		if (critical)
			criticals++;
		// The game's own count, where a hit tells it
		if (power > 1 && one.most > 1)
			one.charge = Math.round((power - 1) / one.most * 100);
		one.lastHit = Timer.stamp();
		add(amount, one.slot == PET);
		return one;
	}

	/** What a buff on an enemy did this second, `color` telling which kind it is. */
	public function burn(one:Blow, color:Int, amount:Int):Void {
		if (one != null)
			for (part in parts(one))
				part.burn(color, amount);
		add(amount, one != null && one.slot == PET);
	}

	/** All that count what an attack does: itself, its kind and its weapon. */
	static function parts(one:Blow):Array<Sum>
		return [one, one.sum, one.build];

	function add(amount:Int, pet:Bool):Void {
		damage += amount;
		if (pet)
			pets += amount;
		ended = Timer.stamp();
		changed(true);
	}

	/**
	 * The game does not say which of several equal attacks a hit belongs to. A swing hits before the next one starts; shots
	 * land in the order they left, those of one attack together.
	 */
	function source(slot:Int, attack:GMAttack):Blow {
		var same = list.slice(0, RECENT).filter(function(one) return one.slot == slot && one.attack == attack.Id);
		if (same.length == 0)
			return list.length == 0 ? null : list[0];
		if (attack.Projectile == null)
			return same[0];
		var now = Timer.stamp();
		var next = same[0];
		for (one in same) {
			if (one.hits > 0) {
				if (one.hits < one.shots && now - one.lastHit < TOGETHER)
					return one;
				break;
			}
			if (now - one.at < REST)
				next = one;
		}
		return next;
	}
}
