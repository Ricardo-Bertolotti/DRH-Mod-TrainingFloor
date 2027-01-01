package mods.training_floor;

import combat.attack.AttackTimeline;
import combat.attack.AttackTimelineAction;
import combat.attack.CircleColliderAttackTimelineAction;
import combat.attack.ProjectileAttackTimelineAction;
import combat.attack.RectangleColliderTimelineAction;
import combat.weapon.WeaponGameObject;
import distributedObjects.DistributedDungeonFloor;
import distributedObjects.NPCGameObject;
import facade.DBFacade;
import generatedCode.CombatResult;
import openfl.geom.Vector3D;

/**
 * An enemy's attack as the game plays it. For enemies the game only shows it, as its server decides who is hit: here the
 * same shapes and shots of the attack find that out, as they do for the hero's own attacks.
 */
class Swing extends AttackTimeline {
	var foe:Foe;

	public function new(foe:Foe, weapon:WeaponGameObject, npc:NPCGameObject, steps:Dynamic, game:DBFacade, floor:DistributedDungeonFloor) {
		super(weapon, npc, npc.actorView, steps, game, floor);
		this.foe = foe;
	}

	override function parseAction(actionObj:Dynamic):AttackTimelineAction {
		var step:Dynamic = actionObj;
		var ahead = new Vector3D(Skill.number(step.xOffset, 0), Skill.number(step.yOffset, 0));
		var aside = new Vector3D(Skill.number(step.xGlobalOffset, 0), Skill.number(step.yGlobalOffset, 0));
		var lasts = step.lifeTime == null ? 1 : Std.int(step.lifeTime);
		var again = Std.int(Skill.number(step.hitDelayPerObject, 0));
		if (step.type == "circleCollider")
			return new CircleColliderAttackTimelineAction(mWeapon, mActorGameObject, mActorView, mDBFacade, mDistributedDungeonFloor, landed, step.radius,
				ahead, aside, lasts, again);
		if (step.type == "rectangleCollider")
			return new RectangleColliderTimelineAction(mWeapon, mActorGameObject, mActorView, mDBFacade, mDistributedDungeonFloor, landed, ahead, aside,
				step.halfWidth, step.halfHeight, Skill.number(step.rotation, 0), lasts, again);
		if (step.type == "projectile")
			return ProjectileAttackTimelineAction.buildFromJson(mActorGameObject, mActorView, mDBFacade, mDistributedDungeonFloor, actionObj, mWeapon, landed);
		return super.parseAction(actionObj);
	}

	function landed(result:CombatResult):Void
		foe.landed(result);

	static function number(value:Dynamic):Float
		return value == null ? 0 : value;
}
