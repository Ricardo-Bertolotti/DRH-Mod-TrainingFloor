package mods.training_floor;

import openfl.display.Sprite;
import openfl.text.TextFormatAlign;

/** How everything works, over the pages: a topic for each of them and for the log, with pictures of their own buttons. */
class Help extends Sprite {
	static inline final WIDE = 1240.0;

	static inline final HIGH = 840.0;

	/** The list of topics at the left, and from one to the next. */
	static inline final LIST = 250.0;

	static inline final STEP = 64.0;

	/** Room for a picture beside its words. */
	static inline final PICTURE = 290.0;

	/** Each topic's name, then its lines. Before the bar stands what its picture shows, see `picture`. */
	static final TOPICS:Array<Array<String>> = [
		["Start here", "button 0 play Start|Choose your hero, weapons and enemies on these pages. Nobody is in the room until you click Start.",
			"key 0|Opens and closes these pages while you train. What you changed counts when they close.",
			"flip log Attack_log|What each attack did, over the room while you fight. # opens and closes it too.", "key 2|Starts your chosen buffs again.",
			"button 1 help How_it_works|Opens this help on the part about the page you are on.",
			"|Point at anything to read what it is and what it does. The keys can be changed in the game's settings.",
			"|The fights are only on your computer. They give no rewards and no achievements."],
		["Heroes & Weapons", "heroes|Pick a hero on the bar at the top. Each hero keeps its own weapons and its own training points.",
			"cell level Level chart|Click a level to change it at the right. Heroes and weapons go up to 150.",
			"steps|Hold one of these to keep going, or type the number under them.",
			"cell roll0 Damage sword|The highest, the middle or the lowest damage a weapon can have at its level, or any number you type.",
			"lines|A modifier has a green line when this weapon can have it in the game, and a red line when it cannot.",
			"cell booster0 Booster_1 plus|The boosters you drink here never run out.",
			"flip mana Infinite_mana|Mana, health and buster that never run out. Turn them off to train as in a real dungeon.",
			"flip cooldown No_cooldown|Your weapons are ready again at once.",
			"flip charge No_charge|One click is a fully charged attack. Turn it off for the normal attacks and their combos."],
		["Skills", "skill|These are the training points of your hero, with the game's own bars. Each level gives two points.",
			"points|One or ten points less or more, none at all, or as many as are left.", "button 1 again Share_evenly|Puts the same points in each skill.",
			"button 2 clear Clear_all|Takes every point back.", "|Every hero keeps its own points."],
		["Skins", "cell skin Hero_skin other|How your hero looks. The list has the skins of the chosen hero.",
			"cell pet Pet pet|Without a pet the list shows all of them. With one it shows the others of its family.",
			"|A skin changes only how your hero looks. Its damage and health stay the same."],
		["Buffs", "buff|Click a buff to have it from the start, and click it again to take it off.",
			"charms|The charms of the Dragon Knight count up to 25 times, one for each enemy they hit. You choose how many at the right. The other buffs count once.",
			"group|Every buff of a group at once, or none of them.", "button 0 buster Never_ends|They stay until you take them off.",
			"button 0 again Real_time|They last as long as in the game.", "button 0 chart Own_time|They last as many seconds as you choose at the right.",
			"key 2|Starts them again from the beginning.",
			"flip potion No_cooldown|The power-ups in your two booster slots are ready again at once."],
		["Enemies", "button 0 skull Single_enemy|Adds one of any kind. There is room for six kinds, with up to 20 of each.",
			"button 1 skulls Ready_hordes|Who lives together in each place, and who opens each kill gate of Ultimate Rampage, with the numbers of the game.",
			"flip rampage Ultimate_Rampage|Enemies as strong as on the floor you choose. How many heroes there are changes nothing there.",
			"pair floor UR_floor chart heroes Hero_multiplier horde|The floor counts in Ultimate Rampage. The hero multiplier counts in a normal dungeon, for 1 to 4 heroes. The one that does not count now is dim.",
			"pair health Health heart defense Defense shield|What each enemy has in the game, or what you choose for all of them.",
			"flip fight Fight_back|They attack you. Stuns, slows and pushes only show while this is on.",
			"flip bars Life_bars|Over each enemy, its health and the burns and poisons on it.",
			"flip stand Never_fall|An enemy without health left is full again at once, for a long test.",
			"pair hurt Damage_to_you sword wave New_ones again|How much of their damage you take, and when new ones come once all have fallen."],
		["Attack log", "view Summary|Each kind of attack in one line, with its average, its share of all the damage and its DPS.",
			"view Full_log|Every single attack with everything about it, the newest first. The mouse wheel or the gold bar shows older ones.",
			"view Compare|Your weapons side by side, the best DPS first.",
			"far Range 620/900|How far away the enemy was when your shot hit it, and how far that shot can fly.",
			"far Dash 278|How far an attack really moved you. Both are in the game's own measure.",
			"far DPS 8,714|Only the time that attacks, their charge and their cooldown need counts. Waiting does not make it lower.",
			"view Clear|Empties the log and starts to count again.",
			"|Drag the log to move it, and drag its corner to change its size. Its letter size and transparency are in the game's settings, under MODS."],
		["Lists", "bar|Type a part of any name to find it. The square beside it clears that, the star shows only your favorites, and A-Z turns the order around.",
			"star|Makes something a favorite. Favorites stay at the top of their list.",
			"flip only Only_for_this_weapon|Over the modifiers. On, the list has only the ones that this weapon can have in the game.",
			"|A search stays when you go to another enemy or another weapon, until you close the pages."]
	];

