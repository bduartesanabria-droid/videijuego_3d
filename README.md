# Racing 3D

Proyecto de carreras arcade 3D en Godot 4 y GDScript, con objetivo Windows y
renderizador Compatibility.

## Estado

Las **Etapas 2 a 9** están implementadas en Godot 4.7.2: conducción arcade,
cámaras, cinco rivales, carreras con vueltas/checkpoints/clasificación, monedas
coleccionables con saldo persistente, audio de carrera y menú, conducción
ajustada, el primer circuito completo **Green Valley** con orbes dorados y el
**Menú Principal interactivo** con selector de circuitos, vista previa, garaje,
perfil/estadísticas, opciones y renovación visual. El proyecto inicia ahora en
`scenes/menus/main_menu.tscn`; las pistas de prueba anteriores se conservan
para regresiones.

## Requisitos

- Godot 4.x. El proyecto se validó con Godot 4.7.2 (copia portátil localizada
  en `Downloads`).

## Abrir y ejecutar

1. Abre Godot 4.
2. Importa este directorio seleccionando `project.godot`.
3. Ejecuta el proyecto con **F5**.

La escena inicial está configurada como `scenes/menus/main_menu.tscn`.
El primer circuito jugable es `scenes/racing/green_valley.tscn`, accesible desde
**JUGAR** o **SELECCIONAR CIRCUITO**.
La pista de regresión de carrera es `scenes/racing/race_test_track.tscn`.
La escena de IA aislada es `scenes/ai/ai_test_track.tscn`.
`scenes/tracks/vehicle_test_track.tscn` conserva la prueba del jugador sin
rivales. Para abrir la comprobación original de Etapa 1, ejecuta
`scenes/main/main.tscn` desde el editor.
Si el juego se ejecuta embebido o las teclas no responden, haz clic dentro de la
ventana del juego. El HUD muestra la última tecla que recibió el juego.

## Green Valley

Green Valley es un circuito cerrado original de bosque Low Poly, pensado como
primera carrera completa: recta principal con chicana, curva rápida de derechas,
recta trasera con chicana, bucle oeste de curvas amplias y aproximación final a
meta. La pista tiene 33 waypoints, 22 m de anchura, bordillos, líneas, barreras,
boxes decorativos, señales, árboles, montañas y césped.

La carrera enfrenta al jugador con cinco rivales IA, con cuenta regresiva,
tres vueltas configurables, checkpoints físicos en orden, cronómetro,
clasificación, resultados y reinicio. Los coleccionables son **30 orbes
dorados** Low Poly que flotan y giran; solo los recoge el jugador. Cada orbe
tiene un valor configurable de 1 a 3 monedas y el bono de meta es independiente.
El total nuevo de orbes es 58 monedas. El HUD muestra las recogidas al instante
y los resultados separan valor de orbes, bono de meta, total ganado y saldo
persistente.

El saldo se guarda en `user://racing_3d_wallet.cfg`. Al reiniciar, los orbes
vuelven a aparecer visualmente, pero los IDs ya pagados no generan saldo otra
vez; el bono de meta tampoco se duplica. Las pruebas usan un archivo temporal y
no modifican el monedero real.

## Controles implementados

| Tecla | Acción |
|---|---|
| W / Flecha arriba | Acelerar |
| S / Flecha abajo | Frenar y, al detenerse, dar marcha atrás |
| A / Flecha izquierda | Girar a la izquierda |
| D / Flecha derecha | Girar a la derecha |
| Espacio | Freno de mano y derrape |
| C | Cambiar entre tercera y primera persona |
| R | Volver a la posición inicial |
| M | Alternar silencio global |

El botón **AUDIO (M)** de la parte superior derecha abre los controles
independientes de música/efectos durante la carrera; **SILENCIO** o M silencia
todo, y **OPCIONES** del menú principal añade el deslizador de volumen general
(`Master`) y la guía de controles. La música de menú (`menu_music.wav`) suena en
`MainMenu` y se detiene al iniciar una carrera para no solaparse con la de pista.

## Prueba automatizada del vehículo

Con Godot disponible en PATH, desde la raíz del proyecto:

```powershell
godot --headless --fixed-fps 60 --path . --scene res://tests/vehicle_smoke_test.tscn
```

La prueba inyecta eventos `InputEventKey` con códigos físicos y comprueba
aceleración, límites de velocidad, frenado, reversa, dirección, derrape,
recuperación, colisión, recolocación, cambio de cámaras y seguimiento. No
sustituye una comprobación con teclado físico en una ventana enfocada.

Prueba automatizada de IA:

```powershell
godot --headless --fixed-fps 60 --quit-after 1200 --path . --scene res://tests/ai_smoke_test.tscn
```

Prueba automatizada del sistema de carrera:

```powershell
godot --headless --fixed-fps 60 --quit-after 600 --path . --scene res://tests/race_smoke_test.tscn
```

Prueba física prolongada: verifica que los cinco rivales recorren la ruta,
cruzan checkpoints y completan tres vueltas:

```powershell
godot --headless --fixed-fps 60 --path . --scene res://tests/race_ai_lap_test.tscn
```

Prueba automatizada de monedas y recompensas:

```powershell
godot --headless --fixed-fps 60 --path . --scene res://tests/coin_system_smoke_test.tscn
```

La pista de carrera usa `resources/tracks/race_test_coin_layout.tres` para
definir posiciones e IDs. El saldo se guarda en
`user://racing_3d_wallet.cfg`; las monedas y bonos ya pagados no vuelven a
generar saldo al reiniciar o repetir la misma carrera.

Pruebas específicas de Green Valley:

```powershell
godot --headless --fixed-fps 60 --path . --scene res://tests/green_valley_smoke_test.tscn
godot --headless --fixed-fps 60 --path . --scene res://tests/green_valley_ai_lap_test.tscn
```

La primera valida carga, pista, checkpoints, orbes, HUD, persistencia,
anti-duplicado y reinicio. La segunda deja correr físicamente a los cinco
rivales hasta completar tres vueltas y comprueba que no se atascan.

Captura de revisión visual (abre una ventana gráfica y guarda PNG en
`user://green_valley_capture_*.png`):

```powershell
godot --path . --scene res://tests/green_valley_visual_capture.tscn
```

Pruebas de audio, conducción y menú principal (Etapa 9):

```powershell
godot --headless --path . --scene res://tests/audio_system_smoke_test.tscn
godot --headless --fixed-fps 60 --path . --scene res://tests/handling_smoke_test.tscn
godot --headless --fixed-fps 60 --path . --scene res://tests/main_menu_smoke_test.tscn
godot --path . --scene res://tests/menu_visual_capture.tscn
```

Los WAV son assets originales generados por `python tools/generate_original_audio.py`
con la biblioteca estándar; Python solo es necesario para regenerarlos, no para
ejecutar el juego.

Los perfiles y waypoints están en `resources/vehicles/` y `scenes/ai/`.

## Documentación

- [Arquitectura](docs/ARQUITECTURA.md)
- [Controles](docs/CONTROLES.md)
- [Progreso](docs/PROGRESO.md)
- [Pruebas](docs/PRUEBAS.md)
- [Decisiones técnicas](docs/DECISIONES.md)
