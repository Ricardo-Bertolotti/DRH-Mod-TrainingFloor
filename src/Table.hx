package mods.training_floor;

import mods.api.Context;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/**
 * The attack log on the screen: what the fight came to, and under it each attack or every weapon side by side. With enough
 * room it shows both. A drag moves it, its corner makes it any size, and a button fills the screen with it. Written only when
 * something changed.
 */
class Table {
	static inline final HEAD = 38;

	/** Room for the totals under the title. */
	static inline final FACTS = 54;

	static inline final SIDE = 10;

	/** The smallest it can be: only the totals. */
	static inline final LEAST_WIDE = 400;

	static inline final LEAST_HIGH = 98;

	/** As it is at first, halfway down the left side, where neither layout of the game's HUD has anything: nine lines. */
	static inline final WIDE = 653;

	static inline final HIGH = 434;

	/** From here on the attacks and the weapons fit side by side. */
	static inline final BOTH = 1400;

	static final VIEWS = ["Summary", "Full log", "Compare"];

	/** A fast weapon hits many times a second: the texts change at most every so many seconds. */
	static inline final EVERY = 0.15;

	static inline final DIM = 0x9A9A9A;

	var ctx:Context;

	var room:Room;

	var kit:Kit;

	var choices:Choices;

	var blows:Blows;

	var look:Look;

	var root:Sprite;

	/** Its parts, made again for another size or view. */
	var body:Sprite;

	/** Its size before the setting for its letters, and whether it fills the screen instead. */
	var wide = 0.0;

	var high = 0.0;

	var full = false;

	/** One of the kinds of `Grid`. */
	var view = Grid.SUMMARY;

	var grids:Array<Grid> = [];

	var totals:Array<TextField> = [];

	/** What is told about the weapon under the mouse. */
	var details:Sprite;

	var told:Build;

	var waiting = false;

	/** Its lines are not up to date, not only what stands under them. */
	var old = false;

	/** Where the mouse was when a drag started, from the log's own corner. */
	var dragX = 0.0;

	var dragY = 0.0;

	/** The line around the size to come, while the corner is dragged. */
	var frame:Shape;

	public function new(ctx:Context, room:Room, kit:Kit, choices:Choices, blows:Blows, look:Look) {
		this.ctx = ctx;
		this.room = room;
		this.kit = kit;
		this.choices = choices;
		this.blows = blows;
		this.look = look;
		blows.changed = function(lines) {
			if (lines) {
				old = true;
				for (grid in grids)
					grid.newest();
			}
			later();
		};
		if (choices.get("log") == 1)
			show();
	}

	public function toggle():Void {
		if (root == null)
			show();
		else
			hide();
		choices.set("log", root == null ? 0 : 1);
		choices.save();
	}

	function show():Void {
		root = new Sprite();
		// One picture for the game to draw, made again only when something in it changes
		root.cacheAsBitmap = true;
		root.addEventListener(MouseEvent.MOUSE_DOWN, grab);
		// Below the other parts of the mods
		ctx.overlay.addChildAt(root, 0);
		var saved:Array<Dynamic> = ctx.load("log");
		var sized = saved != null && saved.length >= 5;
		wide = sized ? saved[2] : WIDE;
		high = sized ? saved[3] : HIGH;
		full = sized && saved[4] == 1;
		if (sized && saved.length > 5)
			view = saved[5];
		root.x = sized ? saved[0] : 0;
		root.y = sized ? saved[1] : (ctx.viewHeight - high * look.scale()) / 2;
		root.visible = Panel.popups(ctx).numChildren == 0;
		Panel.popups(ctx).addEventListener(Event.ADDED, covered);
		Panel.popups(ctx).addEventListener(Event.REMOVED, uncovered);
		build();
	}

	/** The choices or a popup of the game's are open: the log is gone until they close. */
	function covered(e:Event):Void {
		var one:DisplayObject = e.target;
		if (one.parent != Panel.popups(ctx))
			return;
		root.visible = false;
		tell(null);
	}

	function uncovered(e:Event):Void {
		var gone:DisplayObject = e.target;
		// Not the popup's own parts, which come and go as it moves
		if (gone.parent != Panel.popups(ctx))
			return;
		room.later(0.1, function() {
			if (root == null)
				return;
			root.visible = Panel.popups(ctx).numChildren == 0;
			later();
		});
	}

	public function hide():Void {
		if (root == null)
			return;
		drop(null);
		tell(null);
		Panel.popups(ctx).removeEventListener(Event.ADDED, covered);
		Panel.popups(ctx).removeEventListener(Event.REMOVED, uncovered);
		Kit.release(root);
		ctx.overlay.removeChild(root);
		root = null;
		body = null;
		grids = [];
		totals = [];
	}

	// ---- its parts

