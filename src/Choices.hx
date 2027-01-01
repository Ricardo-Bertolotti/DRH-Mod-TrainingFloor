package mods.training_floor;

import dBGlobals.DBGlobal;
import distributedObjects.NPCGameObject;
import facade.DBFacade;
import facade.GameMasterLocale;
import gameMasterDictionary.GMHero;
import gameMasterDictionary.GMRarity;
import gameMasterDictionary.GMWeaponAesthetic;
import gameMasterDictionary.GMWeaponItem;
import mods.api.Context;
import mods.api.settings.KeyAction;
import uI.training.UIStatUpgradeDifferenceHelper;

/** What the player trains with, kept for the next visit. Everything comes from the game's own tables, owned or not. */
class Choices {
	public static inline final WEAPONS = 3;

	/** Every weapon is one: the game's number for that rarity. */
	public static inline final LEGENDARY = 4;

	/** Kinds of enemies at once. */
	public static inline final GROUPS = 6;

	/** The most of one kind. */
	public static inline final CROWD = 20;

	/** Each of these many heroes keeps the skin chosen for it. */
	static inline final HEROES = 8;

	static inline final FIRST_HERO = 101;

	/** The first boosters: Attack Power-Up and Attack Speed-Up. */
	static inline final ATTACK_UP = 70006;

	static inline final SPEED_UP = 70007;

	/** The enemy's own defense, after the ones of the list below. */
	static inline final OWN = 9;

	/** Up to here a weapon's damage is one of the rolls, above it the damage itself. */
	static inline final ROLLS = 9;

	/** Each hero has this many skills, with up to so many points in each. */
	public static inline final SKILLS = 4;

	static inline final TRAINED = 75;

	/** How long the buffs of their page last: until they are taken off, their own time, or the player's. */
	public static inline final ENDLESS = 0;

	public static inline final REAL = 1;

	static inline final MODIFIERS = "Resources/Art2D/Icons/Modifier/db_icons_modifier.swf";

	static inline final STATS = "Resources/Art2D/Icons/Stats/db_icon_stats.swf";

	/** Weapons go up to this level, and ascended heroes too. */
	static inline final TOP_LEVEL = 150;

	/** The mod's own keys, see `hotkey`. */
	public static inline final OPEN = 0;

	public static inline final LOG = 1;

	public static inline final BOOST = 2;

	var ctx:Context;

	var bound:Array<KeyAction>;

	var game:DBFacade;

	/** The game's tables, as the whole room uses them. */
	public var tables:Tables;

	var picked:Map<String, Int> = new Map();

	var lists:Map<String, Array<Option>> = new Map();

	/** The kind and number of each one with a star. */
	var favorites:Array<Dynamic>;

	/** What each hero had in its weapon slots when another took its place, in the order of `slots`. Null before that. */
	var gear:Array<Dynamic>;

	/** The points each hero has in its skills. Null while they are shared evenly. */
	var skills:Array<Dynamic>;

	/** As they were saved, or the same as `like`. */
	public function new(ctx:Context, bound:Array<KeyAction>, like:Choices) {
		this.ctx = ctx;
		this.bound = bound;
		game = ctx.core.facade;
		if (like != null) {
			tables = like.tables;
			take(like);
			return;
		}
		tables = new Tables(game.gameMaster.mGameMasterJson);
		favorites = ctx.load("favorites");
		if (favorites == null)
			favorites = [];
		gear = ctx.load("weapons");
		if (gear == null)
			gear = [];
		skills = ctx.load("skills");
		if (skills == null)
			skills = [];
		var saved:Array<Dynamic> = ctx.load("choices");
		var names = keys();
		for (i in 0...names.length) {
			var key = names[i];
			var id = saved != null && i < saved.length ? saved[i] : null;
			picked.set(key, id != null && find(key, id) != null ? id : first(key));
			// The weapons that were listed may not have been this hero's
			if (key == "hero")
				lists.remove("type");
		}
		arm();
		forget();
	}

