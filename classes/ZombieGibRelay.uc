//Carries one zombie's gib data from the server to clients.
//A zombie is hidden and destroyed on the server, so it can leave client relevance before a call reaches the client.
//This actor is bAlwaysRelevant, and rebuilds the gibs on each client in PostNetBeginPlay, after its replicated variables are set.
class ZombieGibRelay extends Info;

var class<MonsterZombie> ZombieClass;
var class<Gib> HeadGibClass, TorsoGibClass, UpperArmGibClass, ForearmGibClass, CalfGibClass;
var byte GibFlags;
var rotator GibRot;
var vector GibLoc, GibHeadLoc, GibVelocity;
var float GibRadius, GibHeight;

replication
{
	reliable if ( Role == ROLE_Authority )
		ZombieClass, HeadGibClass, TorsoGibClass, UpperArmGibClass, ForearmGibClass, CalfGibClass, GibFlags, GibRot, GibLoc, GibHeadLoc, GibVelocity, GibRadius, GibHeight;
}

simulated event PostNetBeginPlay()
{
	if ( Role < ROLE_Authority )
		SpawnGibs();
}

//Same gibs as the server spawned in ZombieGibFix.ServerPlayHit. Counts come from the zombie class defaults.
simulated function SpawnGibs()
{
	local int i, HeadCount;

	if ( class'ZombieGibFix'.default.bDebugGibLog )
		Log("ZombieGibFix: relay on client zombie="$ZombieClass$" GibFlags="$GibFlags);

	if ( (GibFlags & 1) != 0 )
		SpawnGiblet(HeadGibClass, GibHeadLoc, GibRot, 1.0);

	if ( (GibFlags & 2) != 0 )
	{
		SpawnGiblet(TorsoGibClass, GibLoc, GibRot, 1.0);

		//The server removes one head gib when it decapitates, so match that here.
		HeadCount = ZombieClass.default.GibCountHead;
		if ( (GibFlags & 1) != 0 )
			HeadCount--;
		for ( i = 0; i < HeadCount; i++ )
			SpawnGiblet(HeadGibClass, GibLoc + GibHeight * vect(0,0,0.8), GibRot, 1.0);
		for ( i = 0; i < ZombieClass.default.GibCountForearm; i++ )
			SpawnGiblet(UpperArmGibClass, GibLoc + GibHeight * vect(0,0,0.5), GibRot, 1.0);
		for ( i = 0; i < ZombieClass.default.GibCountUpperArm; i++ )
			SpawnGiblet(ForearmGibClass, GibLoc + GibHeight * vect(0,0,0.5), GibRot, 1.0);
		for ( i = 0; i < ZombieClass.default.GibCountCalf; i++ )
			SpawnGiblet(CalfGibClass, GibLoc - GibHeight * vect(0,0,0.25), GibRot, 1.0);
	}
}

//Matches MonsterZombie.SpawnGiblet, using the zombie size and velocity sent by the server.
simulated function SpawnGiblet(class<Gib> GibClass, vector Loc, rotator Rot, float GibPerterbation)
{
	local Gib Giblet;
	local vector Direction, Dummy;

	if ( (GibClass == None) || class'GameInfo'.static.UseLowGore() )
		return;

	Giblet = Spawn(GibClass,,, Loc, Rot);
	if ( Giblet == None )
		return;

	Giblet.SetDrawScale(Giblet.DrawScale * (GibRadius+GibHeight)/69); // 69 = 25 + 44
	GibPerterbation *= 32768.0;
	Rot.Pitch += ( FRand() * 2.0 * GibPerterbation ) - GibPerterbation;
	Rot.Yaw += ( FRand() * 2.0 * GibPerterbation ) - GibPerterbation;
	Rot.Roll += ( FRand() * 2.0 * GibPerterbation ) - GibPerterbation;

	GetAxes(Rot, Dummy, Dummy, Direction);

	Giblet.Velocity = GibVelocity + Normal(Direction) * 100.0;
}

defaultproperties
{
	RemoteRole=ROLE_SimulatedProxy
	bAlwaysRelevant=True
	LifeSpan=2.0
}
