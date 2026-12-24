// Patch_AD_Iniciar se llama al empezar, al cargar y al cambiar de mundo: en el mod, desde INIT_GLOBAL; en las pruebas, desde AD_Ninja.d.

var int Patch_AD_Tic;

func void Patch_AD_Reloj ()			// cada decima de segundo
{
	if (!Hlp_IsValidNpc (hero)) { return; };
	if (hero.attribute[ATR_HITPOINTS] <= 0) { return; };
	Patch_AD_Tic += 1;
	var int n; n = Patch_AD_Lleva ();
	if (Patch_AD_SinNivel (n)) { n = 0; };
	Patch_AD_PonerEstilo (n);
	Patch_AD_SegundaHoja (n);
	Patch_AD_MirarCuaderno ();
	if (Patch_AD_Tic % 10 == 0) { Patch_AD_CadaSegundo (); };
	if (Patch_AD_Tic % 50 == 0) { Patch_AD_Repartir (); };
};

const int AD_LEGO = LeGo_FrameFunctions | LeGo_HookEngine | LeGo_Timer;		// lo que usamos de LeGo

func void Patch_AD_Iniciar ()
{
	HookEngineF (6729317, 10, Patch_AD_Fuerza);		// 0x66AE65
	HookEngineF (6736583, 5, Patch_AD_Golpe);		// 0x66CAC7
	HookEngineF (7560880, 7, Patch_AD_Tumbado);		// 0x735EB0
	HookEngineF (AD_TECLA_LIBRO, 6, Patch_AD_PasarPagina);
	HookDaedalusFuncS ("B_GiveTradeInv", "Patch_AD_Comercio");
	FF_ApplyOnceExtGT (Patch_AD_Reloj, 100, -1);
	Patch_AD_OlvidarHeridas ();						// apuntan a personajes de la partida anterior
	Patch_AD_Abierto = FALSE;
	Patch_AD_Seguidos = 0;
	Patch_AD_Frenesi = 0;
	Patch_AD_Replica = FALSE;
};
