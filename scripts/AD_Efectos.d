// El combate. Dos enganches en la funcion del motor que reparte el dano (oCNpc::OnDamage_Hit, Gothic2.exe 2.6):
//   0x66AE65, justo al leer la fuerza del atacante: ahi la cambiamos por la destreza. Armadura, dano pleno o flojo segun la tecnica,
//   dejar inconsciente y experiencia los sigue haciendo el juego.
//   0x66CAC7, con el dano ya calculado y a punto de restarse: ahi entran los efectos de cada arma.

const int AD_HERIDAS = 8;					// enemigos que pueden sangrar a la vez
var int Patch_AD_HerQuien[AD_HERIDAS];
var int Patch_AD_HerDano[AD_HERIDAS];		// por segundo
var int Patch_AD_HerQueda[AD_HERIDAS];		// segundos

var int Patch_AD_Seguidos;					// golpes seguidos, sin parar mas de cuatro segundos
var int Patch_AD_Frenesi;					// los mismos, pero se corta tambien si le hieren
var int Patch_AD_UltimoGolpe;				// segundos que quedan para que se corte la racha
var int Patch_AD_Replica;					// la Dama Blanca acaba de desviar un golpe

// ------------------------------------------------------------ dano fuera del golpe: heridas y barridos
// A las personas nunca las mata: las deja a 1 y el siguiente golpe las tumba como siempre, sin asesinatos por accidente.
func void Patch_AD_Herir (var C_Npc v, var int dano)
{
	if (v.attribute[ATR_HITPOINTS] <= 0) || (v.flags & NPC_FLAG_IMMORTAL) || (v.protection[PROT_EDGE] < 0) { return; };		// menos de 0: inmune
	if (dano >= v.attribute[ATR_HITPOINTS])
	{
		if (v.guild < GIL_SEPERATOR_HUM) { dano = v.attribute[ATR_HITPOINTS] - 1; }
		else
		{
			if (v.aivar[AIV_VictoryXPGiven] == FALSE)
			{
				B_GivePlayerXP (v.level * XP_PER_VICTORY);
				v.aivar[AIV_VictoryXPGiven] = TRUE;
			};
			// lo que ZS_Dead apunta cuando sabe quien ha sido
			v.aivar[AIV_KilledByPlayer] = TRUE;
			if (v.guild == GIL_GIANT_BUG) && (MIS_Fester_KillBugs == LOG_RUNNING) { Festers_Giant_Bug_Killed += 1; };
			if (Hlp_GetInstanceID (v) == Hlp_GetInstanceID (Swamprat)) && (MIS_KrokoJagd == LOG_RUNNING) { AlligatorJack_KrokosKilled += 1; };
		};
	};
	if (dano > 0) { Npc_ChangeAttribute (v, ATR_HITPOINTS, - dano); };
};

// Pone o renueva una herida. suma: se acumula a la que ya tenia, hasta tope por segundo
func void Patch_AD_Sangrar (var int quien, var int dano, var int segundos, var int suma, var int tope)
{
	var int libre; libre = -1;
	var int ya;
	repeat (i, AD_HERIDAS); var int i;
		ya = MEM_ReadStatArr (Patch_AD_HerQuien, i);
		if (ya == quien)
		{
			if (suma) { dano = Patch_AD_Menor (dano + MEM_ReadStatArr (Patch_AD_HerDano, i), tope); };
			libre = i;
			break;
		};
		if (!ya) { libre = i; };
	end;
	if (libre == -1) { return; };			// ponytail: ocho heridos a la vez; el noveno no sangra
	MEM_WriteStatArr (Patch_AD_HerQuien, libre, quien);
	MEM_WriteStatArr (Patch_AD_HerDano, libre, dano);
	MEM_WriteStatArr (Patch_AD_HerQueda, libre, segundos);
};

func void Patch_AD_OlvidarHeridas ()
{
	repeat (i, AD_HERIDAS); var int i;
		MEM_WriteStatArr (Patch_AD_HerQuien, i, 0);
	end;
};

func void Patch_AD_CadaSegundo ()
{
	var int ptr; var C_Npc v;
	if (Patch_AD_UltimoGolpe > 0) { Patch_AD_UltimoGolpe -= 1; } else { Patch_AD_Seguidos = 0; Patch_AD_Frenesi = 0; };
	repeat (i, AD_HERIDAS); var int i;
		ptr = MEM_ReadStatArr (Patch_AD_HerQuien, i);
		if (ptr)
		{
			if (Hlp_Is_oCNpc (ptr))
			{
				v = _^ (ptr);
				Patch_AD_Herir (v, MEM_ReadStatArr (Patch_AD_HerDano, i));
				MEM_WriteStatArr (Patch_AD_HerQueda, i, MEM_ReadStatArr (Patch_AD_HerQueda, i) - 1);
				if (MEM_ReadStatArr (Patch_AD_HerQueda, i) <= 0) || (v.attribute[ATR_HITPOINTS] <= 0) { MEM_WriteStatArr (Patch_AD_HerQuien, i, 0); };
			}
			else { MEM_WriteStatArr (Patch_AD_HerQuien, i, 0); };
		};
	end;
};

