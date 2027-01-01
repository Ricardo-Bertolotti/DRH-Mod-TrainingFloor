package mods.training_floor;

import openfl.display.Sprite;

/** Every buff that a hero can have, to be on from the start, and how long they last. */
class BuffPage {
	static inline final TOP = 108;

	/** One box for how long they last and one for each group, so far apart. */
	static inline final APART = 14;

	static inline final FIRST = 62;

	static inline final GROUP = 307;

	/** A buff, and from one to the next. */
	static inline final HIGH = 112;

	static inline final GAP = 13;

	public static function draw(panel:Panel, into:Sprite):Void {
		var kit = panel.kit;
		var choices = panel.choices;
		Kit.frame(into.graphics, 40, TOP, 880, FIRST);
		kit.heading("How long they last", 56, TOP + 16, 230, 20, into);
		var lasts = choices.options("lasts");
		var icons = ["buster", "again", "chart"];
		var again = choices.hotkey(Choices.BOOST);
		var notes = ["They stay until you take them off here.", "As long as in the game. They start with the training, and again with " + again + ".",
			"As many seconds as you choose at the right. They start with the training, and again with " + again + "."];
		for (i in 0...lasts.length) {
			var id = lasts[i].id;
			var on = choices.get("lasts") == id;
			var label = i == 2 ? "Own time, " + choices.get("seconds") + " s" : lasts[i].label;
			kit.about(kit.button(label, icons[i], 302 + [0, 158, 306][i], TOP + 12, [144, 134, 184][i], 38, on ? Kit.GREEN : Kit.GRAY, on, into, function() {
				panel.set("lasts", id);
				if (i == 2)
					panel.choose("Seconds for each buff", "seconds");
			}), lasts[i].label, notes[i]);
		}
		kit.about(kit.button("Clear", "clear", 812, TOP + 12, 94, 38, Kit.RED, false, into, function() all(panel, choices.boosts(), false)), "Clear", "Takes every buff off.");
		var y = TOP + FIRST + APART;
		for (group in Boosts.GROUPS) {
			var keys = [for (one in group.slice(1)) "buff:" + one];
			Kit.frame(into.graphics, 40, y, 880, GROUP);
			if (group == Boosts.GROUPS[1])
				panel.flip("No cooldown", "potion", "rest", 536, y + 10, 162, 36,
					"On, the power-ups in your two booster slots are ready again at once. Off, they cool down as in the game", into);
			kit.heading(group[0], 56, y + 13, 400, 20, into);
			kit.about(kit.button("None", null, 714, y + 10, 88, 36, Kit.GRAY, false, into, function() all(panel, keys, false)), "None", "Takes every buff of this group off.");
			kit.about(kit.button("All", null, 818, y + 10, 88, 36, Kit.GRAY, false, into, function() all(panel, keys, true)), "All",
				"Every buff of this group, as many times as each can count.");
			// As many side by side as fill two rows
			var across = Std.int(keys.length / 2);
			var wide = (852 - (across - 1) * GAP) / across;
			for (i in 0...keys.length)
				buff(panel, keys[i], 54 + i % across * (wide + GAP), y + 57 + Std.int(i / across) * (HIGH + GAP), wide, into);
			y += GROUP + APART;
		}
	}

	static function all(panel:Panel, keys:Array<String>, on:Bool):Void {
		for (key in keys)
			panel.choices.set(key, on ? panel.choices.most(key) : 0);
		panel.touch();
	}

	/** On or off with a click. The charms of the Dragon Knight count many times, as often as chosen at the right once they are on. */
	static function buff(panel:Panel, key:String, x:Float, y:Float, wide:Float, into:Sprite):Void {
		var kit = panel.kit;
		var choices = panel.choices;
		var many = choices.get(key);
		var most = choices.most(key);
		var option = choices.boost(key);
		var tile = new Tile(x, y, wide, HIGH, many > 0 && panel.shows(key), function() {
			if (most > 1 && many == 0)
				panel.choose(option.label, key);
			panel.set(key, many == 0 ? 1 : 0);
		});
		if (many > 0) {
			tile.look(Tile.GREEN);
			tile.ring(Kit.suits(true));
		}
		kit.face(option, "other", 62, 42, HIGH / 2, tile);
		var words = kit.lines(option.label, 80, 0, wide - 86, 70, 17, Kit.WHITE, tile);
		var count = kit.label(many > 0 ? many + "x" : most > 1 ? "Up to " + most + "x" : "1x", 80, 0, wide - 86, many > 0 ? 20 : 15, many > 0 ? Kit.GOLD : Kit.DIM, tile);
		words.y = (HIGH - words.textHeight - count.textHeight - 6) / 2 - 2;
		count.y = words.y + words.textHeight + 6;
		kit.about(tile, option.label, option.note);
		into.addChild(tile);
	}
}
