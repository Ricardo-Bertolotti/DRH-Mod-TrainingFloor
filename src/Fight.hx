package mods.training_floor;

import box2D.dynamics.B2Body;
import dBGlobals.DBGlobal;
import distributedObjects.DistributedDungeonFloor;
import distributedObjects.HeroGameObjectOwner;
import facade.DBFacade;
import gameMasterDictionary.GMAttack;
import gameMasterDictionary.GMHero;
import generatedCode.AttackChoreography;
import generatedCode.CombatResult;
import generatedCode.ConsumableDetails;
import generatedCode.WeaponDetails;
import haxe.Timer;
import mods.api.Context;
import mods.api.Dictionaries;
import openfl.Vector;
import openfl.geom.Vector3D;
import projectile.ProjectileGameObject;

/** The hero, made from the player's choices, and what the server would answer to the hero's attacks and the enemies'. */
class Fight {
	/** Set again at each use, so that they never run out. */
	static inline final BOOSTERS = 99;

	/** The game starts no cooldown for the last one of them. */
	static inline final LAST = 1;

	/** The power of the weapon that the game gives to a buster. */
	static inline final BUSTER = 10;

	/** An enemy's defense never takes more than this part of a hit, and the hero's never more than the other. */
	static inline final GUARD = 0.5;

	public static inline final ARMOR = 0.75;

	public var hero:HeroGameObjectOwner;

	public var foes:Foes;

	/** Null without one. */
	var pet:Pet;

	/** What is on the hero's weapons. */
	var gear:Gear;

	/** What is on the hero and the enemies. */
	public var buffs:Buffs;

	public var blows:Blows;

	/** What the hero's attacks place in the room. */
	var summons:Summons;

	var ctx:Context;

	var game:DBFacade;

	public var room:Room;

	var floor:DistributedDungeonFloor;

	/** What was chosen when the fight started, and what the pages say now. */
	var choices:Choices;

	var pages:Choices;

	public var tables:Tables;

	/** What multiplies the enemies' melee, shooting and magic attacks where the player trains. */
	var fury:Array<Float> = [];

	var boosters:Array<ConsumableDetails> = [];

	/** Hits the game reported since the last answer. */
	var hits:Array<CombatResult> = [];

	var bars:Bars;

	/** The hero has no health left, and a new start is on its way. */
	var down = false;

	/** The attack whose hit is being answered. */
	var cause:Blow;

	/** The points in each of the hero's four skills. */
	var points:Array<Int> = [];

	/** The first hit on the enemies that stand now. */
	var firstHit = 0.0;

	public function new(ctx:Context, room:Room, floor:DistributedDungeonFloor, pages:Choices, art:Art) {
		this.ctx = ctx;
		this.room = room;
		this.floor = floor;
		this.pages = pages;
		choices = new Choices(ctx, null, pages);
		tables = choices.tables;
		game = ctx.core.facade;
		blows = new Blows(game, choices, art);
		buffs = new Buffs(this, room, game);
		foes = new Foes(this, room, game, floor, choices);
		summons = new Summons(this, room, game, floor, choices);
	}

	/** Only the hero: everything else waits for the player's first start. */
	public function begin():Void
		makeHero(new Vector3D(Ground.MIDDLE_X, Ground.MIDDLE_Y + 350));

	/** With what the pages say now. */
	public function again():Void {
		choices.take(pages);
		renew();
	}

	/** A new hero where the old one stood, and new enemies. */
	function renew():Void {
		var place = hero.position.clone();
		clear(false);
		hero.destroy();
		start(place);
	}

	function start(place:Vector3D):Void {
		makeHero(place);
		fury = [for (i in 0...3) choices.fury(i)];
		foes.begin();
		pet = foes.pet();
		if (pet != null)
			pet.begin();
		// A little later, for a HUD that is still loading
		var mine = hero;
		room.later(0.6, function() if (hero == mine) boost());
		ctx.log("started, enemies " + [for (foe in foes.all) foe.row.Name + " " + foe.health].join(", "));
	}

