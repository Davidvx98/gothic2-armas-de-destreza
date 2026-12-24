// Donde se consigue cada arma. Se reparte la primera vez que se pasa por cada mundo.

var int Patch_AD_Dada[16];		// ya repartida (por numero de arma)
var int Patch_AD_Libro;

func int Patch_AD_Instancia (var int n)
{
	if (n == AD_AGUIJON)	{ return ItMw_AD_Aguijon; };
	if (n == AD_ESTILETE)	{ return ItMw_AD_Estilete; };
	if (n == AD_KRIS)		{ return ItMw_AD_Kris; };
	if (n == AD_SUSURRO)	{ return ItMw_AD_Susurro; };
	if (n == AD_DAMA)		{ return ItMw_AD_Dama; };
	if (n == AD_ROPERA)		{ return ItMw_AD_Ropera; };
	if (n == AD_SAQUEADORA)	{ return ItMw_AD_Saqueadora; };
	if (n == AD_INSACIABLE)	{ return ItMw_AD_Insaciable; };
	if (n == AD_DRAGON)		{ return ItMw_AD_Dragon; };
	if (n == AD_GEMELAS)	{ return ItMw_AD_Gemelas; };
	if (n == AD_SOLYLUNA)	{ return ItMw_AD_SolYLuna; };
	if (n == AD_CUERVO)		{ return ItMw_AD_Cuervo; };
	if (n == AD_TORBELLINO)	{ return ItMw_AD_Torbellino; };
	if (n == AD_MENGUANTE)	{ return ItMw_AD_Menguante; };
	return ItMw_AD_Filo;
};

// El personaje se busca por su nombre: en otro mod puede no existir, y entonces no pasa nada
func int Patch_AD_EsEl (var C_Npc quien, var string nombre)
{
	var int i; i = MEM_FindParserSymbol (nombre);
	return (i != -1) && (Hlp_GetInstanceID (quien) == i);
};

func void Patch_AD_LaLleva (var int n, var string nombre)
{
	if (MEM_ReadStatArr (Patch_AD_Dada, n)) { return; };
	var int i; i = MEM_FindParserSymbol (nombre);
	if (i == -1) { return; };
	var C_Npc quien; quien = Hlp_GetNpc (i);
	if (!Hlp_IsValidNpc (quien)) { return; };			// en otro mundo, o aun no ha aparecido
	CreateInvItems (quien, Patch_AD_Instancia (n), 1);
	MEM_WriteStatArr (Patch_AD_Dada, n, TRUE);
};

func void Patch_AD_EnSuelo (var int n, var string mundo, var string punto)
{
	if (MEM_ReadStatArr (Patch_AD_Dada, n)) { return; };
	if (STR_IndexOf (STR_Upper (MEM_World.worldFilename), mundo) == -1) { return; };
	Wld_InsertItem (Patch_AD_Instancia (n), punto);
	MEM_WriteStatArr (Patch_AD_Dada, n, TRUE);
};

func void Patch_AD_Repartir ()
{
	Patch_AD_LaLleva (AD_ROPERA,		"BDT_1060_DEXTER");				// el jefe de bandidos del camino de Onar
	Patch_AD_LaLleva (AD_SUSURRO,		"VLK_494_ATTILA");				// el asesino del gremio de ladrones
	Patch_AD_LaLleva (AD_MENGUANTE,		"TROLL_BLACK");					// clavada en el trol negro
	Patch_AD_LaLleva (AD_KRIS,			"BDT_1085_ADDON_BLOODWYN");		// Jharkendar
	Patch_AD_LaLleva (AD_CUERVO,		"BDT_1090_ADDON_RAVEN");
	Patch_AD_LaLleva (AD_INSACIABLE,	"SKELETONMAGE_ANGAR");			// la cripta del Valle de las Minas
	Patch_AD_EnSuelo (AD_ESTILETE,		"NEWWORLD",		"NW_CITY_KANAL_ROOM_04_02");
	Patch_AD_EnSuelo (AD_SOLYLUNA,		"OLDWORLD",		"OW_ITEM_FIREHORT_02");
	Patch_AD_EnSuelo (AD_FILO,			"OLDWORLD",		"OW_ITEM_ICEHORT_02");
	Patch_AD_EnSuelo (AD_TORBELLINO,	"ADDONWORLD",	"FP_ITEM_CANYON_12");
	if (!Patch_AD_Libro)
	{
		CreateInvItems (hero, ItWr_AD_Cuaderno, 1);
		Patch_AD_Libro = TRUE;
		Patch_AD_Aviso ("Entre tus cosas hay un cuaderno que no habías abierto.");
	};
};

// ------------------------------------------------------------ comerciantes: al abrir el trato
func void Patch_AD_Vende (var C_Npc quien, var int n)
{
	if (MEM_ReadStatArr (Patch_AD_Dada, n)) { return; };
	CreateInvItems (quien, Patch_AD_Instancia (n), 1);
	MEM_WriteStatArr (Patch_AD_Dada, n, TRUE);
};

func void Patch_AD_Recontar (var C_Npc quien, var int dada)		// apunta como repartidas, o no, las armas que lleva encima
{
	repeat (i, AD_CUANTAS); var int i;
		if (Npc_HasItems (quien, Patch_AD_Instancia (i + 1))) { MEM_WriteStatArr (Patch_AD_Dada, i + 1, dada); };
	end;
};

func void Patch_AD_Comercio (var C_Npc slf)
{
	var C_Npc tendero; tendero = _^ (_@ (slf));
	// El juego llama a esto tambien cuando el tendero cae, y entonces le vacia la bolsa: el arma vuelve a estar por repartir,
	// para que la venda al levantarse (o Hakon en el capitulo 5, si ha muerto)
	var int caido; caido = Npc_IsInState (tendero, ZS_Dead) || Npc_IsInState (tendero, ZS_Unconscious);
	if (caido) { Patch_AD_Recontar (tendero, FALSE); };
	PassArgumentN (slf);
	ContinueCall ();
	if (caido) { Patch_AD_Recontar (tendero, TRUE); return; };
	if (Patch_AD_EsEl (tendero, "BAU_980_SAGITTA")) { Patch_AD_Vende (tendero, AD_AGUIJON); };
	if (Patch_AD_EsEl (tendero, "SLD_823_KHALED")) { Patch_AD_Vende (tendero, AD_GEMELAS); };
	if (Patch_AD_EsEl (tendero, "PIR_1357_ADDON_GARETT")) { Patch_AD_Vende (tendero, AD_SAQUEADORA); };
	if (Patch_AD_EsEl (tendero, "VLK_4108_ENGOR")) && (Kapitel >= 4) { Patch_AD_Vende (tendero, AD_DRAGON); };
	if (Patch_AD_EsEl (tendero, "VLK_407_HAKON"))
	{
		Patch_AD_Vende (tendero, AD_DAMA);
		if (Kapitel >= 5)						// lo que se haya perdido (un tendero muerto, por ejemplo) acaba en su puesto
		{
			repeat (i, AD_CUANTAS); var int i;
				Patch_AD_Vende (tendero, i + 1);
			end;
		};
	};
};
