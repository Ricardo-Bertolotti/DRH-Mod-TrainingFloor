package mods.training_floor;

import brain.uI.UIButton;
import dBGlobals.DBGlobal;
import facade.DBFacade;
import haxe.Timer;
import mods.api.Context;
import mods.api.Subscription;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** The choices, over the room: what is chosen at the left, everything there is for one of them at the right. Dropped when closed. */
class Panel {
	static inline final WIDTH = 1600;

	static inline final HEIGHT = 900;

	/** The buttons of the pages are as wide as the left side together. The first has more on it. */
	static inline final FIRST = 288;

	static inline final WIDE = 140;

	static inline final HIGH = 60;

	/** The pages, in the order of their buttons. */
	static inline final HERO = 0;

	static inline final SKILLS = 1;

	static inline final SKINS = 2;

	static inline final BUFFS = 3;

	static inline final ENEMIES = 4;

	/** The game's layer for its popups. There the game's own bar leaves the clicks to the page. */
	static inline final POPUPS = 105;

	public var kit:Kit;

	public var choices:Choices;

	public var faces:Faces;

	var ctx:Context;

	var chosen:Void->Void;

	/** Opens or closes the attack log. */
	var log:Void->Void;

	/** Told when the pages close before the first start. */
	var waits:Void->Void;

	/** Nobody is in the room before the player's first click on Start. */
	var started = false;

	var holder:Sprite;

	var back:Sprite;

	var page:Sprite;

	var left:Sprite;

	var heroes:HeroBar;

	/** The game's own buttons on the page: its cross and the two arrows. */
	var buttons:Array<UIButton> = [];

	var picker:Picker;

	var note:TextField;

	var keys:Subscription;

	var changed = false;

	/** The page that shows. */
	var tab = HERO;

	/** The line around the button of that page, and the page of skills while it is open. */
	var mark:Shape;

	var skills:SkillPage;

	/** How everything works, over the page. Null while it is closed. */
	var help:Help;

	public function new(ctx:Context, kit:Kit, choices:Choices, faces:Faces, chosen:Void->Void, log:Void->Void, waits:Void->Void) {
		this.ctx = ctx;
		this.kit = kit;
		this.choices = choices;
		this.faces = faces;
		this.chosen = chosen;
		this.log = log;
		this.waits = waits;
	}

	public function toggle():Void {
		if (holder == null)
			open();
		else
			leave();
	}

	public function isOpen():Bool
		return holder != null;

	/** Where the game puts its own popups. */
	public static function popups(ctx:Context):DisplayObjectContainer
		return ctx.core.facade.sceneGraphManager.getLayer(POPUPS);

	function open():Void {
		holder = new Sprite();
		// A click here is not an attack
		for (kind in [MouseEvent.MOUSE_DOWN, MouseEvent.RIGHT_MOUSE_DOWN, MouseEvent.MIDDLE_MOUSE_DOWN])
			holder.addEventListener(kind, function(e:MouseEvent) e.stopPropagation());
		back = new Sprite();
		holder.addChild(back);
		page = new Sprite();
		holder.addChild(page);
		board();
		var lines = Art.outlined();
		note = kit.art.text("", 48, 838, 1130, 18, Kit.GOLD, false, TextFormatAlign.LEFT);
		lines.addChild(note);
		page.addChild(lines);
		kit.tell = function(words) if (note != null) note.text = words == "" ? (started ? "Changes start when you close this page" : "The training begins when you click Start") : words;
		kit.tell("");
		left = new Sprite();
		page.addChild(left);
		header();
		heroes = new HeroBar(this, 54, 144, 696, 98, page);
		picker = new Picker(kit, choices, faces, 934, 108, 626, 704, page, pick);
		kit.button("Start", "play", 1290, 826, 270, 52, Kit.GREEN, false, page, start);
		keys = ctx.onKeyDown(function(code) {
			if (code != 27)
				return false;
			if (help != null)
				explain();
			else
				leave();
			return true;
		});
		kit.balloon.put(page, WIDTH, HEIGHT);
		holder.addEventListener(MouseEvent.MOUSE_MOVE, function(_) kit.balloon.follow());
		popups(ctx).addChild(holder);
		popups(ctx).addEventListener(Event.ADDED, covered);
		holder.stage.addEventListener(Event.RESIZE, place);
		place(null);
		show(tab);
	}