	/** The buffs that the player chose start, or start again. */
	public function boost():Void
		buffs.boost(choices);

	function makeHero(place:Vector3D):Void {
		var master = game.gameMaster;
		var type = choices.get("hero");
		var data:GMHero = master.heroById.itemFor(type);
		var level = choices.get("level");
		points = choices.points();
		boosters = [booster(0), booster(1)];
		gear = new Gear(this, choices);
		// The hero can attack before the first start too
		blows.dress();
		var weapons:Array<Dynamic> = [];
		for (i in 0...Choices.WEAPONS)
			weapons.push(weapon(i));
		weapons.push(new WeaponDetails());
		hero = new HeroGameObjectOwner(game, ctx.state.account.activeAvatarId);
		hero.type = type;
		hero.position = place;
		hero.heading = -90;
		hero.scale = 1;
		hero.flip = 0;
		hero.hitPoints = 1;
		hero.weaponDetails = Lists.of(weapons);
		hero.consumableDetails = Lists.of(boosters);
		hero.healthBombsUsed = 0;
		hero.partyBombsUsed = 0;
		hero.playerID = ctx.state.account.id;
		hero.state = "";
		hero.team = DBGlobal.TEAM_1;
		hero.skinType = choices.get("skin");
		hero.screenName = game.dbAccountInfo.name;
		hero.manaPoints = 1;
		// One more than this is already the next level
		hero.experiencePoints = data.getExpFromIndex(level - 1) - 1;
		hero.slotPoints = Lists.numbers(points);
		hero.dungeonBusterPoints = 0;
		hero.setAFK = 0;
		// Each ascension allows five levels more
		var ascensions = 0;
		while (GMHero.maxLevelForAscension(ascensions) < level)
			ascensions++;
		hero.ascensionLevel = ascensions;
		var link = new HeroLink(this, hero);
		hero.setNetworkComponentHeroGameObject(link);
		hero.setOwnerNetworkComponentHeroGameObject(link);
		hero.postGenerate();
		floor.newNetworkChild(hero);
		quicken();
		bars = new Bars(room, choices, hero);
		down = false;
		// Again a little later, for a HUD that is still loading
		for (seconds in [0.001, 0.5])
			room.later(seconds, function() Counts.hide(game));
		ctx.log("hero " + data.Name + " level " + hero.level + ", weapon power " + [for (i in 0...Choices.WEAPONS) choices.power(i)].join(" ")
			+ ", skills " + points.join(" ") + ", attack stats " + [for (i in 0...3) Math.round(hero.stats.values[DBGlobal.MELEE_ATK + i])].join(" "));
	}

	/** Without cooldowns, or with every attack fully charged: the weapons get controllers that know it. The repeaters have neither. */
	function quicken():Void {
		var cools = choices.get("cooldown") == 0;
		var charges = choices.get("charge") == 0;
		if (cools && charges)
			return;
		var all = hero.weaponControllers;
		for (i in 0...all.length) {
			var old = all[i];
			if (old == null || old.isRepeater())
				continue;
			if (old.weapon.weaponData.WeaponController == "SCALING")
				all[i] = new QuickScale(game, old.weapon, hero, cools, charges);
			else
				all[i] = new QuickCharge(game, old.weapon, hero, cools, charges);
			old.destroy();
		}
	}

	function weapon(slot:Int):WeaponDetails {
		var one = new WeaponDetails();
		one.type = choices.get("type" + slot);
		one.power = choices.power(slot);
		one.requiredlevel = choices.get("power" + slot);
		one.rarity = Choices.LEGENDARY;
		one.modifier1 = choices.get("first" + slot);
		one.modifier2 = choices.get("second" + slot);
		one.legendarymodifier = one.type == 0 ? 0 : choices.get("legend" + slot);
		return one;
	}

	function booster(slot:Int):ConsumableDetails {
		var one = new ConsumableDetails();
		one.type = choices.get("booster" + slot);
		one.count = one.type == 0 ? 0 : left();
		return one;
	}

