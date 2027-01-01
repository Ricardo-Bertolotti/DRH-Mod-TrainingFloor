package mods.training_floor;

import mods.api.Context;
import mods.api.settings.Slider;

/** How the player wants the attack log: the game's own page of mod settings has both. */
class Look {
	var size:Slider;

	var clear:Slider;

	public function new(ctx:Context, changed:Void->Void) {
		size = ctx.settings.slider("log_size", "Log size", "How big the attack log's letters are, in percent", 60, 200, 10, 100);
		clear = ctx.settings.slider("log_clear", "Log transparency", "How much shows through the attack log, in percent", 0, 90, 5, 15);
		for (one in [size, clear])
			one.onChange(function(_) changed());
	}

	public function scale():Float
		return size.value / 100;

	/** 1 for a black that nothing shows through. */
	public function black():Float
		return 1 - clear.value / 100;
}
