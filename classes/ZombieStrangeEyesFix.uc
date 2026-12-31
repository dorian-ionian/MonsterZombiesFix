class ZombieStrangeEyesFix extends ZombieStrangeEyes;

simulated function PlayHit(float Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> damageType, vector Momentum)
{
	if ( Role == ROLE_Authority )
		class'ZombieGibFix'.static.ServerPlayHit(self, Damage, InstigatedBy, HitLocation, damageType, Momentum);
}
