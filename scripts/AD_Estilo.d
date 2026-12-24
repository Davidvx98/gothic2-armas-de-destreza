// Como se mueve el heroe con cada arma, y la hoja de la mano izquierda. Se mira diez veces por segundo; no guarda nada que se pueda
// estropear al cargar, cambiar de mundo o quitar el arma: siempre compara lo que hay con lo que deberia haber.

var int Patch_AD_Estilo;		// 0 el del juego, 1..3 daga, 4..6 pareja (segun el nivel de una mano)

func string Patch_AD_NombreEstilo (var int e)
{
	if (e == 1) { return "AD_DAGA0.MDS"; };
	if (e == 2) { return "AD_DAGA1.MDS"; };
	if (e == 3) { return "AD_DAGA2.MDS"; };
	if (e == 4) { return "AD_DOBLE0.MDS"; };
	if (e == 5) { return "AD_DOBLE1.MDS"; };
	return "AD_DOBLE2.MDS";
};

func void Patch_AD_PonerEstilo (var int n)
{
	var int e; e = 0;
	var int nivel; nivel = Patch_AD_Menor (Npc_GetTalentSkill (hero, NPC_TALENT_1H), 2);
	if (Patch_AD_EsDaga (n)) { e = 1 + nivel; };
	if (Patch_AD_EsPareja (n)) { e = 4 + nivel; };
	if (e == Patch_AD_Estilo) { return; };
	if (Patch_AD_Estilo > 0) { Mdl_RemoveOverlayMds (hero, Patch_AD_NombreEstilo (Patch_AD_Estilo)); };
	if (e > 0) { Mdl_ApplyOverlayMds (hero, Patch_AD_NombreEstilo (e)); };
	Patch_AD_Estilo = e;
};

// ------------------------------------------------------------ la segunda hoja
func int Patch_AD_Hueco (var string nombre)		// el enganche del cuerpo con ese nombre (TNpcSlot), o 0
{
	var int p; p = _@ (hero);
	var int lista; lista = MEM_ReadInt (p + 2480);
	var int s;
	repeat (i, MEM_ReadInt (p + 2488)); var int i;
		s = MEM_ReadIntArray (lista, i);
		if (Hlp_StrCmp (MEM_ReadString (s), nombre)) { return s; };
	end;
	return 0;
};

func int Patch_AD_Crear (var int inst)			// un objeto suelto, como hace el juego al dar uno
{
	const int ogame = 11208836;	// 0xAB0884
	var int g; g = MEM_ReadInt (ogame);
	CALL__thiscall (g, MEM_ReadInt (MEM_ReadInt (g) + 140));
	var int fabrica; fabrica = CALL_RetValAsPtr ();
	CALL_IntParam (inst);
	CALL_IntParam (129);
	CALL__thiscall (fabrica, MEM_ReadInt (MEM_ReadInt (fabrica) + 104));
	return CALL_RetValAsPtr ();
};

func int Patch_AD_EsSegunda (var int i)
{
	return (i == ItMw_AD_GemelaMano) || (i == ItMw_AD_GemelaCadera) || (i == ItMw_AD_LunaMano) || (i == ItMw_AD_LunaCadera) || (i == ItMw_AD_CuervoMano) || (i == ItMw_AD_CuervoCadera);
};

func void Patch_AD_Colgar (var string nombre, var int inst)		// inst 0: quitar la que haya
{
	var int s; s = Patch_AD_Hueco (nombre);
	if (!s)
	{
		if (!inst) { return; };
		var int nom; nom = _@s (nombre);			// el cuerpo no trae enganche en la cadera derecha: se le anade
		CALL_PtrParam (nom);
		CALL__thiscall (_@ (hero), 7641088);		// oCNpc::CreateVobSlot, 0x749800
		s = Patch_AD_Hueco (nombre);
		if (!s) { return; };
	};
	var int vob; vob = MEM_ReadInt (s + 48);
	if (vob)
	{
		if (!Hlp_Is_oCItem (vob)) { return; };
		var C_Item it; it = _^ (vob);
		var int hay; hay = Hlp_GetInstanceID (it);
		if (hay == inst) || (!Patch_AD_EsSegunda (hay)) { return; };	// ya esta, o es la antorcha
		var int r; r = oCNpc_RemoveFromSlot_Ext (hero, nombre, 0, 1);
		r = Wld_RemoveItem (it);					// descolgarla no la borra del mundo
	};
	if (inst)
	{
		vob = Patch_AD_Crear (inst);
		if (vob)
		{
			oCNpc_PutInSlot_Ext (hero, nombre, vob, 0);
			MEM_WriteInt (vob + 4, MEM_ReadInt (vob + 4) - 1);		// la referencia de haberla creado: ya la sujeta el cuerpo
		};
	};
};

// Las parejas piden nivel de dualista. El motor solo sabe exigir atributos: si falta, se la quitamos nada mas ponersela
func int Patch_AD_SinNivel (var int n)
{
	if (!Patch_AD_EsPareja (n)) { return FALSE; };
	var int pide; pide = Patch_AD_NivelPareja (n);
	if (Patch_AD_Dualista >= pide) { return FALSE; };
	if (Patch_AD_EnMano ()) { AI_RemoveWeapon (hero); return TRUE; };
	var C_Item w; w = Npc_GetEquippedMeleeWeapon (hero);
	oCNpc_UnequipItem (hero, _@ (w));
	Patch_AD_Aviso (ConcatStrings ("Hace falta dualista de nivel ", ConcatStrings (IntToString (pide), ". Lares enseña.")));
	return TRUE;
};

func void Patch_AD_Tumbado ()			// oCNpc::DropUnconscious suelta lo que haya en las dos manos: la segunda hoja no es de verdad
{
	if (ECX == _@ (hero)) { Patch_AD_Colgar ("ZS_LEFTHAND", 0); };
};

func void Patch_AD_SegundaHoja (var int n)
{
	var int mano; mano = 0;
	var int cadera; cadera = 0;
	if (n == AD_GEMELAS)	{ mano = ItMw_AD_GemelaMano;	cadera = ItMw_AD_GemelaCadera; };
	if (n == AD_SOLYLUNA)	{ mano = ItMw_AD_LunaMano;		cadera = ItMw_AD_LunaCadera; };
	if (n == AD_CUERVO)		{ mano = ItMw_AD_CuervoMano;	cadera = ItMw_AD_CuervoCadera; };
	if (Patch_AD_EnMano ()) { cadera = 0; } else { mano = 0; };
	Patch_AD_Colgar ("ZS_LEFTHAND", mano);
	Patch_AD_Colgar ("BIP01 SPINE", cadera);		// ZS_SHIELD no: el motor lo busca al desenvainar y se cae
};
