package mods.training_floor;

import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** The right side of the choices: everything there is for the part chosen at the left, with a search. It stays open for the next try. */
class Picker {
	static inline final GAP = 8;

	/** Each kind of modifier has this many, one after the other in the game's table. It goes by the name of the highest, the one that shows. */
	static inline final LEVELS = 5;

	/** How tall "None" is, over the whole width at the top. */
	static inline final NONE = 50;

	/** Room at the right of an option for its star. */
	static inline final STAR = 46;

	/** What is shown now, null for nothing. */
	public var key:String;

	public var title:String;

	var root:Sprite;

	var kit:Kit;

	var choices:Choices;

	var faces:Faces;

	/** Takes the key and what was chosen for it. */
	var pick:String->Int->Void;

	var wide:Float;

	var high:Float;

	var body:Sprite;

	var box:ScrollBox;

	var rows:Array<Row> = [];

	var across = 1;

	var tall = 0.0;

	/** For a number to raise and lower, instead of a list. */
	var stepper:Stepper;

	/** The search and what goes with it, null for a list without. */
	var bar:Bar;

	/** What was typed in the search of each kind of list, and whether it showed only favorites. They stay until the pages close. */
	var asked:Map<String, String> = new Map();

	var starred:Map<String, Bool> = new Map();

	/** The last of a list of numbers, for one of the player's own, and where it is typed. */
	var own:Row;

	var typed:TextField;

	/** What is under the list of hero multipliers. */
	var under:Sprite;

	public function new(kit:Kit, choices:Choices, faces:Faces, x:Float, y:Float, wide:Float, high:Float, into:Sprite, pick:String->Int->Void) {
		this.kit = kit;
		this.choices = choices;
		this.faces = faces;
		this.wide = wide;
		this.high = high;
		this.pick = pick;
		root = new Sprite();
		root.x = x;
		root.y = y;
		Kit.frame(root.graphics, 0, 0, wide, high);
		into.addChild(root);
	}

	public function clear():Void {
		key = null;
		rows = [];
		faces.rest();
		if (body == null)
			return;
		if (stepper != null)
			stepper.stop();
		stepper = null;
		Kit.release(body);
		root.removeChild(body);
		body = null;
		box = null;
		bar = null;
		under = null;
		own = null;
		typed = null;
	}

	/** Shows the options of a choice under its title, with `worn` only the looks for what is chosen now. */
	public function open(title:String, key:String, worn:Bool):Void {
		clear();
		kit.balloon.clear();
		kit.tell("");
		this.key = key;
		this.title = title;
		body = new Sprite();
		root.addChild(body);
		var kind = choices.kind(key);
		var modifier = kind == "first" || kind == "second";
		kit.heading(title, 16, 8, wide - (modifier ? 306 : 32), 24, body);
		if (choices.leap(key) > 0) {
			stepper = new Stepper(kit, choices, key, wide, body, function(value) pick(key, value));
			return;
		}
		layout(kind);
		var from = 50;
		if (choices.searched(key)) {
			search();
			from = 100;
		}
		if (modifier) {
			var tool = new Sprite();
			body.addChild(tool);
			only(tool);
		}
		box = new ScrollBox(14, from, wide - 24, high - from - 12);
		box.moved = seen;
		body.addChild(box);
		var all = choices.options(key);
		if (modifier)
			modifiers(all);
		else
			for (option in all)
				if (!worn || choices.wears(key, option))
					row(kind, option);
		if (choices.typed(key))
			custom();
		if (bar != null && asked.exists(same()))
			bar.again(asked.get(same()), starred.get(same()));
		arrange();
		if (kind == "heroes") {
			under = new Sprite();
			body.addChild(under);
			mark();
		}
		// Those with a search start at the top, where the favorites are
		if (bar != null)
			return;
		var now = choices.get(key);
		for (one in rows)
			if (one.ids.indexOf(now) >= 0 && one.tile.y > 0)
				box.reveal(one.tile.y, one.tile.y + tall);
	}

