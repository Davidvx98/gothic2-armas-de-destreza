// El cuaderno (abrir, flechas, cerrar) y despues Lares contando la historia del viejo. MOD=1 VENTANA=1
var int AP_X;
func void AP_Foto (var string s, var int n) { s = ConcatStrings ("FOTO ", s); Patch_AP_Di (ConcatStrings (s, IntToString (n))); };
func void Patch_AP_Paso (var int n)
{
	if (n == 1) { AI_Teleport (hero, "NW_CITY_MAINSTREET_05"); CreateInvItems (hero, ItWr_Kraeuterliste, 1); };
	if (n == 7) { Patch_AP_DiN ("cuadernos", Npc_HasItems (hero, ItWr_AD_Cuaderno)); AI_UseItem (hero, ItWr_AD_Cuaderno); };
	if (n >= 10) && (n <= 19) { if (n % 2) { Patch_AP_Di ("TECLA der"); } else { AP_Foto ("p", n); Patch_AP_DiN ("pliego", Patch_AD_Pliego); }; };
	if (n == 20) || (n == 21) { Patch_AP_Di ("TECLA izq"); };
	if (n == 22) { Patch_AP_DiN ("tras dos izquierdas (debe ser 2)", Patch_AD_Pliego); Patch_AP_DiN ("abierto", Patch_AD_Abierto); Patch_AP_Di ("TECLA enter"); };
	if (n == 24) { AP_Foto ("cerrado", 0); Patch_AP_DiN ("cerrado (debe ser 0)", Patch_AD_Abierto); AP_X = Npc_GetDistToWP (hero, "NW_CITY_MAINSTREET_05"); Patch_AP_Di ("TECLA arriba*0.8"); };
	if (n == 26) { Patch_AP_DiN ("anda", Npc_GetDistToWP (hero, "NW_CITY_MAINSTREET_05") - AP_X); AI_UseItem (hero, ItWr_Kraeuterliste); };
	if (n == 29) { Patch_AP_Di ("TECLA der"); };
	if (n == 30) { AP_Foto ("otro", 0); Patch_AP_DiN ("con otro libro, la flecha no hace nada (debe ser 2)", Patch_AD_Pliego); Patch_AP_Di ("TECLA enter"); };
	if (n < 32) { return; };
	n = n - 31;
	var C_Npc l; l = Hlp_GetNpc (VLK_449_Lares);
	if (n == 1) { Wld_SetTime (3, 0); AI_Teleport (hero, "NW_CITY_HABOUR_02_B"); };
	if (n == 5) || (n == 7) { AI_TurnToNpc (hero, l); };
	if (n == 8) { Patch_AP_Di ("TECLA ctrl*0.6 arriba*0.4"); };
	if (n == 17) || (n == 26) { Patch_AP_Di ("TECLA enter"); }
	else if (n > 8) && (n < 36) { Patch_AP_Di ("TECLA esc"); };
	if (n == 36) || (n == 37) { Patch_AP_Di ("TECLA arriba"); };
	if (n == 38) { AP_Foto ("menu", 0); };
	if (n == 39) { Patch_AP_Di ("TECLA enter"); };
	if (n > 39) && (n < 80) { AP_Foto ("l", n); };
	if (n == 80) { Patch_AP_DiN ("sabe lo del viejo", Npc_KnowsInfo (hero, DIA_Lares_AD_Viejo)); Patch_AP_Di ("FIN"); };
};
