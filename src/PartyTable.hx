package mods.training_floor;

import openfl.display.Sprite;

/** Under the hero multiplier: what each number of heroes does to the enemies, from the game's table. The chosen one is gold. */
class PartyTable {
	static inline final HIGH = 44;

	public static function draw(kit:Kit, choices:Choices, y:Float, wide:Float, into:Sprite):Void {
		into.removeChildren();
		var g = into.graphics;
		g.clear();
		kit.heading("What it does to every enemy", 16, y, wide - 32, 19, into);
		var names = ["Heroes", "Health", "Melee", "Shooting", "Magic"];
		var icons = ["horde", "heart", "sword", "bow", "magic"];
		var each = (wide - 32) / names.length;
		var top = y + 36;
		g.lineStyle(2, 0x6A4C32);
		g.beginFill(0x24160C);
		g.drawRoundRect(16, top, wide - 32, HIGH * (Scale.HEROES + 1), 12, 12);
		g.endFill();
		for (i in 0...names.length) {
			Kit.icon(icons[i], 32 + i * each, top + HIGH / 2, 17, Kit.DIM, into);
			kit.label(names[i], 46 + i * each, top + 11, each - 32, 15, Kit.DIM, into);
		}
		for (heroes in 1...Scale.HEROES + 1) {
			var at = top + heroes * HIGH;
			var chosen = heroes == choices.get("heroes");
			g.lineStyle(1, 0x6A4C32);
			g.beginFill(chosen ? 0x6A4E10 : heroes % 2 == 1 ? 0x3A2616 : 0x2A1A0E);
			g.drawRect(18, at, wide - 36, HIGH - 2);
			g.endFill();
			var times = choices.multipliers(heroes);
			for (i in 0...names.length)
				kit.label(i == 0 ? Std.string(heroes) : "x" + times[i - 1], 46 + i * each, at + 9, each - 32, 18, chosen ? Kit.GOLD : Kit.WHITE, into);
		}
		var rampage = choices.get("rampage") == 1;
		kit.lines(rampage ? "Ultimate Rampage is on. There the number of heroes changes nothing, only the floor does. Recorded runs with 1 to 4 heroes have the same enemies. This counts again once you turn it off."
			: "In a normal dungeon, enemies get stronger with each hero on the floor. You are alone here, so this gives them the strength they have against a party. x2 is twice as much.",
			18, top + HIGH * (Scale.HEROES + 1) + 14, wide - 36, 90, 15, rampage ? Kit.GOLD : 0xD8CCBC, into);
	}
}
