// La historia: las quince armas eran la coleccion del asesino silencioso. Su cuaderno, y lo que cuentan de el Lares y la cofradia de ladrones.
// Textos escritos por Codex (Terra) con historia/encargo.md. Las frases nuevas no tienen voz: construir.py saca de aqui
// sus subtitulos y les pone un silencio de lo que se tarda en leerlas.

const string AD_TEMA	= "El asesino silencioso";
const int AD_PLIEGOS	= 5;		// cada pliego, dos paginas
var int Patch_AD_Leido;
var int Patch_AD_Pliego;			// por donde se quedo
var int Patch_AD_Abierto;			// se esta leyendo ahora

func void Patch_AD_Apuntar (var string texto)
{
	Log_CreateTopic (AD_TEMA, LOG_NOTE);
	B_LogEntry (AD_TEMA, texto);
};

// ------------------------------------------------------------ el cuaderno
instance ItWr_AD_Cuaderno (C_Item)
{
	name			= "Para cuando se me olvide";
	mainflag		= ITEM_KAT_DOCS;
	flags			= 0;
	value			= 50;
	visual			= "ItWr_Book_02_05.3ds";
	material		= MAT_LEATHER;
	scemeName		= "MAP";
	description		= name;
	TEXT[0]			= "Un cuaderno viejo y manchado.";
	TEXT[1]			= "La letra empeora hacia el final.";
	TEXT[5]			= NAME_Value;	COUNT[5]	= value;
	on_state[0]		= Patch_AD_LeerCuaderno;
};

