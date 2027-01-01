package mods.training_floor;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import uI.training.UIStatProgressBar;

/**
 * The hero's four skills with the bars of the game's own training screen. Kept while the page is open, as the game's art is
 * slow to take apart again.
 */
class SkillPage extends Sprite {
	static inline final TOP = 254;

	/** From one skill to the next. */
	static inline final HIGH = 120;

	/** The game's bars have three rows of so many points. */
	static inline final ROW = 25;

	static inline final ROWS = 3;

	var panel:Panel;

	var hold:Hold = new Hold();

	/** Of each skill: its tile, its name, its points, the place of its picture, and the bars with the full ones over them. */
	var tiles:Array<Tile> = [];

	var names:Array<TextField> = [];

	var numbers:Array<TextField> = [];

	var spots:Array<Sprite> = [];

	var bars:Array<UIStatProgressBar> = [];

	/** What is in each skill now, while a button is held too. */
	var points:Array<Int> = [];

	var left:TextField;

	/** The hero whose pictures are shown. */
	var hero = 0;

	public function new(panel:Panel, into:Sprite) {
		super();
		into.addChild(this);
		this.panel = panel;
		var kit = panel.kit;
		Kit.frame(graphics, 40, TOP, 880, 558);
		left = kit.heading("", 58, TOP + 10, 420, 23, this);
		kit.about(kit.button("Share evenly", "again", 530, TOP + 9, 186, 40, Kit.BLUE, false, this, function() share(true)), "Share evenly", "The same points in each skill.");
		kit.about(kit.button("Clear all", "clear", 726, TOP + 9, 180, 40, Kit.RED, false, this, function() share(false)), "Clear all", "Takes every point back.");
		for (i in 0...Choices.SKILLS)
			row(i);
		kit.art.training(function(rows:Array<MovieClip>) {
			// Another page may be open by now
			if (rows == null || tiles.length == 0)
				return;
			for (i in 0...rows.length)
				meters(i, rows[i]);
			write();
		});
	}

	function row(i:Int):Void {
		var kit = panel.kit;
		var key = "skill" + i;
		var tile = new Tile(54, TOP + 62 + i * HIGH, 852, HIGH - 8, false, function() panel.choose(names[i].text, key));
		tile.mouseChildren = true;
		addChild(tile);
		tiles.push(tile);
		kit.tells(tile, "", function() return panel.choices.says(key, points[i]));
		spots.push(Kit.spot(56, 56, tile));
		names.push(kit.label("", 112, 6, 400, 20, Kit.GOLD, tile));
		numbers.push(kit.label("", 476, 6, 110, 20, Kit.WHITE, tile));
		// By one, by ten, and all the way: less over more
		var steps = [-1, 1, -10, 10, -ROW * ROWS, ROW * ROWS];
		var words = ["-1", "+1", "-10", "+10", "None", "Max"];
		for (k in 0...steps.length) {
			var by = steps[k];
			var one = kit.button(words[k], null, 600 + Std.int(k / 2) * 82, 8 + k % 2 * 50, 76, 44, k > 3 ? Kit.GRAY : by > 0 ? Kit.GREEN : Kit.BLUE, false, tile, function() {});
			hold.on(one, function() step(i, by), function() panel.set(key, points[i]));
			// Not a click on the row
			one.addEventListener(MouseEvent.CLICK, function(e:MouseEvent) e.stopPropagation());
		}
	}

	/** The game's own bars of one skill, without what its screen has around them. */
	function meters(i:Int, clip:MovieClip):Void {
		var from = clip.getChildByName("training_meter01").getBounds(clip);
		for (k in 0...clip.numChildren) {
			var part = clip.getChildAt(k);
			part.visible = part.name.indexOf("training_meter0") == 0;
		}
		var scale = 470 / from.width;
		clip.scaleX = scale;
		clip.scaleY = scale;
		clip.x = 112 - from.x * scale;
		clip.y = 38 - from.y * scale;
		clip.mouseEnabled = false;
		clip.mouseChildren = false;
		tiles[i].addChild(clip);
		for (k in 1...ROWS + 1)
			bars.push(new UIStatProgressBar(panel.game(), cast clip.getChildByName("training_meter0" + k), cast clip.getChildByName("training_meter0" + k + "_full")));
	}

	function share(evenly:Bool):Void {
		panel.choices.share(evenly);
		panel.touch();
	}

	/** One button press, or one more while it is held. */
	function step(i:Int, by:Int):Void {
		var free = panel.choices.earned();
		for (one in points)
			free -= one;
		points[i] = Std.int(Math.max(0, Math.min(Math.min(points[i] + by, points[i] + free), ROW * ROWS)));
		write();
	}

	/** The hero, its level or its points changed. */
	public function update():Void {
		var choices = panel.choices;
		points = choices.points();
		for (i in 0...Choices.SKILLS)
			tiles[i].light(panel.shows("skill" + i));
		if (hero != choices.get("hero")) {
			hero = choices.get("hero");
			for (i in 0...Choices.SKILLS) {
				var skill = choices.skill(i);
				names[i].text = skill.label;
				spots[i].removeChildren();
				panel.kit.art.picture(skill.swf, skill.symbol, 88, spots[i]);
			}
		}
		write();
	}

	function write():Void {
		var free = panel.choices.earned();
		for (i in 0...points.length) {
			free -= points[i];
			numbers[i].text = points[i] + " / " + ROW * ROWS;
			for (k in 0...ROWS) {
				var bar = bars[i * ROWS + k];
				if (bar == null)
					continue;
				var part = Math.max(0, Math.min(1, points[i] / ROW - k));
				bar.completed = part == 1;
				bar.value = part == 1 ? 0 : part;
			}
		}
		left.text = "POINTS LEFT " + free + " OF " + panel.choices.earned();
	}

	public function end():Void {
		hold.stop();
		for (one in bars)
			one.destroy();
		bars = [];
		tiles = [];
	}
}
