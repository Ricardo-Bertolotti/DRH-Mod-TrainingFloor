package mods.training_floor;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.PixelSnapping;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/** The lines of the attack log: each kind of attack or each weapon, the best first, or every single attack, the newest first. Under each line a bar in the colors of its damage. */
class Grid extends Sprite {
	public static inline final LINE = 30;

	/** What its lines are: kinds of attacks with what matters most, every attack with all there is, or weapons. */
	public static inline final SUMMARY = 0;

	public static inline final FULL = 1;

	public static inline final COMPARE = 2;

	/** Room for the names over the lines. */
	public static inline final TOP = 44;

	static inline final FIRE = 0xFF9A4A;

	static inline final POISON = 0x7ED957;

	static inline final OTHER = 0xD59BFF;

	static inline final DIM = 0x9A9A9A;

	/** The bar to scroll by stands at the right edge of the lines. */
	static inline final BAR = 13;

	static final TYPES = ["Melee", "Range", "Magic", "Power"];

	var kit:Kit;

	var blows:Blows;

	var view:Int;

	var wide:Float;

	var many:Int;

	/** Takes the weapon of the line under the mouse, null for none. */
	var tell:Build->Void;

	var columns:Array<Column>;

	/** For each line: what lights up under the mouse, the weapon's picture, and its modifiers' or the kind of attack. */
	var lines:Array<Sprite> = [];

	var pictures:Array<Bitmap> = [];

	var strips:Array<Bitmap> = [];

	var kinds:Array<Sprite> = [];

	/** The colored bars of all lines. */
	var bars:Shape;

	/** The weapon of each line now. */
	var shown:Array<Build> = [];

	/** Which of all lines these are. */
	var place:TextField;

	var under = -1;

	/** How many of the first are above the first line. */
	var skipped = 0;

	var bar:ScrollBar;

	public function new(kit:Kit, blows:Blows, view:Int, wide:Float, many:Int, tell:Build->Void) {
		super();
		this.kit = kit;
		this.blows = blows;
		this.view = view;
		this.wide = wide;
		this.many = many;
		this.tell = tell;
		columns = view == SUMMARY ? [
			new Column("Attack", "", 170, 0), new Column("Type", "", 70, 2), new Column("Range", "How far", 82, 5), new Column("Dash", "How far", 46, 6), new Column("Times", "How many", 54, 0), new Column("Crits", "How many", 48, 3),
			new Column("Average", "Each time", 76, 1), new Column("Total", "Result", 76, 0), new Column("Share", "Result", 56, 4), new Column("DPS", "Result", 70, 0)
		] : view == COMPARE ? [
			new Column("Weapon", "", 104, 5), new Column("Power", "", 56, 3), new Column("Range", "How far", 82, 1), new Column("Dash", "How far", 46, 1), new Column("Times", "How many", 54, 10), new Column("Rate", "How many", 54, 4), new Column("Hits", "How many", 44, 1), new Column("Crits", "How many", 48, 2),
			new Column("Average", "Each hit", 60, 9), new Column("Best", "Each hit", 60, 11), new Column("Direct", "Damage", 66, 12), new Column("Fire", "Damage", 58, 6),
			new Column("Poison", "Damage", 58, 7), new Column("Other", "Damage", 58, 8), new Column("Total", "Result", 72, 0), new Column("DPS", "Result", 68, 0)
		] : [
			new Column("Attack", "", 150, 0), new Column("Type", "", 70, 1), new Column("Charge", "", 58, 6), new Column("Time", "", 54, 2), new Column("Range", "How far", 82, 1), new Column("Dash", "How far", 46, 1), new Column("Hits", "Count", 40, 1),
			new Column("Crits", "Count", 44, 7), new Column("Direct", "Damage", 66, 8), new Column("Fire", "Damage", 56, 3), new Column("Poison", "Damage", 56, 4),
			new Column("Other", "Damage", 56, 5), new Column("Total", "Result", 70, 0), new Column("DPS", "Result", 66, 0)
		];
		fit(view == COMPARE ? 112 : 58);
		for (i in 0...many)
			line(i);
		frame();
		// It ends above the corner that changes the log's size
		bar = new ScrollBar(BAR, many * LINE - 14, function(to) {
			skipped = Math.round(to);
			write();
		});
		bar.x = wide - 5;
		bar.y = TOP;
		addChild(bar);
		addEventListener(MouseEvent.MOUSE_WHEEL, function(e:MouseEvent) {
			e.stopPropagation();
			skipped += e.delta > 0 ? -3 : 3;
			write();
		});
	}

