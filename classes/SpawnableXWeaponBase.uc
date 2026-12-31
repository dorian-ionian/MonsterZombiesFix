//=============================================================================
// SpawnableXWeaponBase
// An xWeaponBase that is not static, and picks a random stock weapon on spawn.
//=============================================================================
class SpawnableXWeaponBase extends xWeaponBase;

var class<Weapon> StockWeapons[10];

simulated function PostBeginPlay()
{
	// xWeaponBase.PostBeginPlay derives PowerUp from WeaponType, so pick first.
	WeaponType = StockWeapons[Rand(ArrayCount(StockWeapons))];
	Super.PostBeginPlay();
}

defaultproperties
{
	bStatic=False
	StockWeapons(0)=Class'XWeapons.AssaultRifle'
	StockWeapons(1)=Class'XWeapons.BioRifle'
	StockWeapons(2)=Class'XWeapons.ShockRifle'
	StockWeapons(3)=Class'XWeapons.LinkGun'
	StockWeapons(4)=Class'XWeapons.Minigun'
	StockWeapons(5)=Class'XWeapons.FlakCannon'
	StockWeapons(6)=Class'XWeapons.RocketLauncher'
	StockWeapons(7)=Class'XWeapons.SniperRifle'
	StockWeapons(8)=Class'XWeapons.Painter'
	StockWeapons(9)=Class'XWeapons.ShieldGun'
}