	/** How many side by side, and how tall. */
	function layout(kind:String):Void {
		across = kind == "type" || kind == "mob" ? 2 : 1;
		tall = switch (kind) {
			case "type": 118;
			case "mob", "skin": 100;
			case "horde": 118;
			case "first", "second", "legend", "booster", "pet": 84;
			default: 64;
		}
	}

	/** Any number of the player's own, taken while it is typed. A click on the row starts that. */
	function custom():Void {
		own = make([-1], "Custom", "", function(one) {
			one.tile.mouseChildren = true;
			kit.label("Custom", 14, tall / 2 - 14, 110, 18, 0xFFFFFF, one.tile);
			// The tile draws itself again under the mouse, and the box is not to go with that
			var place = new Sprite();
			one.tile.addChild(place);
			typed = kit.field("Click and type any number", 130, tall / 2 - 19, one.tile.wide - 144, 9, true, place, function(value) {
				// A shorter one would be one of the rolls
				if (value.length > 1 && Std.parseInt(value) >= 10)
					pick(key, Std.parseInt(value));
			}, function(_) place.stage.focus = null);
			if (!one.tile.lit)
				return;
			typed.text = Std.string(choices.get(key));
			typed.dispatchEvent(new Event(Event.CHANGE));
		});
		own.tile.light(chosen(own));
	}

	/** The chosen one, where the custom number is for the ones that are not in the list. */
	function chosen(one:Row):Bool {
		var now = choices.get(key);
		if (one != own)
			return one.ids.indexOf(now) >= 0;
		return rows.filter(function(other) return other != own && other.ids.indexOf(now) >= 0).length == 0;
	}

	/** The two places for a modifier have the same list. */
	function same():String {
		var kind = choices.kind(key);
		return kind == "second" ? "first" : kind;
	}

	function search():Void {
		bar = new Bar(kit, wide - 32, choices.get("order") == 1, function() {
			asked.set(same(), bar.asked);
			starred.set(same(), bar.starred);
			arrange();
			box.top();
		}, function() {
			var back = choices.get("order") == 0;
			choices.set("order", back ? 1 : 0);
			choices.save();
			return back;
		});
		bar.x = 16;
		bar.y = 50;
		body.addChild(bar);
	}

	/** For modifiers: only the ones that the game gives to this weapon, or all with a green or a red line. */
	function only(into:Sprite):Void {
		into.removeChildren();
		kit.balloon.clear();
		var on = choices.get("only") == 1;
		kit.about(kit.toggle("Only for this weapon", "sword", wide - 286, 8, 270, 36, on, into, function() {
			choices.set("only", on ? 0 : 1);
			choices.save();
			only(into);
			arrange();
			box.top();
		}), "Only for this weapon", "On, the list has only the modifiers that this weapon can have in the game. Off, it has all of them, with a green line on those and a red line on the others.");
	}

	// ---- the options

	function make(ids:Array<Int>, name:String, words:String, draw:Row->Void):Row {
		var none = ids[0] == 0 && choices.searched(key);
		var width = none ? box.inner : (box.inner - (across - 1) * GAP) / across;
		var one = new Row(ids, name, words, draw);
		one.tile = new Tile(0, 0, width, none ? NONE : tall, false, function() {
			if (one == own) {
				one.tile.stage.focus = typed;
				// What was typed before counts again
				typed.dispatchEvent(new Event(Event.CHANGE));
			} else
				pick(key, ids[ids.length - 1]);
		});
		one.tile.visible = false;
		rows.push(one);
		box.content.addChild(one.tile);
		if (choices.kind(key) != "horde")
			one.tile.light(chosen(one));
		return one;
	}

	function row(kind:String, option:Option):Void {
		var one = make([option.id], option.label, option.words, function(one) {
			if (option.id == 0 && choices.searched(key))
				none(one.tile);
			else if (kind == "type")
				weapon(one, option);
			else if (kind == "horde")
				horde(one, option);
			else
				plain(one, option, kind);
		});
		if (kind == "mob" && option.id != 0)
			kit.tells(one.tile, option.label, function() return choices.enemy(option.id));
		else if (choices.searched(key))
			kit.about(one.tile, option.label, option.note);
	}

