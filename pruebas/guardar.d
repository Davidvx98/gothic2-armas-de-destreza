// Guardar y cargar con una pareja en la mano. Se lanza con GUARDA="16" CARGA="21"
var int AP_Cargas;
func string AP_EnHueco (var string h)
{
	var int s; s = Patch_AD_Hueco (h); if (!s) { return "sin hueco"; };
	var int v; v = MEM_ReadInt (s + 48); if (!v) { return "vacio"; };
	var C_Item it; it = _^ (v); return it.visual;
};
func void Patch_AP_Paso (var int n)
{
	if (n == 1)
	{
		AI_Teleport (hero, "NW_FARM1_MILL_01"); hero.attribute[ATR_DEXTERITY] = 140; B_AddFightSkill (hero, NPC_TALENT_1H, 70); Patch_AD_Almas = 23;
	};
	if (n == 3) { CreateInvItems (hero, ItMw_AD_SolYLuna, 1); Npc_GetInvItem (hero, ItMw_AD_SolYLuna); oCNpc_Equip (_@ (hero), _@ (item)); };
	if (n == 6) { AI_ReadyMeleeWeapon (hero); };
	if (n == 5) || (n == 8) || (n > 8)
	{
		Patch_AP_DiN ("segundo", n); Patch_AP_DiN ("  estilo", Patch_AD_Estilo);
		Patch_AP_Di (ConcatStrings ("  mano izquierda: ", AP_EnHueco ("ZS_LEFTHAND"))); Patch_AP_Di (ConcatStrings ("  cadera: ", AP_EnHueco ("BIP01 SPINE")));
		Patch_AP_DiN ("  lleva", Patch_AD_Lleva ());
	};
	if (n == 10) { AI_RemoveWeapon (hero); };		// se guarda con la pareja envainada
	if (n == 15) { Patch_AP_Di ("FIN"); };
};
