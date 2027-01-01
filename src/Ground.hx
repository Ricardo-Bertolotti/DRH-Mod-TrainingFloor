package mods.training_floor;

import generatedCode.DungeonTileUsage;
import openfl.geom.Vector3D;

/** The room: plain Arena sand, about two screens each way. No gate, wall, prop or trap. */
class Ground {
	public static inline final NAME = "training_floor";

	static inline final COLUMNS = 4;

	static inline final ROWS = 3;

	static inline final TILE = 900;

	static inline final EDGE = 80;

	/** Where the sand starts. The game puts one tile of edge around it, less than half a wide screen, so each side gets one more. */
	static inline final LEFT = 900;

	/** The middle of the room. */
	public static inline final MIDDLE_X = 2700;

	public static inline final MIDDLE_Y = 1350;

	/** The room's own tile set, as the game reads one from a file: the sand and the darker edge around it. */
	public static function tileSet():String
		return haxe.Json.stringify({LETiles: [tile("TRAINING_SAND", "BASIC_TILE", "CASTLE_ARENA_5555_SOLID"), tile("TRAINING_EDGE", "FILLER_TILE", "CASTLE_ARENA_FILLER")], LETriggers: []});

	static function tile(id:String, category:String, art:String):Dynamic
		return {
			id: id,
			type: "LETile",
			category: category,
			theme: "CASTLE",
			LEBackground: {id: 1, type: "LEBackground", x: 450, y: 450, layer: "background", constant: art},
			LEObjects: [],
			LETriggers: [],
			exits: [0, 0, 0, 0],
			exitTriggers: ["", "", "", ""]
		};

	/** The nearest place that is not too close to the edge. */
	public static function within(x:Float, y:Float):Vector3D
		return new Vector3D(Math.max(LEFT + EDGE, Math.min(LEFT + COLUMNS * TILE - EDGE, x)), Math.max(EDGE, Math.min(ROWS * TILE - EDGE, y)));

	public static function tiles():Array<Dynamic> {
		var all:Array<Dynamic> = [];
		for (row in 0...ROWS)
			for (column in 0...COLUMNS)
				all.push(at(LEFT + column * TILE, row * TILE, "TRAINING_SAND"));
		for (row in -1...ROWS + 1) {
			all.push(at(LEFT - 2 * TILE, row * TILE, "TRAINING_EDGE"));
			all.push(at(LEFT + (COLUMNS + 1) * TILE, row * TILE, "TRAINING_EDGE"));
		}
		return all;
	}

	static function at(x:Int, y:Int, id:String):DungeonTileUsage {
		var one = new DungeonTileUsage();
		one.x = x;
		one.y = y;
		one.tileId = id;
		return one;
	}
}
