// Las armas. Todas piden destreza, y su dano se suma a la destreza en vez de a la fuerza (AD_Efectos.d).

prototype Patch_AD_Hoja (C_Item)
{
	mainflag		= ITEM_KAT_NF;
	flags			= ITEM_SWD;
	material		= MAT_METAL;
	damagetype		= DAM_EDGE;
	cond_atr[2]		= ATR_DEXTERITY;
	TEXT[2]			= "Daño (más tu destreza):";
	TEXT[3]			= NAME_Dex_needed;
	TEXT[4]			= NAME_OneHanded;
	TEXT[5]			= NAME_Value;
};

// ------------------------------------------------------------ dagas
instance ItMw_AD_Aguijon (Patch_AD_Hoja)
{
	name			= "Aguijón";
	visual			= "AD_AGUIJON.3DS";
	damageTotal		= 20;		cond_value[2]	= 20;		range	= 50;		value	= 400;
	description		= name;
	TEXT[0]			= "Envenena durante 6 segundos.";
	TEXT[1]			= "Daga: rápida, doble daño por la espalda.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Estilete (Patch_AD_Hoja)
{
	name			= "Estilete del gremio";
	visual			= "AD_ESTILETE.3DS";
	damageTotal		= 36;		cond_value[2]	= 45;		range	= 50;		value	= 1600;
	description		= name;
	TEXT[0]			= "Ignora la mitad de la armadura.";
	TEXT[1]			= "Daga: rápida, doble daño por la espalda.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Kris (Patch_AD_Hoja)
{
	name			= "Kris sangriento";
	visual			= "AD_KRIS.3DS";
	damageTotal		= 48;		cond_value[2]	= 75;		range	= 55;		value	= 2800;
	description		= name;
	TEXT[0]			= "Cada golpe abre otra herida que sangra (hasta 5).";
	TEXT[1]			= "Daga: rápida, doble daño por la espalda.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Susurro (Patch_AD_Hoja)
{
	name			= "Susurro";
	visual			= "AD_SUSURRO.3DS";
	damageTotal		= 62;		cond_value[2]	= 105;		range	= 55;		value	= 4500;
	description		= name;
	TEXT[0]			= "Al matar, corres más durante 8 segundos.";
	TEXT[1]			= "Daga: rápida, cuádruple daño por la espalda.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Filo (Patch_AD_Hoja)
{
	name			= "Filo del asesino";
	visual			= "AD_FILO.3DS";
	damageTotal		= 80;		cond_value[2]	= 150;		range	= 60;		value	= 8000;
	description		= name;
	TEXT[0]			= "Puede matar de un solo golpe. Lares enseña a mejorarlo.";
	TEXT[1]			= "Probabilidad en % (monstruos épicos, diez veces menos):";
	COUNT[1]		= 1 + Patch_AD_Mortal;
	TEXT[4]			= "Daga: rápida, doble daño por la espalda.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

// ------------------------------------------------------------ espadas finas
instance ItMw_AD_Dama (Patch_AD_Hoja)
{
	name			= "Dama Blanca";
	visual			= "AD_DAMA.3DS";
	damageTotal		= 38;		cond_value[2]	= 30;		range	= 90;		value	= 1200;
	description		= name;
	TEXT[0]			= "Desvía 1 de cada 5 golpes que recibes.";
	TEXT[1]			= "Tras desviar, tu próximo golpe hace doble daño.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Ropera (Patch_AD_Hoja)
{
	name			= "Ropera del duelista";
	visual			= "AD_ROPERA.3DS";
	damageTotal		= 64;		cond_value[2]	= 60;		range	= 95;		value	= 2400;
	description		= name;
	TEXT[0]			= "Golpe certero: doble daño.";
	TEXT[1]			= "Un 1% de probabilidad cada 4 de destreza (máx. 40%).";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Saqueadora (Patch_AD_Hoja)
{
	name			= "Saqueadora";
	visual			= "AD_SAQUEADORA.3DS";
	damageTotal		= 78;		cond_value[2]	= 80;		range	= 85;		value	= 3200;
	description		= name;
	TEXT[0]			= "Cada enemigo que vences te da oro,";
	TEXT[1]			= "más cuanto más fuerte era.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Insaciable (Patch_AD_Hoja)
{
	name			= "Insaciable";
	visual			= "AD_INSACIABLE.3DS";
	damageTotal		= 70;		cond_value[2]	= 100;		range	= 95;		value	= 4000;
	description		= name;
	TEXT[0]			= "Cada 5 muertes gana 1 de daño para siempre (hasta 40).";
	TEXT[1]			= "Ha ganado ya:";
	COUNT[1]		= Patch_AD_Menor (Patch_AD_Almas / AD_LETAL_CADA, AD_LETAL_TOPE);
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Dragon (Patch_AD_Hoja)
{
	name			= "Aguja de dragón";
	visual			= "AD_DRAGON.3DS";
	damageTotal		= 95;		cond_value[2]	= 115;		range	= 100;		value	= 6000;
	description		= name;
	TEXT[0]			= "Quema: 15 de daño que no para la armadura.";
	TEXT[1]			= "Mitad más de daño a dragones y hombres lagarto.";
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

// ------------------------------------------------------------ parejas: una hoja en cada mano, con la tecnica de una mano
instance ItMw_AD_Gemelas (Patch_AD_Hoja)
{
	name			= "Las Gemelas";
	visual			= "AD_GEMELA.3DS";
	damageTotal		= 48;		cond_value[2]	= 70;		range	= 60;		value	= 4000;
	description		= name;
	TEXT[0]			= "Dos dagas: la segunda añade del 30 al 50% del daño.";
	TEXT[1]			= "Doble daño por la espalda.";
	TEXT[4]			= "Nivel de dualista necesario (enseña Lares):";	COUNT[4]	= 1;
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_SolYLuna (Patch_AD_Hoja)
{
	name			= "Sol y Luna";
	visual			= "AD_SOL.3DS";
	damageTotal		= 60;		cond_value[2]	= 115;		range	= 80;		value	= 7000;
	description		= name;
	TEXT[0]			= "Dos sables: el segundo añade del 30 al 50% del daño.";
	TEXT[1]			= "De día queman. De noche te curan al herir.";
	TEXT[4]			= "Nivel de dualista necesario (enseña Lares):";	COUNT[4]	= 2;
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Cuervo (Patch_AD_Hoja)
{
	name			= "Alas de cuervo";
	visual			= "AD_CUERVO.3DS";
	damageTotal		= 66;		cond_value[2]	= 145;		range	= 85;		value	= 9000;
	description		= name;
	TEXT[0]			= "Dos sables: el segundo añade del 30 al 50% del daño.";
	TEXT[1]			= "Frenesí: +5% por golpe hasta que te hieran (máx. 50%).";
	TEXT[4]			= "Nivel de dualista necesario (enseña Lares):";	COUNT[4]	= 3;
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

// ------------------------------------------------------------ hoja doble a dos manos
instance ItMw_AD_Torbellino (Patch_AD_Hoja)
{
	name			= "Torbellino";
	visual			= "AD_TORBELLINO.3DS";
	flags			= ITEM_2HD_SWD;
	damageTotal		= 76;		cond_value[2]	= 70;		range	= 120;		value	= 2600;
	description		= name;
	TEXT[0]			= "Doble hoja: hiere también a los enemigos";
	TEXT[1]			= "de alrededor, con la mitad del daño.";
	TEXT[4]			= NAME_TwoHanded;
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

instance ItMw_AD_Menguante (Patch_AD_Hoja)
{
	name			= "Luna menguante";
	visual			= "AD_MENGUANTE.3DS";
	flags			= ITEM_2HD_SWD;
	damageTotal		= 110;		cond_value[2]	= 135;		range	= 130;		value	= 6500;
	description		= name;
	TEXT[0]			= "Doble hoja: cada tercer golpe seguido";
	TEXT[1]			= "hace doble daño.";
	TEXT[4]			= NAME_TwoHanded;
	COUNT[2]		= damageTotal;	COUNT[3]	= cond_value[2];	COUNT[5]	= value;
};

// ------------------------------------------------------------ la segunda hoja de las parejas: solo se ve, nunca esta en la bolsa
prototype Patch_AD_Izquierda (C_Item)
{
	name			= "Segunda hoja";
	mainflag		= ITEM_KAT_NF;
	flags			= ITEM_SWD;
	material		= MAT_METAL;
	description		= name;
};
instance ItMw_AD_GemelaMano (Patch_AD_Izquierda)	{ visual = "AD_GEMELA_MANO.3DS"; };
instance ItMw_AD_GemelaCadera (Patch_AD_Izquierda)	{ visual = "AD_GEMELA_CADERA.3DS"; };
instance ItMw_AD_LunaMano (Patch_AD_Izquierda)		{ visual = "AD_LUNA_MANO.3DS"; };
instance ItMw_AD_LunaCadera (Patch_AD_Izquierda)	{ visual = "AD_LUNA_CADERA.3DS"; };
instance ItMw_AD_CuervoMano (Patch_AD_Izquierda)	{ visual = "AD_CUERVO_MANO.3DS"; };
instance ItMw_AD_CuervoCadera (Patch_AD_Izquierda)	{ visual = "AD_CUERVO_CADERA.3DS"; };

func int Patch_AD_Numero (var C_Item arma)
{
	if (!Hlp_IsValidItem (arma)) { return 0; };
	var int i; i = Hlp_GetInstanceID (arma);
	if (i == ItMw_AD_Aguijon)		{ return AD_AGUIJON; };
	if (i == ItMw_AD_Estilete)		{ return AD_ESTILETE; };
	if (i == ItMw_AD_Kris)			{ return AD_KRIS; };
	if (i == ItMw_AD_Susurro)		{ return AD_SUSURRO; };
	if (i == ItMw_AD_Dama)			{ return AD_DAMA; };
	if (i == ItMw_AD_Ropera)		{ return AD_ROPERA; };
	if (i == ItMw_AD_Saqueadora)	{ return AD_SAQUEADORA; };
	if (i == ItMw_AD_Insaciable)	{ arma.count[1] = Patch_AD_Menor (Patch_AD_Almas / AD_LETAL_CADA, AD_LETAL_TOPE); return AD_INSACIABLE; };	// y pone al dia su ficha
	if (i == ItMw_AD_Dragon)		{ return AD_DRAGON; };
	if (i == ItMw_AD_Gemelas)		{ return AD_GEMELAS; };
	if (i == ItMw_AD_SolYLuna)		{ return AD_SOLYLUNA; };
	if (i == ItMw_AD_Cuervo)		{ return AD_CUERVO; };
	if (i == ItMw_AD_Torbellino)	{ return AD_TORBELLINO; };
	if (i == ItMw_AD_Menguante)		{ return AD_MENGUANTE; };
	if (i == ItMw_AD_Filo)			{ arma.count[1] = 1 + Patch_AD_Mortal; return AD_FILO; };
	return 0;
};
func int Patch_AD_EnMano ()		// el arma nuestra que empuna el heroe, o 0
{
	var C_Item w; w = Npc_GetReadiedWeapon (hero);
	return Patch_AD_Numero (w);
};
func int Patch_AD_Lleva ()		// lo mismo, empunada o envainada
{
	var int n; n = Patch_AD_EnMano ();
	if (n) { return n; };
	var C_Item w; w = Npc_GetEquippedMeleeWeapon (hero);
	return Patch_AD_Numero (w);
};
func int Patch_AD_EsDaga (var int n)	{ return ((n >= AD_AGUIJON) && (n <= AD_SUSURRO)) || (n == AD_FILO); };
func int Patch_AD_EsPareja (var int n)	{ return (n >= AD_GEMELAS) && (n <= AD_CUERVO); };
func int Patch_AD_NivelPareja (var int n)	{ return n - AD_GEMELAS + 1; };		// dualista que pide cada una: 1, 2 y 3
