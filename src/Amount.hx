package mods.training_floor;

/** Numbers as the attack log writes them. */
class Amount {
	public static function decimals(value:Float, places:Int):String {
		var digits = StringTools.lpad(Std.string(Math.round(value * Math.pow(10, places))), "0", places + 1);
		return digits.substr(0, digits.length - places) + "." + digits.substr(digits.length - places);
	}

	public static function percent(part:Float, whole:Float):String
		return Math.round(part / whole * 100) + "%";

	/** From a million on, short: 1.23M. A dash for nothing. */
	public static function some(value:Float):String {
		if (value == 0)
			return "-";
		if (value >= 1000000000)
			return decimals(value / 1000000000, 2) + "B";
		if (value >= 1000000)
			return decimals(value / 1000000, 2) + "M";
		return Choices.amount(value);
	}
}