// Torbellino: la otra hoja alcanza a los enemigos que tambien estan peleando cerca
func void Patch_AD_Barrido (var int victima, var int dano)
{
	var int nodo; nodo = MEM_World.voblist_npcs;	// zCListSort: { orden, dato, siguiente }
	var int ptr; var C_Npc v;
	while (nodo);
		ptr = MEM_ReadInt (nodo + 4);
		nodo = MEM_ReadInt (nodo + 8);
		if (ptr) && (ptr != victima) && (ptr != _@ (hero))
		{
			if (Hlp_Is_oCNpc (ptr))
			{
				v = _^ (ptr);
				if (v.attribute[ATR_HITPOINTS] > 0)
				{
					if (Npc_GetDistToNpc (v, hero) < 350)
					{
						if (Npc_GetAttitude (v, hero) == ATT_HOSTILE) { Patch_AD_Herir (v, dano); };
					};
				};
			};
		};
	end;
};

// ------------------------------------------------------------ primer enganche: destreza en lugar de fuerza
func void Patch_AD_Fuerza ()
{
	if (MEM_ReadInt (EDI + 8) != _@ (hero)) { return; };		// EDI: descripcion del golpe; +8, quien lo da
	var int n; n = Patch_AD_EnMano ();
	if (!n) { return; };
	if (hero.attribute[ATR_DEXTERITY] > EAX) { EAX = hero.attribute[ATR_DEXTERITY]; };
	if (n == AD_INSACIABLE) { EAX += Patch_AD_Menor (Patch_AD_Almas / AD_LETAL_CADA, AD_LETAL_TOPE); };
	if (n == AD_ESTILETE)
	{
		var C_Npc v; v = _^ (MEM_ReadInt (ESP + 252));			// a quien se lo da
		if (v.protection[PROT_EDGE] > 0) { EAX += v.protection[PROT_EDGE] / 2; };
	};
};

// Correr un rato. Si ya corria por una pocion no se le toca: el motor quita el efecto por su nombre, y la perderia
const int AD_CARRERA = 8000;		// milisegundos que se corre tras matar con Susurro
func void Patch_AD_Correr ()
{
	var int nodo; nodo = MEM_ReadInt (_@ (hero) + 1380);	// lista de efectos con tiempo: { nombre; +20, ms que quedan }
	var int o;
	while (nodo);
		o = MEM_ReadInt (nodo);
		nodo = MEM_ReadInt (nodo + 4);
		if (o)
		{
			if (Hlp_StrCmp (MEM_ReadString (o), "HUMANS_SPRINT.MDS"))
			{
				if (lf (MEM_ReadInt (o + 20), mkf (AD_CARRERA))) { MEM_WriteInt (o + 20, mkf (AD_CARRERA)); };
				return;
			};
		};
	end;
	Mdl_ApplyOverlayMdsTimed (hero, "HUMANS_SPRINT.MDS", AD_CARRERA);
};

func int Patch_AD_Epico (var C_Npc v)			// dragones, golems, demonios, trols, dragon snappers y Raven
{
	if (v.guild == GIL_DRAGON) || (v.guild == GIL_DEMON) || (v.guild == GIL_SUMMONED_DEMON) || (v.guild == GIL_TROLL) { return TRUE; };
	if (v.guild == GIL_STONEGOLEM) || (v.guild == GIL_FIREGOLEM) || (v.guild == GIL_ICEGOLEM) || (v.guild == GIL_SWAMPGOLEM) || (v.guild == GIL_SUMMONED_GOLEM) { return TRUE; };
	return (v.aivar[AIV_MM_REAL_ID] == ID_DRAGONSNAPPER) || (Hlp_GetInstanceID (v) == BDT_1090_Addon_Raven);
};

// ------------------------------------------------------------ segundo enganche: los efectos
func void Patch_AD_Recibe ()			// le pegan al heroe
{
	if (EDI > 0) && (Patch_AD_EnMano () == AD_DAMA)
	{
		if (Hlp_Random (100) < 20)
		{
			EDI = 0;
			Patch_AD_Replica = TRUE;
			Patch_AD_Aviso ("¡Desviado!");
		};
	};
	if (EDI > 0) { Patch_AD_Frenesi = 0; };
};