	/** All that is chosen there now. What changes there later does not reach these. */
	public function take(like:Choices):Void {
		for (key in like.picked.keys())
			picked.set(key, like.picked.get(key));
		skills = like.skills.copy();
	}

	/** The hero comes first: the weapons depend on it. */
	function keys():Array<String> {
		var all = ["hero", "level", "health", "defense", "booster0", "booster1", "mana", "life", "buster"];
		for (i in 0...WEAPONS)
			for (kind in ["type", "power", "first", "second", "legend"])
				all.push(kind + i);
		// Last, so that choices saved without it still fit
		all.push("log");
		for (i in 0...WEAPONS)
			all.push("roll" + i);
		for (i in 0...GROUPS) {
			all.push("mob" + i);
			all.push("count" + i);
		}
		for (key in ["floor", "fight", "wave", "hurt", "pet", "heroes", "order", "only"])
			all.push(key);
		for (i in 0...HEROES)
			all.push("skin" + i);
		for (key in ["rampage", "bars", "stand", "lasts", "seconds"])
			all.push(key);
		return all.concat(Boosts.kept()).concat(["cooldown", "charge", "potion"]);
	}

	/** Everything about the weapons, each one's kind before its damage. */
	function slots():Array<String> {
		var all:Array<String> = [];
		for (i in 0...WEAPONS)
			for (kind in ["type", "power", "first", "second", "legend", "roll"])
				all.push(kind + i);
		return all;
	}

	public function save():Void {
		ctx.save("choices", [for (key in keys()) get(key)]);
		ctx.save("weapons", gear);
		ctx.save("skills", skills);
	}

	/** "skin" alone is the one of the chosen hero. */
	function place(key:String):String
		return key == "skin" ? "skin" + (picked.get("hero") - FIRST_HERO) : key;

	public function get(key:String):Int
		return kind(key) == "skill" ? points()[at(key)] : picked.get(place(key));

	public function set(key:String, id:Int):Void {
		if (kind(key) == "skill") {
			var all = points();
			all[at(key)] = id;
			skills[get("hero") - FIRST_HERO] = all;
			return;
		}
		if (key != "hero") {
			picked.set(place(key), id);
			if (kind(key) == "type")
				arm();
			return;
		}
		var names = slots();
		gear[get("hero") - FIRST_HERO] = [for (name in names) get(name)];
		picked.set("hero", id);
		lists.remove("type");
		var kept:Array<Dynamic> = gear[id - FIRST_HERO];
		for (i in 0...names.length) {
			var name = names[i];
			picked.set(name, kept != null && kept[i] != null && find(name, kept[i]) != null ? kept[i] : first(name));
		}
		arm();
	}

	/** The game fails at each key that a hero without any weapon presses: one always stays. */
	function arm():Void {
		for (i in 0...WEAPONS)
			if (get("type" + i) != 0)
				return;
		picked.set("type0", first("type0"));
	}

	// ---- the hero's skills

	/** The number at the end of a key. */
	static function at(key:String):Int
		return Std.parseInt(key.charAt(key.length - 1));

	/** All the points that the hero has at its level. */
	public function earned():Int {
		var hero:GMHero = game.gameMaster.heroById.itemFor(get("hero"));
		return hero.getTotalStatFromIndex(get("level") - 1);
	}

	/** The points in each of the hero's skills, no more in all than its level gives. */
	public function points():Array<Int> {
		var left = earned();
		var own:Array<Dynamic> = skills[get("hero") - FIRST_HERO];
		if (own == null)
			return [for (i in 0...SKILLS) Std.int((left + SKILLS - 1 - i) / SKILLS)];
		var all:Array<Int> = [];
		for (one in own) {
			var some = Std.int(Math.min(one, left));
			left -= some;
			all.push(some);
		}
		return all;
	}

	/** The points that are not in any skill yet. */
	public function spare():Int {
		var left = earned();
		for (some in points())
			left -= some;
		return left;
	}

