// Lo que no se ve en golpes.d: heridas que no matan a personas, desvio de la Dama Blanca, barrido, tercer golpe y curacion nocturna.
instance AP_Bandido (Npc_Default)
{
	name = "Bandido de prueba"; guild = GIL_BDT; id = 9999; voice = 1; npctype = NPCTYPE_MAIN; level = 8;
	attribute[ATR_HITPOINTS_MAX] = 200; attribute[ATR_HITPOINTS] = 200;
	B_SetNpcVisual (self, MALE, "Hum_Head_Bald", 1, 1, NO_ARMOR);
};
instance AP_Lobo (Mst_Default_Wolf) { name = "Lobo uno"; B_SetVisuals_Wolf (); Npc_SetToFistMode (self); start_aistate = ZS_MM_AllScheduler; aivar[AIV_MM_RoamStart] = OnlyRoutine; level = 10; attribute[ATR_HITPOINTS_MAX] = 9000; attribute[ATR_HITPOINTS] = 9000; attribute[ATR_STRENGTH] = 60; };
instance AP_Lobo2 (Mst_Default_Wolf) { name = "Lobo dos"; B_SetVisuals_Wolf (); Npc_SetToFistMode (self); start_aistate = ZS_MM_AllScheduler; aivar[AIV_MM_RoamStart] = OnlyRoutine; level = 10; attribute[ATR_HITPOINTS_MAX] = 9000; attribute[ATR_HITPOINTS] = 9000; attribute[ATR_STRENGTH] = 60; };
var int AP_Golpes; var int AP_Desvios; var int AP_VidaLobo2;
func void AP_Final ()
{
	if (EBP == _@ (hero)) { AP_Golpes += 1; if (!EDI) { AP_Desvios += 1; }; return; };
	if (MEM_ReadInt (ESI + 8) == _@ (hero)) { Patch_AP_DiN ("   golpe", EDI); };
};
func void AP_Empuna (var int arma)
{
	var int inst; inst = Patch_AD_Instancia (arma);
	CreateInvItems (hero, inst, 1); Npc_GetInvItem (hero, inst); oCNpc_Equip (_@ (hero), _@ (item)); AI_ReadyMeleeWeapon (hero); Patch_AP_DiN ("== ARMA", arma);
};
func void Patch_AP_Paso (var int n)
{
	var C_Npc a; var C_Npc b;
	if (n == 1)
	{
		AI_Teleport (hero, "NW_FARM1_MILL_01"); hero.attribute[ATR_DEXTERITY] = 140; hero.attribute[ATR_HITPOINTS_MAX] = 30000; hero.attribute[ATR_HITPOINTS] = 20000;
		B_AddFightSkill (hero, NPC_TALENT_1H, 100); B_AddFightSkill (hero, NPC_TALENT_2H, 100); HookEngineF (6736583, 5, AP_Final);
	};
	if (n == 5) { Wld_SpawnNpcRange (hero, AP_Bandido, 1, 900); Wld_SpawnNpcRange (hero, AP_Lobo, 1, 150); Wld_SpawnNpcRange (hero, AP_Lobo2, 1, 150); };
	if (n == 6)
	{
		a = Hlp_GetNpc (AP_Bandido); Patch_AD_Herir (a, 9999); Patch_AP_DiN ("persona tras 9999 de herida (debe ser 1)", a.attribute[ATR_HITPOINTS]);
		AP_Empuna (AD_DAMA);				// los lobos muerden durante 12 segundos
	};
	if (n == 18) { Patch_AP_DiN ("mordiscos", AP_Golpes); Patch_AP_DiN ("desviados (1 de cada 5)", AP_Desvios); Patch_AP_DiN ("replica preparada", Patch_AD_Replica); AI_RemoveWeapon (hero); };
	if (n == 21) { AP_Empuna (AD_MENGUANTE); b = Hlp_GetNpc (AP_Lobo2); AP_VidaLobo2 = b.attribute[ATR_HITPOINTS]; };
	if (n > 21) && (n < 27) { a = Hlp_GetNpc (AP_Lobo); AI_TurnToNpc (hero, a); Patch_AP_Di ("TECLA ctrl*0.95 arriba*0.7"); };
	if (n == 27)
	{
		a = Hlp_GetNpc (AP_Lobo); b = Hlp_GetNpc (AP_Lobo2); AP_VidaLobo2 = b.attribute[ATR_HITPOINTS]; Patch_AP_DiN ("vida del otro lobo", AP_VidaLobo2);
		Patch_AD_Barrido (_@ (a), 100); Patch_AP_DiN ("tras un barrido de 100", b.attribute[ATR_HITPOINTS]);
		Patch_AP_DiN ("distancia", Npc_GetDistToNpc (b, hero)); Patch_AP_Di ("FIN");
	};
};