func void Patch_AD_Parrafo (var int d, var int pagina, var string texto)
{
	Doc_PrintLines (d, pagina, texto);
	Doc_PrintLine (d, pagina, "");
};
func void Patch_AD_AbrirPliego ()
{
	var int d; d = Doc_Create ();
	Doc_SetPages	(d, 2);
	Doc_SetPage		(d, 0, "Book_Brown_L.tga", 0);
	Doc_SetPage		(d, 1, "Book_Brown_R.tga", 0);
	Doc_SetFont		(d, -1, FONT_Book);
	Doc_SetMargins	(d, 0, 275, 20, 30, 20, 1);
	Doc_SetMargins	(d, 1, 30, 20, 275, 20, 1);
	if (Patch_AD_Pliego == 0)
	{
		Patch_AD_Parrafo (d, 0, "No pongo mi nombre porque nunca hizo falta. En Khorinis me llamaban el silencioso. No me oían llegar y yo no les daba conversación. La gente agradece lo primero bastante menos que lo segundo.");
		Patch_AD_Parrafo (d, 0, "Escribo esto para acordarme de mis hojas. Las escondí yo mismo, en tres lugares de esta isla. Ahora cierro los ojos y los sitios se me amontonan. Maldita cabeza.");
		Patch_AD_Parrafo (d, 1, "Trabajé para los de abajo durante décadas. Pagaban sin hacer preguntas. Yo tampoco las hacía, salvo una vez. No me gustó la respuesta y no volví a preguntar.");
		Patch_AD_Parrafo (d, 1, "Acabé entre piratas, luego entre ruinas viejas y, al final, detrás de la Barrera. Aquí los días son largos y la memoria corta. Si escribo los encargos junto a las hojas, quizá recuerde dónde las dejé.");
	}
	else if (Patch_AD_Pliego == 1)
	{
		Patch_AD_Parrafo (d, 0, "En los campos de Khorinis dejé Aguijón en prenda. Una mujer me curó en su cueva del bosque, tras los campos de un granjero de mal genio. Iba a volver con su dinero. Ella dijo que no corriese.");
		Patch_AD_Parrafo (d, 0, "Dama Blanca quedó en la ciudad, con el hombre de las espadas expuestas entre puestos y pregones. No, con el panadero no. Al panadero le debía otra cosa. Iré a por ella cuando reúna las monedas.");
		Patch_AD_Parrafo (d, 1, "Bajo la ciudad perdí el Estilete del gremio. En una sala de los nuestros atravesé una coraza. Luego bebí. Luego no encontré la hoja.");
		Patch_AD_Parrafo (d, 1, "La Ropera del duelista... ¿en la costa? No. En las ruinas de los montes sobre los campos, junto a una excavación. Allí callé a un hombre de muchas reglas.");
		Patch_AD_Parrafo (d, 1, "En la gran hacienda de los mercenarios empeñé Las Gemelas al que les vendía acero. Pensaba volver antes de que las separase.");
	}
	else if (Patch_AD_Pliego == 2)
	{
		Patch_AD_Parrafo (d, 0, "A mi último aprendiz le di Susurro. No, no se la presté: fue un regalo. El único. El muchacho callaba casi tanto como yo y sabía entrar por la espalda. Ya echaba de menos esa daga antes de que saliera por la puerta.");
		Patch_AD_Parrafo (d, 0, "Luna menguante sigue arriba, en las montañas. La hundí en el lomo de una bestia enorme, oscura y peluda. Creí que la había matado. Entonces se levantó. Recuerdo que corrí; no recuerdo haber corrido nunca más deprisa.");
		Patch_AD_Parrafo (d, 1, "En la tierra de los piratas y las ruinas dejé Torbellino sobre suelo seco, entre paredes de roca y demasiadas bestias. Volví a buscarla al alba. No, eso lo pensé hacer. Mis piernas decidieron otra cosa.");
		Patch_AD_Parrafo (d, 1, "Kris sangriento quedó en el pantano, junto a una excavación de la que sacaban metal amarillo. Un hombre me debía dinero allí. Le cobré con intereses y tuve que irme deprisa. La hoja se quedó atrás.");
	}
	else if (Patch_AD_Pliego == 3)
	{
		Patch_AD_Parrafo (d, 0, "Con Saqueadora pagué una deuda en la playa de los piratas. No, pagué no: la dejé en prenda al que cuidaba sus cajas y barriles. Cada muerto me había dado monedas de más. Aquella noche no llevaba ninguna.");
		Patch_AD_Parrafo (d, 0, "Alas de cuervo quedó muy abajo, entre muros enterrados de los antiguos, junto al agua consagrada a su dios. Eran dos sables. Soñé con un cuervo aquella noche. Al despertar tenía la boca llena de arena.");
		Patch_AD_Parrafo (d, 1, "En el Valle dejé Insaciable junto a un hechicero muerto, bajo piedra y entre tumbas. ¿Muerto antes de entrar yo? Sí. De eso estoy seguro. La hoja se hacía más fuerte con cada vida; a él ya no podía quitársela.");
		Patch_AD_Parrafo (d, 1, "Aguja de dragón quedó entre las reservas de la fortaleza, donde cuentan cada saco antes de repartirlo. La dejé como garantía por comida. La hoja quema al tocar. El hombre de las cuentas me hizo firmar dos veces.");
	}
	else if (Patch_AD_Pliego == 4)
	{
		Patch_AD_Parrafo (d, 0, "Sol y Luna quedaron en el Valle, entre roca quemada, arriba, donde la tierra huele a horno. De día quemaban y de noche cerraban heridas. Una vez comprobé ambas cosas en el mismo brazo. Todavía me pica.");
		Patch_AD_Parrafo (d, 0, "El Filo del asesino fue la última. Mi favorita. Subí solo, de noche, más allá de las cabañas del Campamento Nuevo. Luego... ¿una piedra? ¿Una puerta? Maldita sea. Soñé con hielo y desperté apretando la mano vacía.");
		Patch_AD_Parrafo (d, 1, "Si encuentro el Filo, no volveré a esconderlo. Eso dije también de las otras. Quizá por eso he acabado escribiendo como un idiota, con las manos manchadas y la cabeza llena de agujeros.");
		Patch_AD_Parrafo (d, 1, "La última noche subí solo. Por encima de las cabañas. De eso sí me acuerdo. Había una pendiente y luego... nada. Era mi mejor hoja. Duele más olvidarla que cualquiera de las heridas que me hicieron.");
	};
	Doc_PrintLine	(d, 1, ConcatStrings (IntToString (Patch_AD_Pliego + 1), " de 5 (usa las flechas)"));
	Doc_Show		(d);
	Patch_AD_Abierto = TRUE;
};
func void Patch_AD_LeerCuaderno ()
{
	Patch_AD_AbrirPliego ();
	if (!Patch_AD_Leido)
	{
		Patch_AD_Leido = TRUE;
		Patch_AD_Apuntar ("He encontrado un cuaderno entre mis cosas de la colonia. Era de un asesino que escondió quince armas por Khorinis, Jharkendar y el Valle. Tendré que descifrar sus notas. Lares quizá sepa algo.");
	};
};

// Enganche en 0x65F450, la tecla que recibe un documento abierto (ECX: el gestor de documentos). El juego no hace nada con las flechas:
// cerramos el pliego como lo cierra el, con Intro, y abrimos el siguiente
const int AD_TECLA_LIBRO = 6681680;
const int AD_DOCUMENTOS = 11191244;		// 0xAAC3CC, el gestor; +4, la lista de los abiertos
func void Patch_AD_MirarCuaderno ()		// cada decima: si ya no hay nada abierto, el siguiente libro sera otro
{
	if (Patch_AD_Abierto) { Patch_AD_Abierto = (MEM_ReadInt (MEM_ReadInt (AD_DOCUMENTOS + 4) + 8) != 0); };
};
func void Patch_AD_PasarPagina ()
{
	if (!Patch_AD_Abierto) { return; };
	var int tecla; tecla = MEM_ReadInt (ESP + 4);
	if (tecla != KEY_LEFTARROW) && (tecla != KEY_RIGHTARROW) { return; };
	var int pliego; pliego = Patch_AD_Pliego + 1;
	if (tecla == KEY_LEFTARROW) { pliego = Patch_AD_Pliego - 1; };
	if (pliego < 0) || (pliego >= AD_PLIEGOS) { return; };
	Patch_AD_Pliego = pliego;
	CALL_IntParam (KEY_RETURN);
	CALL__thiscall (ECX, AD_TECLA_LIBRO);
	Patch_AD_AbrirPliego ();
};

