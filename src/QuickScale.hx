package mods.training_floor;

import combat.weapon.ScalingWeaponController;
import combat.weapon.WeaponGameObject;
import distributedObjects.HeroGameObjectOwner;
import facade.DBFacade;
import gameMasterDictionary.GMAttack;

/** The same as `QuickCharge`, for the weapons that do more the longer they charge. */
class QuickScale extends ScalingWeaponController {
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
			for (i in 0...QuickCharge.FULL)
				update(null);
		super.onWeaponUp(autoAim);
	}
}
