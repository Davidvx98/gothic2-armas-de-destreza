// Tendero y heroe inconscientes: ni se pierden armas ni quedan segundas hojas tiradas. Y la carrera de Susurro no se come una pocion.
instance AP_Maton (Npc_Default)
{
	name = "Maton"; guild = GIL_NONE; id = 9998; voice = 1; npctype = NPCTYPE_MAIN; level = 1;
	attribute[ATR_HITPOINTS_MAX] = 900; attribute[ATR_HITPOINTS] = 900; attribute[ATR_STRENGTH] = 80;
	B_SetNpcVisual (self, MALE, "Hum_Head_Bald", 1, 1, NO_ARMOR); EquipItem (self, ItMw_1h_Bau_Axe); fight_tactic = FAI_HUMAN_STRONG;
};
func int AP_Sueltas ()			// segundas hojas que hay en el mundo, en el cuerpo o en el suelo
{
	var int c; c = 0; var int nodo; nodo = MEM_World.voblist_items; var int ptr; var C_Item it;
	while (nodo);
		ptr = MEM_ReadInt (nodo + 4); nodo = MEM_ReadInt (nodo + 8);
		if (ptr) { it = _^ (ptr); if (Patch_AD_EsSegunda (Hlp_GetInstanceID (it))) { c += 1; }; };
	end;
	return c;
};
func int AP_Carrera ()			// milisegundos que quedan de correr
{
	var int nodo; nodo = MEM_ReadInt (_@ (hero) + 1380); var int o; var int suma; suma = 0;
	while (nodo);
		o = MEM_ReadInt (nodo); nodo = MEM_ReadInt (nodo + 4);
		if (o) { if (Hlp_StrCmp (MEM_ReadString (o), "HUMANS_SPRINT.MDS")) { suma += truncf (MEM_ReadInt (o + 20)); }; };
	end;
	return suma;
};
func void AP_Khaled (var string que)
{
	var C_Npc k; k = Hlp_GetNpc (SLD_823_Khaled);
	Patch_AP_Di (que); Patch_AP_DiN ("  las lleva", Npc_HasItems (k, ItMw_AD_Gemelas)); Patch_AP_DiN ("  apuntada como repartida", MEM_ReadStatArr (Patch_AD_Dada, AD_GEMELAS)); Patch_AP_DiN ("  inconsciente", Npc_IsInState (k, ZS_Unconscious));
};
func void Patch_AP_Paso (var int n)
{
	var C_Npc k; k = Hlp_GetNpc (SLD_823_Khaled);
	if (n == 1) { hero.attribute[ATR_DEXTERITY] = 140; hero.attribute[ATR_HITPOINTS_MAX] = 900; hero.attribute[ATR_HITPOINTS] = 900; B_AddFightSkill (hero, NPC_TALENT_1H, 70); AI_Teleport (hero, "NW_FARM1_MILL_01"); AI_Teleport (k, "NW_FARM1_MILL_01"); };
	if (n == 6)
	{
		B_GiveTradeInv (k); AP_Khaled ("tienda abierta");
		CreateInvItems (hero, ItMw_AD_Gemelas, 1); Npc_GetInvItem (hero, ItMw_AD_Gemelas); oCNpc_Equip (_@ (hero), _@ (item));
		Patch_AD_Correr (); Patch_AP_DiN ("corre (8000)", AP_Carrera ());
		Mdl_ApplyOverlayMdsTimed (hero, "HUMANS_SPRINT.MDS", 90000); Patch_AD_Correr (); Patch_AP_DiN ("con pocion (98000: no se toca)", AP_Carrera ());
	};
	if (n == 7) || (n == 11) || (n == 15) { AI_ReadyMeleeWeapon (hero); };
	if (n == 9) || (n == 13) { AI_RemoveWeapon (hero); };
	if (n == 8) || (n == 10) || (n == 12) || (n == 14) { Patch_AP_DiN ("segundas hojas en el mundo (siempre 1)", AP_Sueltas ()); };
	// el heroe tumba a Khaled, que se levanta y le tumba a el
	if (n == 15) { k.attribute[ATR_HITPOINTS] = 1; };
	if (n >= 16) && (n < 24) && (!Npc_IsInState (k, ZS_Unconscious)) && (!Npc_IsDead (k)) { AI_TurnToNpc (hero, k); Patch_AP_Di ("TECLA ctrl*0.95 arriba*0.7"); };
	if (n == 25) { AP_Khaled ("Khaled en el suelo"); Patch_AP_DiN ("  muerto", Npc_IsDead (k)); B_GiveTradeInv (k); };
	if (n == 26) { hero.attribute[ATR_HITPOINTS] = 1; Wld_SpawnNpcRange (hero, AP_Maton, 1, 130); };
	if (n == 28) { var C_Npc m; m = Hlp_GetNpc (AP_Maton); self = Hlp_GetNpc (AP_Maton); other = Hlp_GetNpc (hero); Patch_AP_DiN ("maton a", Npc_GetDistToNpc (m, hero)); B_Attack (m, hero, AR_NONE, 1); };
	if (n > 26) && (Npc_IsInState (hero, ZS_Unconscious) || (n == 40))
	{
		Patch_AP_DiN ("heroe inconsciente", Npc_IsInState (hero, ZS_Unconscious)); Patch_AP_DiN ("  Gemelas en la bolsa", Npc_HasItems (hero, ItMw_AD_Gemelas));
		Patch_AP_DiN ("  lleva", Patch_AD_Lleva ()); Patch_AP_DiN ("  segundas hojas en el mundo (0 si se le cayo el arma)", AP_Sueltas ()); Patch_AP_Di ("FIN");
	};
};
