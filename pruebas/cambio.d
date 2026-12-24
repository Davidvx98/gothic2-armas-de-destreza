// Desenvainar y envainar ocho veces una pareja y dos cambios de mundo de verdad (Khorinis, Valle, Khorinis; unos 75 s): ni caidas, ni objetos repetidos, ni segundas hojas sueltas en el mundo (debe haber una).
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
func int AP_Cuantos (var int inst)			// sueltos en el mundo (cuenta tambien los que cuelgan de un cuerpo, si el motor los apunta)
{
	var int nodo; nodo = MEM_World.voblist_items; var int ptr; var C_Item it; var int c; c = 0;
	while (nodo);
		ptr = MEM_ReadInt (nodo + 4); nodo = MEM_ReadInt (nodo + 8);
		if (ptr) { it = _^ (ptr); if (inst) { if (Hlp_GetInstanceID (it) == inst) { c += 1; }; } else { if (Patch_AD_EsSegunda (Hlp_GetInstanceID (it))) { c += 1; }; }; };
	end;
	return c;
};
func void AP_Estado (var string cuando)
{
	var oCNpc h; h = Hlp_GetNpc (hero); var int s; var C_Item it; var string t; var int v;
	Patch_AP_Di (ConcatStrings (ConcatStrings (ConcatStrings ("== ", cuando), ", mundo "), MEM_World.worldFilename));
	Patch_AP_DiN ("  lleva", Patch_AD_Lleva ()); Patch_AP_DiN ("  en la mano", Patch_AD_EnMano ()); Patch_AP_DiN ("  estilo", Patch_AD_Estilo);
	repeat (i, h.activeOverlays_numInArray); var int i; Patch_AP_Di (ConcatStrings ("  animacion puesta ", MEM_ReadStringArray (h.activeOverlays_array, i))); end;
	repeat (j, MEM_ReadInt (_@ (hero) + 2488)); var int j;
		s = MEM_ReadIntArray (MEM_ReadInt (_@ (hero) + 2480), j); v = MEM_ReadInt (s + 48);
		t = ConcatStrings ("  hueco ", MEM_ReadString (s));
		if (v) { if (Hlp_Is_oCItem (v)) { it = _^ (v); t = ConcatStrings (ConcatStrings (t, ": "), it.visual); } else { t = ConcatStrings (t, ": otra cosa"); }; Patch_AP_Di (t); }
		else if (Hlp_StrCmp (MEM_ReadString (s), "BIP01 SPINE")) || (Hlp_StrCmp (MEM_ReadString (s), "ZS_LEFTHAND")) { Patch_AP_Di (ConcatStrings (t, ": vacio")); };
	end;
	t = "  bolsa del heroe:"; repeat (k, 14); var int k; v = Npc_HasItems (hero, Patch_AD_Instancia (k + 1)); if (v) { t = ConcatStrings (ConcatStrings (ConcatStrings (ConcatStrings (t, " "), IntToString (k + 1)), "x"), IntToString (v)); }; end; Patch_AP_Di (t);
	v = Npc_HasItems (hero, ItMw_AD_GemelaMano) + Npc_HasItems (hero, ItMw_AD_GemelaCadera) + Npc_HasItems (hero, ItMw_AD_LunaMano) + Npc_HasItems (hero, ItMw_AD_LunaCadera) + Npc_HasItems (hero, ItMw_AD_CuervoMano) + Npc_HasItems (hero, ItMw_AD_CuervoCadera);
	Patch_AP_DiN ("  segundas hojas en la bolsa (debe ser 0)", v); Patch_AP_DiN ("  segundas hojas en el mundo", AP_Cuantos (0)); Patch_AP_DiN ("  libros", Npc_HasItems (hero, ItWr_AD_Cuaderno));
	t = "  repartidas:"; repeat (m, 14); var int m; if (MEM_ReadStatArr (Patch_AD_Dada, m + 1)) { t = ConcatStrings (ConcatStrings (t, " "), IntToString (m + 1)); }; end; Patch_AP_Di (t);
	t = "  en el suelo:"; repeat (q, 14); var int q; v = AP_Cuantos (Patch_AD_Instancia (q + 1)); if (v) { t = ConcatStrings (ConcatStrings (ConcatStrings (ConcatStrings (t, " "), IntToString (q + 1)), "x"), IntToString (v)); }; end; Patch_AP_Di (t);
	v = AP_Npc ("SKELETONMAGE_ANGAR"); if (v) { var C_Npc a; a = _^ (v); Patch_AP_DiN ("  Angar lleva Insaciable", Npc_HasItems (a, ItMw_AD_Insaciable)); };
	v = AP_Npc ("BDT_1060_DEXTER"); if (v) { var C_Npc d; d = _^ (v); Patch_AP_DiN ("  Dexter lleva Ropera", Npc_HasItems (d, ItMw_AD_Ropera)); };
};
func void AP_Viaja (var string mundo, var string punto)		// lo mismo que hace oCTriggerChangeLevel: el motor cambia de mundo al acabar el cuadro
{
	Patch_AP_Di (ConcatStrings ("** VIAJE A ", mundo)); MEM_Game.loadNextLevelName = mundo; MEM_Game.loadNextLevelStart = punto; MEM_Game.loadNextLevel = TRUE;
};
func void AP_Sobrantes ()			// segundas hojas del mundo: cual, referencias, posicion y a que distancia
{
	var int nodo; nodo = MEM_World.voblist_items; var int ptr; var C_Item it;
	while (nodo);
		ptr = MEM_ReadInt (nodo + 4); nodo = MEM_ReadInt (nodo + 8);
		if (ptr) { it = _^ (ptr); if (Patch_AD_EsSegunda (Hlp_GetInstanceID (it))) { AP_Pos (ConcatStrings ("     ", it.visual), ptr); Patch_AP_DiN ("       referencias", MEM_ReadInt (ptr + 4)); Patch_AP_DiN ("       marcas del objeto", it.flags); }; };
	end;
};
func void Patch_AP_Paso (var int n)
{
	if (n == 1)
	{
		AI_Teleport (hero, "NW_FARM1_MILL_01"); hero.flags = NPC_FLAG_IMMORTAL;
		hero.attribute[ATR_DEXTERITY] = 140; hero.attribute[ATR_HITPOINTS_MAX] = 50000; hero.attribute[ATR_HITPOINTS] = 50000; B_AddFightSkill (hero, NPC_TALENT_1H, 70);
	};
	if (n == 3) { CreateInvItems (hero, ItMw_AD_Gemelas, 1); Npc_GetInvItem (hero, ItMw_AD_Gemelas); oCNpc_Equip (_@ (hero), _@ (item)); };
	if (n >= 5) && (n < 22) { if (n % 2) { AI_ReadyMeleeWeapon (hero); } else { AI_RemoveWeapon (hero); }; };		// ocho veces desenvainar y envainar
	if (n == 6) || (n == 13) { Patch_AP_DiN ("  segundas hojas en el mundo", AP_Cuantos (0)); };
	if (n == 22) { AP_Estado ("tras desenvainar y envainar ocho veces"); AP_Pos ("     el heroe", _@ (hero)); AP_Sobrantes ();};
	if (n == 26) { AP_Estado ("a punto de viajar"); };
	if (n == 29) { AP_Viaja ("OLDWORLD\OLDWORLD.ZEN", "START_OW_ORETRAIL"); };
	if (n == 32) { AP_Estado ("en el Valle, recien llegado con ella empunada"); AI_RemoveWeapon (hero); };
	if (n == 35) { AP_Estado ("en el Valle, 6 s despues"); AP_Viaja ("NEWWORLD\NEWWORLD.ZEN", "START_NW_ORETRAIL_OW"); };
	if (n == 41) { AP_Estado ("otra vez en Khorinis"); AP_Sobrantes (); Patch_AP_Di ("FIN"); };
};
