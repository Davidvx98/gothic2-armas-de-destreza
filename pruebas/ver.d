// Fotos del heroe con cada arma. VENTANA=1. Las fotos salen en ver_<copia>.log.<nombre>.png
const int AP_PRIMERA	= 1;
const int AP_ULTIMA		= 14;
instance AP_Muneco (Mst_Default_Sheep)
{
	name = "Muneco"; level = 10; guild = GIL_WOLF; attribute[ATR_HITPOINTS_MAX] = 90000; attribute[ATR_HITPOINTS] = 90000; protection[PROT_EDGE] = 60;
	B_SetVisuals_Sheep (); Npc_SetToFistMode (self);
};
var string AP_Nombre;
func void AP_FotoYa () { Patch_AP_Di (ConcatStrings ("FOTO ", AP_Nombre)); };
func void AP_Vuelta ()			// media vuelta en seco: la camara tarda en seguirle y la foto sale de frente
{
	var oCNpc h; h = _^ (_@ (hero));
	h._zCVob_trafoObjToWorld[0] = negf (h._zCVob_trafoObjToWorld[0]); h._zCVob_trafoObjToWorld[4] = negf (h._zCVob_trafoObjToWorld[4]); h._zCVob_trafoObjToWorld[8] = negf (h._zCVob_trafoObjToWorld[8]);
	h._zCVob_trafoObjToWorld[2] = negf (h._zCVob_trafoObjToWorld[2]); h._zCVob_trafoObjToWorld[6] = negf (h._zCVob_trafoObjToWorld[6]); h._zCVob_trafoObjToWorld[10] = negf (h._zCVob_trafoObjToWorld[10]);
};
func void AP_Foto (var string que, var int n) { AP_Nombre = ConcatStrings (que, IntToString (n)); AP_Vuelta (); FF_ApplyExt (AP_FotoYa, 70, 1); };
func void AP_GolpeA () { Patch_AP_Di (ConcatStrings (ConcatStrings ("FOTO ", AP_Nombre), "a")); };
func void AP_GolpeB () { Patch_AP_Di (ConcatStrings (ConcatStrings ("FOTO ", AP_Nombre), "b")); };
func void AP_GolpeC () { Patch_AP_Di (ConcatStrings (ConcatStrings ("FOTO ", AP_Nombre), "c")); };
func void Patch_AP_Paso (var int n)
{
	if (n == 1)
	{
		Wld_SetTime (12, 0); AI_Teleport (hero, "NW_CITY_MAINSTREET_05"); hero.attribute[ATR_DEXTERITY] = 200; B_AddFightSkill (hero, NPC_TALENT_1H, 70); B_AddFightSkill (hero, NPC_TALENT_2H, 70);
	};
	if (n < 5) { return; };
	var int c; c = (n - 5) / 7; var int p; p = (n - 5) % 7; var int arma; arma = AP_PRIMERA + c;
	if (arma > AP_ULTIMA) { Patch_AP_Di ("FIN"); return; };
	if (p == 0) { AI_RemoveWeapon (hero); };
	if (p == 2) { var int inst; inst = Patch_AD_Instancia (arma); CreateInvItems (hero, inst, 1); Npc_GetInvItem (hero, inst); oCNpc_Equip (_@ (hero), _@ (item)); };
	if (p == 3) { AP_Foto ("vaina", arma); AI_ReadyMeleeWeapon (hero); };
	if (p == 5) { AP_Nombre = ConcatStrings ("detras", IntToString (arma)); AP_FotoYa (); };
	if (p == 6)				// tres instantes del mismo golpe
	{
		Patch_AP_Di ("TECLA ctrl*0.8 arriba*0.6"); AP_Nombre = ConcatStrings ("golpe", IntToString (arma));
		FF_ApplyExt (AP_GolpeA, 230, 1); FF_ApplyExt (AP_GolpeB, 380, 1); FF_ApplyExt (AP_GolpeC, 560, 1);
	};
};