	/** All points shared evenly again, or none in any skill. */
	public function share(evenly:Bool):Void
		skills[get("hero") - FIRST_HERO] = evenly ? null : [for (i in 0...SKILLS) 0];

	/** One of the hero's skills: its name, its picture and what it is for. */
	public function skill(which:Int):Option {
		var constant = trains(which)[0];
		var row = tables.byConstant("Stats", constant);
		if (row == null)
			row = tables.byConstant("SuperStats", constant);
		return new Option(which, GameMasterLocale.getGameMasterSubString("STATS_NAME", constant), row.Description, STATS, row.IconName);
	}

	/** The game's word for a skill of the hero, and what each point gives. */
	function trains(which:Int):Array<Dynamic> {
		var row = tables.byId("Hero", get("hero"));
		return [Reflect.field(row, "StatUpgrade" + (which + 1)), Reflect.field(row, "AmtStat" + (which + 1))];
	}

	/** In the game's own words: what so many points give, and what one more would. */
	function trained(which:Int, points:Int):String {
		var parts = trains(which);
		var words = new UIStatUpgradeDifferenceHelper(game);
		words.configure(parts[0], parts[1]);
		words.statAmount = points;
		var text = words.description;
		words.destroy();
		return text;
	}

	// ---- buffs

	/** The ones to start with, and how many of each. */
	public function boosts():Array<String>
		return Boosts.kept().filter(function(key) return get(key) > 0);

	/** In seconds: below 0 for one that never ends, 0 for its own time. */
	public function lasting():Int
		return get("lasts") == ENDLESS ? -1 : get("lasts") == REAL ? 0 : get("seconds");

	/** One of the mod's keys as the player has it in the game's settings. It may have none there. */
	public function hotkey(which:Int):String {
		var name = bound[which].label;
		return name == "" ? "Its key" : StringTools.replace(name, "SHIFT+", "Shift + ");
	}

	/** A buff's row in the game's table. */
	public function buff(key:String):Dynamic
		return tables.byConstant("Buff", key.substr(5));

	/** One of the buffs of their page: its name, its picture and what it does with so many stacks. */
	public function boost(key:String):Option {
		var row = buff(key);
		var by = Boosts.giver(row.Constant);
		return new Option(0, by != null ? tables.byConstant(by[0], by[1]).Name : GameMasterLocale.getGameMasterSubString("BUFF_NAME", row.Constant), Boosts.tell(row, Std.int(Math.max(1, get(key)))) + " It lasts " + row.Duration
			+ " seconds in the game.", row.IconSwf, row.IconName);
	}

	// ---- enemies

	/** Nobody is in the room. */
	public function empty():Void
		for (i in 0...GROUPS) {
			picked.set("mob" + i, 0);
			picked.set("count" + i, 1);
		}

	/** One of the game's own hordes takes every place, with the health and the defense each has there. */
	public function gather(horde:Int):Void {
		var members = members(horde);
		for (i in 0...GROUPS) {
			picked.set("mob" + i, i < members.length ? members[i][0] : 0);
			picked.set("count" + i, i < members.length ? members[i][1] : 1);
		}
		picked.set("health", 0);
		picked.set("defense", OWN);
	}

	/** The kinds of enemies chosen, and the pet. */
	public function mobs():Array<Dynamic> {
		var all:Array<Dynamic> = [];
		for (i in 0...GROUPS) {
			var id = get("mob" + i);
			if (id != 0 && all.indexOf(id) < 0)
				all.push(id);
		}
		if (get("pet") != 0)
			all.push(get("pet"));
		return all;
	}

	public function now(key:String):Option
		return find(key, get(key));

	function find(key:String, id:Int):Option {
		for (option in options(key))
			if (option.id == id)
				return option;
		return typed(key) && id > ROLLS ? new Option(id, amount(id)) : null;
	}

	/** The key without its weapon's or slot's number, or without the buff's name. */
	public function kind(key:String):String {
		if (key.indexOf(":") > 0)
			return key.split(":")[0];
		var last = key.charCodeAt(key.length - 1);
		return last >= 48 && last <= 57 ? key.substr(0, key.length - 1) : key;
	}

