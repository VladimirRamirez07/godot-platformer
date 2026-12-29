# Pixel Leap

Juego plataformero 2D estilo Mario Bros desarrollado en Godot 4 (GDScript). Proyecto personal de portafolio, enfocado en lograr un game feel pulido: salto con gravedad variable, coyote time y buffer de entrada.

## Estado del proyecto

En desarrollo. Fases 0 a 12 completadas: movimiento con game feel y nado, musica y efectos de sonido originales, 7 niveles en 5 mundos tematicos (pradera, lava, cielo, lago y cumbre) con meta y tiempo limite, 6 tipos de enemigos, cinematicas de intro y final con creditos, monedas, vidas, puntaje, obstaculos, enemigos, arte en pixel art, animaciones, menus, pausa, opciones y progreso guardados, selector de niveles y transiciones.

## Tecnologias

- Godot Engine 4.8 (GDScript)
- Renderizador GL Compatibility (optimizado para 2D y exportacion a web)

## Estructura del proyecto

```
godot-platformer/
├── project.godot        Configuracion del proyecto (ventana, input, render)
├── icon.svg             Icono del proyecto
├── scenes/              Escenas (.tscn)
│   ├── main/            Escena principal
│   ├── player/          Escena del jugador
│   ├── levels/          Niveles
│   ├── enemies/         Enemigos (escarabajo caminante)
│   ├── collectibles/    Monedas y objetos
│   ├── hazards/         Pinchos y plataformas especiales
│   └── ui/              Interfaz de usuario (HUD)
├── scripts/             Codigo GDScript
│   ├── player/
│   ├── enemies/
│   ├── collectibles/
│   ├── hazards/
│   ├── levels/
│   ├── ui/
│   ├── cinematics/      Cinematicas (base Cutscene, intro y final)
│   └── autoload/        Estado (GameState), estilos (SkinManager), ajustes (Settings), progreso (Progress) y transiciones (SceneRouter)
├── assets/              Recursos
│   ├── skins/           Estilos visuales (forgegui/, kenney/)
│   ├── backgrounds/     Capas del fondo con parallax
│   ├── audio/
│   └── fonts/
├── tests/               Pruebas automatizadas de jugabilidad
├── tools/               Script que genera los assets de los estilos
├── .github/workflows/   CI: validacion automatica de PRs
└── addons/              Plugins del editor
```

## Historia

En lo alto de la Cumbre, un faro guiaba a los viajeros del valle hasta que una tormenta lo apago. Pip, un pequeno zorro, sale a encenderlo otra vez. La intro se ve la primera vez que se empieza el 1-1 (y se puede repetir desde el selector); en el ultimo nivel, La Cumbre, la meta es el propio faro, y al encenderlo se desbloquea el final con los creditos. Antes de cada nivel aparece una tarjeta con el mundo, el nombre y las vidas.

Las cinematicas se escriben como secuencias de pasos (`scripts/cinematics/`): franjas de cine, subtitulos letra por letra, cambios de cielo e iluminacion, lluvia, destellos y temblor de camara. Se pueden saltar con Esc o Enter.

## Niveles

| Nivel | Nombre | Que lo hace distinto |
|---|---|---|
| 1-1 | Pradera | Escalera de plataformas, primer hueco ancho con plataforma movil |
| 1-2 | Colinas | Piramides de bloques, torre que se sube con una plataforma vertical, puente que se desmorona |
| 1-3 | Risco | Precipicios largos que se cruzan saltando de plataforma en plataforma, murcielagos en las alturas |
| 2-1 | Caverna de lava | Mundo de lava: huecos con lava animada, bolas de fuego que saltan, erizos y saltarines |
| 2-2 | Reino de las nubes | Mundo del cielo: islas de nubes, puentes que se desmoronan y bandadas de murcielagos |
| 2-3 | Lago | Pozas profundas donde se nada, peces espinosos y monedas en el fondo |
| 2-4 | La Cumbre | Nivel final que mezcla todo; la meta es el faro, que se enciende al llegar |

### Enemigos

