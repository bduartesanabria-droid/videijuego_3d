# Controles

Las acciones de conducción se declaran en `project.godot` y las consume el
controlador arcade.
Al ejecutar desde el editor, haz clic dentro de la ventana del juego si no
recibe el teclado; el HUD confirma la última tecla que llegó a la aplicación.
Los cinco rivales siguen su ruta de forma autónoma y no leen estas acciones del
jugador.

| Tecla | Acción |
|---|---|
| W / Flecha arriba | Acelerar |
| S / Flecha abajo | Frenar y reversa |
| A / Flecha izquierda | Girar a la izquierda |
| D / Flecha derecha | Girar a la derecha |
| Espacio | Freno de mano |
| C | Cambiar entre tercera y primera persona |
| R | Recolocar vehículo en la posición inicial |
| M | Alternar silencio global |
| Esc | Pausar (pendiente de la etapa de pausa/interfaz) |

El botón `AUDIO (M)` permite abrir los sliders de música y efectos durante la
carrera. El silencio afecta al bus Master; los buses Music y SFX conservan sus
volúmenes independientes.