	var panel:Panel;

	var kit:Kit;

	var tiles:Array<Tile> = [];

	/** The topic that shows. */
	var shown:Sprite;

	public function new(panel:Panel, wide:Float, high:Float, topic:Int, close:Void->Void) {
		super();
		this.panel = panel;
		kit = panel.kit;
		// What is under it does not feel the mouse
		graphics.beginFill(0x000000, 0.65);
		graphics.drawRoundRect(0, 0, wide, high, 30, 30);
		graphics.endFill();
		var left = (wide - WIDE) / 2;
		var top = (high - HIGH) / 2;
		graphics.lineStyle(3, Kit.GOLD);
		graphics.beginFill(0x2A1A0C);
		graphics.drawRoundRect(left, top, WIDE, HIGH, 24, 24);
		graphics.endFill();
		var title = kit.heading("How it works", left + 30, top + 20, 600, 30, this);
		title.x = left + (WIDE - title.textWidth) / 2;
		for (i in 0...TOPICS.length) {
			var tile = new Tile(left + 28, top + 84 + i * STEP, LIST, STEP - 10, false, function() show(i));
			var name = kit.label(TOPICS[i][0], 10, 0, LIST - 20, 20, Kit.WHITE, tile);
			name.x = (LIST - name.textWidth) / 2 - 2;
			name.y = Kit.level(name, STEP - 10);
			addChild(tile);
			tiles.push(tile);
		}
		shown = new Sprite();
		shown.x = left + LIST + 62;
		shown.y = top + 84;
		// Only pictures of buttons
		shown.mouseEnabled = false;
		shown.mouseChildren = false;
		addChild(shown);
		kit.button("Close", "clear", left + (WIDE - 200) / 2, top + HIGH - 72, 200, 48, Kit.RED, false, this, close);
		show(topic);
	}

	function show(topic:Int):Void {
		for (i in 0...tiles.length)
			tiles[i].light(i == topic);
		shown.removeChildren();
		shown.graphics.clear();
		kit.heading(TOPICS[topic][0], 0, 0, 600, 26, shown);
		var room = WIDE - LIST - 62 - 34;
		var y = 50.0;
		var apart = TOPICS[topic].length > 9 ? 12 : 22;
		for (line in TOPICS[topic].slice(1)) {
			var bar = line.indexOf("|");
			var from = bar == 0 ? 0 : PICTURE;
			var words = kit.lines(StringTools.replace(line.substr(bar + 1), "#", panel.choices.hotkey(Choices.LOG)), from, 0, room - from, 200, 19, 0xF4EEE6, shown);
			words.height = words.textHeight + 8;
			var high = Math.max(words.textHeight, bar == 0 ? 0 : 54);
			words.y = y + (high - words.textHeight) / 2 - 2;
			if (bar > 0)
				picture(line.substr(0, bar).split(" "), y + high / 2);
			y += high + apart;
		}
	}

