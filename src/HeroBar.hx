package mods.training_floor;

import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Point;

/** The heroes side by side on the gray bar of the game's tavern, with its yellow arrows. Each wears the skin chosen for it. */
class HeroBar extends Sprite {
	static inline final HEROES = 8;

	/** A picture's side, as the bar's own art measures it. */
	static inline final ICON = 70.0;

	static inline final CHOSEN = 0x7CFC5A;

	var panel:Panel;

	var heroes:Array<Option>;

	/** Where the pictures go, and the skin that each shows now. */
	var icons:Array<Sprite> = [];

	var worn:Array<Int> = [];

	/** The green line around the chosen one. */
	var mark:Shape;

	/** Stands in the middle of a place, as large as that allows. */
	public function new(panel:Panel, x:Float, y:Float, wide:Float, high:Float, into:Sprite) {
		super();
		into.addChild(this);
		this.panel = panel;
		heroes = panel.choices.options("hero");
		mark = new Shape();
		panel.kit.art.heroes(function(bar:MovieClip) {
			if (bar == null)
				return;
			addChild(bar);
			fill(bar);
			var bounds = bar.getBounds(bar);
			var scale = Math.min(wide / bounds.width, high / bounds.height);
			bar.scaleX = scale;
			bar.scaleY = scale;
			bar.x = x + wide / 2 - (bounds.x + bounds.width / 2) * scale;
			bar.y = y + high / 2 - (bounds.y + bounds.height / 2) * scale;
			addChild(mark);
			update();
		});
	}

	/** Moves its places a little apart, and the gray behind them and the arrows with them. */
	function fill(bar:MovieClip):Void {
		var arrows = [bar.getChildByName("moveLeft"), bar.getChildByName("moveRight")];
		var places = [for (i in 0...HEROES) bar.getChildByName("slot_" + i)];
		var behind:Array<DisplayObject> = [];
		for (i in 0...bar.numChildren) {
			var child = bar.getChildAt(i);
			if (child.visible && places.indexOf(child) < 0 && arrows.indexOf(child) < 0)
				behind.push(child);
		}
		var first = places[0].getBounds(bar);
		var last = places[HEROES - 1].getBounds(bar);
		var middle = (first.x + last.x + last.width) / 2;
		var step = first.width * 1.3;
		for (i in 0...HEROES) {
			var place:DisplayObject = places[i];
			place.x = middle + (i - (HEROES - 1) / 2) * step;
			slot(cast place, i);
		}
		var span = (HEROES - 1) * step + first.width * 1.5;
		for (part in behind) {
			var one:DisplayObject = part;
			one.scaleX = 1;
			one.scaleX = span / one.getBounds(bar).width;
			var bounds = one.getBounds(bar);
			one.x = one.x + middle - (bounds.x + bounds.width / 2);
		}
		var ends = drawn(behind, bar);
		for (i in 0...2) {
			var arrow:DisplayObject = arrows[i];
			var bounds = arrow.getBounds(bar);
			var move = i == 0 ? ends[0] - 5 - (bounds.x + bounds.width) : ends[1] + 5 - bounds.x;
			arrow.x = arrow.x + move;
			var by = i == 0 ? HEROES - 1 : 1;
			panel.button(cast arrow, function() panel.set("hero", heroes[(at() + by) % HEROES].id));
		}
	}

	/** Only the picture stays of what the tavern shows in a place. */
	function slot(place:DisplayObjectContainer, i:Int):Void {
		for (k in 0...place.numChildren) {
			var child = place.getChildAt(k);
			child.visible = child.name == "avatar_icon";
		}
		var picture:DisplayObjectContainer = cast place.getChildByName("avatar_icon");
		picture.removeChildren();
		var icon = new Sprite();
		picture.addChild(icon);
		icons.push(icon);
		worn.push(0);
		var one:Sprite = cast place;
		var hero = heroes[i];
		panel.kit.pressed(one, function() panel.set("hero", hero.id));
		var balloon = panel.kit.balloon;
		one.addEventListener(MouseEvent.ROLL_OVER, function(_) {
			var skin = panel.choices.now("skin" + i).label;
			balloon.enter(one, skin, function() return (skin == hero.label ? "" : hero.label + "\n") + hero.note);
		});
		one.addEventListener(MouseEvent.ROLL_OUT, function(_) balloon.leave(one));
	}

	/** Where the gray starts and ends as it looks: its art measures more than it shows on one side. */
	function drawn(behind:Array<DisplayObject>, bar:MovieClip):Array<Float> {
		var all = behind[0].getBounds(bar);
		for (one in behind)
			all = all.union(one.getBounds(bar));
		var seen = new BitmapData(Std.int(all.width) + 2, Std.int(all.height) + 2, true, 0);
		for (one in behind) {
			var place = one.transform.matrix.clone();
			place.translate(-all.x, -all.y);
			seen.draw(one, place);
		}
		var solid = seen.getColorBoundsRect(0x80000000, 0x80000000, true);
		seen.dispose();
		return [all.x + solid.x, all.x + solid.x + solid.width];
	}

	function at():Int {
		for (i in 0...HEROES)
			if (heroes[i].id == panel.choices.get("hero"))
				return i;
		return 0;
	}

	/** The skins and the chosen hero as they are now. */
	public function update():Void {
		if (icons.length == 0)
			return;
		for (i in 0...HEROES) {
			var skin = panel.choices.now("skin" + i);
			if (worn[i] == skin.id)
				continue;
			worn[i] = skin.id;
			icons[i].removeChildren();
			panel.kit.art.picture(skin.swf, skin.symbol, ICON, icons[i]);
		}
		var icon = icons[at()];
		var from = globalToLocal(icon.localToGlobal(new Point(-ICON / 2, -ICON / 2)));
		var to = globalToLocal(icon.localToGlobal(new Point(ICON / 2, ICON / 2)));
		var g = mark.graphics;
		g.clear();
		g.lineStyle(4, CHOSEN);
		g.drawRoundRect(from.x - 5, from.y - 5, to.x - from.x + 10, to.y - from.y + 10, 14, 14);
	}
}