	function first(key:String):Int {
		return switch (kind(key)) {
			case "hero": FIRST_HERO;
			case "level", "power": TOP_LEVEL;
			case "hurt": 100;
			case "defense": OWN;
			case "mana", "life", "buster", "log", "count", "floor", "heroes", "only", "rampage", "bars", "stand": 1;
			case "wave": 3;
			case "seconds": 30;
			// The dragon of the last boss
			case "mob": key == "mob0" ? 402 : 0;
			case "booster": key == "booster0" ? ATTACK_UP : SPEED_UP;
			case "type", "first", "second", "legend", "roll": Presets.of(get("hero") - FIRST_HERO, at(key), kind(key));
			case "skin":
				var hero:GMHero = game.gameMaster.heroById.itemFor(FIRST_HERO + Std.parseInt(key.charAt(4)));
				game.gameMaster.getSkinByConstant(hero.DefaultSkin).Id;
			default: 0;
		}
	}

	/** A horde's enemies: the game's number for each, how many, and its name. */
	public function members(horde:Int):Array<Array<Dynamic>>
		return Mobs.horde(game.gameMaster.mGameMasterJson, horde);

	/** What makes a weapon's background. */
	public function rarity():GMRarity
		return game.gameMaster.rarityById.itemFor(LEGENDARY);

	/** The lists that stay the same while the choices are open are made once. */
	public function options(key:String):Array<Option> {
		var name = kind(key);
		if (name == "roll" || name == "buff")
			return list(key);
		var all = lists.get(name);
		if (all == null) {
			all = list(key);
			lists.set(name, all);
		}
		return all;
	}

	/** Nobody looks at the lists any more. */
	public function forget():Void
		lists = new Map();

