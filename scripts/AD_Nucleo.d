// Lo comun: numeros de cada arma y ayudas pequenas.

const int AD_AGUIJON	= 1;	// dagas: 1 a 4
const int AD_ESTILETE	= 2;
const int AD_KRIS		= 3;
const int AD_SUSURRO	= 4;
const int AD_DAMA		= 5;	// espadas finas: 5 a 9
const int AD_ROPERA		= 6;
const int AD_SAQUEADORA	= 7;
const int AD_INSACIABLE	= 8;
const int AD_DRAGON		= 9;
const int AD_GEMELAS	= 10;	// parejas: 10 a 12
const int AD_SOLYLUNA	= 11;
const int AD_CUERVO		= 12;
const int AD_TORBELLINO	= 13;	// hoja doble a dos manos: 13 y 14
const int AD_MENGUANTE	= 14;
const int AD_FILO		= 15;	// otra daga
const int AD_CUANTAS	= 15;

const int AD_LETAL_CADA	= 5;	// la Insaciable gana 1 de dano cada tantas muertes...
const int AD_LETAL_TOPE	= 40;	// ...hasta este tope

// Se guardan con la partida
var int Patch_AD_Almas;			// muertes de la Insaciable
var int Patch_AD_Dualista;		// nivel de luchar con dos hojas, de 0 a 3 (AD_Lares.d)
var int Patch_AD_Mortal;		// mejoras del Filo del asesino, de 0 a 4
var int Patch_AD_Apuntado;		// Lares ya esta en el diario

func void Patch_AD_Aviso (var string texto)
{
	PrintScreen (texto, -1, 60, FONT_ScreenSmall, 1);
};

func int Patch_AD_Menor (var int a, var int b)
{
	if (a < b) { return a; };
	return b;
};

// Una luz corta sobre el personaje
func void Patch_AD_Luz (var C_Npc quien, var string efecto)
{
	Wld_PlayEffect (efecto, quien, quien, 0, 0, 0, FALSE);
};
