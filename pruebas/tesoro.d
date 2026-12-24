// El Filo del asesino, en el tesoro del dragon de hielo: donde cae y si se puede coger. Con INI=ad_valle.ini (World=OldWorld\OldWorld.zen)
func int AP_Busca (var int inst)
{
	var int nodo; nodo = MEM_World.voblist_items; var int ptr; var C_Item it;
	while (nodo);
		ptr = MEM_ReadInt (nodo + 4); nodo = MEM_ReadInt (nodo + 8);
		if (ptr) { it = _^ (ptr); if (Hlp_GetInstanceID (it) == inst) { return ptr; }; };
	end;
	return 0;
};
func void AP_Donde (var string que, var int inst)
{
	var int p; p = AP_Busca (inst); if (!p) { Patch_AP_Di (ConcatStrings (que, " NO ESTA")); return; };
	var zCVob v; v = _^ (p); var string s; s = ConcatStrings (que, ": ");
	s = ConcatStrings (s, IntToString (truncf (v.trafoObjToWorld[3]))); s = ConcatStrings (s, " "); s = ConcatStrings (s, IntToString (truncf (v.trafoObjToWorld[7]))); s = ConcatStrings (s, " "); s = ConcatStrings (s, IntToString (truncf (v.trafoObjToWorld[11])));
	Patch_AP_Di (s);
};
func void Patch_AP_Paso (var int n)
{
	if (n == 1) { hero.attribute[ATR_HITPOINTS_MAX] = 90000; hero.attribute[ATR_HITPOINTS] = 90000; };
	if (n == 6) { AP_Donde ("Filo", ItMw_AD_Filo); AP_Donde ("la tablilla del juego en ICEHORT_01", ItWr_ManaStonePlate2_Addon); AP_Donde ("Sol y Luna", ItMw_AD_SolYLuna); AI_Teleport (hero, "OW_ITEM_ICEHORT_02"); };
	if (n == 10)
	{
		var int p; p = AP_Busca (ItMw_AD_Filo); if (p) { var C_Item it; it = _^ (p); Patch_AP_DiN ("heroe a", Npc_GetDistToItem (hero, it)); Patch_AP_DiN ("  lo ve", Npc_CanSeeItem (hero, it)); AI_TakeItem (hero, it); };
	};
	if (n == 16) { Patch_AP_DiN ("en la bolsa", Npc_HasItems (hero, ItMw_AD_Filo)); Patch_AP_Di ("FIN"); };
};