	/** The newest attacks show again, unless the player is looking for older ones now. */
	public function newest():Void
		if (view == FULL && !bar.dragged())
			skipped = 0;

	// ---- its parts

	/** What has no room is left out, and the others share what is left. */
	function fit(from:Float):Void {
		var room = wide - from - 8;
		var need = 0.0;
		for (one in columns)
			need += one.least;
		while (need > room) {
			var worst = columns[0];
			for (one in columns)
				if (one.spare > worst.spare)
					worst = one;
			if (worst.spare == 0)
				break;
			columns.remove(worst);
			need -= worst.least;
		}
		// The name gets two shares
		var more = Math.max(0, room - need) / (columns.length + 1);
		var at = from;
		for (one in columns) {
			one.x = at;
			one.wide = one.least + (one == columns[0] ? 2 * more : more);
			at += one.wide;
		}
	}

	/** Every group on its own shade, its name over the names of its columns. */
	function frame():Void {
		var tall = TOP + many * LINE;
		var g = graphics;
		var i = 0;
		var dark = false;
		while (i < columns.length) {
			var last = i;
			while (last + 1 < columns.length && columns[last + 1].group == columns[i].group)
				last++;
			var from = i == 0 ? 0 : columns[i].x + 6;
			var to = last == columns.length - 1 ? wide : columns[last].x + columns[last].wide + 6;
			g.beginFill(0xFFFFFF, dark ? 0.02 : 0.07);
			g.drawRect(from, 0, to - from - 2, tall);
			g.endFill();
			addChild(kit.art.text(columns[i].group, from, 3, to - from - 2, 12, DIM, false, TextFormatAlign.CENTER));
			dark = !dark;
			i = last + 1;
		}
		g.lineStyle(1, 0xFFFFFF, 0.25);
		g.moveTo(0, TOP);
		g.lineTo(wide - 2, TOP);
		for (one in columns) {
			var left = one.name == "Attack" || one.name == "Weapon";
			var side = left ? TextFormatAlign.LEFT : TextFormatAlign.RIGHT;
			var color = one.name == "Fire" ? FIRE : one.name == "Poison" ? POISON : one.name == "Other" ? OTHER : one.name == "DPS" ? Kit.GOLD : Kit.WHITE;
			addChild(kit.art.text(one.name, one.x, 20, one.wide, 14, color == Kit.WHITE ? DIM : color, false, side));
			one.field = kit.art.text("", one.x, TOP, one.wide, 15, color, false, side);
			spread(one.field);
			addChild(one.field);
		}
		place = kit.art.text("", 4, 3, columns[0].x + columns[0].wide, 12, DIM, false, TextFormatAlign.LEFT);
		addChild(place);
		bars = new Shape();
		addChild(bars);
	}

	/** As many lines as the log has, each as far from the next as the pictures are. */
	function spread(one:TextField):Void {
		one.multiline = true;
		one.height = many * LINE + 10;
		one.text = "0";
		var format:TextFormat = one.defaultTextFormat;
		format.leading = Math.round(LINE - one.getLineMetrics(0).height);
		one.defaultTextFormat = format;
		one.text = "";
		one.y += 4;
	}

