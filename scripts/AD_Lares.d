// Lares, maestro de las dos hojas: el nivel de dualista (hace falta para las parejas) y la mejora del Filo del asesino.
// Sus frases son del juego, asi que suenan con su voz.

const int AD_DUALISTA_TOPE	= 3;
const int AD_MORTAL_TOPE	= 4;		// mejoras: del 1 al 5 %
const int AD_MORTAL_COSTE	= 10;		// puntos de aprendizaje cada una

instance DIA_Lares_AD_Maestro (C_INFO)
{
	npc			= VLK_449_Lares;
	nr			= 21;
	condition	= Patch_AD_LaresEnsena;
	information	= Patch_AD_HablarLares;
	permanent	= TRUE;
	description	= "Enséñame a luchar con dos hojas.";
};
instance DIA_Lares_DI_AD_Maestro (C_INFO)
{
	npc			= VLK_449_Lares_DI;
	nr			= 21;
	condition	= Patch_AD_LaresEnsena;
	information	= Patch_AD_HablarLares;
	permanent	= TRUE;
	description	= "Enséñame a luchar con dos hojas.";
};

func int Patch_AD_CosteDualista ()		// del siguiente nivel: 10, 15 y 20
{
	return 10 + Patch_AD_Dualista * 5;
};

func int Patch_AD_Cobrar (var int pa)	// quita los puntos de aprendizaje, si los tiene
{
	if (hero.lp < pa)
	{
		PrintScreen (PRINT_NotEnoughLearnPoints, -1, -1, FONT_ScreenSmall, 2);
		B_Say (self, other, "$NOLEARNNOPOINTS");
		return FALSE;
	};
	hero.lp = hero.lp - pa;
	return TRUE;
};

func string Patch_AD_OpcionDualista ()
{
	var string s; s = ConcatStrings ("Dos hojas, nivel ", IntToString (Patch_AD_Dualista + 1));
	s = ConcatStrings (s, " (la segunda añade un ");
	s = ConcatStrings (s, IntToString (30 + Patch_AD_Dualista * 10));
	return B_BuildLearnString (ConcatStrings (s, "%)"), Patch_AD_CosteDualista ());
};
func string Patch_AD_OpcionMortal ()
{
	var string s; s = ConcatStrings ("Golpe mortal del Filo del asesino, del ", IntToString (Patch_AD_Mortal + 1));
	s = ConcatStrings (s, "% al ");
	s = ConcatStrings (s, IntToString (Patch_AD_Mortal + 2));
	return B_BuildLearnString (ConcatStrings (s, "%"), AD_MORTAL_COSTE);
};

func int Patch_AD_PuedeMortal ()
{
	return (Patch_AD_Mortal < AD_MORTAL_TOPE) && (Npc_HasItems (hero, ItMw_AD_Filo) > 0);
};
func int Patch_AD_LaresEnsena ()
{
	return (Patch_AD_Dualista < AD_DUALISTA_TOPE) || (Patch_AD_PuedeMortal ());
};

func void Patch_AD_OpcionesLares (var int dialogo)
{
	Info_ClearChoices (dialogo);
	Info_AddChoice (dialogo, DIALOG_BACK, Patch_AD_LaresAtras);
	if (Patch_AD_PuedeMortal ()) { Info_AddChoice (dialogo, Patch_AD_OpcionMortal (), Patch_AD_LaresMortal); };
	if (Patch_AD_Dualista < AD_DUALISTA_TOPE) { Info_AddChoice (dialogo, Patch_AD_OpcionDualista (), Patch_AD_LaresDualista); };
};
func int Patch_AD_DialogoLares ()		// el de la ciudad o el del barco, segun con cual se hable
{
	if (Hlp_GetInstanceID (self) == Hlp_GetInstanceID (VLK_449_Lares_DI)) { return DIA_Lares_DI_AD_Maestro; };
	return DIA_Lares_AD_Maestro;
};

func void Patch_AD_LaresAtras () { Info_ClearChoices (Patch_AD_DialogoLares ()); };
func void Patch_AD_LaresDualista ()
{
	if (Patch_AD_Cobrar (Patch_AD_CosteDualista ()))
	{
		Patch_AD_Dualista += 1;
		if (Patch_AD_Dualista == 1) { AI_Output (self, other, "DIA_Lares_DI_Training_1H_1_09_00"); }		//Tienes que doblar tu pierna delantera un poco...
		else if (Patch_AD_Dualista == 2) { AI_Output (self, other, "DIA_Lares_DI_Training_1H_5_09_00"); }	//Mantén tus caderas flexibles...
		else { AI_Output (self, other, "DIA_Lares_DI_Training_DEX_1_09_00"); };								//La mitad superior de tu cuerpo tiene que actuar en armonía...
		PrintScreen (ConcatStrings ("Dualista, nivel ", IntToString (Patch_AD_Dualista)), -1, -1, FONT_Screen, 2);
	};
	Patch_AD_OpcionesLares (Patch_AD_DialogoLares ());
};
func void Patch_AD_LaresMortal ()
{
	if (Patch_AD_Cobrar (AD_MORTAL_COSTE))
	{
		Patch_AD_Mortal += 1;
		AI_Output (self, other, "DIA_Lares_DI_Training_DEX_5_09_00");										//Siempre tienes que vigilar tus pies.
		PrintScreen (ConcatStrings (ConcatStrings ("Golpe mortal: ", IntToString (Patch_AD_Mortal + 1)), "%"), -1, -1, FONT_Screen, 2);
	};
	Patch_AD_OpcionesLares (Patch_AD_DialogoLares ());
};

func void Patch_AD_HablarLares ()
{
	AI_Output (other, self, "DIA_Lares_DEX_15_00");				//¿Puedes enseñarme algo?
	AI_Output (self, other, "DIA_Lares_DI_Training_09_01");		//Sin problemas.
	if (!Patch_AD_Apuntado)
	{
		Log_CreateTopic (Topic_CityTeacher, LOG_NOTE);
		B_LogEntry (Topic_CityTeacher, "Lares puede enseñarme a luchar con una hoja en cada mano.");
		Patch_AD_Apuntado = TRUE;
	};
	Patch_AD_OpcionesLares (Patch_AD_DialogoLares ());
};