	/** One of the pages' own parts, around the height `y`: its kind, then what that needs. Words have _ for a space. In the words beside it # is the log's key. */
	function picture(parts:Array<String>, y:Float):Void {
		var words = StringTools.replace(parts[parts.length - 1], "_", " ");
		switch (parts[0]) {
			case "button":
				button(words, parts[2], 20, y, 230, 50, Std.parseInt(parts[1]));
			// Those of the pages themselves, as they are now
			case "flip":
				var icons = ["mana" => "mana", "rampage" => "skull", "fight" => "swords", "stand" => "shield", "bars" => "heart", "log" => "log", "only" => "sword", "cooldown" => "rest", "charge" => "fast", "potion" => "rest"];
				panel.flip(words, parts[1], icons.get(parts[1]), 20, y - 27, 236, 54, "", shown);
			case "cell":
				cell(parts.slice(1), 20, y, 236);
			case "pair":
				cell(parts.slice(1, 4), 6, y, 128);
				cell(parts.slice(4), 142, y, 128);
			case "heroes":
				var all = panel.choices.options("hero");
				var now = panel.choices.get("hero");
				for (i in 0...4) {
					var tile = new Tile(20 + i * 60, y - 27, 54, 54, all[i].id == now, function() {});
					kit.face(all[i], null, 48, 27, 27, tile);
					shown.addChild(tile);
				}
			case "skill":
				option(panel.choices.skill(0), y, false);
			case "buff":
				option(panel.choices.boost("buff:BERSERK"), y, true);
			case "bar":
				var bar = new Bar(kit, 260, false, function() {}, function() return false);
				bar.x = 8;
				bar.y = y - 19;
				shown.addChild(bar);
			case "far":
				shown.graphics.lineStyle(1, 0x5A5A5A);
				shown.graphics.beginFill(0x14100C);
				shown.graphics.drawRoundRect(73, y - 25, 120, 50, 8, 8);
				shown.graphics.endFill();
				shown.addChild(kit.art.text(parts[1], 73, y - 22, 120, 13, 0x9A9A9A, false, TextFormatAlign.CENTER));
				shown.addChild(kit.art.text(words, 73, y - 3, 120, 17, Kit.WHITE, false, TextFormatAlign.CENTER));
			case "key":
				var letter = kit.art.text(panel.choices.hotkey(Std.parseInt(parts[1])), 3, 0, 260, 26, Kit.WHITE, true, TextFormatAlign.CENTER);
				var wide = Math.max(50, letter.textWidth + 26);
				shown.graphics.lineStyle(2, 0xB8A48C);
				shown.graphics.beginFill(0x14100C);
				shown.graphics.drawRoundRect(133 - wide / 2, y - 25, wide, 50, 12, 12);
				shown.graphics.endFill();
				letter.y = y - 25 + Kit.level(letter, 50);
				shown.addChild(letter);
			case "steps":
				for (i in 0...4)
					button(["-10", "-1", "+1", "+10"][i], null, i * 68, y, 62, 46, i < 2 ? Kit.BLUE : Kit.GREEN);
			case "points":
				for (i in 0...6)
					button(["-1", "+1", "-10", "+10", "None", "Max"][i], null, 20 + Std.int(i / 2) * 80, y - 15 + i % 2 * 31, 74, 27, i > 3 ? Kit.GRAY : i % 2 == 0 ? Kit.BLUE : Kit.GREEN);
			case "group":
				button("None", null, 38, y, 92, 40, Kit.GRAY);
				button("All", null, 140, y, 92, 40, Kit.GRAY);
			case "charms":
				var charms = ["ATTACK", "DEFENSE", "FURY", "DOT"];
				for (i in 0...charms.length) {
					var tile = new Tile(14 + i * 64, y - 27, 58, 54, false, function() {});
					tile.look(Tile.GREEN);
					kit.face(panel.choices.boost("buff:" + charms[i] + "_CHARM_BUFF"), null, 36, 21, 21, tile);
					kit.label("25x", 27, 31, 34, 14, Kit.GOLD, tile);
					shown.addChild(tile);
				}
			case "lines":
				for (i in 0...2) {
					var tile = new Tile(20 + i * 122, y - 24, 114, 48, false, function() {});
					tile.ring(Kit.suits(i == 0));
					shown.addChild(tile);
				}
			case "view":
				shown.addChild(Table.button(kit, words, 78, y - 16, 110, true));
			case "star":
				var star = Kit.spot(133, y, shown);
				star.scaleX = 1.3;
				star.scaleY = 1.3;
				Bar.star(star, true, Kit.DIM, 10.5, true);
			default:
		}
	}

	/** One choice of the pages with what it is now: its key, its name and its icon. */
	function cell(parts:Array<String>, x:Float, y:Float, wide:Float):Void {
		var tones = ["floor" => Tile.PURPLE, "heroes" => Tile.BLUE, "health" => Tile.RED, "defense" => Tile.GRAY, "hurt" => Tile.ORANGE, "wave" => Tile.TEAL];
		var tone:Dynamic = tones.exists(parts[0]) ? tones.get(parts[0]) : null;
		panel.cell("", StringTools.replace(parts[1], "_", " "), parts[0], parts[2], x, y - 27, wide, 54, shown, tone);
	}

	/** Something with a picture, on its tile. */
	function option(one:Option, y:Float, on:Bool):Void {
		var tile = new Tile(20, y - 27, 236, 54, false, function() {});
		if (on)
			tile.look(Tile.GREEN);
		kit.face(one, null, 46, 32, 27, tile);
		kit.label(one.label, 64, 15, 166, 17, Kit.WHITE, tile);
		shown.addChild(tile);
	}

	function button(words:String, icon:String, x:Float, y:Float, wide:Float, high:Float, style:Int):Void
		kit.button(words, icon, x, y - high / 2, wide, high, style, false, shown, function() {});
}
