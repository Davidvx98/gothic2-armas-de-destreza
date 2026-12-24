// Lares ensena dualista y el golpe mortal; las parejas piden su nivel; y el Filo mata en el acto, mucho menos a los epicos.
const int AP_FOTOS = 0;		// 1 con VENTANA=1: abre el dialogo de verdad y le hace una foto
instance AP_Lobo (Mst_Default_Wolf) { name = "Lobo"; B_SetVisuals_Wolf (); Npc_SetToFistMode (self); attribute[ATR_HITPOINTS_MAX] = 90000; attribute[ATR_HITPOINTS] = 90000; };
var int AP_Golpes; var int AP_Muertes;
func void AP_Ponte (var int arma)
{
	var int inst; inst = Patch_AD_Instancia (arma);
	if (!Npc_HasItems (hero, inst)) { CreateInvItems (hero, inst, 1); };
	Npc_GetInvItem (hero, inst); oCNpc_Equip (_@ (hero), _@ (item));
};
func void AP_Estado (var string s) { Patch_AP_Di (s); Patch_AP_DiN ("  dualista", Patch_AD_Dualista); Patch_AP_DiN ("  mortal", Patch_AD_Mortal); Patch_AP_DiN ("  PA", hero.lp); Patch_AP_DiN ("  lleva", Patch_AD_Lleva ()); };
func void AP_ConLares () { self = Hlp_GetNpc (VLK_449_Lares); other = Hlp_GetNpc (hero); };
func void AP_Final () { if (MEM_ReadInt (ESI + 8) == _@ (hero)) { AP_Golpes += 1; if (EDI >= 80000) { AP_Muertes += 1; }; Patch_AP_DiN ("   golpe", EDI); }; };
func int AP_Sorteo (var int epico)		// de cada 20000 golpes, cuantos matan
{
	var int c; c = 0; var int mil; mil = (1 + Patch_AD_Mortal) * 10; if (epico) { mil = mil / 10; };
	repeat (i, 20000); var int i; if (Hlp_Random (1000) < mil) { c += 1; }; end;
	return c;
};
func void Patch_AP_Paso (var int n)
{
	var C_Npc l; l = Hlp_GetNpc (VLK_449_Lares);
	if (n == 1)
	{
		hero.attribute[ATR_DEXTERITY] = 150; hero.attribute[ATR_HITPOINTS_MAX] = 9000; hero.attribute[ATR_HITPOINTS] = 9000; B_AddFightSkill (hero, NPC_TALENT_1H, 100); hero.lp = 100;
		AI_Teleport (hero, "NW_CITY_MAINSTREET_05"); AI_Teleport (l, "NW_CITY_MAINSTREET_05"); HookEngineF (6736583, 5, AP_Final);
	};
	if (n == 5) { AP_Estado ("al empezar"); AP_Ponte (AD_GEMELAS); };
	if (n == 6) { AP_Estado ("Gemelas sin nivel (lleva 0)"); AP_ConLares (); Patch_AD_LaresDualista (); };
	if (n == 7) { AP_Ponte (AD_GEMELAS); };
	if (n == 8) { AP_Estado ("Gemelas con nivel 1 (lleva 10; 90 PA)"); AP_Ponte (AD_CUERVO); };
	if (n == 9) { AP_Estado ("Cuervo con nivel 1 (lleva 0)"); AP_ConLares (); Patch_AD_LaresDualista (); AP_ConLares (); Patch_AD_LaresDualista (); };
	if (n == 10) { AP_Ponte (AD_CUERVO); };
	if (n == 11) { AP_Estado ("Cuervo con nivel 3 (lleva 12; 55 PA)"); AP_ConLares (); Patch_AP_DiN ("ofrece mortal sin el Filo (0)", Patch_AD_PuedeMortal ()); AP_Ponte (AD_FILO); };
	if (n == 12)
	{
		Patch_AP_DiN ("y con el Filo (1)", Patch_AD_PuedeMortal ()); Patch_AP_DiN ("al 1%, de 20000 (200)", AP_Sorteo (0)); Patch_AP_DiN ("epico, 0,1% (20)", AP_Sorteo (1));
		if (AP_FOTOS) { hero.lp = 100; AP_ConLares (); AI_StartState (l, ZS_Talk, 1, ""); };
	};
	if (n == 13) && (!AP_FOTOS)
	{
		AP_ConLares (); Patch_AD_LaresMortal (); AP_ConLares (); Patch_AD_LaresMortal (); AP_ConLares (); Patch_AD_LaresMortal (); AP_ConLares (); Patch_AD_LaresMortal ();
		AP_Estado ("cuatro mejoras (4; 15 PA)"); AP_ConLares (); Patch_AP_DiN ("sigue ofreciendo (0)", Patch_AD_LaresEnsena ());
		Patch_AP_DiN ("al 5%, de 20000 (1000)", AP_Sorteo (0)); Patch_AP_DiN ("epico, 0,5% (100)", AP_Sorteo (1));
		AI_Teleport (hero, "NW_FARM1_MILL_01");
	};
	if (n == 18) && (!AP_FOTOS) { Patch_AD_Mortal = 99; AI_ReadyMeleeWeapon (hero); Wld_SpawnNpcRange (hero, AP_Lobo, 1, 120); };		// 100 %: el lobo cae al primer golpe
	if (n > 18) && (n < 24) && (!AP_FOTOS) { var C_Npc w; w = Hlp_GetNpc (AP_Lobo); if (Hlp_IsValidNpc (w)) { AI_TurnToNpc (hero, w); }; Patch_AP_Di ("TECLA ctrl*0.95 arriba*0.7"); };
	if (n == 24) { if (!AP_FOTOS) { Patch_AP_DiN ("golpes", AP_Golpes); Patch_AP_DiN ("de ellos mortales", AP_Muertes); w = Hlp_GetNpc (AP_Lobo); Patch_AP_DiN ("lobo muerto", Npc_IsDead (w)); }; Patch_AP_Di ("FIN"); };
	if (AP_FOTOS) && (n == 15) { Patch_AP_Di ("TECLA abajo"); };
	if (AP_FOTOS) && (n > 13) { Patch_AP_Di (ConcatStrings ("FOTO lares", IntToString (n))); };
	if (AP_FOTOS) && (n == 17) { Patch_AP_Di ("TECLA enter"); };
};