	/** The game's own popup, stretched to the page. */
	function board():Void {
		var under = new Sprite();
		page.addChild(under);
		kit.art.board(function(clip:MovieClip) {
			if (clip == null || under.parent == null)
				return;
			for (i in 0...clip.numChildren) {
				var part = clip.getChildAt(i);
				part.visible = part.name == "popup_base";
			}
			var base = clip.getChildByName("popup_base");
			base.scaleX = 1;
			base.scaleY = 1;
			// Its right side is drawn wider than the game says it is
			base.scaleX = (WIDTH - 26) / base.width;
			base.scaleY = HEIGHT / base.height;
			base.x = WIDTH / 2 - 11;
			base.y = HEIGHT / 2;
			under.addChild(clip);
			cross(clip.getChildByName("close"));
		});
	}

	/** The game's own cross, in the corner. */
	function cross(one:DisplayObject):Void {
		if (one == null)
			return;
		one.visible = true;
		var place = new Sprite();
		place.x = WIDTH - 46;
		place.y = 52;
		page.addChild(place);
		Art.set(one, one, 64, place);
		button(cast one, leave);
	}

	/** Makes one of the game's own buttons work as it does in the game. */
	public function button(clip:MovieClip, press:Void->Void):Void {
		var one = new UIButton(ctx.core.facade, clip);
		one.rolloverFilter = DBGlobal.UI_ROLLOVER_FILTER;
		// Not from inside its own event, as the press may end it
		one.releaseCallback = function() Timer.delay(function() if (holder != null) press(), 1);
		buttons.push(one);
	}

	/** The dark behind covers the screen, and the page fits on it. */
	function place(_:Event):Void {
		var stage = holder.stage;
		var from = holder.globalToLocal(stage.localToGlobal(new Point(0, 0)));
		var to = holder.globalToLocal(stage.localToGlobal(new Point(stage.stageWidth, stage.stageHeight)));
		var wide = to.x - from.x;
		var high = to.y - from.y;
		back.graphics.clear();
		back.graphics.beginFill(0x120A04, 0.9);
		back.graphics.drawRect(from.x, from.y, wide, high);
		back.graphics.endFill();
		var scale = Math.min(wide / WIDTH, high / HEIGHT) * 0.94;
		page.scaleX = scale;
		page.scaleY = scale;
		page.x = from.x + (wide - WIDTH * scale) / 2;
		page.y = from.y + (high - HEIGHT * scale) / 2;
	}

	/**
	 * A popup of the game's would open over the choices: they make way for it. What changed is kept for the next time they
	 * close, as a new hero now would close the popup.
	 */
	function covered(e:Event):Void {
		var one:DisplayObject = e.target;
		if (one.parent != popups(ctx) || one == holder)
			return;
		drop();
		choices.save();
		if (!started)
			waits();
	}

	/** Closed by the player: the changes take effect together. */
	function start():Void {
		drop();
		if (started && !changed)
			return;
		started = true;
		changed = false;
		choices.save();
		chosen();
	}

	/** The same with the cross, Escape or the key, except for the first time. */
	function leave():Void {
		if (started) {
			start();
			return;
		}
		drop();
		choices.save();
		waits();
	}

	public function drop():Void {
		if (holder == null)
			return;
		popups(ctx).removeEventListener(Event.ADDED, covered);
		holder.stage.removeEventListener(Event.RESIZE, place);
		Kit.release(holder);
		popups(ctx).removeChild(holder);
		holder = null;
		keys.cancel();
		picker.clear();
		faces.free();
		for (one in buttons)
			one.destroy();
		buttons = [];
		choices.forget();
		if (skills != null)
			skills.end();
		skills = null;
		help = null;
		mark = null;
		kit.balloon.clear();
		page.removeChild(kit.balloon);
		kit.tell = function(_) {};
		back = null;
		page = null;
		left = null;
		heroes = null;
		picker = null;
		note = null;
	}

	// ---- what the pages use

	function show(to:Int):Void {
		tab = to;
		if (skills != null) {
			skills.end();
			page.removeChild(skills);
			skills = null;
		}
		if (to == SKILLS)
			skills = new SkillPage(this, page);
		if (skills != null)
			page.setChildIndex(skills, page.getChildIndex(left) + 1);
		kit.balloon.clear();
		mark.graphics.clear();
		mark.graphics.lineStyle(4, Kit.WHITE);
		mark.graphics.drawRoundRect(at(to), 26, width(to), HIGH, 14, 14);
		if (to == HERO)
			choose("Weapon 1", "type0");
		else if (to == SKILLS)
			choose(choices.skill(0).label, "skill0");
		else if (to == BUFFS)
			choose("Seconds for each buff", "seconds");
		else if (to == SKINS)
			choose("Hero skins", "skin");
		else
			choose("Ready hordes", "horde");
	}