	function list(key:String):Array<Option> {
		var master = game.gameMaster;
		var none = new Option(0, "None");
		var all:Array<Option> = [];
		switch (kind(key)) {
			case "hero":
				for (hero in master.Heroes)
					all.push(new Option(hero.Id, hero.Name, hero.StoreDescription.split(".")[0] + ". The ultimate is " + ultimate(hero.Id) + ".", hero.IconSwfFilepath, hero.mIconName));
			case "skin":
				for (skin in master.Skins) {
					var hero:GMHero = master.heroByConstant.itemFor(skin.ForHero);
					var one = new Option(skin.Id, skin.Name, "For the " + hero.Name, skin.IconSwfFilepath, skin.IconName);
					one.kind = skin.ForHero;
					all.push(one);
				}
			case "level", "power":
				for (level in 1...TOP_LEVEL + 1)
					all.push(new Option(level, Std.string(level)));
			case "floor":
				for (floor in 1...Scale.FLOORS + 1)
					all.push(new Option(floor, "Floor " + floor));
			case "heroes":
				for (many in 1...Scale.HEROES + 1)
					all.push(new Option(many, many == 1 ? "1 hero" : many + " heroes", Scale.partyWords(master.mGameMasterJson, many)));
			case "rampage":
				all = [new Option(1, "Ultimate Rampage", "Enemies get stronger with each floor. How many heroes are there changes nothing"),
					new Option(0, "Normal dungeon", "Enemies get stronger with each hero in the party")];
			case "skill":
				all = [new Option(0, "0"), new Option(TRAINED, Std.string(TRAINED))];
			case "seconds":
				for (many in 1...601)
					all.push(new Option(many, many + " s"));
			case "lasts":
				all = [new Option(ENDLESS, "Never ends"), new Option(REAL, "Real time"), new Option(2, "Own time")];
			case "buff":
				for (many in 0...Std.int(Skill.number(buff(key).MaxStacks, 1)) + 1)
					all.push(new Option(many, Std.string(many)));
			case "health":
				all = [new Option(0, "Its own", "What it has in the game there"), new Option(1000, "1k"), new Option(10000, "10k"), new Option(100000, "100k"), new Option(1000000, "1M"),
					new Option(10000000, "10M"), new Option(100000000, "100M"), new Option(1000000000, "1B")];
			case "defense":
				var rows = DEFENSES;
				all.push(new Option(OWN, "Its own", "What each enemy has in the game"));
				for (i in 0...rows.length)
					all.push(new Option(i, i == 0 ? "None" : "Like " + rows[i][0], rows[i][4]));
			case "roll":
				var slot = Std.parseInt(key.charAt(4));
				var names = ["highest", "middle", "lowest"];
				for (i in 0...names.length)
					all.push(new Option(i, amount(roll(weaponOf(slot), get("power" + slot), i)) + " (" + names[i] + ")", "The " + names[i] + " this weapon can have at its level"));
			case "mob":
				all = [none].concat(Mobs.options(master.mGameMasterJson));
			case "pet":
				all = [none].concat(Mobs.pets(master.mGameMasterJson));
			case "horde":
				all = Mobs.hordes(master.mGameMasterJson);
			case "count":
				for (many in 1...CROWD + 1)
					all.push(new Option(many, Std.string(many)));
			case "hurt":
				for (part in [0, 10, 25, 50, 100, 200, 300, 500, 1000])
					all.push(new Option(part, part + "%"));
			case "wave":
				for (many in [1, 3, 5, 10, 30])
					all.push(new Option(many, "After " + many + " s"));
			case "mana", "life", "buster", "cooldown", "charge", "potion", "log", "fight", "order", "only", "bars", "stand":
				all = [new Option(0, "Off"), new Option(1, "On")];
			case "type":
				var hero:GMHero = master.heroById.itemFor(get("hero"));
				all.push(none);
				for (weapon in master.WeaponItems)
					if (weapon.Constant.indexOf("HERO_") == 0 && hero.AllowedWeapons.hasKey(weapon.MasterType))
						all.push(new Option(weapon.Id, named(weapon), about(weapon), null, null,
							[weapon.Name, weapon.MasterType, weapon.ClassType, weapon.HoldTitle].join(" ")));
			case "first", "second":
				all.push(none);
				for (modifier in master.Modifiers) {
					var one = new Option(modifier.Id, modifier.Name + " " + modifier.MODIFIER_LEVEL, modifier.Description, MODIFIERS, modifier.IconName,
						modifier.MODIFIER_TYPE);
					// The only one with two names
					one.kind = modifier.MODIFIER_TYPE == "CHARGE_REDUC" ? "CHARGE_TIME_REDUCTION" : modifier.MODIFIER_TYPE;
					all.push(one);
				}
			case "legend":
				// No "None" here: without one, the game does not show the weapon as legendary
				for (modifier in master.LegendaryModifiers)
					all.push(new Option(modifier.Id, modifier.Name, modifier.Description, MODIFIERS, modifier.IconName));
			case "booster":
				all.push(none);
				// Below are the coin and XP boosters and the revive bombs, which do nothing here
				for (item in master.Stackables)
					if (item.Id >= 70000)
						all.push(new Option(item.Id, item.Name, item.Description, item.UISwfFilepath, item.IconName));
			default:
		}
		return all;
	}

	/** Monsters' defenses against melee, shooting and magic, as the game's table has them: 0.5 halves a hit, -1 doubles it. */
	static final DEFENSES:Array<Array<Dynamic>> = [
		["None", 0, 0, 0, "Every hit does its full damage"],
		["Juggernaut", 0.5, 0.5, 0, "Half damage from melee and shooting"],
		["Nemesis", 0.5, 0.5, 0.5, "Half damage from everything"],
		["Skeleton Warrior", -1, 0, 0.5, "Double damage from melee, half from magic"],
		["Specter", 0.5, 0, -1, "Half damage from melee, double from magic"],
		["Ice Imp", 0.5, -1, 0, "Half damage from melee, double from shooting"],
		["Savage", -1, 0.5, 0, "Double damage from melee, half from shooting"],
		["Raptor", 0, -1, 0.5, "Double damage from shooting, half from magic"],
		["Papa Yeti", 0.5, 0.5, -1, "Half damage from melee and shooting, double from magic"]
	];

