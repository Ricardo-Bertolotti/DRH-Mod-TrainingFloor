package mods.training_floor;

import openfl.display.Sprite;

/** Who stands in the room: up to six kinds, how many of each, and how they are. */
class FoePage {
	static inline final TOP = 108;

	public static function draw(panel:Panel, into:Sprite):Void {
		var kit = panel.kit;
		var choices = panel.choices;
		Kit.frame(into.graphics, 40, TOP, 880, 526);
		var many = 0;
		for (i in 0...Choices.GROUPS)
			if (choices.get("mob" + i) != 0)
				many += choices.get("count" + i);
		var title = kit.heading("Enemies in the room", 56, TOP + 8, 250, 21, into);
		kit.label(Std.string(many), 72 + title.textWidth, TOP + 11, 40, 18, Kit.WHITE, into);
		kit.about(kit.button("Clear", "clear", 350, TOP + 8, 106, 40, Kit.RED, false, into, panel.empty), "Clear", "Takes every enemy out of the room.");
		kit.about(kit.button("Single enemy", "skull", 466, TOP + 8, 212, 40, Kit.GREEN, panel.picking("mob"), into, function() single(panel)), "Single enemy",
			"Every enemy of the game. The one you click takes the next free place.");
		kit.about(kit.button("Ready hordes", "skulls", 690, TOP + 8, 216, 40, Kit.BLUE, panel.shows("horde"), into,
			function() panel.choose("Ready hordes", "horde")), "Ready hordes", "The enemies that live together in the game's dungeons, and the ones that open each kill gate of Ultimate Rampage.");
		for (i in 0...Choices.GROUPS)
			foe(panel, i, 54 + i % 3 * 288, TOP + 58 + Std.int(i / 3) * 232, into);
		Kit.frame(into.graphics, 40, 646, 880, 166);
		panel.flip("Ultimate Rampage", "rampage", "skull", 54, 658, 236, 68, "On, they are as strong as on the floor you choose there. Off, as in a normal dungeon, where each hero in the party makes them stronger", into);
		var floor = panel.cell("Ultimate Rampage floor", "UR floor", "floor", "chart", 298, 658, 146, 68, into, Tile.PURPLE);
		var heroes = panel.cell("Hero multiplier", "Hero multiplier", "heroes", "horde", 452, 658, 146, 68, into, Tile.BLUE);
		// Only one of them counts. A click on the floor turns Ultimate Rampage on
		(choices.get("rampage") == 1 ? heroes : floor).alpha = 0.5;
		panel.cell("Health of each enemy", "Health", "health", "heart", 606, 658, 146, 68, into, Tile.RED);
		panel.cell("Defense", "Defense", "defense", "shield", 760, 658, 146, 68, into, Tile.GRAY);
		panel.flip("Fight back", "fight", "swords", 54, 736, 180, 64, "On, they come for you and attack. Off, they stand still, and you cannot see what a stun, a slow or a push does to them", into);
		panel.flip("Life bars", "bars", "heart", 242, 736, 172, 64, "Over each enemy, its health and the burns and poisons on it", into);
		panel.flip("Never fall", "stand", "shield", 422, 736, 176, 64, "On, an enemy without health left is full again at once, for a long test. Off, it falls and new ones come", into);
		panel.cell("Their damage to you", "Damage to you", "hurt", "sword", 606, 736, 146, 64, into, Tile.ORANGE);
		panel.cell("New enemies when all are beaten", "New ones", "wave", "again", 760, 736, 146, 64, into, Tile.TEAL);
	}

	/** The list of enemies, for the first free place. With all six taken, for the first one. */
	static function single(panel:Panel):Void {
		var at = 0;
		for (i in 0...Choices.GROUPS)
			if (panel.choices.get("mob" + (Choices.GROUPS - 1 - i)) == 0)
				at = Choices.GROUPS - 1 - i;
		panel.choose("Enemy " + (at + 1), "mob" + at);
	}

	/** One kind: its picture, how many, and a cross that takes it out. */
	static function foe(panel:Panel, at:Int, x:Float, y:Float, into:Sprite):Void {
		var kit = panel.kit;
		var choices = panel.choices;
		var key = "mob" + at;
		var option = choices.now(key);
		var tile = new Tile(x, y, 276, 222, panel.shows(key), function() panel.choose("Enemy " + (at + 1), key));
		into.addChild(tile);
		if (option.id == 0) {
			Kit.icon("plus", 138, 92, 54, 0x8A6A4A, tile);
			var none = kit.label("Add an enemy", 0, 136, 276, 17, Kit.DIM, tile);
			none.x = (276 - none.textWidth) / 2 - 2;
			return;
		}
		kit.tells(tile, option.label, function() return choices.enemy(option.id));
		panel.faces.add(option.id, 132, Kit.spot(138, 74, tile));
		var name = kit.label(option.label, 8, 144, 260, 18, Kit.GOLD, tile);
		name.x = (276 - name.textWidth) / 2 - 2;
		var count = choices.get("count" + at);
		step(panel, "minus", x + 62, y + 176, count > 1, "count" + at, count - 1, into);
		step(panel, "plus", x + 178, y + 176, count < Choices.CROWD, "count" + at, count + 1, into);
		var number = kit.heading(Std.string(count), x + 100, y + 176, 76, 24, into);
		number.x = x + (276 - number.textWidth) / 2 - 2;
		kit.about(kit.button("", "clear", x + 238, y + 8, 30, 30, Kit.RED, false, into, function() panel.set(key, 0)), "", "Takes it out of the room");
	}

	static function step(panel:Panel, icon:String, x:Float, y:Float, able:Bool, key:String, value:Int, into:Sprite):Void
		if (able)
			panel.kit.button("", icon, x, y, 36, 36, Kit.GREEN, false, into, function() panel.set(key, value));
}
