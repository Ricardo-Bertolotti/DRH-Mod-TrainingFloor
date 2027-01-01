package mods.training_floor;

/** What the modifiers on the hero's weapons do, from the rows of the game's table. */
class Gear {
	/** Each weapon's modifiers. */
	var worn:Array<Array<Dynamic>> = [];

	/** What the weapons add to a pet's damage. */
	public var fury = 0.0;

	/** Buster points for each enemy beaten. */
	public var spoils = 0;

	public function new(fight:Fight, choices:Choices) {
		for (slot in 0...Choices.WEAPONS) {
			var rows:Array<Dynamic> = [];
			for (kind in ["first", "second"])
				if (choices.get(kind + slot) != 0)
					rows.push(fight.tables.byId("Modifiers", choices.get(kind + slot)));
			worn.push(rows);
			if (choices.weaponOf(slot) == null)
				continue;
			var legend = fight.tables.byId("LegendaryModifiers", choices.get("legend" + slot)).Constant;
			// "Increases pet damage by 20 + Weapon Level * 1.8"
			if (legend == "ANIMAL_FURY")
				fury += 20 + 1.8 * choices.get("power" + slot);
			else if (legend == "BUSTER_GENERATOR")
				spoils++;
		}
	}

	/** The modifiers of the weapon in a slot, none for what is not a weapon. */
	public function on(slot:Int):Array<Dynamic>
		return slot < worn.length ? worn[slot] : [];

	/** What they multiply together in a column of that table, 1 without any. */
	public function factor(slot:Int, column:String):Float {
		var total = 1.0;
		for (row in on(slot))
			total *= Skill.number(Reflect.field(row, column), 1);
		return total;
	}

	/** A critical hit does twice the damage, or once more than what the best modifier says. */
	public function critical(slot:Int):Float {
		var most = 0.0;
		for (row in on(slot))
			most = Math.max(most, Skill.number(row.CRIT_DAMAGE, 0));
		return 1 + (most > 0 ? most : 1);
	}

	/** What they add together: the chance of a critical hit (0 to 1), or of food (0 to 100). */
	public function sum(slot:Int, what:String):Float {
		var total = 0.0;
		for (row in on(slot))
			total += Skill.number(Reflect.field(row, what), 0);
		return total;
	}
}
