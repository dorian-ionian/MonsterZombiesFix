//Gib helper for MonsterZombieFix.
//Gib actors have RemoteRole=ROLE_None (XEffects/Gib.uc), so gibs spawned on the server never reach remote clients.
//The server runs the stock gib code and replicates the decap flag and throw rotation. Clients rebuild the same gibs locally.
class ZombieGibFix extends Object;

//Returns True when this hit decapitated the zombie.
static function bool ServerPlayHit(MonsterZombie Z, float Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> DamageType, vector Momentum, out rotator GibRotNet)
{
	local rotator HitRot;
	local bool bDecapNet;

	if ( InstigatedBy != None )
		HitRot = Rotator(HitLocation - (InstigatedBy.Location + InstigatedBy.EyePosition()));
	else
		HitRot = Rotator(Momentum);
	GibRotNet = HitRot;

	if ( Z.bCanDecap && InstigatedBy != None && Z.IsHeadShot(HitLocation, Normal(HitLocation - (InstigatedBy.Location + InstigatedBy.EyePosition())), 1.0) && Damage >= 30 )
	{
		if ( !Z.bDecapited )
		{
			Z.Health += Damage;
			Z.SpawnGiblet(Z.GetGibClass(EGT_Head), Z.GetBoneCoords(Z.HeadBone).Origin, HitRot, 1.0);
			Z.GibCountHead--;
			Z.HideBone('head');
			Z.bDecapited = True;
			bDecapNet = True;
		}
		else
			Z.Health += Damage;
	}

	if ( Z.bShouldGib )
	{
		if ( Z.Health <= 0 )
		{
			Z.SpawnGiblet(Z.GetGibClass(EGT_Torso), Z.Location, HitRot, 1.0);
			Z.GibCountTorso--;
			Z.bGibbed = true;
			while ( Z.GibCountHead-- > 0 )
				Z.SpawnGiblet(Z.GetGibClass(EGT_Head), Z.Location + Z.CollisionHeight * vect(0,0,0.8), HitRot, 1.0);
			while ( Z.GibCountForearm-- > 0 )
				Z.SpawnGiblet(Z.GetGibClass(EGT_UpperArm), Z.Location + Z.CollisionHeight * vect(0,0,0.5), HitRot, 1.0);
			while ( Z.GibCountUpperArm-- > 0 )
				Z.SpawnGiblet(Z.GetGibClass(EGT_Forearm), Z.Location + Z.CollisionHeight * vect(0,0,0.5), HitRot, 1.0);
			while ( Z.GibCountCalf-- > 0 )
				Z.SpawnGiblet(Z.GetGibClass(EGT_Calf), Z.Location - Z.CollisionHeight * vect(0,0,0.25), HitRot, 1.0);
			Z.bHidden = true;
		}
	}
	else if ( Z.Health <= 0 )
		Z.PlayDirectionalDeath(HitLocation);

	return bDecapNet;
}

//Runs on remote clients when the replicated state changes. bGibbed and bDecapited are used as the local "already done" flags.
static function ClientGibs(MonsterZombie Z, bool bDecapNet, rotator GibRotNet)
{
	local int i, HeadCount;

	if ( Z.Role == ROLE_Authority )
		return;

	if ( bDecapNet && !Z.bDecapited )
	{
		Z.bDecapited = True;
		Z.SpawnGiblet(Z.GetGibClass(EGT_Head), Z.GetBoneCoords(Z.HeadBone).Origin, GibRotNet, 1.0);
		Z.HideBone('head');
	}

	if ( Z.bShouldGib && Z.bHidden && Z.Health <= 0 && !Z.bGibbed )
	{
		Z.bGibbed = true;
		Z.SpawnGiblet(Z.GetGibClass(EGT_Torso), Z.Location, GibRotNet, 1.0);

		//The server removes one head gib when it decapitates, so match that here.
		HeadCount = Z.Default.GibCountHead;
		if ( bDecapNet )
			HeadCount--;
		for ( i = 0; i < HeadCount; i++ )
			Z.SpawnGiblet(Z.GetGibClass(EGT_Head), Z.Location + Z.CollisionHeight * vect(0,0,0.8), GibRotNet, 1.0);
		for ( i = 0; i < Z.Default.GibCountForearm; i++ )
			Z.SpawnGiblet(Z.GetGibClass(EGT_UpperArm), Z.Location + Z.CollisionHeight * vect(0,0,0.5), GibRotNet, 1.0);
		for ( i = 0; i < Z.Default.GibCountUpperArm; i++ )
			Z.SpawnGiblet(Z.GetGibClass(EGT_Forearm), Z.Location + Z.CollisionHeight * vect(0,0,0.5), GibRotNet, 1.0);
		for ( i = 0; i < Z.Default.GibCountCalf; i++ )
			Z.SpawnGiblet(Z.GetGibClass(EGT_Calf), Z.Location - Z.CollisionHeight * vect(0,0,0.25), GibRotNet, 1.0);
	}
}
