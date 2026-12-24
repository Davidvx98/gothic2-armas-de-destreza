// Lares y la cofradia de las cloacas cuentan lo del viejo: se les habla de verdad y se elige nuestra opcion. MOD=1 VENTANA=1 PARTIDA=puerto
const int AP_PRIMERO = 0;	// 1: sin Lares
var int AP_Quien; var int AP_Menu; var int AP_Desde; var int AP_Vuelta;
func void AP_Foto (var string s, var int n) { s = ConcatStrings ("FOTO ", s); Patch_AP_Di (ConcatStrings (s, IntToString (n))); };
func void Patch_AP_Paso (var int n)
{
	if (!Patch_AD_Leido) { return; };			// aun no se ha cargado la partida
	if (n == 1)
	{
		Wld_SetTime (10, 0); AP_Quien = AP_PRIMERO;
		Patch_AP_DiN ("sin ser de la cofradia, Jesper calla (debe ser 0)", DIA_Jesper_AD_Viejo_Condition ());
		Attila_Key = TRUE; Join_Thiefs = TRUE; hero.attribute[ATR_HITPOINTS_MAX] = 5000; hero.attribute[ATR_HITPOINTS] = 5000;
	};
	if (n < 3) { return; };
	var C_Npc l; var int sabe; var int puede; var string sitio; other = _^ (_@ (hero));
	if (AP_Quien == 0) { l = Hlp_GetNpc (VLK_449_Lares); sabe = Npc_KnowsInfo (hero, DIA_Lares_AD_Valle); puede = TRUE; sitio = "NW_CITY_HABOUR_02_B"; };
	if (AP_Quien == 1) { l = Hlp_GetNpc (VLK_447_Cassia); sabe = Npc_KnowsInfo (hero, DIA_Cassia_AD_Viejo); puede = DIA_Cassia_AD_Viejo_Condition (); sitio = "NW_CITY_KANAL_ROOM_05_02"; };
	if (AP_Quien == 2) { l = Hlp_GetNpc (VLK_446_Jesper); sabe = Npc_KnowsInfo (hero, DIA_Jesper_AD_Viejo); puede = DIA_Jesper_AD_Viejo_Condition (); sitio = "NW_CITY_KANAL_22"; };
	if (AP_Quien == 3) { l = Hlp_GetNpc (VLK_445_Ramirez); sabe = Npc_KnowsInfo (hero, DIA_Ramirez_AD_Viejo); puede = DIA_Ramirez_AD_Viejo_Condition (); sitio = "NW_CITY_KANAL_ROOM_04_01"; };
	if (AP_Quien == 4) { Patch_AP_Di ("FIN"); return; };
	AP_Vuelta += 1;
	if (AP_Vuelta == 1) { AP_Desde = 0; AP_Menu = 0; AI_Teleport (hero, sitio); return; };
	if (AP_Vuelta == 3) { Patch_AP_DiN (ConcatStrings (l.name, " a"), Npc_GetDistToNpc (l, hero)); };
	if (AP_Vuelta < 4) { return; };
	if (sabe)
	{
		AP_Desde += 1;
		if (AP_Desde % 4 == 2) { AP_Foto ("g", AP_Quien * 100 + AP_Desde); };
		if (InfoManager_HasFinished ()) || (MEM_InformationMan.IsWaitingForSelection) || (AP_Desde > 40)
		{
			Patch_AP_Di (ConcatStrings (l.name, " lo ha contado")); AP_Quien += 1; AP_Vuelta = 0;
			AI_StopProcessInfos (l);
		};
		return;
	};
	if (AP_Vuelta > 45) { Patch_AP_Di (ConcatStrings (l.name, ": NO SE HA CONSEGUIDO")); AP_Foto ("mal", AP_Quien); AP_Quien += 1; AP_Vuelta = 0; return; };
	if (InfoManager_HasFinished ()) { AI_TurnToNpc (hero, l); if (AP_Vuelta % 3 == 0) { Patch_AP_Di ("TECLA ctrl*0.6 arriba*0.4"); }; return; };
	if (!MEM_InformationMan.IsWaitingForSelection) { Patch_AP_Di ("TECLA esc"); return; };
	if (!puede) { Patch_AP_Di ("TECLA enter"); return; };
	AP_Menu += 1;			// la nuestra es la ultima antes de FIN
	if (AP_Menu < 3) { Patch_AP_Di ("TECLA arriba"); } else if (AP_Menu == 3) { AP_Foto ("menu", AP_Quien); } else { Patch_AP_Di ("TECLA enter"); AP_Menu = 0; };
};