	function line(i:Int):Void {
		var one = new Sprite();
		one.y = TOP + i * LINE;
		one.addEventListener(MouseEvent.ROLL_OVER, function(_) point(i));
		one.addEventListener(MouseEvent.ROLL_OUT, function(_) point(-1));
		addChild(one);
		lines.push(one);
		paint(i);
		pictures.push(room(2, one));
		if (view == COMPARE)
			strips.push(room(32, one));
		else
			kinds.push(Kit.spot(42, LINE / 2 - 1, one));
	}

	function room(x:Float, into:Sprite):Bitmap {
		var one = new Bitmap(null, PixelSnapping.AUTO, true);
		one.x = x;
		one.y = 1;
		into.addChild(one);
		return one;
	}

	/** The whole line feels the mouse, and lights up under it. */
	function paint(i:Int):Void {
		var g = lines[i].graphics;
		g.clear();
		g.beginFill(0xFFFFFF, i == under && i < shown.length ? 0.2 : i % 2 == 1 ? 0.04 : 0);
		g.drawRect(0, 0, wide - 2, LINE);
		g.endFill();
	}

	function point(line:Int):Void {
		var before = under;
		under = line;
		for (i in [before, line])
			if (i >= 0)
				paint(i);
		tell(line >= 0 && line < shown.length ? shown[line] : null);
	}

	// ---- what it says

	public function write():Void {
		var all:Array<Sum> = view == FULL ? cast blows.list : sorted();
		skipped = Std.int(Math.max(0, Math.min(all.length - many, skipped)));
		var here = all.slice(skipped, skipped + many);
		shown = [for (one in here) one.build];
		bar.show(skipped, many, all.length);
		var words = all.length == 0 ? "" : (view == FULL ? "Newest first" : "Best first") + (all.length <= many ? "" : ", " + (skipped + 1) + " to " + (skipped + here.length) + " of " + all.length);
		if (place.text != words)
			place.text = words;
		var whole = 0.0;
		if (view == SUMMARY)
			for (one in all)
				whole += one.total();
		for (column in columns) {
			var text = [for (one in here) column.name == "Share" ? share(one, whole) : view == FULL ? attack(cast one, column) : sum(one, column)].join("\n");
			if (column.field.text != text)
				column.field.text = text;
		}
		for (i in 0...many) {
			var one = i < shown.length ? shown[i] : null;
			picture(pictures[i], one == null ? null : one.face);
			if (view == COMPARE)
				picture(strips[i], one == null ? null : one.strip);
			else
				kind(kinds[i], one == null ? "" : here[i].kinds[0]);
		}
		split(here);
		if (under >= 0)
			point(under);
	}

	/** The weapon that does the most each second first, or the attack that did the most in all. */
	function sorted():Array<Sum> {
		var all:Array<Sum> = view == COMPARE ? cast blows.builds.copy() : blows.sums.copy();
		all.sort(function(a, b) {
			var more = size(b) - size(a);
			return more == 0 ? b.attacks - a.attacks : more > 0 ? 1 : -1;
		});
		return all;
	}

	/** What a line is measured by. */
	function size(one:Sum):Float
		return view == COMPARE ? one.speed() : one.total();

	/** So far, of how far it can. */
	static function far(one:Float, most:Float):String
		return most == 0 ? "-" : (one == 0 ? "-" : Std.string(Math.round(one))) + "/" + Math.round(most);

	static function share(one:Sum, whole:Float):String
		return one.total() == 0 ? "-" : Amount.percent(one.total(), whole);

	function attack(one:Blow, column:Column):String {
		return switch (column.name) {
			case "Charge": one.charge < 0 ? "-" : one.charge + "%";
			case "Time": one.seconds == 0 ? "-" : Amount.decimals(one.seconds, 2) + " s";
			case "Crits": Amount.some(one.criticals);
			default: sum(one, column);
		}
	}

