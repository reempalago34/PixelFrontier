# Pixel Frontier: Duelo Galáctico

Proyecto local para dos jugadores hecho en Godot 4.

## Abrir

Abre `project.godot` con Godot 4.7 o posterior y ejecuta con F6/F5. En Linux también puedes usar `./abrir_godot.sh`.

## Controles

- Azul: **A/D** mover, **W** saltar, **Espacio** disparar.
- Rojo: **←/→** mover, **↑** saltar, **Enter** disparar.
- Cada personaje mira hacia el último lado en que se movió. Sus disparos son horizontales y van en esa dirección. Salta para alcanzar las plataformas.
- **Esc** vuelve a la pantalla inicial; al acabar las cinco rondas, **Enter** inicia una revancha.
- En pantallas táctiles hay botones en los extremos inferiores.

## Estructura

- `scenes/core/`: escena principal y HUD.
- `scenes/entities/`: escenas reutilizables para jugadores, drones, balas y mejoras.
- `scenes/levels/base_level.tscn`: plantilla común con parallax, suelo, plataformas, peligros, entidades y spawns.
- `scenes/levels/level_*.tscn`: cinco niveles heredados de la plantilla; el juego instancia el nivel de cada ronda.
- `scripts/autoload/game_state.gd`: puntajes y ronda como singleton.
- `scripts/core/`: director de partida y HUD.
- `scripts/entities/` y `scripts/levels/`: comportamiento de componentes y plantilla de nivel.
- `assets/` y `resources/`: carpetas para arte, sonido y temas.

El prototipo actual conserva la simulación y el render pixelado de la partida dentro del controlador principal. La escena principal ya instancia los niveles heredados, mantiene el puntaje global y actualiza un HUD independiente; las escenas de entidades quedan organizadas como componentes reutilizables.

## Juego

Cinco rondas: Bosque Ancestral, Cueva Cristalina, Ciudad Futurista, Planeta Desconocido y Estación Orbital. Dispara al rival, esquiva drones y recoge cajas con escopeta triple, disparo rápido o botiquín.