	/** An enemy's defense against melee (0), shooting (1) or magic (2). */
	public function defense(npc:NPCGameObject, against:Int):Float {
		var part = DBGlobal.MELEE_DEF + against;
		var own:Float = get("defense") == OWN ? npc.stats.values[part] : DEFENSES[get("defense")][against + 1];
		// Some buffs lower or raise it
		return own + npc.buffHandler.multiplier.values[part];
	}

	/** Whether any number can be typed for it. */
	public function typed(key:String):Bool
		return kind(key) == "roll" || key == "health";

	/** How far one step of its big buttons goes, 0 for what is not raised and lowered. */
	public function leap(key:String):Int {
		return switch (kind(key)) {
			case "level", "power", "skill", "seconds": 10;
			case "floor", "buff": 5;
			default: 0;
		}
	}

	/** Whether its list is long enough for a search, an order and favorites. */
	public function searched(key:String):Bool
		return ["type", "first", "second", "legend", "booster", "mob", "pet", "horde", "skin"].indexOf(kind(key)) >= 0;

	/** The kinds of modifiers that the game gives to the weapon in a slot, none for its vintage ones. */
	public function allowed(slot:Int):Array<String> {
		var row = tables.byId("WeaponItem", get("type" + slot));
		return row == null ? [] : Reflect.fields(row).filter(function(name) return Reflect.field(row, name) == true);
	}

	/** On the page of skins: only the chosen hero's, and pets like the chosen one. All pets while there is none. */
	public function wears(key:String, option:Option):Bool {
		if (key == "skin")
			return option.kind == game.gameMaster.heroById.itemFor(get("hero")).Constant;
		return get("pet") == 0 || option.id == 0 || option.kind == now("pet").kind;
	}

	/** The most its big buttons go up to: a skill takes no more than the points that are left. */
	public function most(key:String):Int {
		var all = options(key);
		var top = all[all.length - 1].id;
		return kind(key) == "skill" ? Std.int(Math.min(top, get(key) + spare())) : top;
	}

	/** The health of an enemy in the game, where the player trains. */
	public function health(row:Dynamic):Int
		return Scale.health(game.gameMaster, row, get("rampage") == 1, get("heroes"), get("floor"));

	/** What multiplies an enemy's melee (0), shooting (1) or magic (2) attack there. */
	public function fury(against:Int):Float
		return Scale.damage(game.gameMaster.mGameMasterJson, get("rampage") == 1, get("heroes"), get("floor"), against);

	/** What a floor of Ultimate Rampage multiplies, to read: the enemies' health and their damage. */
	public function floorTimes(floor:Int):Array<Float>
		return [for (times in Scale.floorTimes(game.gameMaster.mGameMasterJson, floor)) Math.round(times * 100) / 100];

	/** What so many heroes multiply: the enemies' health, and their melee, shooting and magic damage. */
	public function multipliers(heroes:Int):Array<Float>
		return Scale.times(game.gameMaster.mGameMasterJson, heroes);

	/** The large picture of the chosen skin. */
	public function portrait():Option {
		var skin = game.gameMaster.getSkinByType(get("skin"));
		return new Option(skin.Id, skin.Name, "", skin.PortraitName, skin.PortraitClassName);
	}

