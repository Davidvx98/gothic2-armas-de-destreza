// Un vistazo a un idioma: el cuaderno, una frase de Lares y tres fichas de arma. IDIOMA=ru MOD=1 VENTANA=1, 35 segundos
func void AP_Foto (var string s) { Patch_AP_Di (ConcatStrings ("FOTO ", s)); };
func void Patch_AP_Paso (var int n)
{
	var C_Npc l; l = Hlp_GetNpc (VLK_449_Lares);
	if (n == 1)
	{
		AI_Teleport (hero, "NW_CITY_HABOUR_02_B"); hero.attribute[ATR_DEXTERITY] = 200;
		CreateInvItems (hero, ItMw_AD_Filo, 1); CreateInvItems (hero, ItMw_AD_Ropera, 1); CreateInvItems (hero, ItMw_AD_SolYLuna, 1);
	};
	if (n == 6) { Patch_AD_Pliego = 1; AI_UseItem (hero, ItWr_AD_Cuaderno); };
	if (n == 10) { AP_Foto ("1cuaderno"); };
	if (n == 11) { Patch_AP_Di ("TECLA enter"); };
	if (n == 13) { AI_TurnToNpc (hero, l); AI_TurnToNpc (l, hero); AI_Output (l, hero, "DIA_Lares_AD_Viejo_03"); };
	if (n == 16) { AP_Foto ("2lares"); };
	if (n == 21) { Patch_AP_Di ("TECLA tab"); };
	if (n == 23) { AP_Foto ("3ficha"); Patch_AP_Di ("TECLA der"); };
	if (n == 25) { AP_Foto ("4ficha"); Patch_AP_Di ("TECLA der"); };
	if (n == 27) { AP_Foto ("5ficha"); Patch_AP_Di ("FIN"); };
};