	/** How many of each booster the game thinks there are. */
	function left():Int
		return choices.get("potion") == 1 ? LAST : BOOSTERS;

	/** Ends what is on the way: the hero and the enemies are about to go. The dishes on the ground stay for the next hero, unless it is `all`. */
	public function clear(all:Bool):Void {
		hits = [];
		firstHit = 0;
		blows.release();
		foes.clear();
		summons.clear(all);
		if (pet != null)
			pet.end(false);
		pet = null;
		buffs.clear();
		// What still flies would follow the next hero: the Sorcerer's lightning balls last a minute
		var shots:Array<ProjectileGameObject> = [];
		var body:B2Body = floor.box2DWorld.GetBodyList();
		while (body != null) {
			var id:Dynamic = body.GetUserData();
			var shot = id == null ? null : Std.downcast(game.gameObjectManager.getReferenceFromId(id), ProjectileGameObject);
			if (shot != null)
				shots.push(shot);
			body = body.GetNext();
		}
		for (shot in shots)
			shot.destroyForFloorShutdown();
	}

	// ---- attacks

	/** An attack starts: its buff on the hero, and what it takes from the bars or, for a potion, gives. */
	public function launch(sent:AttackChoreography):Void {
		var attack = sent.attack;
		var potion = attack.isConsumableWeapon != 0;
		// The game takes one away right after this, and must not come to none
		if (potion)
			boosters[attack.weaponSlot].count = BOOSTERS;
		// Before a dash moves it
		var from = hero.position.clone();
		room.answer(function() {
			var row = tables.byId("Attack", attack.attackType);
			if (row == null)
				return;
			var one = blows.begin(sent, hero, from);
			if (one != null && one.arrives > 0) {
				var mine = hero;
				room.later(one.arrives, function() if (hero == mine) blows.arrive(one, mine.position));
			}
			summons.launch(sent, row, one);
			if (row.SelfBuff != null)
				buffs.give(row.SelfBuff, null, 0, potion ? 1 : gear.factor(attack.weaponSlot, "BUFF_GRANT_DURATION_MULTIPLIER"), null);
			bars.add(-Skill.number(row.ManaCost, 0) * (potion ? 1 : gear.factor(attack.weaponSlot, "MP_COST")), 0,
				row.RefillDungeonBuster == true ? hero.maxBusterPoints : -Skill.number(row.CrowdCost, 0));
			if (potion)
				boosters[attack.weaponSlot].count = left();
		});
	}

	public function hit(results:Vector<CombatResult>):Void {
		if (hits.length == 0 && results.length > 0)
			room.answer(deal);
		for (one in results)
			hits.push(one);
	}

	function deal():Void {
		var all = hits;
		hits = [];
		var landed = false;
		for (one in all) {
			var attack:GMAttack = known(one.attack.attackType);
			if (attack == null)
				continue;
			var foe = foes.find(one.attackee);
			if (one.attackee == hero.id)
				help(one, attack);
			else if (foe != null && one.blocked == 0) {
				summons.stopped(attack.Id, foe);
				strike(foe, one, attack, mine(one.attack.weaponSlot, one.attack.isConsumableWeapon != 0));
				landed = true;
			}
		}
		// The stars that fill the buster fall from beaten monsters, and here is none: a small star's points for each attack that lands
		if (landed)
			bars.add(0, 0, 2);
	}

	/** The hero's own attack on itself: a heal, or the buff of a scroll. */
	function help(one:CombatResult, attack:GMAttack):Void {
		var row = tables.byId("Attack", one.attack.attackType);
		buffs.from(row, null, 0, one.attack.isConsumableWeapon != 0 ? 1 : gear.factor(one.attack.weaponSlot, "BUFF_GRANT_DURATION_MULTIPLIER"), null);
		if (!(attack.DamageMod > 0))
			return;
		var share = Skill.number(row.PercentHealthDamageValue, 0);
		var amount = share > 0 ? share * hero.maxHitPoints : attack.DamageMod * (choices.power(one.attack.weaponSlot)
			+ hero.stats.values[DBGlobal.MAGIC_ATK]);
		one.damage = Std.int(amount);
		News.hit(game, one);
		hero.ReceiveCombatResult(one);
		bars.add(0, amount, 0);
	}