	static function at(tab:Int):Float
		return tab == HERO ? 40 : 48 + FIRST + (tab - 1) * (WIDE + 8);

	static function width(tab:Int):Float
		return tab == HERO ? FIRST : WIDE;

	/** The buttons of the pages, each with a picture of the game's, and the one for help. */
	function header():Void {
		var names = ["HEROES & WEAPONS", "SKILLS", "SKINS", "BUFFS", "ENEMIES"];
		var notes = ["Your hero, weapons, boosters and pet", "Where your hero's training points go", "How your hero and your pet look",
			"Soups, charms and power-ups to start with", "Who you train against"];
		var places:Array<Sprite> = [];
		for (i in 0...names.length) {
			var wide = width(i);
			var one = kit.button("", null, at(i), 26, wide, HIGH, Kit.GREEN, false, page, function() show(i));
			places.push(Kit.spot(28, HIGH / 2, one));
			// The first has a picture on each side
			var room = i == HERO ? wide - 108 : wide - 60;
			var words = kit.label(names[i], 52, 0, room + 6, 18, Kit.WHITE, one);
			words.x = 52 + (room - words.textWidth) / 2 - 2;
			words.y = Kit.level(words, HIGH);
			kit.about(one, i == HERO ? "Heroes & Weapons" : names[i].charAt(0) + names[i].substr(1).toLowerCase(), notes[i]);
			if (i == HERO)
				places.push(Kit.spot(wide - 29, HIGH / 2, one));
		}
		// The weapons' place follows the heroes'
		var arms = places.splice(1, 1)[0];
		kit.art.shop(function(pictures:Array<DisplayObject>) {
			var into = [places[HERO], places[SKINS], arms];
			for (i in 0...into.length)
				if (pictures[i] != null)
					Art.set(pictures[i], pictures[i], i == 1 ? 46 : 50, into[i]);
		});
		var icons = "Resources/Art2D/Icons/";
		kit.art.picture(icons + "Stats/db_icon_stats.swf", "db_icon_melee_atk", 46, places[SKILLS]);
		kit.art.picture(icons + "Buff/db_icons_buff.swf", "icon_buff_attackPower", 46, places[BUFFS]);
		kit.art.picture(icons + "Avatars/db_icon_death.swf", "death_icon", 46, places[ENEMIES]);
		mark = new Shape();
		page.addChild(mark);
		kit.button("How it works", "help", 934, 30, 262, 52, Kit.BLUE, false, page, explain);
	}

	/** Opens or closes the page on how everything works, on the part about the page that shows. */
	function explain():Void {
		if (help != null) {
			page.removeChild(help);
			help = null;
			return;
		}
		kit.balloon.clear();
		help = new Help(this, WIDTH, HEIGHT, tab + 1, explain);
		page.addChild(help);
	}

	/** Whether the options at the right are of this kind. */
	public function picking(kind:String):Bool
		return picker.key != null && choices.kind(picker.key) == kind;

	/** Whether the options at the right are for this one. */
	public function shows(key:String):Bool
		return picker.key == key;

	/** Everything there is for one choice, at the right. */
	public function choose(title:String, key:String):Void {
		// A floor is one of Ultimate Rampage
		if (key == "floor" && choices.get("rampage") == 0) {
			choices.set("rampage", 1);
			changed = true;
		}
		list(title, key);
		redraw();
	}

	/** The page of skins has only those for the chosen hero and pet. */
	function list(title:String, key:String):Void
		picker.open(title, key, tab == SKINS);

	public function set(key:String, id:Int):Void {
		if (choices.get(key) == id)
			return;
		choices.set(key, id);
		changed = true;
		var shown = picker.key;
		var kind = choices.kind(shown);
		// The weapons, what they can have and the skins are the hero's, the damages are the weapon's, and without a pet all of them show
		if (key == "hero" && ["type", "power", "first", "second", "skin"].indexOf(kind) >= 0 || kind == "roll" && key != shown
			|| key == "pet" && id == 0 && tab == SKINS)
			list(picker.title, shown);
		// One of the two counts with it, the other without it
		else if (key == "rampage" && (shown == "floor" || shown == "heroes"))
			list(id == 1 ? "Ultimate Rampage floor" : "Hero multiplier", id == 1 ? "floor" : "heroes");
		// The skill at the right is another one for another hero
		else if (key == "hero" && kind == "skill")
			list(choices.skill(Std.parseInt(shown.charAt(5))).label, shown);
		else
			picker.mark();
		redraw();
	}