	/** What a number to raise or lower means now. */
	public function says(key:String, value:Int):String {
		if (key == "floor") {
			var times = floorTimes(value);
			return "The enemies have x" + times[0] + " health and x" + times[1] + " damage.";
		}
		if (key == "heroes")
			return get("rampage") == 1 ? "Ultimate Rampage is on. There the number of heroes changes nothing." : now(key).note;
		if (kind(key) == "skill") {
			var which = at(key);
			return ~/[.!]*$/.replace(skill(which).note, ".") + "\n\n" + trained(which, value) + "\n\n" + spare() + " of " + earned() + " points left. Each level gives two.";
		}
		if (kind(key) == "buff")
			return value == 0 ? "Off." : Boosts.tell(buff(key), value) + "\n\nIn the game, the charm gives one of these for each enemy it hits, up to " + most(key) + ".";
		if (key == "seconds")
			return "How long each buff lasts once the training starts. " + hotkey(BOOST) + " starts them again. You can change that key in the game's settings.";
		if (kind(key) != "power")
			return "";
		var slot = Std.parseInt(key.charAt(5));
		var chosen = get("roll" + slot);
		var weapon = weaponOf(slot);
		if (weapon == null)
			return "";
		return chosen > ROLLS ? "The damage stays at the " + amount(chosen) + " you typed" : amount(roll(weapon, value, chosen)) + " damage at this level";
	}

	/** Everything about an enemy, for its card. */
	public function enemy(id:Int):String {
		var set = get("health");
		return Mobs.tell(game, id, this) + (set == 0 ? "" : "\nYou set its health to " + amount(set) + ".");
	}

	function ultimate(hero:Int):String
		return game.gameMaster.attackByConstant.itemFor(tables.byId("Hero", hero).DBuster1).Name;

	/** Both modifiers and both boosters have the same favorites. */
	function star(key:String, id:Int):String {
		var name = kind(key);
		return (name == "second" ? "first" : name) + " " + id;
	}

	public function starred(key:String, id:Int):Bool
		return favorites.indexOf(star(key, id)) >= 0;

	/** Gives a star or takes it back. */
	public function favor(key:String, id:Int):Void {
		if (!favorites.remove(star(key, id)))
			favorites.push(star(key, id));
		ctx.save("favorites", favorites);
	}

	/** With a comma every three digits. */
	public static function amount(value:Float):String {
		var digits = Std.string(Math.fround(value));
		var text = "";
		for (i in 0...digits.length)
			text += (i > 0 && (digits.length - i) % 3 == 0 ? "," : "") + digits.charAt(i);
		return text;
	}

	static function about(weapon:GMWeaponItem):String
		return weapon.TapDescription + (hold(weapon) == "" ? "" : "\nHold for " + hold(weapon) + ". " + weapon.HoldDescription);

	public static function named(weapon:GMWeaponItem):String
		return Option.tidy(look(weapon).Name);

	/** The name of its charged attack, "" without one. One has dots at its end. */
	public static function hold(weapon:GMWeaponItem):String
		return weapon.HoldTitle == null ? "" : ~/[. ]+$/.replace(weapon.HoldTitle, "");

	/** The name and picture a legendary one has in the game. */
	public static function look(weapon:GMWeaponItem):GMWeaponAesthetic
		return weapon.getWeaponAesthetic(100, true);

	/** Null for none: the game's own table gives something else for a number it does not have. */
	public function weaponById(id:Int):GMWeaponItem
		return id == 0 ? null : game.gameMaster.weaponItemById.itemFor(id);

	public function weaponOf(slot:Int):GMWeaponItem
		return weaponById(get("type" + slot));

	public function power(slot:Int):Int
		return powerOf(weaponOf(slot), slot);

	/** The damage a weapon has in a slot: a roll at the slot's level, or the number typed for it. */
	public function powerOf(weapon:GMWeaponItem, slot:Int):Int {
		var chosen = get("roll" + slot);
		return weapon == null ? 0 : chosen > ROLLS ? chosen : roll(weapon, get("power" + slot), chosen);
	}

	/**
	 * By the rule that fits 500 of the players' own legendary weapons: each has up to 2.5% more (0) or less (2) than the
	 * middle (1).
	 */
	function roll(weapon:GMWeaponItem, level:Int, which:Int):Int {
		if (weapon == null)
			return 0;
		var rarity:GMRarity = game.gameMaster.rarityById.itemFor(LEGENDARY);
		var grown = weapon.Power * (1 + Math.pow(level, weapon.ScalingFactor) / 10);
		return Std.int((grown * rarity.BasePowerScale + rarity.BasePowerConstant) * (1.025 - 0.025 * which));
	}
}
