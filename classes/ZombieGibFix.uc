//Gib helper for MonsterZombieFix.
//Gib actors have RemoteRole=ROLE_None (XEffects/Gib.uc), and the stock gib code only runs on the server.
//The server runs the stock gib code, then spawns a bAlwaysRelevant ZombieGibRelay. Each client rebuilds the gibs from the relay.
//The relay is used instead of a reliable RPC on the zombie, because the zombie is hidden and destroyed on the server and can leave client relevance before the call is delivered.
class ZombieGibFix extends Object config(MonsterZombiesFix);

//Logs relay spawns and gib state. Off by default, so it never runs in a release build.
var config bool bDebugGibLog;

//Server only. Runs the stock gib logic and spawns the relay when anything was gibbed.
static function ServerPlayHit(MonsterZombie Z, float Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> DamageType, vector Momentum)
{
	local rotator HitRot;
	local byte GibFlags;
	local vector HeadLoc;
	local ZombieGibRelay Relay;

	if ( InstigatedBy != None )
		HitRot = Rotator(HitLocation - (InstigatedBy.Location + InstigatedBy.EyePosition()));
	else
		HitRot = Rotator(Momentum);

	if ( Z.bCanDecap && InstigatedBy != None && Z.IsHeadShot(HitLocation, Normal(HitLocation - (InstigatedBy.Location + InstigatedBy.EyePosition())), 1.0) && Damage >= 30 )
	{
		if ( !Z.bDecapited )
		{
			Z.Health += Damage;
			HeadLoc = Z.GetBoneCoords(Z.HeadBone).Origin;
			Z.SpawnGiblet(Z.GetGibClass(EGT_Head), HeadLoc, HitRot, 1.0);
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

	if ( GibFlags != 0 )
	{
		Relay = Z.Spawn(class'ZombieGibRelay',,, Z.Location, HitRot);
		if ( Relay != None )
		{
			Relay.ZombieClass = Z.Class;
			Relay.HeadGibClass = Z.GetGibClass(EGT_Head);
			Relay.TorsoGibClass = Z.GetGibClass(EGT_Torso);
			Relay.UpperArmGibClass = Z.GetGibClass(EGT_UpperArm);
			Relay.ForearmGibClass = Z.GetGibClass(EGT_Forearm);
			Relay.CalfGibClass = Z.GetGibClass(EGT_Calf);
			Relay.GibFlags = GibFlags;
			Relay.GibRot = HitRot;
			Relay.GibLoc = Z.Location;
			Relay.GibHeadLoc = HeadLoc;
			Relay.GibVelocity = Z.Velocity;
			Relay.GibRadius = Z.CollisionRadius;
			Relay.GibHeight = Z.CollisionHeight;
		}
		if ( class'ZombieGibFix'.default.bDebugGibLog )
			Log("ZombieGibFix: server relay GibFlags="$GibFlags$" zombie="$Z$" relay="$Relay);
	}
}