	/** Takes every enemy out. */
	public function empty():Void {
		choices.empty();
		touch();
	}

	/** Several choices changed at once. */
	public function touch():Void {
		changed = true;
		picker.mark();
		redraw();
	}

	public function game():DBFacade
		return ctx.core.facade;

	function pick(key:String, id:Int):Void {
		if (key != "horde") {
			set(key, id);
			return;
		}
		choices.gather(id);
		changed = true;
		redraw();
	}

	function redraw():Void {
		Kit.release(left);
		kit.balloon.clear();
		left.removeChildren();
		left.graphics.clear();
		var on = choices.get("log") == 1;
		kit.about(kit.toggle("Attack log", "log", 1208, 30, 262, 52, on, left, function() {
			log();
			redraw();
		}), "Attack log", "What each attack did, on the screen while you fight. " + choices.hotkey(Choices.LOG) + " opens and closes it too.");
		heroes.visible = tab != ENEMIES && tab != BUFFS;
		if (heroes.visible)
			heroes.update();
		if (tab == HERO)
			HeroPage.draw(this, left);
		else if (tab == SKILLS) {
			HeroPage.hero(this, left);
			skills.update();
		} else if (tab == BUFFS)
			BuffPage.draw(this, left);
		else if (tab == SKINS)
			SkinPage.draw(this, left);
		else
			FoePage.draw(this, left);
	}

	/** One choice: its picture, its name, and what it is now, in the color `tone`. A click shows all of them at the right. */
	public function cell(title:String, name:String, key:String, icon:String, x:Float, y:Float, width:Float, height:Float, into:Sprite, ?tone:Int):Tile {
		var option = choices.now(key);
		var tile = new Tile(x, y, width, height, shows(key), function() choose(title, key));
		var kind = choices.kind(key);
		var dim = Kit.DIM;
		if (tone != null || kind == "level" || kind == "power" || kind == "roll") {
			tile.look(tone != null ? tone : kind == "roll" ? Tile.GRAY : Tile.BLUE);
			dim = 0xF4EEE6;
		} else if ((kind == "first" || kind == "second") && option.id != 0)
			tile.ring(Kit.suits(choices.allowed(Std.parseInt(key.charAt(key.length - 1))).indexOf(option.kind) >= 0));
		var size = Math.min(height - 10, 56);
		var narrow = width < 150;
		var big = height > 80;
		if (narrow)
			Kit.icon(icon, 19, height > 60 ? 20 : 13, 14, dim, tile);
		else
			kit.face(option, icon, size, 8 + size / 2, height / 2, tile);
		var from = narrow ? 32.0 : size + 16;
		kit.label(name, from, narrow && height > 60 ? 11 : height / 2 - 22, width - from - 4, 13, dim, tile);
		// The words in brackets of a damage are in its list
		var value = option.label.split(" (")[0];
		if (narrow)
			kit.label(value, 12, big ? 38 : height / 2 - 2, width - 16, big ? 28 : height > 60 ? 20 : 18, Kit.WHITE, tile);
		else
			kit.label(value, from, height / 2 - 4, width - from - 6, 18, Kit.WHITE, tile);
		kit.about(tile, option.label, key == "floor" || key == "heroes" ? choices.says(key, option.id) : option.note);
		into.addChild(tile);
		return tile;
	}

	/** A choice of on and off, changed by the click itself. */
	public function flip(name:String, key:String, icon:String, x:Float, y:Float, width:Float, height:Float, about:String, into:Sprite):Void {
		var on = choices.get(key) == 1;
		kit.about(kit.toggle(name, icon, x, y, width, height, on, into, function() set(key, on ? 0 : 1), tones(key)), name, about);
	}

	/** The color of such a choice while it is on: top, bottom and line. The first ones are as the game's own bars. */
	public static function tones(key:String):Array<Int> {
		return switch (key) {
			case "mana", "rampage": [0x9A4CDB, 0x5A1E94, 0xE0C0FF];
			case "life", "bars": [0xF03A32, 0x9A0C0C, 0xFFC0B8];
			case "buster", "fight": [0xFF8A2A, 0xC04A04, 0xFFD8A8];
			case "stand", "cooldown", "potion": [0x2CB4A0, 0x0C6456, 0xB8F4EA];
			case "charge": [0x2C8BDC, 0x0C4596, 0x8EC2F0];
			default: null;
		}
	}
}
