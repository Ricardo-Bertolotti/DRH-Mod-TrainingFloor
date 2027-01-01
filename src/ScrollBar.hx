package mods.training_floor;

import openfl.display.GradientType;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;

/** A gold bar beside something that has more than it shows, to drag or to click. It does nothing between moves. */
class ScrollBar extends Sprite {
	/** Told how much is to be above what shows. */
	var go:Float->Void;

	var wide:Float;

	var high:Float;

	/** How much there is, and how much of it shows. */
	var full = 0.0;

	var view = 0.0;

	var thumb:Sprite;

	/** How long the gold part is now. */
	var long = 0.0;

	/** Where it was taken, while it is dragged. */
	var taken = 0.0;

	var held:Stage;

	public function new(wide:Float, high:Float, go:Float->Void) {
		super();
		this.wide = wide;
		this.high = high;
		this.go = go;
		graphics.lineStyle(1, 0xB8A48C, 0.4);
		graphics.beginFill(0x000000, 0.35);
		graphics.drawRoundRect(0, 0, wide, high, 12, 12);
		graphics.endFill();
		buttonMode = true;
		tabEnabled = false;
		visible = false;
		thumb = new Sprite();
		thumb.x = 2;
		thumb.mouseEnabled = false;
		addChild(thumb);
		addEventListener(MouseEvent.MOUSE_DOWN, take);
		addEventListener(Event.REMOVED_FROM_STAGE, drop);
	}

	/** There is so much now, `view` of it shows, and `at` is above that. Without more than shows there is no bar. */
	public function show(at:Float, view:Float, full:Float):Void {
		this.view = view;
		this.full = full;
		visible = full > view;
		if (!visible)
			return;
		var now = Math.max(Math.min(30, high / 2), high * view / full);
		if (now != long) {
			long = now;
			paint();
		}
		thumb.y = (high - long) * at / (full - view);
	}

	public function dragged():Bool
		return held != null;

	function paint():Void {
		var across = new Matrix();
		across.createGradientBox(wide - 4, long, 0);
		var g = thumb.graphics;
		g.clear();
		g.lineStyle(1, 0x8A5A00);
		g.beginGradientFill(GradientType.LINEAR, [0xFFE680, 0xFFCC00, 0xC89200], [1, 1, 1], [0, 110, 255], across);
		g.drawRoundRect(0, 0, wide - 4, long, 10, 10);
		g.endFill();
	}

	function take(e:MouseEvent):Void {
		e.stopPropagation();
		if (held != null)
			return;
		var from = mouseY - thumb.y;
		taken = from >= 0 && from <= long ? from : long / 2;
		held = stage;
		held.addEventListener(MouseEvent.MOUSE_MOVE, drag);
		held.addEventListener(MouseEvent.MOUSE_UP, drop);
		drag(null);
	}

	function drag(_:MouseEvent):Void
		go(Math.max(0, Math.min(1, (mouseY - taken) / (high - long))) * (full - view));

	function drop(_:Event):Void {
		if (held == null)
			return;
		held.removeEventListener(MouseEvent.MOUSE_MOVE, drag);
		held.removeEventListener(MouseEvent.MOUSE_UP, drop);
		held = null;
	}
}
