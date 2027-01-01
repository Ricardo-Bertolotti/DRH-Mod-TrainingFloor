package mods.training_floor;

/**
 * The game's tables as read from its file: they have what only the server uses. Each is put in order by number or by name when
 * it is first asked for that, so that no hit has to go through hundreds of rows.
 */
class Tables {
	var json:Dynamic;

	var ids:Map<String, Map<Int, Dynamic>> = new Map();

	var names:Map<String, Map<String, Dynamic>> = new Map();

	public function new(json:Dynamic)
		this.json = json;

	public function rows(table:String):Array<Dynamic>
		return Reflect.field(json, table);

	/** Null when there is none. */
	public function byId(table:String, id:Int):Dynamic {
		var all:Map<Int, Dynamic> = ids.get(table);
		if (all == null) {
			all = new Map();
			for (row in rows(table)) {
				var key:Int = row.Id;
				if (!all.exists(key))
					all.set(key, row);
			}
			ids.set(table, all);
		}
		return all.get(id);
	}

	/** By the game's own name for it. */
	public function byConstant(table:String, constant:String):Dynamic {
		var all:Map<String, Dynamic> = names.get(table);
		if (all == null) {
			all = new Map();
			for (row in rows(table)) {
				var key:String = row.Constant;
				if (key != null && !all.exists(key))
					all.set(key, row);
			}
			names.set(table, all);
		}
		return constant == null ? null : all.get(constant);
	}
}
