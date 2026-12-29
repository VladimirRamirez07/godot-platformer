# Pixel Leap

Juego plataformero 2D estilo Mario Bros desarrollado en Godot 4 (GDScript). Proyecto personal de portafolio, enfocado en lograr un game feel pulido: salto con gravedad variable, coyote time y buffer de entrada.

## Estado del proyecto

En desarrollo. Fases 0 a 5 completadas: movimiento con game feel, nivel con tiles y camara, monedas, vidas, puntaje, obstaculos y enemigos.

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
│   └── autoload/        Estado global (GameState)
├── assets/              Recursos
│   ├── sprites/
│   ├── audio/
│   ├── fonts/
│   └── tilesets/
├── tests/               Pruebas automatizadas de jugabilidad
├── .github/workflows/   CI: validacion automatica de PRs
└── addons/              Plugins del editor
```

## Calidad y CI

Cada Pull Request se valida automaticamente con GitHub Actions:

- Importa el proyecto con Godot 4.8 en modo headless.
- Ejecuta la escena principal y falla si aparece cualquier error.
- Corre todas las pruebas de jugabilidad (`tests/test_*.gd`): pasar por debajo de las plataformas, subirse a ellas, reaparecer al caer, recoger monedas, perder vidas, game over, obstaculos y enemigos.
- Verifica reglas de accesibilidad del nivel: cada grupo de pinchos deja suelo para tomar impulso y aterrizar, no tiene plataformas encima, y se puede saltar corriendo sin recibir dano.
- Verifica la ubicacion justa de los enemigos: ninguno patrulla cerca del punto de inicio, ni en la zona de impulso o aterrizaje de un hueco o de un grupo de pinchos.

Para correr las pruebas localmente:

```
godot --headless --path . --script res://tests/test_level_01.gd
godot --headless --path . --script res://tests/test_collectibles.gd
godot --headless --path . --script res://tests/test_hazards.gd
godot --headless --path . --script res://tests/test_enemies.gd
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

## Hoja de ruta

- Fase 0: Scaffold y estructura base (completada)
- Fase 1: Movimiento del jugador con game feel (completada)
- Fase 2: Mundo con tiles, camara y respawn (completada)
- Fase 3: Monedas, vidas y HUD (completada)
- Fase 4: Obstaculos: pinchos, plataformas moviles y que se desmoronan, dano con retroceso (completada)
- Fase 5: Enemigos con maquina de estados, stomp con rebote y puntaje (completada)
- Fase 6: Arte y animacion del jugador (sprites, animaciones, particulas)
- Fase 7: Menu principal, pausa, opciones y transiciones
- Fase 8: Niveles y progresion (meta, 3 niveles, selector, guardado)
- Fase 9: Cinematicas (intro, fin de nivel, dialogos)
- Fase 10: Audio (musica, efectos y mezcla)
- Fase 11: Exportacion a web y pulido final (README con badges y galeria de GIFs)

## Licencia

Este proyecto se distribuye bajo la licencia MIT. Ver el archivo LICENSE.

## Autor

Axel Vladimir Ramirez