| Enemigo | Comportamiento | Como se derrota |
|---|---|---|
| Escarabajo | Camina y se da vuelta en paredes, bordes y al final de su ruta | Cayendole encima |
| Saltarin | Se agacha y salta; si el jugador esta cerca salta hacia el, sin tirarse nunca al vacio | Cayendole encima |
| Erizo | Camina con puas en la espalda | No se puede pisar: hay que saltarlo |
| Murcielago | Vuela de lado a lado subiendo y bajando | Cayendole encima |
| Bola de fuego | Salta desde la lava cada pocos segundos | No se puede derrotar: hay que esperar el momento |
| Pez espinoso | Nada de un lado a otro dentro de su poza | No se puede pisar: hay que esquivarlo |

### Nado

En las pozas el zorro nada: cae despacio, cada salto es una brazada hacia arriba y saltando cerca de la superficie sale del agua con fuerza para llegar a la orilla. La camara baja al fondo de la poza solo mientras se esta bajo el agua. Las pozas se definen en cada nivel como `(columna inicial, columna final, profundidad)`.

Todos heredan de la clase base `Enemy` (`scripts/enemies/enemy.gd`), que resuelve el pisoton, el dano y el aplastado; cada tipo solo define como se mueve.

Cada nivel se define con datos editables desde el inspector de Godot (huecos, plataformas, bloques, monedas y meta) en `scripts/levels/level.gd`; los obstaculos y enemigos son nodos de la escena. Al llegar a la bandera se gana un bonus segun la altura y el tiempo sobrante se convierte en puntos. El progreso (niveles desbloqueados y records) se guarda en `user://progress.cfg`.

La prueba `test_levels.gd` arma un grafo de superficies con la fisica real del jugador y comprueba que en todos los niveles la meta y cada moneda se pueden alcanzar, ademas de las reglas de ubicacion justa de pinchos y enemigos.

## Arte y estilos visuales

El juego tiene dos estilos visuales intercambiables en vivo desde el menu Opciones, gestionados por el autoload `SkinManager` y guardados por `Settings`:

- **ForgeGUI**: personaje (zorro aventurero), enemigo, monedas, pinchos y tiles generados con IA en [ForgeGUI](https://forgegui.com) a partir de prompts propios y reducidos a pixel art de 24 px (personajes) y 16 px (tiles).
- **Kenney (CC0)**: [Pixel Platformer](https://kenney.nl/assets/pixel-platformer) de Kenney, licencia CC0 (ver `assets/skins/kenney/LICENSE_Kenney.txt`).

El fondo con parallax usa las capas de Kenney. Todos los disenos son originales o CC0; no se usan personajes ni marcas de terceros.

Los mundos de lava, cielo, lago y cumbre recolorean ese arte con paletas propias (`tools/build_themes.py`), y los enemigos nuevos, la lava y los objetos son disenos propios dibujados en pixel art por script (`tools/build_enemies.py`, `tools/build_props.py`). Los assets de los estilos se regeneran con `tools/build_skins.py`, que recorta cada cuadro y lo reduce eligiendo el color dominante de cada bloque para mantener el pixel art nitido.

## Audio

Toda la musica y los efectos son originales: se componen por codigo en estilo chiptune de 8 bits con `tools/build_audio.py` (ondas cuadradas, triangulares y ruido, sin muestras externas). Cada tema es un bucle sin cortes de 16 compases con melodia, bajo, arpegio y bateria, armado sobre una progresion de acordes.

| Tema | Donde suena | Caracter |
|---|---|---|
| menu | Menu y selector | Alegre, en Do mayor |
| pradera | Mundo 1 | Rapido y saltarin, con bajo caminante |
| lava | Caverna de lava | Re menor, bateria constante |
| cielo | Reino de las nubes | Lento y aereo, melodia triangular |
| lago | Lago | Tranquilo, modo dorico |
| cumbre | La Cumbre | Epico y rapido, Mi menor |
| intro / ending | Cinematicas | Calmo / triunfal |

Ademas hay jingles de nivel completado y de game over, y 15 efectos (salto, moneda, pisoton, dano, caida, salpicadura, brazada, bola de fuego, bandera, faro, menu, pausa...). El autoload `Audio` cambia de tema con un fundido cruzado, baja la musica en pausa y solo hace sonar los efectos lejanos (bolas de fuego, saltarines) si estan a la vista. En Opciones se ajustan por separado el volumen general, la musica y los efectos.

## Calidad y CI

Cada Pull Request se valida automaticamente con GitHub Actions:

- Importa el proyecto con Godot 4.8 en modo headless.
- Ejecuta la escena principal y falla si aparece cualquier error.
- Corre todas las pruebas de jugabilidad (`tests/test_*.gd`): pasar por debajo de las plataformas, subirse a ellas, reaparecer al caer, recoger monedas, perder vidas, game over, obstaculos, enemigos, estilos visuales, animaciones, menus y pausa.
- Verifica reglas de accesibilidad del nivel: cada grupo de pinchos deja suelo para tomar impulso y aterrizar, no tiene plataformas encima, y se puede saltar corriendo sin recibir dano.
- Verifica la ubicacion justa de los enemigos: ninguno patrulla cerca del punto de inicio, ni en la zona de impulso o aterrizaje de un hueco o de un grupo de pinchos.

Para correr las pruebas localmente:

```
godot --headless --path . --script res://tests/test_level_01.gd
godot --headless --path . --script res://tests/test_collectibles.gd
godot --headless --path . --script res://tests/test_hazards.gd
godot --headless --path . --script res://tests/test_enemies.gd
godot --headless --path . --script res://tests/test_skins.gd
godot --headless --path . --script res://tests/test_menus.gd
godot --headless --path . --script res://tests/test_levels.gd
godot --headless --path . --script res://tests/test_progress.gd
godot --headless --path . --script res://tests/test_cinematics.gd
godot --headless --path . --script res://tests/test_enemy_types.gd
godot --headless --path . --script res://tests/test_water.gd
godot --headless --path . --script res://tests/test_audio.gd
```

## Como ejecutar

1. Instalar Godot 4.8 desde https://godotengine.org/download
2. Clonar este repositorio.
3. Abrir Godot, elegir "Importar" y seleccionar el archivo project.godot.
4. Presionar F5 o el boton Ejecutar.

## Controles

- Mover: flechas izquierda / derecha, o A / D
- Saltar: barra espaciadora, flecha arriba, o W
- Derrotar enemigos: caerles encima (mantener saltar al pisarlos rebota mas alto)
- Pausa: Esc o P
- Estilo visual, pantalla completa y volumen: menu Opciones (se guardan entre partidas)

## Hoja de ruta

- Fase 0: Scaffold y estructura base (completada)
- Fase 1: Movimiento del jugador con game feel (completada)
- Fase 2: Mundo con tiles, camara y respawn (completada)
- Fase 3: Monedas, vidas y HUD (completada)
- Fase 4: Obstaculos: pinchos, plataformas moviles y que se desmoronan, dano con retroceso (completada)
- Fase 5: Enemigos con maquina de estados, stomp con rebote y puntaje (completada)
- Fase 6: Arte y animacion: dos estilos visuales comparables en vivo, animaciones, squash and stretch, polvo y fondo con parallax (completada)
- Fase 7: Menu principal, pausa, opciones guardadas y transiciones con fundido (completada)
- Fase 8: Niveles y progresion: meta con bandera, tiempo limite, 3 niveles, selector, progreso y records guardados (completada)
- Fase 9: Cinematicas: intro con la historia, tarjeta de presentacion de cada nivel y final con creditos (completada)
- Fase 10: Mundos tematicos (lava y cielo) y nuevos enemigos: saltarin, erizo, murcielago y bolas de fuego (completada)
- Fase 11: Mundo del lago con nado y peces, y nivel final La Cumbre con el faro como meta (completada)
- Fase 12: Audio: musica chiptune original por mundo, jingles, 15 efectos y volumenes separados (completada)
- Fase 13: Exportacion a web y pulido final (README con badges, galeria de GIFs y Releases)

## Licencia

Este proyecto se distribuye bajo la licencia MIT. Ver el archivo LICENSE.

## Autor

Axel Vladimir Ramirez