	/** Null for one that the game does not know. */
	function known(attack:Int):GMAttack
		return Dictionaries.get(game.gameMaster.attackById, attack);

	/** Whether a weapon of the hero's is in that slot of an attack. */
	public function own(slot:Int, potion:Bool):Bool
		return !potion && slot < Choices.WEAPONS && choices.get("type" + slot) != 0;

	/** What the hero hits with: the weapon in a slot, or for the buster one of its own. */
	function mine(slot:Int, potion:Bool):Force {
		var held = own(slot, potion);
		var force = new Force(held ? choices.power(slot) : Scale.armed(BUSTER, choices.get("level")), slot, hero.position);
		for (i in 0...3) {
			force.stats[i] = hero.stats.values[DBGlobal.MELEE_ATK + i];
			force.times[i] = hero.buffHandler.multiplier.values[DBGlobal.MELEE_ATK + i];
		}
		force.slot = held ? slot : -1;
		force.lucky = held;
		return force;
	}

	/** Something that an attack placed reached an enemy. The hero's own stats and buffs are not in its hits. */
	public function placed(by:Foe, call:Call, one:CombatResult):Void {
		var force = new Force(call.power, call.slot, by.npc.position);
		force.stats = by.strength;
		force.slot = own(call.slot, call.potion) && !Std.isOfType(by, Pet) ? call.slot : -1;
		force.by = call.blow;
		room.answer(function() {
			var attack:GMAttack = known(one.attack.attackType);
			var foe = foes.find(one.attackee);
			if (foe != null && one.blocked == 0 && attack != null)
				strike(foe, one, attack, force);
		});
	}

	public function nested(by:Foe, call:Call, attack:Int):Void
		summons.nested(call, attack, by.npc.position);

	/** The power of what someone of the game's table is armed with, at the hero's level. */
	public function armed(row:Dynamic):Float {
		var weapon = tables.byConstant("WeaponItem", row.Weapon1);
		return weapon == null ? 0 : Scale.armed(Skill.number(weapon.Power, 0), choices.get("level"));
	}

	/** The points in a skill, 0 when this hero does not have it. */
	function trained(skill:String):Int {
		var row = tables.byId("Hero", hero.type);
		for (i in 0...points.length)
			if (Reflect.field(row, "StatUpgrade" + (i + 1)) == skill)
				return points[i];
		return 0;
	}

	/** Each point in the Battle Chef's own skill makes the dishes of his pots last longer. */
	function cooking():Float
		return 1 + trained("COOKING") * tables.byConstant("SuperStats", "COOKING").CookingBuffDurationPerPoint;

	/** What the Vampire Hunter's own skill multiplies the power of all that he places by. */
	public function traps():Float
		return 1 + trained("TRAP_POWER") * tables.byConstant("SuperStats", "TRAP_POWER").TrapPower / 100;

	/** What the Pyromancer's own skill adds to each burn of his. */
	public function flames():Float
		return 3 * trained("FLAME_DPS");

	/** How many times longer the dishes of a weapon last. */
	public function cooked(slot:Int):Float
		return gear.factor(slot, "BUFF_GRANT_DURATION_MULTIPLIER") * cooking();

	/** The hero ate a dish that lasts so many times longer. */
	public function eat(row:Dynamic, longer:Float):Void {
		bars.add(0, Skill.number(row.HP_PERCENTAGE, 0) * hero.maxHitPoints, 0);
		if (row.BuffGranted != null)
			buffs.give(row.BuffGranted, null, 0, longer, null);
	}