// ------------------------------------------------------------ lo que cuentan de el
instance DIA_Lares_AD_Viejo (C_INFO)
{
	npc			= VLK_449_Lares;
	nr			= 22;
	condition	= DIA_Lares_AD_Viejo_Condition;
	information	= DIA_Lares_AD_Viejo_Info;
	permanent	= FALSE;
	description	= "¿Conociste al asesino silencioso?";
};
func int DIA_Lares_AD_Viejo_Condition () { return Patch_AD_Leido; };
func void DIA_Lares_AD_Viejo_Info ()
{
	AI_Output (other, self, "DIA_Lares_AD_Viejo_00");	//¿Conociste al asesino silencioso?
	AI_Output (self, other, "DIA_Lares_AD_Viejo_01");	//Sí, tío. Vivió en el Campamento Nuevo, cuando yo mandaba a los bribones.
	AI_Output (other, self, "DIA_Lares_AD_Viejo_02");	//¿Era tan silencioso?
	AI_Output (self, other, "DIA_Lares_AD_Viejo_03");	//Una noche apareció detrás de mi guardia y le quitó el cinturón sin despertarlo.
	AI_Output (self, other, "DIA_Lares_AD_Viejo_04");	//Luego me enseñó a pelear con una hoja en cada mano. Puedo enseñarte, si quieres.
	AI_Output (other, self, "DIA_Lares_AD_Viejo_05");	//¿Y qué fue de él?
	AI_Output (self, other, "DIA_Lares_AD_Viejo_06");	//Murió en la colonia, antes de caer la Barrera. Le tenía cariño, tío.
	AI_Output (self, other, "DIA_Lares_AD_Viejo_07");	//Pero después de lo del cinturón dormía con un ojo abierto.
	Patch_AD_Apuntar ("Lares conoció al viejo en el Campamento Nuevo y aprendió de él a luchar con dos hojas. Murió antes de caer la Barrera.");
};

instance DIA_Lares_AD_Valle (C_INFO)
{
	npc			= VLK_449_Lares;
	nr			= 23;
	condition	= DIA_Lares_AD_Valle_Condition;
	information	= DIA_Lares_AD_Valle_Info;
	permanent	= FALSE;
	description	= "¿Qué sabes de sus hojas en el Valle?";
};
func int DIA_Lares_AD_Valle_Condition () { return Patch_AD_Leido && Npc_KnowsInfo (other, DIA_Lares_AD_Viejo); };
func void DIA_Lares_AD_Valle_Info ()
{
	AI_Output (other, self, "DIA_Lares_AD_Valle_00");	//¿Sabes dónde escondió sus hojas en el Valle?
	AI_Output (self, other, "DIA_Lares_AD_Valle_01");	//Del Filo hablaba hasta dormido, tío. Era su favorita.
	AI_Output (self, other, "DIA_Lares_AD_Valle_02");	//Una noche lo vi subir solo por encima de las cabañas del Campamento Nuevo.
	AI_Output (other, self, "DIA_Lares_AD_Valle_03");	//¿Lo seguiste?
	AI_Output (self, other, "DIA_Lares_AD_Valle_04");	//Di dos pasos. Me lanzó una piedra desde la oscuridad. Lo dejé estar.
	AI_Output (self, other, "DIA_Lares_AD_Valle_05");	//De las otras habló de una cripta, de la fortaleza y de tierra quemada.
	AI_Output (self, other, "DIA_Lares_AD_Valle_06");	//No sé dónde dejó ninguna. Y olvidar el Filo le hizo polvo.
	Patch_AD_Apuntar ("Lares vio al viejo subir solo de noche, por encima de las cabañas del Campamento Nuevo. También mencionó una cripta, la fortaleza y tierra quemada.");
};

