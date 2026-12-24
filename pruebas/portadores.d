// Khorinis: Dexter se ciñe la Ropera, pelea con ella y al morir se le puede quitar; y lo que vendia un tendero muerto (Khaled) no se pierde: en el capitulo 5 lo tiene Hakon.
func int AP_Npc (var string quien)		// puntero, 0 si no existe
{
	var int i; i = MEM_FindParserSymbol (quien); if (i == -1) { return 0; };
	var C_Npc n; n = Hlp_GetNpc (i); if (!Hlp_IsValidNpc (n)) { return 0; };
	return _@ (n);
};
func void AP_Ficha (var string quien, var int inst)
{
	var int p; p = AP_Npc (quien); if (!p) { Patch_AP_Di (ConcatStrings (quien, " NO ESTA")); return; };
	var C_Npc n; n = _^ (p);
	Patch_AP_DiN (ConcatStrings (quien, " lleva la nuestra"), Npc_HasItems (n, inst));
	Patch_AP_DiN ("   destreza", n.attribute[ATR_DEXTERITY]); Patch_AP_DiN ("   vida", n.attribute[ATR_HITPOINTS]);
	if (Npc_HasEquippedMeleeWeapon (n)) { var C_Item w; w = Npc_GetEquippedMeleeWeapon (n); Patch_AP_Di (ConcatStrings ("   al cinto: ", w.name)); };
	if (Npc_HasReadiedMeleeWeapon (n)) { var C_Item r; r = Npc_GetReadiedWeapon (n); Patch_AP_Di (ConcatStrings ("   en la mano: ", r.name)); };
};
func void AP_Tienda (var string quien)
{
	var int p; p = AP_Npc (quien); if (!p) { Patch_AP_Di (ConcatStrings (quien, " NO ESTA")); return; };
	var C_Npc n; n = _^ (p); B_GiveTradeInv (n); var int algo; algo = 0;
	repeat (k, 14); var int k; if (Npc_HasItems (n, Patch_AD_Instancia (k + 1))) { Patch_AP_DiN (ConcatStrings (quien, " vende el arma"), k + 1); algo = 1; }; end;
	if (!algo) { Patch_AP_Di (ConcatStrings (quien, " no vende ninguna nuestra")); };
};
func int AP_EnSuelo (var int inst)		// puntero al objeto suelto en el mundo
{
	var int nodo; nodo = MEM_World.voblist_items; var int ptr; var C_Item it;
	while (nodo);
		ptr = MEM_ReadInt (nodo + 4); nodo = MEM_ReadInt (nodo + 8);
		if (ptr) { it = _^ (ptr); if (Hlp_GetInstanceID (it) == inst) { return ptr; }; };
	end;
	return 0;
};
var int AP_X; var int AP_Y; var int AP_Z;
func void AP_Pos (var string que, var int vob)
{
	AP_X = truncf (MEM_ReadInt (vob + 72)); AP_Y = truncf (MEM_ReadInt (vob + 88)); AP_Z = truncf (MEM_ReadInt (vob + 104));
	que = ConcatStrings (ConcatStrings (que, " en "), IntToString (AP_X)); que = ConcatStrings (ConcatStrings (que, " "), IntToString (AP_Y)); que = ConcatStrings (ConcatStrings (que, " "), IntToString (AP_Z));
	Patch_AP_Di (que);
};
func int AP_Cuadr (var int x, var int y, var int z) { x = (x - AP_X) / 10; y = (y - AP_Y) / 10; z = (z - AP_Z) / 10; return x*x + y*y + z*z; };
func string AP_WpCerca ()		// punto de paso mas cercano a la ultima AP_Pos
{
	var int nodo; nodo = MEM_ReadInt (MEM_World.wayNet + 48); var int d; var int mejor; mejor = 2147483647; var int cual; cual = 0; var zCWaypoint w;
	while (nodo);
		w = _^ (MEM_ReadInt (nodo + 4));
		d = AP_Cuadr (truncf (w.pos[0]), truncf (w.pos[1]), truncf (w.pos[2]));
		if (d < mejor) { mejor = d; cual = MEM_ReadInt (nodo + 4); };
		nodo = MEM_ReadInt (nodo + 8);
	end;
	if (!cual) { return "NINGUNO"; };
	w = _^ (cual); Patch_AP_Di (ConcatStrings ("   punto de paso mas cercano ", w.name)); Patch_AP_DiN ("   a (cm)", roundf (sqrtf (mkf (mejor))) * 10); Patch_AP_DiN ("   su altura", truncf (w.pos[1]));
	return w.name;
};
func void AP_Mata (var string quien) { var int p; p = AP_Npc (quien); if (p) { var C_Npc n; n = _^ (p); n.flags = 0; Npc_ChangeAttribute (n, ATR_HITPOINTS, -99999); }; };
func void AP_Va (var string donde) { Npc_ClearAIQueue (hero); AI_Teleport (hero, donde); };
func void Patch_AP_Paso (var int n)
{
	if (n == 1)
	{
		hero.attribute[ATR_DEXTERITY] = 140; hero.attribute[ATR_HITPOINTS_MAX] = 50000; hero.attribute[ATR_HITPOINTS] = 50000; hero.protection[PROT_EDGE] = 0; hero.protection[PROT_BLUNT] = 0;
		Wld_SetTime (12, 00); AP_Va ("NW_CASTLEMINE_HUT_10");
	};
	if (n == 7)
	{
		AP_Ficha ("BDT_1060_DEXTER", ItMw_AD_Ropera); var C_Npc dx; dx = _^ (AP_Npc ("BDT_1060_DEXTER"));
		if (Npc_GetDistToNpc (dx, hero) > 1000) { Patch_AP_DiN ("aun lejos de Dexter, espero", Npc_GetDistToNpc (dx, hero)); Patch_AP_N = 5; return; };		// la partida va lenta si hay otras abiertas
		Npc_SetRefuseTalk (dx, 300); Npc_ClearAIQueue (dx); B_Attack (dx, hero, AR_KILL, 1);
	};
	if (n == 10) || (n == 13) { AP_Ficha ("BDT_1060_DEXTER", ItMw_AD_Ropera); Patch_AP_DiN ("vida del heroe", hero.attribute[ATR_HITPOINTS]); };
	if (n == 14) { AP_Mata ("BDT_1060_DEXTER"); };
	if (n == 17)
	{
		Patch_AP_Di ("-- muerto"); AP_Ficha ("BDT_1060_DEXTER", ItMw_AD_Ropera); var int r; r = AP_EnSuelo (ItMw_AD_Ropera);
		if (r) && (!Npc_HasItems (dx, ItMw_AD_Ropera)) { AP_Pos ("la Ropera, suelta en el suelo,", r); AP_Pos ("   el heroe", _@ (hero)); AP_Pos ("   Dexter", AP_Npc ("BDT_1060_DEXTER")); var C_Item it; it = _^ (r); AI_GotoItem (hero, it); AI_TakeItem (hero, it); } else { Patch_AP_Di ("la Ropera no esta en el suelo"); };
	};
	if (n == 22) { Patch_AP_DiN ("la Ropera, en la bolsa del heroe", Npc_HasItems (hero, ItMw_AD_Ropera)); };
	if (n == 23) { AP_Va ("NW_BIGFARM_HOUSE_12"); };
	if (n == 27) { AP_Tienda ("SLD_823_KHALED"); AP_Mata ("SLD_823_KHALED"); };
	if (n == 30)
	{
		Patch_AP_Di ("-- Khaled muerto despues de comerciar"); AP_Ficha ("SLD_823_KHALED", ItMw_AD_Gemelas);
		Kapitel = 5; Patch_AP_Di ("-- capitulo 5, Khaled muerto y sin su arma: la marca debe ser 0 y Hakon venderla"); Patch_AP_DiN ("   marca de las Gemelas", MEM_ReadStatArr (Patch_AD_Dada, AD_GEMELAS)); r = AP_EnSuelo (ItMw_AD_Gemelas); if (r) { AP_Pos ("   las Gemelas siguen en el mundo", r); AP_Pos ("   Khaled", AP_Npc ("SLD_823_KHALED")); it = _^ (r); AI_GotoItem (hero, it); AI_TakeItem (hero, it); } else { Patch_AP_Di ("   las Gemelas ya no existen"); };
	};
	if (n == 35) { Patch_AP_DiN ("las Gemelas, en la bolsa del heroe", Npc_HasItems (hero, ItMw_AD_Gemelas)); AP_Tienda ("VLK_407_HAKON"); Patch_AP_Di ("FIN"); };
};
