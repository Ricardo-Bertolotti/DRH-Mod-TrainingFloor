package mods.training_floor;

import facade.DBFacade;
import starling.display.DisplayObject;
import starling.display.DisplayObjectContainer;

/** Boosters never run out here, so the number beside each is hidden. The game shows it again with its next hero. */
class Counts {
	public static function hide(game:DBFacade):Void {
		var layers = game.starlingLayerManager;
		if (layers != null)
			search(layers.hudLayer, 0);
	}

	static function search(inside:DisplayObjectContainer, depth:Int):Void {
		for (i in 0...inside.numChildren) {
			var child = inside.getChildAt(i);
			var box = Std.downcast(child, DisplayObjectContainer);
			if (box == null)
				continue;
			if (child.name == "consumables_01" || child.name == "consumables_02") {
				for (name in ["quantity", "textx"]) {
					var part:DisplayObject = box.getChildByName(name);
					if (part != null)
						part.visible = false;
				}
			} else if (depth < 3)
				search(box, depth + 1);
		}
	}
}
