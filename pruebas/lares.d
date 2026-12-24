// El dialogo de Lares de verdad: se le habla, se salta su saludo y se elige nuestra opcion. VENTANA=1
func void Patch_AP_Paso (var int n)
{
	var C_Npc l; l = Hlp_GetNpc (VLK_449_Lares);
	// de madrugada, que en el muelle solo esta el
	if (n == 1) { Wld_SetTime (3, 0); hero.lp = 100; hero.attribute[ATR_DEXTERITY] = 150; CreateInvItems (hero, ItMw_AD_Filo, 1); AI_Teleport (hero, "NW_CITY_HABOUR_02_B"); };
	if (n == 5) || (n == 7) { Patch_AP_DiN ("Lares a", Npc_GetDistToNpc (l, hero)); AI_TurnToNpc (hero, l); };
	if (n == 8) { Patch_AP_Di ("TECLA ctrl*0.6 arriba*0.4"); };
	// su saludo tiene dos preguntas; lo demas se salta
	if (n == 17) || (n == 26) { Patch_AP_Di ("TECLA enter"); }
	else if (n > 8) && (n < 36) { Patch_AP_Di ("TECLA esc"); };
	if (n == 36) || (n == 37) { Patch_AP_Di ("TECLA arriba"); };		// de la primera a la ultima (FIN), y a la nuestra
	if (n == 39) { Patch_AP_Di ("TECLA enter"); };
	if (n > 39) && (n < 44) { Patch_AP_Di ("TECLA esc"); };
	if (n == 45) { Patch_AP_Di ("TECLA enter"); };						// el primer nivel de dualista
	if (n > 46) && (n < 50) { Patch_AP_Di ("TECLA esc"); };
	if (n == 38) || (n == 44) || (n == 46) || (n == 51) { Patch_AP_Di (ConcatStrings ("FOTO d", IntToString (n))); };
	if (n == 52) { Patch_AP_DiN ("dualista", Patch_AD_Dualista); Patch_AP_DiN ("mortal", Patch_AD_Mortal); Patch_AP_DiN ("PA", hero.lp); Patch_AP_Di ("FIN"); };
};
