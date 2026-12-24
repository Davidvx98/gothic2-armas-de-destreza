// Reparto por Khorinis, tiendas, y lo que pasa al vencer a alguien con cada arma.
instance AP_Bandido (Npc_Default)
{
	name = "Bandido de prueba"; guild = GIL_BDT; id = 9999; voice = 1; npctype = NPCTYPE_MAIN; level = 8;
	attribute[ATR_HITPOINTS_MAX] = 200; attribute[ATR_HITPOINTS] = 200; attribute[ATR_STRENGTH] = 10; attribute[ATR_DEXTERITY] = 10;
	B_SetNpcVisual (self, MALE, "Hum_Head_Bald", 1, 1, NO_ARMOR);
	B_SetFightSkills (self, 10);
};
instance AP_Lobo (Mst_Default_Wolf) { B_SetVisuals_Wolf (); Npc_SetToFistMode (self); start_aistate = ZS_MM_AllScheduler; aivar[AIV_MM_RoamStart] = OnlyRoutine; level = 10; attribute[ATR_HITPOINTS_MAX] = 200; attribute[ATR_HITPOINTS] = 200; };

func void AP_Tiene (var string quien, var int inst)
{
	var int i; i = MEM_FindParserSymbol (quien);
	var C_Npc n; n = Hlp_GetNpc (i);
	if (Hlp_IsValidNpc (n)) { Patch_AP_DiN (quien, Npc_HasItems (n, inst)); } else { Patch_AP_Di (ConcatStrings (quien, " no esta")); };
};
func void AP_Suelo (var string que, var int inst, var string punto)
{
	var int nodo; nodo = MEM_World.voblist_items; var int ptr; var C_Item it;
	while (nodo);
		ptr = MEM_ReadInt (nodo + 4); nodo = MEM_ReadInt (nodo + 8);
		if (ptr) { it = _^ (ptr); if (Hlp_GetInstanceID (it) == inst) { Patch_AP_Di (ConcatStrings (que, " en el suelo")); return; }; };
	end;
	Patch_AP_Di (ConcatStrings (que, " NO ESTA EN EL SUELO"));
};
func void AP_Tienda (var string quien)
{
	var int i; i = MEM_FindParserSymbol (quien); var C_Npc n; n = Hlp_GetNpc (i);
	B_GiveTradeInv (n);
	repeat (k, AD_CUANTAS); var int k; if (Npc_HasItems (n, Patch_AD_Instancia (k + 1))) { Patch_AP_DiN (ConcatStrings (quien, " vende el arma"), k + 1); }; end;
};
func void AP_Pelea (var int arma, var int rival)
{
	var int inst; inst = Patch_AD_Instancia (arma);
	CreateInvItems (hero, inst, 1); Npc_GetInvItem (hero, inst); oCNpc_Equip (_@ (hero), _@ (item));
	AI_ReadyMeleeWeapon (hero); Wld_SpawnNpcRange (hero, rival, 1, 130);
	Patch_AP_DiN ("== ARMA", arma); Patch_AP_DiN ("  oro", Npc_HasItems (hero, ItMi_Gold)); Patch_AP_DiN ("  experiencia", hero.exp); Patch_AP_DiN ("  almas", Patch_AD_Almas);
};
func void AP_Cuenta (var int rival)
{
	var C_Npc n; n = Hlp_GetNpc (rival);
	if (Hlp_IsValidNpc (n)) { Patch_AP_DiN ("  vida del rival", n.attribute[ATR_HITPOINTS]); Patch_AP_DiN ("  inconsciente", Npc_IsInState (n, ZS_Unconscious)); };
	Patch_AP_DiN ("  oro", Npc_HasItems (hero, ItMi_Gold)); Patch_AP_DiN ("  experiencia", hero.exp); Patch_AP_DiN ("  almas", Patch_AD_Almas);
};
func void AP_Pega (var int rival) { var C_Npc n; n = Hlp_GetNpc (rival); if (Hlp_IsValidNpc (n)) { AI_TurnToNpc (hero, n); }; Patch_AP_Di ("TECLA ctrl*0.95 arriba*0.7"); };
func void Patch_AP_Paso (var int n)
{
	if (n == 1)
	{
		AI_Teleport (hero, "NW_FARM1_MILL_01"); hero.attribute[ATR_DEXTERITY] = 140; hero.attribute[ATR_HITPOINTS_MAX] = 5000; hero.attribute[ATR_HITPOINTS] = 5000;
		B_AddFightSkill (hero, NPC_TALENT_1H, 100); B_AddFightSkill (hero, NPC_TALENT_2H, 100);
	};
	if (n == 6)
	{
		AP_Tiene ("BDT_1060_DEXTER", ItMw_AD_Ropera); AP_Tiene ("TROLL_BLACK", ItMw_AD_Menguante); AP_Tiene ("VLK_494_ATTILA", ItMw_AD_Susurro);
		AP_Suelo ("Estilete", ItMw_AD_Estilete, ""); Patch_AP_DiN ("libro", Npc_HasItems (hero, ItWr_AD_Cuaderno));
		AP_Tienda ("VLK_407_HAKON"); AP_Tienda ("BAU_980_SAGITTA"); AP_Tienda ("SLD_823_KHALED");
		var int antes; antes = Kapitel; Kapitel = 5; Patch_AP_Di ("-- capitulo 5"); AP_Tienda ("VLK_407_HAKON"); Kapitel = antes;
	};
	if (n == 8) { AP_Pelea (AD_SAQUEADORA, AP_Lobo); };
	if (n > 8) && (n < 13) { AP_Pega (AP_Lobo); };
	if (n == 13) { AP_Cuenta (AP_Lobo); AI_RemoveWeapon (hero); };
	if (n == 15) { AP_Pelea (AD_AGUIJON, AP_Bandido); };
	if (n == 16) || (n == 17) { AP_Pega (AP_Bandido); };
	if (n >= 18) && (n <= 24) { AP_Cuenta (AP_Bandido); };
	if (n == 25) { AI_RemoveWeapon (hero); };
	if (n == 26) { Patch_AP_Di ("FIN"); };
};
