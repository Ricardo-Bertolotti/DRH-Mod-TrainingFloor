package mods.training_floor;

import openfl.display.Sprite;

/** Everything about what an attack was made with: the weapon, and each modifier with what it does. */
class Details {
	static inline final WIDE = 430;

	static inline final PART = 58;

	public static function draw(kit:Kit, choices:Choices, build:Build):Sprite {
		var one = new Sprite();
		one.mouseEnabled = false;
		one.mouseChildren = false;
		var at = 10.0;
		if (build.weapon != null) {
			var top = Kit.spot(6, 6, one);
			Card.draw(kit, choices, build.weapon, build.power, WIDE - 12, 122, 0, top);
			kit.label("Level " + build.level, 134, 98, 200, 14, Kit.WHITE, one);
			at = 134;
		}
		for (part in build.parts) {
			kit.face(part, "other", 48, 36, at + PART / 2, one);
			kit.label(part.label, 72, at + 2, WIDE - 84, 16, Kit.GOLD, one);
			kit.lines(part.note, 72, at + 23, WIDE - 84, PART - 20, 13, 0xD8CCBC, one);
			at += PART + 4;
		}
		if (build.parts.length == 0) {
			kit.label(build.weapon == null ? build.name : "No modifiers", 18, at, WIDE - 36, 16, build.weapon == null ? Kit.GOLD : Kit.DIM, one);
			at += 30;
		}
		var g = one.graphics;
		g.lineStyle(2, 0x5A5A5A);
		g.beginFill(0x000000, 0.94);
		g.drawRoundRect(0, 0, WIDE, at + 6, 14, 14);
		g.endFill();
		return one;
	}
}
