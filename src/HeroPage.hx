package mods.training_floor;

import openfl.display.Sprite;

/** The hero, its three weapons with what is on them, the boosters, the pet, and what never runs out or needs no time. */
class HeroPage {
	static inline final TOP = 108;

	public static function draw(panel:Panel, into:Sprite):Void {
		var kit = panel.kit;
		var choices = panel.choices;
		var g = into.graphics;
		hero(panel, into);
		for (slot in 0...Choices.WEAPONS)
			weapon(panel, slot, 40 + slot * 297, TOP + 150, into);
		// The rest
		Kit.frame(g, 40, 660, 880, 152);
		panel.cell("Booster 1", "Booster 1", "booster0", "plus", 54, 672, 276, 62, into);
		panel.cell("Booster 2", "Booster 2", "booster1", "plus", 342, 672, 276, 62, into);
		panel.cell("Pet", "Pet", "pet", "pet", 630, 672, 276, 62, into);
		var flips = [
			["Infinite mana", "mana", "mana", "Off, attacks use mana, and it comes back with time or a potion"],
			["Infinite health", "life", "heart", "Off, enemies that fight back can take you down"],
			["Infinite buster", "buster", "buster", "Off, each attack that lands on an enemy fills it a little"],
			["No cooldown", "cooldown", "rest", "On, your weapons are ready again at once. Off, they cool down as in the game"],
			["No charge", "charge", "fast", "On, every click is a fully charged attack at once, with the weapons that can charge. Off, you hold the key to charge as in the game"]
		];
		for (i in 0...flips.length) {
			var one = flips[i];
			panel.flip(one[0], one[1], one[2], 54 + i * 172.5, 744, 162, 56, one[3], into);
		}
	}

	/** What stands around the bar of heroes: the name of the chosen one as it looks now, and its level. */
	public static function hero(panel:Panel, into:Sprite):Void {
		var kit = panel.kit;
		var choices = panel.choices;
		Kit.frame(into.graphics, 40, TOP, 880, 138);
		kit.heading("Hero", 56, TOP + 6, 90, 21, into);
		kit.label(choices.now("skin").label, 136, TOP + 9, 300, 17, Kit.WHITE, into);
		panel.cell("Hero level", "Level", "level", "chart", 762, TOP + 40, 144, 86, into);
	}

	static function weapon(panel:Panel, slot:Int, x:Float, y:Float, into:Sprite):Void {
		var kit = panel.kit;
		var choices = panel.choices;
		var name = "Weapon " + (slot + 1);
		Kit.frame(into.graphics, x, y, 286, 390);
		kit.heading(name, x + 14, y + 5, 250, 21, into);
		var key = "type" + slot;
		var tile = new Tile(x + 10, y + 36, 266, 112, panel.shows(key), function() panel.choose(name, key));
		var one = choices.weaponOf(slot);
		if (one == null) {
			Kit.icon("plus", 55, 56, 40, Kit.DIM, tile);
			kit.label("No weapon", 108, 42, 150, 18, Kit.WHITE, tile);
		} else
			Card.draw(kit, choices, one, choices.power(slot), 266, 112, 0, tile);
		if (one != null)
			kit.about(tile, choices.now(key).label, choices.now(key).note);
		into.addChild(tile);
		panel.cell(name + " level", "Level", "power" + slot, "chart", x + 10, y + 154, 129, 50, into);
		panel.cell(name + " damage", "Damage", "roll" + slot, "sword", x + 147, y + 154, 129, 50, into);
		var kinds = ["first", "second", "legend"];
		var names = ["Modifier 1", "Modifier 2", "Legendary"];
		for (i in 0...kinds.length)
			panel.cell(names[i] + " of weapon " + (slot + 1), names[i], kinds[i] + slot, "plus", x + 10, y + 210 + i * 59, 266, 54, into);
	}
}