func void Patch_AD_Golpe ()
{
	var int quien; quien = MEM_ReadInt (ESI + 8);				// ESI: descripcion del golpe; EBP: la victima; EDI: el dano
	if (!quien) || (MEM_ReadInt (ESI + 16)) { return; };		// caidas y hechizos
	if (EBP == _@ (hero)) { Patch_AD_Recibe (); return; };
	if (quien != _@ (hero)) || (EDI <= 0) { return; };
	var int n; n = Patch_AD_EnMano ();
	if (!n) { return; };
	var C_Npc v; v = _^ (EBP);
	if (v.flags & NPC_FLAG_IMMORTAL) || (v.attribute[ATR_HITPOINTS] <= 0) { return; };

	var int d; d = EDI;
	Patch_AD_Seguidos += 1;
	Patch_AD_Frenesi += 1;
	Patch_AD_UltimoGolpe = 4;

	// por la espalda: no te ve, o esta tumbado
	if (Patch_AD_EsDaga (n)) || (n == AD_GEMELAS)
	{
		var int espalda; espalda = (Npc_CanSeeNpc (v, hero) == FALSE);
		if (C_BodyStateContains (v, BS_LIE)) { espalda = TRUE; };
		if (espalda)
		{
			if (n == AD_SUSURRO) { d = d * 4; } else { d = d * 2; };
			Patch_AD_Aviso ("¡Por la espalda!");
		};
	};
	if (Patch_AD_EsPareja (n)) { d += d * (20 + Patch_AD_Dualista * 10) / 100; };		// 30, 40 o 50 % mas

	if (n == AD_AGUIJON)
	{
		Patch_AD_Sangrar (EBP, 2 + hero.attribute[ATR_DEXTERITY] / 10, 6, FALSE, 0);
		Patch_AD_Luz (v, "spellFX_LIGHTSTAR_GREEN");
	}
	else if (n == AD_KRIS)
	{
		Patch_AD_Sangrar (EBP, 4, 5, TRUE, 20);
		Patch_AD_Luz (v, "spellFX_LIGHTSTAR_RED");
	}
	else if (n == AD_DAMA)
	{
		if (Patch_AD_Replica) { d = d * 2; Patch_AD_Replica = FALSE; Patch_AD_Aviso ("¡Réplica!"); };
	}
	else if (n == AD_ROPERA)
	{
		if (Hlp_Random (100) < Patch_AD_Menor (hero.attribute[ATR_DEXTERITY] / 4, 40)) { d = d * 2; Patch_AD_Aviso ("¡Golpe certero!"); };
	}
	else if (n == AD_DRAGON)
	{
		if (v.guild == GIL_DRAGON) || (v.guild == GIL_DRACONIAN) { d += d / 2; };
		if (v.protection[PROT_FIRE] >= 0) { d += 15; };
		Patch_AD_Luz (v, "spellFX_LIGHTSTAR_ORANGE");
	}
	else if (n == AD_SOLYLUNA)
	{
		if (Wld_IsTime (06, 00, 20, 00))
		{
			Patch_AD_Sangrar (EBP, 12, 4, FALSE, 0);
			Patch_AD_Luz (v, "spellFX_LIGHTSTAR_ORANGE");
		}
		else
		{
			Npc_ChangeAttribute (hero, ATR_HITPOINTS, Patch_AD_Menor (Patch_AD_Menor (d, v.attribute[ATR_HITPOINTS]) / 10, 20));
			Patch_AD_Luz (hero, "spellFX_LIGHTSTAR_BLUE");
		};
	}
	else if (n == AD_CUERVO)
	{
		d += d * Patch_AD_Menor ((Patch_AD_Frenesi - 1) * 5, 50) / 100;
	}
	else if (n == AD_TORBELLINO)
	{
		Patch_AD_Barrido (EBP, d / 2);
	}
	else if (n == AD_MENGUANTE)
	{
		if (Patch_AD_Seguidos % 3 == 0) { d = d * 2; Patch_AD_Aviso ("¡Luna menguante!"); Patch_AD_Luz (v, "spellFX_LIGHTSTAR_WHITE"); };
	};

	// Filo del asesino: del 1 al 5 % de matar en el acto; del 0,1 al 0,5 % a los monstruos epicos
	if (n == AD_FILO)
	{
		var int mil; mil = (1 + Patch_AD_Mortal) * 10;
		if (Patch_AD_Epico (v)) { mil = mil / 10; };
		if (Hlp_Random (1000) < mil)
		{
			if (d < v.attribute[ATR_HITPOINTS]) { d = v.attribute[ATR_HITPOINTS]; };
			Patch_AD_Aviso ("¡Golpe mortal!");
			Patch_AD_Luz (v, "spellFX_LIGHTSTAR_WHITE");
		};
	};

	// el golpe que lo vence; cada enemigo cuenta una sola vez, aunque las personas se levanten
	if (d >= v.attribute[ATR_HITPOINTS])
	{
		if (n == AD_SUSURRO) { Patch_AD_Correr (); };
		if (v.aivar[AIV_VictoryXPGiven] == FALSE) && (v.level > 0)		// las criaturas invocadas son de nivel 0
		{
			if (n == AD_INSACIABLE)
			{
				Patch_AD_Almas += 1;
				if (Patch_AD_Almas % AD_LETAL_CADA == 0) && (Patch_AD_Almas <= AD_LETAL_CADA * AD_LETAL_TOPE) { Patch_AD_Aviso ("Insaciable se hace más fuerte."); };
			};
			if (n == AD_SAQUEADORA)
			{
				var int oro; oro = v.level * 3 + Hlp_Random (10);
				CreateInvItems (hero, ItMi_Gold, oro);
				Patch_AD_Aviso (ConcatStrings (IntToString (oro), " monedas de oro"));
			};
		};
	};
	EDI = d;
};
