package mods.training_floor;

import distributedObjects.HeroGameObjectOwner;
import generatedCode.AttackChoreography;
import generatedCode.CombatResult;
import generatedCode.HeroGameObjectOwnerNetworkComponent;
import networkCode.DcNetworkPacket;
import openfl.Vector;

/** Where the game reports the hero's steps, attacks and hits. The fight takes the attacks and hits. */
class HeroLink extends HeroGameObjectOwnerNetworkComponent {
	var fight:Fight;

	public function new(fight:Fight, hero:HeroGameObjectOwner) {
		super(hero, null, hero.id);
		this.fight = fight;
	}

	/** The hits of the attack's first moment come with it. */
	override public function send_ProposeAttackChoreography(attackChoreography:AttackChoreography):Void {
		fight.launch(attackChoreography);
		fight.hit(attackChoreography.combatResults);
	}

	override public function send_ProposeCombatResults(combatResults:Vector<CombatResult>):Void
		fight.hit(combatResults);

	override public function Send_packet(packet:DcNetworkPacket):Void {}
}