	/**
	 * A hit on an enemy. The rule gives the same number as the server in 35,000 recorded hits: the weapon's power with its
	 * modifiers and its charge, and the hero's attack, times the attack's own part, the buffs and what the defense leaves.
	 */
	function strike(foe:Foe, one:CombatResult, attack:GMAttack, force:Force):Void {
		var slot = force.slot;
		var armed = slot >= 0;
		var against = side(attack);
		var amount = force.power;
		if (armed && against >= 0)
			amount *= gear.factor(slot, ["MELEE_ATK", "SHOOT_ATK", "MAGIC_ATK"][against]);
		// Some weapons hit harder the longer they charge, and the hero's own attack does not grow with that
		if (one.scalingMaxPowerMultiplier > 1)
			amount *= one.scalingMaxPowerMultiplier;
		var defense = 0.0;
		// One that is none of the three has the power alone, and no defense stops it
		if (against >= 0) {
			defense = buffs.pierces() ? -1 : Math.min(GUARD, choices.defense(foe.npc, against));
			amount = (amount + force.stats[against]) * force.times[against] * (1 - defense);
			one.effectiveness = defense > 0 ? -1 : defense < 0 ? 1 : 0;
		}
		// Half for each enemy that the same shot went through
		amount *= -attack.DamageMod * Math.pow(0.5, one.generation);
		if (armed && choices.weaponOf(slot).ChargeAttack == attack.Constant)
			amount *= gear.factor(slot, "CHARGE_ATK");
		if (force.lucky && Math.random() < gear.sum(slot, "CRIT_CHANCE")) {
			amount *= gear.critical(slot);
			one.criticalHit = 1;
		}
		// Some only hold or slow
		if (attack.DamageMod < 0)
			one.damage = defense == GUARD ? -1 - Std.int(tidy(amount)) : -Math.ceil(tidy(amount));
		cause = blows.land(force.place, attack, -one.damage, one.criticalHit == 1, one.scalingMaxPowerMultiplier, force.by, foe.npc.position);
		var row = tables.byId("Attack", one.attack.attackType);
		if (row.ManaPerHit != null)
			bars.add(row.ManaPerHit, 0, 0);
		buffs.from(row, foe, force.power, 1, cause);
		if (force.lucky) {
			buffs.impart(foe, force.power, cause);
			// The Dragon Knight's charms give one for each enemy they hit
			if (row.SelfBuffOnHit2 != null)
				buffs.give(row.SelfBuffOnHit2, null, 0, gear.factor(slot, "BUFF_GRANT_DURATION_MULTIPLIER"), null);
		}
		var push = armed ? extras(slot, foe, force.power) : 0;
		if (attack.DamageMod < 0) {
			News.hit(game, one);
			foe.npc.ReceiveCombatResult(one);
		}
		if (choices.get("fight") == 1 && (attack.DamageMod < 0 || push != 0))
			foe.stagger(one, row, force.from, push);
		if (attack.DamageMod < 0 && lower(foe, -one.damage) && armed && Math.random() * 100 < gear.sum(slot, "SPAWN_FOOD_ON_DEATH_PERCENTAGE"))
			summons.drop("FOOD_CHEF_DEATH", foe.npc.position);
	}

	/** What a computer leaves behind the fourth digit is not to become one more point of damage. */
	static function tidy(amount:Float):Float
		return Math.fround(amount * 10000) / 10000;

	/** What a weapon's modifiers do besides damage. Returns how far they push the enemy away, or pull it closer below 0. */
	function extras(slot:Int, foe:Foe, power:Float):Float {
		var push = 0.0;
		for (row in gear.on(slot)) {
			if (row.BUFF_1 != null)
				buffs.give(row.BUFF_1, foe, power, 1, cause);
			if (row.KNOCKBACK_DISTANCE != null && !buffs.immune(foe, row.MODIFIER_TYPE))
				push += row.KNOCKBACK_DISTANCE;
		}
		if (Math.random() * 100 < gear.sum(slot, "SPAWN_FOOD_ON_HIT_PERCENTAGE"))
			summons.drop("FOOD_CHEF_HIT", foe.npc.position);
		return push;
	}

	/** Melee (0), shooting (1), magic (2) or none of them (-1). */
	function side(attack:GMAttack):Int
		return attack.AttackType == "MELEE" ? 0 : attack.AttackType == "SHOOTING" ? 1 : attack.AttackType == "MAGIC" ? 2 : -1;