	/** Makes it again, for another size, view or look. */
	public function build():Void {
		if (root == null)
			return;
		if (body != null) {
			Kit.release(body);
			root.removeChild(body);
		}
		tell(null);
		var scale = look.scale();
		root.scaleX = scale;
		root.scaleY = scale;
		var widest = ctx.viewWidth / scale;
		var highest = ctx.viewHeight / scale;
		wide = Math.max(LEAST_WIDE, Math.min(widest, wide));
		high = Math.max(LEAST_HIGH, Math.min(highest, high));
		var across = full ? widest : wide;
		var down = full ? highest : high;
		if (!full)
			place(root.x, root.y);
		body = new Sprite();
		if (full) {
			body.x = -root.x / scale;
			body.y = -root.y / scale;
		}
		root.addChild(body);
		var g = body.graphics;
		g.lineStyle(1, 0x6A6A6A);
		g.beginFill(0x000000, look.black());
		g.drawRoundRect(0, 0, across, down, full ? 0 : 12, full ? 0 : 12);
		g.endFill();
		var lines = Std.int((down - HEAD - FACTS - Grid.TOP - SIDE) / Grid.LINE);
		// Every attack has the weapons beside it when there is room for both
		var both = view == Grid.FULL && across >= BOTH;
		head(across, lines > 0);
		facts(across);
		grids = [];
		if (lines > 0) {
			var part = both ? (across - 3 * SIDE) / 2 : across - 2 * SIDE;
			var views = both ? [Grid.FULL, Grid.COMPARE] : [view];
			for (one in views) {
				var grid = new Grid(kit, blows, one, part, lines, tell);
				grid.x = SIDE + grids.length * (part + SIDE);
				grid.y = HEAD + FACTS;
				body.addChild(grid);
				grids.push(grid);
			}
		}
		if (!full)
			corner(across, down);
		write(true);
	}

	/** The title and the buttons, with `views` also those for what its lines show. */
	function head(across:Float, views:Bool):Void {
		var g = body.graphics;
		g.lineStyle(1, 0x3A3A3A);
		g.moveTo(0, HEAD);
		g.lineTo(across, HEAD);
		var at = SIDE + 0.0;
		if (across > 560) {
			kit.label("Attack log", at + 2, 7, 120, 18, Kit.WHITE, body);
			at += 122;
		}
		if (views) {
			var part = Math.min(92, (across - 160 - at) / VIEWS.length);
			for (i in 0...VIEWS.length)
				put(VIEWS[i], null, at + i * part, part - 6, view == i, function() turn(i));
			at += VIEWS.length * part + 8;
			if (across > 1060)
				kit.label("Point at a line to see its weapon. The mouse wheel or the gold bar shows more.", at, 10, 480, 14, DIM, body);
		}
		put("Clear", null, across - 152, 66, false, function() {
			blows.clear();
			write(true);
		});
		put("", full ? "small" : "full", across - 80, 32, false, function() {
			full = !full;
			keep();
			build();
		});
		put("", "clear", across - 42, 32, false, toggle);
	}