	/** Takes out what is chosen. */
	function none(tile:Tile):Void {
		Kit.icon("clear", tile.wide / 2 - 34, tile.high / 2, 24, Kit.DIM, tile);
		kit.label("None", tile.wide / 2 - 14, tile.high / 2 - 14, 100, 18, 0xFFFFFF, tile);
	}

	/** In the middle of its tile. */
	function number(tile:Tile, value:String, y:Float):Void {
		var field = kit.label(value, 0, y, tile.wide, 17, 0xFFFFFF, tile);
		field.x = (tile.wide - field.textWidth) / 2 - 2;
	}

	/** A picture, the name, and what it does. */
	function plain(one:Row, option:Option, kind:String):Void {
		var tile = one.tile;
		var left = 14.0;
		if (tall > 64) {
			var size = tall - 14;
			left = size + 18;
			if (kind == "mob")
				faces.add(option.id, size, Kit.spot(8 + size / 2, tall / 2, tile));
			else
				kit.face(option, "other", size - 6, 8 + size / 2, tall / 2, tile);
		}
		var room = tile.wide - left - (choices.searched(key) ? STAR : 8);
		// The table under them has what they do
		if (option.note == "" || kind == "heroes") {
			kit.label(option.label, left, tall / 2 - 14, room, 18, 0xFFFFFF, tile);
			return;
		}
		kit.label(option.label, left, tall > 64 ? 8 : 5, room, 18, 0xFFCC00, tile);
		kit.lines(option.note, left, tall > 64 ? 33 : 29, room, tall - (tall > 64 ? 34 : 28), 13, 0xD8CCBC, tile);
	}

	function weapon(one:Row, option:Option):Void {
		var weapon = choices.weaponById(option.id);
		Card.draw(kit, choices, weapon, choices.powerOf(weapon, Std.parseInt(key.charAt(4))), one.tile.wide, tall, STAR - 6, one.tile);
	}

	/** Who is in it, side by side, with how many of each. */
	function horde(one:Row, option:Option):Void {
		kit.label(option.label, 14, 6, one.tile.wide - 60, 18, 0xFFCC00, one.tile);
		var members = choices.members(option.id);
		var step = Math.min(92, (one.tile.wide - 20 - STAR) / members.length);
		for (i in 0...members.length) {
			var x = 12 + step * (i + 0.5);
			faces.add(members[i][0], 74, Kit.spot(x, 70, one.tile));
			var layer = Art.outlined();
			layer.addChild(kit.art.text("x" + members[i][1], x + 12, 88, 40, 16, 0xFFFFFF, true, TextFormatAlign.LEFT));
			one.tile.addChild(layer);
		}
	}

	/** One row for each kind of modifier, with its levels at the right. A click beside them takes the highest. */
	function modifiers(all:Array<Option>):Void {
		row("first", all[0]);
		var from = 1;
		var able = choices.allowed(Std.parseInt(key.charAt(key.length - 1)));
		while (from < all.length) {
			var levels = all.slice(from, from + LEVELS);
			from += LEVELS;
			make([for (level in levels) level.id], levels[levels.length - 1].label, [for (level in levels) level.words].join(" "), function(one) kinds(one, levels)).again = true;
			rows[rows.length - 1].suits = able.indexOf(levels[0].kind) >= 0;
		}
	}

	function kinds(one:Row, levels:Array<Option>):Void {
		var tile = one.tile;
		var now = choices.get(key);
		var about = levels[levels.length - 1];
		for (level in levels)
			if (level.id == now)
				about = level;
		tile.mouseChildren = true;
		kit.about(tile, about.label, about.note);
		var size = tall - 20;
		kit.face(about, "other", size, 10 + size / 2, tall / 2, tile);
		var left = size + 22;
		var chips = LEVELS * 36 + STAR;
		kit.label(about.label, left, 8, tile.wide - left - chips, 18, 0xFFCC00, tile);
		kit.lines(about.note, left, 33, tile.wide - left - chips - 6, tall - 34, 13, 0xD8CCBC, tile);
		for (i in 0...levels.length) {
			var level = levels[i];
			var chip = new Tile(tile.wide - chips + i * 36, tall / 2 - 17, 33, 34, level.id == now, function() pick(key, level.id));
			number(chip, Std.string(i + 1), 5);
			// The row would take its highest
			chip.addEventListener(MouseEvent.CLICK, function(e:MouseEvent) e.stopPropagation());
			kit.about(chip, level.label, level.note);
			tile.addChild(chip);
		}
	}

