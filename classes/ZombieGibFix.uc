//Gib helper for MonsterZombieFix.
//Gib actors have RemoteRole=ROLE_None (XEffects/Gib.uc), so gibs spawned on the server never reach remote clients.
//The server runs the stock gib code and sends a reliable GibFlags/rotation call to the clients, which rebuild the same gibs locally.
//A reliable call is used instead of replicated variables, because the zombie is hidden and destroyed on the server, and the client may never see those states.
class ZombieGibFix extends Object config(MonsterZombiesFix);

//Logs gib RPC sends and receives. Off by default, so it never runs in a release build.
var config bool bDebugGibLog;

//Returns GibFlags: 1 = decapitated, 2 = torso gibbed. 0 means nothing to send to clients.
static function byte ServerPlayHit(MonsterZombie Z, float Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> DamageType, vector Momentum, out rotator GibRotNet)
{
	local rotator HitRot;
	local byte GibFlags;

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
			GibFlags += 1;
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
			GibFlags += 2;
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

	if ( class'ZombieGibFix'.default.bDebugGibLog && GibFlags != 0 )
		Log("ZombieGibFix: server sends GibFlags="$GibFlags$" zombie="$Z$" health="$Z.Health);

	return GibFlags;
}

//Runs on every client from the reliable call. bGibbed and bDecapited stop a repeat on the same zombie.
static function ClientGibs(MonsterZombie Z, byte GibFlags, rotator GibRotNet)
{
	local int i, HeadCount;

	if ( class'ZombieGibFix'.default.bDebugGibLog )
		Log("ZombieGibFix: ClientGibs role="$Z.Role$" zombie="$Z$" GibFlags="$GibFlags$" bDecapited="$Z.bDecapited$" bGibbed="$Z.bGibbed);

	if ( Z.Role == ROLE_Authority )
		return;

	if ( (GibFlags & 1) != 0 && !Z.bDecapited )
	{
		Z.bDecapited = True;
		Z.SpawnGiblet(Z.GetGibClass(EGT_Head), Z.GetBoneCoords(Z.HeadBone).Origin, GibRotNet, 1.0);
		Z.HideBone('head');
	}

	if ( (GibFlags & 2) != 0 && !Z.bGibbed )
	{
		Z.bGibbed = true;
		Z.SpawnGiblet(Z.GetGibClass(EGT_Torso), Z.Location, GibRotNet, 1.0);

		//The server removes one head gib when it decapitates, so match that here.
		HeadCount = Z.Default.GibCountHead;
		if ( (GibFlags & 1) != 0 )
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
