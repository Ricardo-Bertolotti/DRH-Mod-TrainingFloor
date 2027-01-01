package mods.training_floor;

/** The game's lists, which a script cannot write as `new Vector`. */
class Lists {
	public static function of(items:Array<Dynamic>):Dynamic
		return fill("openfl._Vector.ObjectVector", items);

	public static function numbers(items:Array<Dynamic>):Dynamic
		return fill("openfl._Vector.IntVector", items);

	static function fill(kind:String, items:Array<Dynamic>):Dynamic {
		var list:Dynamic = Type.createInstance(Type.resolveClass(kind), [0, false, null]);
		for (item in items)
			list.push(item);
		return list;
	}
}