	function put(words:String, icon:String, x:Float, width:Float, lit:Bool, press:Void->Void):Void {
		var one = button(kit, words, x, 6, width, lit);
		if (icon != null)
			Kit.icon(icon, width / 2, 13.5, 16, Kit.WHITE, one);
		// Not a drag
		one.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent) e.stopPropagation());
		kit.pressed(one, press);
		body.addChild(one);
	}

	/** One of its buttons, for the page of help too. */
	public static function button(kit:Kit, words:String, x:Float, y:Float, width:Float, lit:Bool):Sprite {
		var one = new Sprite();
		one.x = x;
		one.y = y;
		one.graphics.lineStyle(1, lit ? Kit.GOLD : 0x5A5A5A);
		one.graphics.beginFill(lit ? 0x4A3C08 : 0x262626);
		one.graphics.drawRoundRect(0, 0, width, 27, 8, 8);
		one.graphics.endFill();
		var field = kit.art.text(words, 0, 0, width, 15, lit ? Kit.GOLD : Kit.WHITE, false, TextFormatAlign.CENTER);
		Art.fit(field);
		field.y = Kit.level(field, 27);
		one.addChild(field);
		return one;
	}

	function turn(to:Int):Void {
		if (to == view)
			return;
		view = to;
		keep();
		build();
	}

	/** What the fight came to, each in its box. A narrow log has only the first. */
	function facts(across:Float):Void {
		totals = [];
		var names = ["DPS", "Damage", "Attack time", "Attacks", "Per second", "Crits", "Damage taken", "Beaten in"];
		// The first is the one to look at: it has the room of almost two
		var many = Std.int(Math.min(names.length, (across - 2 * SIDE - 70) / 92));
		var part = (across - 2 * SIDE + 6 - 70) / many;
		for (i in 0...many) {
			var x = i == 0 ? SIDE : SIDE + 70 + i * part;
			var room = i == 0 ? part + 70 : part;
			body.graphics.lineStyle(1, i == 0 ? Kit.GOLD : 0x3A3A3A);
			body.graphics.beginFill(i == 0 ? Kit.GOLD : 0xFFFFFF, i == 0 ? 0.13 : 0.07);
			body.graphics.drawRoundRect(x, HEAD + 5, room - 6, FACTS - 10, 8, 8);
			body.graphics.endFill();
			kit.label(names[i], x + 8, i == 0 ? HEAD + 18 : HEAD + 6, room - 16, i == 0 ? 15 : 12, i == 0 ? Kit.GOLD : DIM, body);
			totals.push(i == 0 ? kit.label("", x + 46, HEAD + 9, room - 54, 26, Kit.GOLD, body) : kit.label("", x + 8, HEAD + 19, part - 14, 19, Kit.WHITE, body));
		}
	}

	/** Three small lines to drag it larger or smaller by. */
	function corner(across:Float, down:Float):Void {
		var one = new Sprite();
		one.x = across;
		one.y = down;
		var g = one.graphics;
		g.beginFill(0x000000, 0);
		g.drawRect(-24, -24, 24, 24);
		g.endFill();
		g.lineStyle(2, 0xB0B0B0);
		for (i in 1...4) {
			g.moveTo(-5 * i - 1, -4);
			g.lineTo(-4, -5 * i - 1);
		}
		one.buttonMode = true;
		one.tabEnabled = false;
		one.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent) {
			frame = new Shape();
			body.addChild(frame);
			grab(e);
		});
		body.addChild(one);
	}

	// ---- what it says

	function later():Void {
		// Nobody sees it: it is written once it shows again
		if (waiting || root == null || !root.visible)
			return;
		waiting = true;
		room.later(EVERY, function() {
			waiting = false;
			if (root != null && root.visible)
				write(old);
		});
	}

	function write(lines:Bool):Void {
		if (lines)
			for (grid in grids)
				grid.write();
		old = false;
		var time = blows.time();
		var none = time == 0;
		var facts = [Amount.some(blows.speed()), Amount.some(blows.damage), none ? "-" : Amount.decimals(time, 1) + " s",
			Amount.some(blows.count), none ? "-" : Amount.decimals(blows.shots / time, 2), blows.hits == 0 ? "-" : Amount.percent(blows.criticals, blows.hits), Amount.some(blows.taken),
			blows.stood == 0 ? "-" : Amount.decimals(blows.stood, 1) + " s"];
		for (i in 0...totals.length)
			if (totals[i].text != facts[i])
				totals[i].text = facts[i];
	}

	/** Shows a weapon with everything on it, beside the log, or beside the mouse when the log is over the screen. */
	function tell(one:Build):Void {
		if (one == told)
			return;
		told = one;
		if (details != null)
			ctx.overlay.removeChild(details);
		details = null;
		if (one == null)
			return;
		details = Details.draw(kit, choices, one);
		details.scaleX = root.scaleX;
		details.scaleY = root.scaleY;
		var tall = details.height;
		var below = root.y + high * root.scaleY + 6;
		var x = root.x + 60;
		var y = root.y > tall + 8 ? root.y - tall - 6 : below;
		if (full || y == below && below + tall > ctx.viewHeight) {
			x = root.parent.mouseX + 40;
			y = root.parent.mouseY - tall / 2;
		}
		details.x = Math.max(0, Math.min(ctx.viewWidth - details.width, x));
		details.y = Math.max(0, Math.min(ctx.viewHeight - tall, y));
		ctx.overlay.addChild(details);
	}

	// ---- moving, and its size

	function grab(e:MouseEvent):Void {
		// A click here is not an attack
		e.stopPropagation();
		if (full)
			return;
		tell(null);
		dragX = root.x - root.parent.mouseX;
		dragY = root.y - root.parent.mouseY;
		root.stage.addEventListener(MouseEvent.MOUSE_MOVE, drag, true);
		root.stage.addEventListener(MouseEvent.MOUSE_UP, drop, true);
	}

	function drag(e:MouseEvent):Void {
		if (!e.buttonDown) {
			drop(e);
			return;
		}
		if (frame == null) {
			place(root.parent.mouseX + dragX, root.parent.mouseY + dragY);
			return;
		}
		frame.graphics.clear();
		frame.graphics.lineStyle(2, Kit.GOLD);
		frame.graphics.drawRect(0, 0, Math.max(LEAST_WIDE, root.mouseX), Math.max(LEAST_HIGH, root.mouseY));
	}

	function drop(e:MouseEvent):Void {
		if (root.stage == null)
			return;
		root.stage.removeEventListener(MouseEvent.MOUSE_MOVE, drag, true);
		root.stage.removeEventListener(MouseEvent.MOUSE_UP, drop, true);
		var sized = frame != null;
		frame = null;
		if (e == null)
			return;
		if (sized) {
			wide = root.mouseX;
			high = root.mouseY;
			build();
		}
		keep();
	}

	function keep():Void
		ctx.save("log", [Math.round(root.x), Math.round(root.y), Math.round(wide), Math.round(high), full ? 1 : 0, view]);

	function place(x:Float, y:Float):Void {
		root.x = Math.max(0, Math.min(ctx.viewWidth - wide * root.scaleX, x));
		root.y = Math.max(0, Math.min(ctx.viewHeight - high * root.scaleY, y));
	}
}
