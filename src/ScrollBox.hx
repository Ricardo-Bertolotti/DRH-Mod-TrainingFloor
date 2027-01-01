package mods.training_floor;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;

/** A window on something taller, moved with the mouse wheel or its gold bar. It does nothing between moves. */
class ScrollBox extends Sprite {
	static inline final BAR = 16.0;

	static inline final NOTCH = 70.0;

	/** What moves. */
	public var content:Sprite;

	/** Told what part of the content shows, after each move. */
	public var moved:Float->Float->Void;

	public var inner:Float;

	var view:Float;

	var full = 0.0;

	var at = 0.0;

	var bar:ScrollBar;

	public function new(x:Float, y:Float, wide:Float, high:Float) {
		super();
		this.x = x;
		this.y = y;
		view = high;
		inner = wide - BAR - 8;
		// Clear, so that the wheel works between the rows too
		graphics.beginFill(0x000000, 0);
		graphics.drawRect(0, 0, wide, high);
		graphics.endFill();
		content = new Sprite();
		addChild(content);
		var window = new Shape();
		window.graphics.beginFill(0x000000);
		window.graphics.drawRect(0, 0, inner, high);
		window.graphics.endFill();
		addChild(window);
		content.mask = window;
		bar = new ScrollBar(BAR, high, go);
		bar.x = wide - BAR;
		addChild(bar);
		addEventListener(MouseEvent.MOUSE_WHEEL, function(e:MouseEvent) {
			e.stopPropagation();
			if (e.delta != 0)
				go(at - (e.delta > 0 ? NOTCH : -NOTCH));
		});
	}

	/** The content is this tall now. */
	public function fit(tall:Float):Void {
		full = tall;
		go(at);
	}

	/** Puts that part of the content in the middle. */
	public function reveal(top:Float, bottom:Float):Void
		go((top + bottom - view) / 2);

	public function top():Void
		go(0);

	function go(to:Float):Void {
		at = Math.max(0, Math.min(to, full - view));
		content.y = -at;
		bar.show(at, view, full);
		if (moved != null)
			moved(at, at + view);
	}
}
