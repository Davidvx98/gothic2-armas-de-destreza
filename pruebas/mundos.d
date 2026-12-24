// Valle de las Minas y Jharkendar: quien lleva cada arma, tiendas, y si las del suelo se pueden coger. INI=ad_valle.ini y ad_jhark.ini: GothicGame.ini con World=OldWorld\OldWorld.zen o Addon\AddonWorld.zen.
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
func int AP_Mundo (var string m) { return STR_IndexOf (STR_Upper (MEM_World.worldFilename), m) != -1; };
func void AP_Punto (var string que, var int inst, var string punto)		// el objeto, su punto, y el heroe va a cogerlo desde el camino
{
	var int p; p = AP_EnSuelo (inst); if (!p) { Patch_AP_Di (ConcatStrings (que, " NO ESTA EN EL SUELO")); return; };
	var int f; f = MEM_SearchVobByName (punto); if (f) { AP_Pos (punto, f); } else { Patch_AP_Di (ConcatStrings (punto, " NO EXISTE")); };
	AP_Pos (que, p);
	var string wp; wp = AP_WpCerca ();
	Npc_ClearAIQueue (hero); AI_Teleport (hero, wp);
};
func void AP_Coge (var int inst) { var int p; p = AP_EnSuelo (inst); if (p) { var C_Item it; it = _^ (p); AI_GotoItem (hero, it); AI_TakeItem (hero, it); }; };
func void AP_Cogido (var string que, var int inst) { Patch_AP_DiN (ConcatStrings (que, " en la bolsa del heroe"), Npc_HasItems (hero, inst)); AP_Pos ("   el heroe", _@ (hero)); };
func void AP_Mata (var string quien, var int inst)
{
	var int p; p = AP_Npc (quien); if (!p) { return; };
	var C_Npc n; n = _^ (p); n.flags = 0; Npc_ChangeAttribute (n, ATR_HITPOINTS, -99999);
};
func void Patch_AP_Paso (var int n)
{
	if (n == 1)
	{
		Patch_AP_Di (MEM_World.worldFilename); hero.flags = NPC_FLAG_IMMORTAL;
		hero.attribute[ATR_DEXTERITY] = 140; hero.attribute[ATR_HITPOINTS_MAX] = 50000; hero.attribute[ATR_HITPOINTS] = 50000;
	};
	if (n < 7) { return; };
	if (AP_Mundo ("OLDWORLD"))
	{
		if (n == 7)
		{
			AP_Ficha ("SKELETONMAGE_ANGAR", ItMw_AD_Insaciable);
			Kapitel = 2; Patch_AP_Di ("-- capitulo 2"); AP_Tienda ("VLK_4108_ENGOR"); Kapitel = 3; Patch_AP_Di ("-- capitulo 3"); AP_Tienda ("VLK_4108_ENGOR");
			Kapitel = 4; Patch_AP_Di ("-- capitulo 4"); AP_Tienda ("VLK_4108_ENGOR"); AP_Tienda ("VLK_4108_ENGOR");
			AP_Punto ("Sol y Luna", ItMw_AD_SolYLuna, "OW_ITEM_FIREHORT_02"); Npc_ClearAIQueue (hero); AI_Teleport (hero, "CASTLE_36");		// la guarida del dragon
			AP_Mata ("DRAGON_FIRE", 0);
		};
		if (n == 10) { AP_Cogido ("Sol y Luna, antes de andar,", ItMw_AD_SolYLuna); AP_Coge (ItMw_AD_SolYLuna); };
		if (n == 15) || (n == 20) { AP_Cogido ("Sol y Luna", ItMw_AD_SolYLuna); };
		if (n == 20) && (!Npc_HasItems (hero, ItMw_AD_SolYLuna)) { Npc_ClearAIQueue (hero); AI_Teleport (hero, "OW_ITEM_FIREHORT_01"); };
		if (n == 23) { AP_Cogido ("Sol y Luna", ItMw_AD_SolYLuna); if (!Npc_HasItems (hero, ItMw_AD_SolYLuna)) { AP_Coge (ItMw_AD_SolYLuna); }; };
		if (n == 27) { AP_Cogido ("Sol y Luna", ItMw_AD_SolYLuna); AI_GotoWP (hero, "CASTLE_33"); };
		if (n == 33) { AP_Cogido ("bajando de la repisa del tesoro (suelo de la guarida: altura 6970): Sol y Luna", ItMw_AD_SolYLuna); Npc_ClearAIQueue (hero); AI_Teleport (hero, "OW_UNDEAD_DUNGEON_03"); };
		if (n == 36) { AP_Ficha ("SKELETONMAGE_ANGAR", ItMw_AD_Insaciable); hero.flags = 0; };
		if (n == 39) || (n == 42) { AP_Ficha ("SKELETONMAGE_ANGAR", ItMw_AD_Insaciable); Patch_AP_DiN ("vida del heroe", hero.attribute[ATR_HITPOINTS]); };
		if (n == 43) { AP_Mata ("SKELETONMAGE_ANGAR", 0); };
		if (n == 46) { AP_Ficha ("SKELETONMAGE_ANGAR", ItMw_AD_Insaciable); Patch_AP_Di ("FIN"); };
		return;
	};
	if (n == 7)
	{
		AP_Ficha ("BDT_1085_ADDON_BLOODWYN", ItMw_AD_Kris); AP_Ficha ("BDT_1090_ADDON_RAVEN", ItMw_AD_Cuervo);
		AP_Tienda ("PIR_1357_ADDON_GARETT");
		AP_Punto ("Torbellino", ItMw_AD_Torbellino, "FP_ITEM_CANYON_12");
	};
	if (n == 10) { AP_Cogido ("Torbellino, antes de andar,", ItMw_AD_Torbellino); AP_Coge (ItMw_AD_Torbellino); };
	if (n == 14) || (n == 18) || (n == 22) { AP_Cogido ("Torbellino", ItMw_AD_Torbellino); };
	if (n == 23) { Npc_ClearAIQueue (hero); AI_Teleport (hero, "BL_RAVEN_09"); };
	if (n == 27) { AP_Ficha ("BDT_1085_ADDON_BLOODWYN", ItMw_AD_Kris); var int b; b = AP_Npc ("BDT_1085_ADDON_BLOODWYN"); if (b) { var C_Npc bw; bw = _^ (b); hero.flags = 0; B_Attack (bw, hero, AR_KILL, 1); }; };
	if (n == 30) || (n == 32) { AP_Ficha ("BDT_1085_ADDON_BLOODWYN", ItMw_AD_Kris); Patch_AP_DiN ("vida del heroe", hero.attribute[ATR_HITPOINTS]); };
	if (n == 33) { AP_Mata ("BDT_1085_ADDON_BLOODWYN", 0); };
	if (n == 37) { AP_Ficha ("BDT_1085_ADDON_BLOODWYN", ItMw_AD_Kris); Npc_ClearAIQueue (hero); AI_Teleport (hero, "ADW_ADANOSTEMPEL_RAVEN_11"); };
	if (n == 41) { AP_Ficha ("BDT_1090_ADDON_RAVEN", ItMw_AD_Cuervo); AP_Mata ("BDT_1090_ADDON_RAVEN", 0); };
	if (n == 45) { AP_Ficha ("BDT_1090_ADDON_RAVEN", ItMw_AD_Cuervo); Patch_AP_Di ("FIN"); };
};
