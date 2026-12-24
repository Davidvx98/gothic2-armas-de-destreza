// Fotos de las fichas del inventario y del libro. VENTANA=1
var string AP_Nombre;
func void AP_FotoYa () { Patch_AP_Di (ConcatStrings ("FOTO ", AP_Nombre)); };
func void Patch_AP_Paso (var int n)
{
	if (n == 1)
	{
		AI_Teleport (hero, "NW_CITY_MAINSTREET_05"); hero.attribute[ATR_DEXTERITY] = 200;
		repeat (i, AD_CUANTAS); var int i; CreateInvItems (hero, Patch_AD_Instancia (i + 1), 1); end;
	};
	if (n == 5) { Patch_AD_LeerCuaderno (); AP_Nombre = "libro"; FF_ApplyExt (AP_FotoYa, 500, 1); };
	if (n == 6) { Patch_AP_Di ("TECLA esc"); };
	if (n == 7) { Patch_AP_Di ("TECLA tab"); };
	if (n >= 9) && (n < 25) { AP_Nombre = ConcatStrings ("ficha", IntToString (n - 8)); AP_FotoYa (); Patch_AP_Di ("TECLA der"); };
	if (n == 25) { Patch_AP_Di ("FIN"); };
};
