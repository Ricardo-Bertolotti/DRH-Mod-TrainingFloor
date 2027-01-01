package mods.training_floor;

import combat.weapon.ChargeWeaponController;
import combat.weapon.WeaponGameObject;
import distributedObjects.HeroGameObjectOwner;
import facade.DBFacade;
import gameMasterDictionary.GMAttack;

/** A weapon as the game controls it, but without its cooldown, or with every attack fully charged at once, or both. */
class QuickCharge extends ChargeWeaponController {
	/** The game counts how long the key is down in frames: more of them than any weapon needs for a full charge. */
	public static inline final FULL = 120;

	var cools:Bool;

	var charges:Bool;

	/** It went off while the key was still down. */
	var spent = false;

	public function new(game:DBFacade, weapon:WeaponGameObject, hero:HeroGameObjectOwner, cools:Bool, charges:Bool) {
		super(game, weapon, hero);
		this.cools = cools;
		this.charges = charges;
	}

	override public function startCooldown(attack:GMAttack = null) {
		if (cools)
			super.startCooldown(attack);
	}

	override public function onWeaponDown(autoAim:Bool = true) {
		spent = false;
		super.onWeaponDown(autoAim);
	}

	/** The key is held long enough for a charge. */
	override public function startHoldingAttack() {
		if (charges) {
			super.startHoldingAttack();
			return;
		}
		onWeaponUp();
		spent = true;
	}

	override public function onWeaponUp(autoAim:Bool = true) {
		if (spent) {
			spent = false;
			return;
		}
		if (!charges)
			for (i in 0...FULL)
				update(null);
		super.onWeaponUp(autoAim);
	}
}