	function sum(one:Sum, column:Column):String {
		return switch (column.name) {
			case "Attack", "Weapon": short(one.name, column.wide);
			// Two of them have no room with all their letters
			case "Type": one.kinds.length == 1 || column.wide > 105 ? one.kinds.join("+") : [for (kind in one.kinds) kind.substr(0, 3)].join("+");
			case "Power": Amount.some(one.build.power);
			case "Times": Amount.some(one.attacks);
			case "Rate": one.seconds == 0 ? "-" : Amount.decimals(one.rate(), 2) + "/s";
			case "Hits": Amount.some(one.hits);
			case "Crits": one.hits == 0 ? "-" : Amount.percent(one.criticals, one.hits);
			// Of each hit for a weapon, and of each attack with all its hits and burns in the summary
			case "Average": view == SUMMARY ? (one.attacks == 0 ? "-" : Amount.some(one.total() / one.attacks)) : one.hits == 0 ? "-" : amount(one.damage / one.hits, column);
			case "Best": amount(one.best, column);
			case "Range": far(one.range, one.reach);
			case "Dash": one.dash == 0 ? "-" : Std.string(Math.round(one.dash));
			case "Direct": amount(one.damage, column);
			case "Fire": amount(one.fire, column);
			case "Poison": amount(one.poison, column);
			case "Other": amount(one.other, column);
			case "Total": Amount.some(one.total());
			default: Amount.some(one.speed());
		}
	}

	/** A narrow column cuts a number from 100,000 on. */
	static function amount(value:Float, column:Column):String
		return column.wide < 66 && value >= 100000 && value < 1000000 ? Amount.decimals(value / 1000, 1) + "K" : Amount.some(value);

	/** Under each line how it stands beside the best one, in the color of each kind of its damage. */
	function split(here:Array<Sum>):Void {
		var sizes:Array<Float> = [for (one in here) size(one)];
		var most = 0.0;
		for (size in sizes)
			most = Math.max(most, size);
		var from = 0.0;
		for (i in 0...columns.length) {
			var group = columns[columns.length - 1 - i].group;
			if (group == "Damage" || group == "Result")
				from = columns[columns.length - 1 - i].x + 12;
		}
		var room = wide - 8 - from;
		var g = bars.graphics;
		g.clear();
		for (i in 0...here.length) {
			var one = here[i];
			var y = TOP + (i + 1) * LINE - 5;
			g.beginFill(0xFFFFFF, 0.1);
			g.drawRect(from, y, room, 3);
			g.endFill();
			if (sizes[i] <= 0)
				continue;
			var parts:Array<Float> = [one.damage, one.fire, one.poison, one.other];
			var at = from;
			for (k in 0...parts.length) {
				var long = room * sizes[i] / most * parts[k] / one.total();
				g.beginFill([0xF0F0F0, FIRE, POISON, OTHER][k]);
				g.drawRect(at, y, long, 3);
				g.endFill();
				at += long;
			}
		}
	}

	function picture(place:Bitmap, data:BitmapData):Void {
		if (place.bitmapData == data)
			return;
		place.bitmapData = data;
		place.smoothing = true;
		if (data == null)
			return;
		var scale = (LINE - 4) / data.height;
		place.scaleX = scale;
		place.scaleY = scale;
	}

	function kind(place:Sprite, kind:String):Void {
		if (place.name == kind)
			return;
		place.name = kind;
		place.removeChildren();
		var at = TYPES.indexOf(kind);
		if (at >= 0)
			Kit.icon(["sword", "bow", "magic", "buster"][at], 0, 0, 17, [0xFFB45A, 0x6FC8FF, 0xD59BFF, 0xC8C8C8][at], place);
	}

	/** As many letters as fit. */
	function short(value:String, wide:Float):String {
		var most = Std.int(wide / 8.6);
		return value.length <= most ? value : StringTools.rtrim(value.substr(0, most - 2)) + "...";
	}
}
