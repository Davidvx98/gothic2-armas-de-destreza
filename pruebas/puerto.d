// Deja la partida lista para las demas pruebas: en el puerto, con Lares saludado y el cuaderno leido. MOD=1 GUARDAR=puerto
var int AP_Fin; var int AP_Menus;
func void Patch_AP_Paso (var int n)
{
	var C_Npc l; l = Hlp_GetNpc (VLK_449_Lares);
	if (n == 1) { Wld_SetTime (3, 0); AI_Teleport (hero, "NW_CITY_HABOUR_02_B"); return; };
	if (n == 6) { AI_UseItem (hero, ItWr_AD_Cuaderno); };
	if (n == 9) { Patch_AP_Di ("TECLA enter"); };
	if (n < 11) { return; };
	if (AP_Fin) { AP_Fin += 1; if (AP_Fin == 4) { Patch_AP_Di ("GUARDAR"); }; if (AP_Fin == 9) { Patch_AP_Di ("FIN"); }; return; };
	if (InfoManager_HasFinished ())
	{
		if (Npc_KnowsInfo (hero, DIA_Lares_HALLO)) { AP_Fin = 1; Patch_AP_DiN ("leido", Patch_AD_Leido); return; };
		AI_TurnToNpc (hero, l); if (n % 3 == 0) { Patch_AP_Di ("TECLA ctrl*0.6 arriba*0.4"); }; return;
	};
	if (!MEM_InformationMan.IsWaitingForSelection) { Patch_AP_Di ("TECLA esc"); return; };
	// sus dos preguntas, la primera respuesta; despues, FIN (la ultima)
	AP_Menus += 1;
	if (AP_Menus <= 2) { Patch_AP_Di ("TECLA enter"); }
	else if (AP_Menus % 2) { Patch_AP_Di ("TECLA arriba"); }
	else { Patch_AP_Di ("TECLA enter"); };
};
