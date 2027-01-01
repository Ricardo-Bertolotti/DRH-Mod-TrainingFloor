package mods.training_floor;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/** Over a list: a square that empties the search, the search, a star that leaves only the favorites, and the order by name. */
class Bar extends Sprite {
	static inline final HIGH = 38.0;

	static inline final ORDER = 74.0;

	static inline final GAP = 6.0;

	/** What is typed, "" for the whole list. */
	public var asked = "";

	/** Only the favorites. */
	public var starred = false;

	var field:TextField;

	var light:Sprite;

	/** Told after each change. `turn` turns the order around and says whether it is Z-A now. */
	public function new(kit:Kit, wide:Float, back:Bool, changed:Void->Void, turn:Void->Bool) {
		super();
		var left = HIGH + GAP;
		var eraser = square(HIGH / 2, HIGH);
		field = kit.field("Search", left, 0, wide - left - ORDER - HIGH - 2 * GAP, 30, false, this, function(typed) {
			asked = typed;
			ready(eraser);
			changed();
		}, function(_) {});
		Kit.icon("clear", 0, 0, 24, Kit.WHITE, eraser);
		ready(eraser);
		eraser.addEventListener(MouseEvent.CLICK, function(_) {
			if (asked == "")
				return;
			field.text = "";
			field.dispatchEvent(new Event(Event.CHANGE));
		});
		kit.about(eraser, "", "Clears the search");

		var box = square(wide - ORDER - GAP - HIGH / 2, HIGH);
		box.buttonMode = true;
		light = new Sprite();
		box.addChild(light);
		star(light, false, Kit.WHITE, 13, false);
		box.addEventListener(MouseEvent.CLICK, function(_) {
			starred = !starred;
			star(light, starred, Kit.WHITE, 13, false);
			changed();
		});
		kit.about(box, "", "Shows only your favorites, or everything again");

		var order = square(wide - ORDER / 2, ORDER);
		order.buttonMode = true;
		var arrow = new Shape();
		arrow.x = ORDER / 2 - 16;
		order.addChild(arrow);
		var words = kit.art.text("", 4 - ORDER / 2, 7 - HIGH / 2, 50, 16, Kit.WHITE, false, TextFormatAlign.CENTER);
		order.addChild(words);
		show(words, arrow, back);
		order.addEventListener(MouseEvent.CLICK, function(_) {
			show(words, arrow, turn());
			changed();
		});
		kit.about(order, "", "By name, A to Z or Z to A. Your favorites stay at the top.");
	}

	/** As it was left for another list of the same kind. */
	public function again(words:String, favorites:Bool):Void {
		starred = favorites;
		if (starred)
			star(light, true, Kit.WHITE, 13, false);
		if (words == "")
			return;
		field.text = words;
		field.dispatchEvent(new Event(Event.CHANGE));
	}

	/** One of its buttons, drawn around its middle. */
	function square(x:Float, wide:Float):Sprite {
		var one = new Sprite();
		one.graphics.lineStyle(2, Kit.GOLD, 0.8);
		one.graphics.beginFill(0x24160C);
		one.graphics.drawRoundRect(-wide / 2, -HIGH / 2, wide, HIGH, 10, 10);
		one.graphics.endFill();
		one.x = x;
		one.y = HIGH / 2;
		one.mouseChildren = false;
		one.tabEnabled = false;
		// The keyboard stays with the page, not with the button
		one.addEventListener(MouseEvent.CLICK, function(_) one.stage.focus = null);
		addChild(one);
		return one;
	}

	/** Lights up when there is something to clear. */
	function ready(eraser:Sprite):Void {
		eraser.alpha = asked == "" ? 0.4 : 1;
		eraser.buttonMode = asked != "";
	}

	function show(words:TextField, arrow:Shape, back:Bool):Void {
		words.text = back ? "Z-A" : "A-Z";
		var down = back ? -1 : 1;
		var g = arrow.graphics;
		g.clear();
		g.beginFill(Kit.GOLD);
		g.moveTo(-7, -4 * down);
		g.lineTo(7, -4 * down);
		g.lineTo(0, 6 * down);
		g.endFill();
	}

	/** A star, gold when on, an outline when off; on an option (`boxed`) with a thin square around it. */
	public static function star(into:Sprite, on:Bool, edge:Int, radius:Float, boxed:Bool):Void {
		var g = into.graphics;
		g.clear();
		if (boxed) {
			g.lineStyle(1, Kit.GOLD, 0.7);
			g.beginFill(0x2A1A0C);
			g.drawRoundRect(-15, -15, 30, 30, 8, 8);
			g.endFill();
		}
		g.lineStyle(2, on ? 0x8A5A00 : edge);
		if (on)
			g.beginFill(Kit.GOLD);
		for (i in 0...11) {
			var far = i % 2 == 0 ? radius : radius * 0.43;
			var angle = -Math.PI / 2 + i * Math.PI / 5;
			if (i == 0)
				g.moveTo(Math.cos(angle) * far, Math.sin(angle) * far);
			else
				g.lineTo(Math.cos(angle) * far, Math.sin(angle) * far);
		}
		if (on)
			g.endFill();
	}
}