	/** The chosen one changed: it lights up and the one before goes out. */
	public function mark():Void {
		if (stepper != null)
			stepper.renew();
		if (body == null || choices.kind(key) == "horde")
			return;
		if (under != null)
			PartyTable.draw(kit, choices, 50 + rows.length * (tall + GAP) + 6, wide, under);
		for (one in rows) {
			var on = chosen(one);
			var changed = on != one.tile.lit;
			one.tile.light(on);
			if (one.again && one.done && (on || changed)) {
				one.tile.removeChildren();
				fill(one);
			}
		}
	}

	// ---- the search, the stars and what shows

	/** The options that have every typed word, the favorites first. "None" stays over them. */
	function arrange():Void {
		var words = bar == null ? [] : bar.asked.toLowerCase().split(" ");
		var starred = bar != null && bar.starred;
		var only = choices.get("only") == 1 && choices.kind(key) != "legend";
		var back = choices.get("order") == 1;
		if (choices.searched(key)) {
			for (one in rows) {
				var id = one.ids[one.ids.length - 1];
				one.rank = id == 0 ? 2 : choices.starred(key, id) ? 1 : 0;
			}
			rows.sort(function(a, b) {
				if (a.rank != b.rank)
					return b.rank - a.rank;
				if (a.name == b.name)
					return 0;
				return (a.name < b.name) == back ? 1 : -1;
			});
		}
		var at = 0;
		var top = 0;
		for (one in rows) {
			if (one.rank == 2) {
				top = NONE + GAP;
				continue;
			}
			one.fits = (!starred || one.rank == 1) && (one.suits || !only);
			if (one.again)
				one.tile.ring(only ? -1 : Kit.suits(one.suits));
			for (word in words)
				if (word != "" && one.words.indexOf(word) < 0)
					one.fits = false;
			if (!one.fits) {
				one.tile.visible = false;
				continue;
			}
			one.tile.x = (at % across) * (one.tile.wide + GAP);
			one.tile.y = top + Std.int(at / across) * (tall + GAP);
			at++;
		}
		kit.tell(at > 0 ? "" : starred && bar.asked == "" ? "No favorites here yet. Click the star of the ones you like" : "Nothing here matches that");
		box.fit(top + Math.ceil(at / across) * (tall + GAP) - GAP);
	}

	function fill(one:Row):Void {
		one.done = true;
		one.draw(one);
		var id = one.ids[one.ids.length - 1];
		if (id == 0 || !choices.searched(key))
			return;
		var tile = one.tile;
		tile.mouseChildren = true;
		var star = new Sprite();
		star.x = tile.wide - 24;
		// A weapon has words down to the bottom
		star.y = choices.kind(key) == "type" ? 23 : tall / 2;
		star.buttonMode = true;
		star.tabEnabled = false;
		Bar.star(star, choices.starred(key, id), Kit.DIM, 10.5, true);
		star.addEventListener(MouseEvent.CLICK, function(e:MouseEvent) {
			// The row would take it as chosen
			e.stopPropagation();
			star.stage.focus = null;
			choices.favor(key, id);
			Bar.star(star, choices.starred(key, id), Kit.DIM, 10.5, true);
			arrange();
			kit.tell(choices.starred(key, id) ? "A favorite now. It stays at the top of this list" : "No longer a favorite");
		});
		tile.addChild(star);
	}

	/** Each option is drawn when it first comes into view, and only those in view are on the screen. */
	function seen(top:Float, bottom:Float):Void {
		kit.balloon.clear();
		for (one in rows) {
			if (!one.fits)
				continue;
			var shows = one.tile.y + one.tile.high > top && one.tile.y < bottom;
			if (one.tile.visible != shows)
				one.tile.visible = shows;
			if (shows && !one.done)
				fill(one);
		}
	}
}