	/** An enemy's attack reached the hero. This rule fits 4,300 recorded hits. */
	public function struck(foe:Foe, one:CombatResult):Void
		room.answer(function() {
			var attack:GMAttack = known(one.attack.attackType);
			if (one.attackee != hero.id || one.blocked != 0 || attack == null)
				return;
			var against = side(attack);
			var guard = hero.buffHandler;
			if (against == 0 && guard.IsInvulnerableMelee() || against == 1 && guard.IsInvulnerableShoot() || against == 2 && guard.IsInvulnerableMagic())
				return;
			var kind = against < 0 ? 0 : against;
			// The weapons of all enemies have a power of 1
			var amount = (foe.strength[kind] * fury[kind] + 1) * -attack.DamageMod * choices.get("hurt") / 100;
			if (against >= 0)
				amount *= 1 - Math.min(ARMOR, hero.stats.values[DBGlobal.MELEE_DEF + against] + guard.multiplier.values[DBGlobal.MELEE_DEF + against]);
			// At 0% it still hits, and does what it does besides damage
			one.damage = -Math.ceil(tidy(amount));
			News.hit(game, one);
			hero.ReceiveCombatResult(one);
			buffs.from(tables.byId("Attack", one.attack.attackType), null, 1, 1, null);
			hurt(-one.damage);
		});

	/** The pet's attack reached an enemy: its own attack and what the weapons add, against the enemy's defense. */
	public function bitten(by:Pet, one:CombatResult):Void
		room.answer(function() {
			var attack:GMAttack = known(one.attack.attackType);
			var foe = foes.find(one.attackee);
			if (by != pet || foe == null || one.blocked != 0 || attack == null)
				return;
			var against = side(attack);
			var amount = by.power + by.strength[against < 0 ? 0 : against] + gear.fury;
			if (against >= 0) {
				var defense = Math.min(GUARD, choices.defense(foe.npc, against));
				amount *= 1 - defense;
				one.effectiveness = defense > 0 ? -1 : defense < 0 ? 1 : 0;
			}
			if (attack.DamageMod < 0)
				one.damage = -Math.ceil(tidy(-attack.DamageMod * amount));
			cause = blows.land(Blows.PET, attack, -one.damage, false, 1, null, null);
			buffs.from(tables.byId("Attack", one.attack.attackType), foe, by.power, 1, cause);
			if (attack.DamageMod >= 0)
				return;
			News.hit(game, one);
			foe.npc.ReceiveCombatResult(one);
			lower(foe, -one.damage);
		});

	function hurt(amount:Int):Void {
		blows.take(amount);
		if (down || bars.hurt(amount) || choices.get("life") == 1)
			return;
		down = true;
		ctx.log("hero down");
		room.say("You went down. Everything starts again.");
		// Not from inside the hit that did it
		room.answer(renew);
	}

	/** True when it has no health left. */
	function lower(foe:Foe, amount:Int):Bool {
		if (firstHit == 0)
			firstHit = Timer.stamp();
		foe.health -= amount;
		if (foe.health > 0) {
			foe.npc.hitPoints = foe.health;
			foe.tell();
			return false;
		}
		foe.npc.hitPoints = 0;
		if (gear.spoils > 0)
			bars.add(0, 0, gear.spoils);
		if (foes.beaten(foe)) {
			blows.beaten(Timer.stamp() - firstHit);
			firstHit = 0;
		}
		return true;
	}

	public function burn(foe:Foe, color:Int, amount:Int, cause:Blow):Void {
		News.burn(game, foe == null ? hero.id : foe.npc.id, -amount, color);
		if (foe == null) {
			hero.ReceivedBuffEffect(-amount, color, 0);
			hurt(amount);
			return;
		}
		blows.burn(cause, color, amount);
		hero.ReportBuffEffect(foe.npc.id, -amount, color, 0);
		lower(foe, amount);
	}
}
