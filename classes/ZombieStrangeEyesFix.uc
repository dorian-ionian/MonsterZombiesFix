class ZombieStrangeEyesFix extends ZombieStrangeEyes;

replication
{
	reliable if ( Role == ROLE_Authority )
		ClientGibsFix;
}

simulated function PlayHit(float Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> damageType, vector Momentum)
{
	local byte GibFlags;
	local rotator GibRot;

	if ( Role == ROLE_Authority )
	{
		GibFlags = class'ZombieGibFix'.static.ServerPlayHit(self, Damage, InstigatedBy, HitLocation, damageType, Momentum, GibRot);
		if ( GibFlags != 0 )
			ClientGibsFix(GibFlags, GibRot);
	}
}

simulated function ClientGibsFix(byte GibFlags, rotator GibRot)
{
	class'ZombieGibFix'.static.ClientGibs(self, GibFlags, GibRot);
}
