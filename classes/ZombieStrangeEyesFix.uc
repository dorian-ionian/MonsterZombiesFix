class ZombieStrangeEyesFix extends ZombieStrangeEyes;

var bool bDecapNet;
var rotator GibRotNet;

replication
{
	reliable if ( Role == ROLE_Authority )
		bDecapNet, GibRotNet;
}

simulated function PlayHit(float Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> damageType, vector Momentum)
{
	bDecapNet = class'ZombieGibFix'.static.ServerPlayHit(self, Damage, InstigatedBy, HitLocation, damageType, Momentum, GibRotNet);
}

simulated event PostNetReceive()
{
	Super.PostNetReceive();
	class'ZombieGibFix'.static.ClientGibs(self, bDecapNet, GibRotNet);
}
