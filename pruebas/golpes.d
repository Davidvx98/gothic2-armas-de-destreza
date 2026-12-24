// El heroe pega a un muneco con cada arma, con las teclas de verdad, y se apunta el dano que sale del motor.
const int AP_PRIMERA	= 1;
const int AP_ULTIMA		= 15;
const int AP_DES		= 160;
const int AP_ARMADURA	= 60;
const int AP_CICLO		= 6;
const int AP_ESPALDA	= 0;	// 1: el muneco mira a otro lado

instance AP_Muneco (Mst_Default_Sheep)
{
	name = "Muneco"; level = 10; guild = GIL_WOLF;
	attribute[ATR_HITPOINTS_MAX] = 50000; attribute[ATR_HITPOINTS] = 50000;
	protection[PROT_EDGE] = AP_ARMADURA; protection[PROT_BLUNT] = AP_ARMADURA;
	B_SetVisuals_Sheep ();
	Npc_SetToFistMode (self);
};
var int AP_Vida;
func void AP_Final ()		// detras del enganche del mod: el dano definitivo
{
	if (MEM_ReadInt (ESI + 8) != _@ (hero)) { return; };
	var string s; s = ConcatStrings ("   golpe ", IntToString (EDI)); s = ConcatStrings (s, " pleno "); s = ConcatStrings (s, IntToString (MEM_ReadInt (ESP + 284))); var C_Npc quien; quien = _^ (EBP); s = ConcatStrings (s, " a "); Patch_AP_Di (ConcatStrings (s, quien.name));
};
func void Patch_AP_Paso (var int n)
{
	var C_Npc m;
	if (n == 1)
	{
		AI_Teleport (hero, "NW_FARM1_MILL_01");
		Patch_AD_Dualista = 3;
		hero.attribute[ATR_DEXTERITY] = AP_DES; hero.attribute[ATR_STRENGTH] = 20; hero.attribute[ATR_HITPOINTS_MAX] = 5000; hero.attribute[ATR_HITPOINTS] = 5000;
		B_AddFightSkill (hero, NPC_TALENT_1H, 100); B_AddFightSkill (hero, NPC_TALENT_2H, 100);
		HookEngineF (6736583, 5, AP_Final);
	};
	if (n == 6) { Wld_SpawnNpcRange (hero, AP_Muneco, 1, 120); };
	if (n < 8) { return; };
	m = Hlp_GetNpc (AP_Muneco); if (!Hlp_IsValidNpc (m)) { Patch_AP_Di ("FIN sin muneco"); return; };
	var int c; c = (n - 8) / AP_CICLO;
	var int p; p = (n - 8) % AP_CICLO;
	var int arma; arma = AP_PRIMERA + c;
	if (arma > AP_ULTIMA) { Patch_AP_Di ("FIN"); return; };
	if (p == 0) { AI_RemoveWeapon (hero); };
	if (p == 1)
	{
		var int inst; inst = Patch_AD_Instancia (arma);
		CreateInvItems (hero, inst, 1); Npc_GetInvItem (hero, inst); oCNpc_Equip (_@ (hero), _@ (item));		// EquipItem no equipa al jugador
		AI_ReadyMeleeWeapon (hero); AI_TurnToNpc (hero, m); if (!AP_ESPALDA) { AI_TurnToNpc (m, hero); };
		Patch_AP_DiN ("ARMA", arma);
	};
	if (p == 2)
	{
		var C_Item w; w = Npc_GetReadiedWeapon (hero);
		if (Hlp_IsValidItem (w)) { Patch_AP_Di (ConcatStrings (" en la mano: ", w.name)); } else { Patch_AP_Di (" NO LA EMPUNA"); };
		Patch_AP_DiN (" estilo", Patch_AD_Estilo); Patch_AP_DiN (" lejos", Npc_GetDistToNpc (hero, m));
		AP_Vida = m.attribute[ATR_HITPOINTS];
		Patch_AP_Di ("TECLA ctrl*3.4");
	};
	if (p >= 2) { Patch_AP_Di ("TECLA arriba*0.8"); };
	if (p == AP_CICLO - 1) { Patch_AP_DiN (" vida quitada en total", AP_Vida - m.attribute[ATR_HITPOINTS]); };
};
