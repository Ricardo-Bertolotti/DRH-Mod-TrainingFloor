package mods.training_floor;

import haxe.Timer;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.MouseEvent;

/** Buttons that go on for as long as they are held: one step at once, and after a moment one after the other. */
class Hold {
	/** In milliseconds: before the second step, and between the ones after it. */
	static inline final WAIT = 350;

	static inline final PACE = 60;

	var timer:Timer;

	var stage:Stage;

	/** What to do once it is let go. */
	var done:Void->Void;

	public function new() {}

	public function on(button:Sprite, step:Void->Void, after:Void->Void):Void
		button.addEventListener(MouseEvent.MOUSE_DOWN, function(_) {
			stop();
			done = after;
			stage = button.stage;
			// The mouse may be anywhere when it is let go
			stage.addEventListener(MouseEvent.MOUSE_UP, release);
			step();
			timer = Timer.delay(function() again(step), WAIT);
		});

	function again(step:Void->Void):Void {
		step();
		timer = Timer.delay(function() again(step), PACE);
	}

	function release(_:MouseEvent):Void {
		stop();
		done();
	}

	public function stop():Void {
		if (timer != null)
			timer.stop();
		timer = null;
		if (stage != null)
			stage.removeEventListener(MouseEvent.MOUSE_UP, release);
		stage = null;
	}
}
