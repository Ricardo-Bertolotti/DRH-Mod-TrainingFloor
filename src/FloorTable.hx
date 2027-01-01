package mods.training_floor;

import openfl.display.Sprite;
import openfl.text.TextField;

/** Under the floor of Ultimate Rampage: what the chosen floor does to every enemy, in gold, beside some of the others. */
class FloorTable {
	static final OTHERS = [1, 15, 30, 45, 55];

	static inline final HIGH = 38;

	/** Room for the names of the lines. */
	static inline final NAMES = 104;

	var choices:Choices;

	/** How wide a column is. */
	var each:Float;

	/** The chosen floor's three texts. */
	var now:Array<TextField> = [];

	public function new(kit:Kit, choices:Choices, y:Float, wide:Float, into:Sprite) {
		this.choices = choices;
		kit.heading("What it does to every enemy", 16, y, wide - 32, 19, into);
		var names = ["Floor", "Health", "Damage"];
		var icons = ["chart", "heart", "sword"];
		var top = y + 34;
		each = (wide - 32 - NAMES) / (OTHERS.length + 1);
		var g = into.graphics;
		g.lineStyle(2, 0x6A4C32);
		g.beginFill(0x24160C);
		g.drawRoundRect(16, top, wide - 32, HIGH * names.length, 12, 12);
		g.endFill();
		for (line in 0...names.length) {
			var at = top + line * HIGH;
			if (line > 0) {
				g.lineStyle(1, 0x6A4C32);
				g.beginFill(line == 1 ? 0x3A2616 : 0x2A1A0E);
				g.drawRect(18, at, wide - 36, HIGH - 2);
				g.endFill();
			}
			Kit.icon(icons[line], 33, at + HIGH / 2, 17, Kit.DIM, into);
			kit.label(names[line], 47, at + 8, NAMES - 32, 15, Kit.DIM, into);
			for (i in 0...OTHERS.length)
				middle(kit.label(words(OTHERS[i])[line], 0, at + 7, each, 16, line == 0 ? Kit.DIM : Kit.WHITE, into), i + 1);
		}
		g.lineStyle(2, Kit.GOLD);
		g.beginFill(0x6A4E10);
		g.drawRoundRect(16 + NAMES, top - 2, each, HIGH * names.length + 4, 10, 10);
		g.endFill();
		for (line in 0...names.length)
			now.push(kit.label("", 0, top + line * HIGH + 7, each, 16, Kit.GOLD, into));
		kit.lines("The enemies are level 100 on every floor. How many heroes are there changes nothing in Ultimate Rampage. Checked with recorded runs.",
			18, top + HIGH * names.length + 10, wide - 36, 60, 15, 0xD8CCBC, into);
	}

	/** In the middle of its column. */
	function middle(one:TextField, column:Int):Void
		one.x = 16 + NAMES + (column + 0.5) * each - one.textWidth / 2 - 2;

	function words(floor:Int):Array<String> {
		var times = choices.floorTimes(floor);
		return [Std.string(floor), "x" + times[0], "x" + times[1]];
	}

	public function show(floor:Int):Void {
		var texts = words(floor);
		for (i in 0...now.length) {
			now[i].text = texts[i];
			middle(now[i], 0);
		}
	}
}
