// Tira al suelo una de cada para que el juego compile sus mallas.
func void Patch_AP_Suelta (var string nombre)
{
	var int i; i = MEM_FindParserSymbol (nombre);
	if (i == -1) { Patch_AP_Di (ConcatStrings ("NO EXISTE ", nombre)); return; };
	Wld_InsertItem (i, Npc_GetNearestWP (hero));
};
func void Patch_AP_Paso (var int n)
{
	if (n != 2) { return; };
	Patch_AP_Suelta ("ITMW_AD_AGUIJON");	Patch_AP_Suelta ("ITMW_AD_ESTILETE");	Patch_AP_Suelta ("ITMW_AD_KRIS");		Patch_AP_Suelta ("ITMW_AD_SUSURRO");
	Patch_AP_Suelta ("ITMW_AD_DAMA");		Patch_AP_Suelta ("ITMW_AD_ROPERA");		Patch_AP_Suelta ("ITMW_AD_SAQUEADORA");	Patch_AP_Suelta ("ITMW_AD_INSACIABLE");
	Patch_AP_Suelta ("ITMW_AD_DRAGON");		Patch_AP_Suelta ("ITMW_AD_GEMELAS");	Patch_AP_Suelta ("ITMW_AD_SOLYLUNA");	Patch_AP_Suelta ("ITMW_AD_CUERVO");
	Patch_AP_Suelta ("ITMW_AD_TORBELLINO");	Patch_AP_Suelta ("ITMW_AD_MENGUANTE");
	Patch_AP_Suelta ("ITMW_AD_GEMELAMANO");	Patch_AP_Suelta ("ITMW_AD_GEMELACADERA"); Patch_AP_Suelta ("ITMW_AD_LUNAMANO");	Patch_AP_Suelta ("ITMW_AD_LUNACADERA");
	Patch_AP_Suelta ("ITMW_AD_CUERVOMANO"); Patch_AP_Suelta ("ITMW_AD_CUERVOCADERA");
	Patch_AP_Suelta ("ITMW_AD_FILO"); Patch_AP_Di ("todas en el suelo");
};