instance DIA_Cassia_AD_Viejo (C_INFO)
{
	npc			= VLK_447_Cassia;
	nr			= 20;
	condition	= DIA_Cassia_AD_Viejo_Condition;
	information	= DIA_Cassia_AD_Viejo_Info;
	permanent	= FALSE;
	description	= "Háblame del asesino silencioso";
};
func int DIA_Cassia_AD_Viejo_Condition () { return Patch_AD_Leido && Npc_KnowsInfo (other, DIA_Cassia_mehr); };
func void DIA_Cassia_AD_Viejo_Info ()
{
	AI_Output (other, self, "DIA_Cassia_AD_Viejo_00");	//¿Qué sabes del asesino silencioso?
	AI_Output (self, other, "DIA_Cassia_AD_Viejo_01");	//Trabajó décadas para nosotros. Una vez cobró un encargo sin despertar al perro del dueño.
	AI_Output (other, self, "DIA_Cassia_AD_Viejo_02");	//¿Trabajaba solo?
	AI_Output (self, other, "DIA_Cassia_AD_Viejo_03");	//Su último aprendiz recibió Susurro. Fue la única hoja que el viejo regaló.
	AI_Output (other, self, "DIA_Cassia_AD_Viejo_04");	//¿Y dónde busco al aprendiz?
	AI_Output (self, other, "DIA_Cassia_AD_Viejo_05");	//Fue él quien te dio nuestra llave. O quien intentó matarte. Depende de cómo te portaras.
	AI_Output (self, other, "DIA_Cassia_AD_Viejo_06");	//Siempre tuvo buenos modales. No como otros que bajan aquí a preguntar.
	Patch_AD_Apuntar ("El viejo regaló Susurro a su último aprendiz, el asesino callado de la cofradía: el que me esperaba para darme la llave de las cloacas o para matarme.");
};

instance DIA_Jesper_AD_Viejo (C_INFO)
{
	npc			= VLK_446_Jesper;
	nr			= 20;
	condition	= DIA_Jesper_AD_Viejo_Condition;
	information	= DIA_Jesper_AD_Viejo_Info;
	permanent	= FALSE;
	description	= "¿Qué sabes del Estilete del gremio?";
};
func int DIA_Jesper_AD_Viejo_Condition () { return Patch_AD_Leido && Join_Thiefs; };
func void DIA_Jesper_AD_Viejo_Info ()
{
	AI_Output (other, self, "DIA_Jesper_AD_Viejo_00");	//¿Qué sabes del Estilete del gremio?
	AI_Output (self, other, "DIA_Jesper_AD_Viejo_01");	//El viejo lo perdió en una de nuestras salas. Nunca salió de estas cloacas.
	AI_Output (other, self, "DIA_Jesper_AD_Viejo_02");	//¿Lo conocías bien?
	AI_Output (self, other, "DIA_Jesper_AD_Viejo_03");	//Me enseñó a andar sin ruido. Una vez me siguió hasta aquí con una jarra llena.
	AI_Output (self, other, "DIA_Jesper_AD_Viejo_04");	//No derramó una gota. Yo no lo oí hasta que me mojó la nuca.
	AI_Output (self, other, "DIA_Jesper_AD_Viejo_05");	//Ahora soy yo quien enseña. Si buscas el Estilete, vigila dónde pisas.
	Patch_AD_Apuntar ("Jesper aprendió sigilo del viejo. El Estilete del gremio se perdió en una sala y nunca salió de las cloacas.");
};

instance DIA_Ramirez_AD_Viejo (C_INFO)
{
	npc			= VLK_445_Ramirez;
	nr			= 20;
	condition	= DIA_Ramirez_AD_Viejo_Condition;
	information	= DIA_Ramirez_AD_Viejo_Info;
	permanent	= FALSE;
	description	= "¿Buscaste la colección del viejo?";
};
func int DIA_Ramirez_AD_Viejo_Condition () { return Patch_AD_Leido && Join_Thiefs; };
func void DIA_Ramirez_AD_Viejo_Info ()
{
	AI_Output (other, self, "DIA_Ramirez_AD_Viejo_00");	//¿Buscaste las hojas del viejo?
	AI_Output (self, other, "DIA_Ramirez_AD_Viejo_01");	//Claro. Pensé venderlas y pasar un mes en la cama. Luego tuve que levantarme a buscarlas.
	AI_Output (other, self, "DIA_Ramirez_AD_Viejo_02");	//¿Encontraste alguna?
	AI_Output (self, other, "DIA_Ramirez_AD_Viejo_03");	//Dama Blanca está a la venta en la plaza del mercado. Tan a la vista que me dio pereza robarla.
	AI_Output (self, other, "DIA_Ramirez_AD_Viejo_04");	//Aguijón la vende una curandera en una cueva del bosque, detrás de una granja.
	AI_Output (self, other, "DIA_Ramirez_AD_Viejo_05");	//El viejo una vez abrió un cofre con una espina. Yo prefiero una bolsa llena y la puerta abierta.
	Patch_AD_Apuntar ("Ramírez vio Dama Blanca a la venta en la plaza del mercado. Una curandera vende Aguijón en una cueva del bosque, detrás de una granja.");
};
