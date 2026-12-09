# Arquitectura inicial

El proyecto comienza con una estructura por tipo de recurso y sistema para
mantener separadas escenas, scripts, recursos compartidos y documentación.

- `assets/`: archivos importados (vehículos, pistas, entorno, audio, fuentes e
  interfaz).
- `scenes/`: escena de preparación, escena del vehículo y pista de pruebas.
- `scripts/`: lógica GDScript organizada por sistema; vehículo, cámaras e IA
  están en `scripts/vehicles/`, `scripts/cameras/` y `scripts/ai/`.
- `tests/`: escenas y scripts de pruebas automatizadas.
- `resources/`: recursos de configuración reutilizables.
- `docs/`: documentación de desarrollo.
- `project.godot`: resolución, renderer, escena de inicio y acciones de entrada.

`scenes/main/main.tscn` conserva intacta la escena mínima de preparación.
`scenes/tracks/vehicle_test_track.tscn` conserva la prueba individual del
jugador con suelo, obstáculos y límites físicos. `scenes/ai/ai_test_track.tscn`
la instancia como base y añade la ruta y los cinco rivales.
`ArcadeVehicleController` extiende `CharacterBody3D`: gestiona aceleración,
frenado, velocidad longitudinal y lateral, giro, colisiones y recolocación; la
geometría visible y las ruedas se mantienen en nodos separados bajo `Visuals`.
`VehicleCameraRig` vive como hermano del vehículo en la escena de pista, por lo
que puede seguirlo con suavidad sin heredar sus movimientos directamente.
Mantiene las dos cámaras actualizadas, cambia la cámara activa con C y recorta
la posición de tercera persona con un raycast contra la geometría física.
`VehicleTestHUD` presenta velocidad, cámara activa y la última tecla recibida;
solicita foco al arrancar y orienta al jugador si debe hacer clic en la ventana.
La pista de pruebas usa primitivas locales para la carretera, césped, bordillos,
árboles low-poly, cielo y barreras; no requiere assets externos.
`RivalDriver` comparte el `CharacterBody3D` y el modelo del coche jugador, pero
lo conduce mediante `set_drive_command()` con la lectura de entrada del jugador
desactivada. Cada agente consume un `RivalProfile` y la ruta `WaypointRoute`,
avanza por waypoints y controla velocidad, giro, evasión de obstáculos y
reposición por atasco.
`scenes/ai/ai_test_track.tscn` compone la pista del jugador con los cinco
rivales. `tests/ai_smoke_test.tscn` valida navegación, recuperación e
independencia de controles.
`RaceManager` recopila al jugador y los cinco rivales, crea las áreas de salida
y checkpoints desde los waypoints, valida su orden, actualiza vueltas/tiempos y
ordena a los participantes por vueltas, checkpoint validado y proyección sobre
el segmento actual. `RaceHUD` consume ese estado para la salida, HUD y resultados;
reiniciar vuelve a colocar a los seis coches en la parrilla.
`CoinLayout` almacena un identificador de pista, posiciones locales, un valor
configurable por distribución o por ID e IDs estables para que cada trazado
configure sus propios coleccionables. `CoinField`
instancia las escenas de coleccionable, habilita la recogida solo durante la
carrera y se la acredita únicamente al `ArcadeVehicleController` del jugador.
Admite `respawn_paid_coins` para restaurar visualmente orbes ya pagados sin
volver a abonarlos. `CoinPickup` es un `Area3D` sin colisión física: la escena
`scenes/racing/orb_pickup.tscn` construye un orbe dorado Low Poly con mallas
primitivas, lo hace girar/flotar y, en Green Valley, lo oculta al instante con
una ráfaga breve de partículas al recogerlo.
`CoinBank` es un autoload independiente del estado de una carrera. Guarda saldo,
IDs de monedas ya pagadas e IDs de recompensas ya reclamadas en
`user://racing_3d_wallet.cfg`. Las claves estables evitan pagar dos veces una
moneda persistente o un bono al reiniciar/repetir la misma carrera. `RaceManager`
mantiene las recogidas y el bono de meta de la ejecución actual; `RaceHUD` muestra
las recogidas y los resultados separan recogidas, valor, bono y saldo persistente.
La señal `coin_touched` actualiza el contador/HUD/sonido del contacto; la señal
`coin_collected` solo se emite cuando `CoinBank` confirma un pago nuevo.
`AudioSettings` crea los buses `Music` y `SFX` enviados a `Master` antes de
cargar la pista y guarda volumen/silencio en `user://racing_3d_audio.cfg`.
`RaceAudioController` centraliza una sola instancia de motor para el jugador,
música de carrera y efectos 2D/3D de freno, derrape, monedas, cuenta regresiva y
final. Carga los streams opcionalmente: un WAV ausente se omite con aviso en vez
de interrumpir la escena. Los WAV de `assets/audio/` son originales y se pueden
regenerar con `tools/generate_original_audio.py` (Python estándar, solo para
generar los assets; el juego continúa siendo GDScript).
La dirección usa un modelo cinemático de bicicleta (`velocidad / wheelbase *
tan(ángulo)`), reduce el ángulo máximo a alta velocidad y limita la tasa de giro.
El agarre lateral normal, la fuerza/agarre del freno de mano y la recuperación
son parámetros editables de `ArcadeVehicleController`.
La salida crea una parrilla de dos filas alineada con la aproximación al primer
checkpoint. Los rivales esperan al semáforo/countdown y después usan el mismo
`RivalDriver` que en la pista de IA.
`scenes/racing/green_valley.tscn` es el primer circuito jugable completo. La
ruta original vive en `scenes/tracks/green_valley_route.tscn` y
`GreenValleyRoute` crea sus `Marker3D` desde una lista de posiciones estable.
`GreenValleyTrackBuilder` muestrea esa ruta con Catmull-Rom y genera la calzada,
arcenes, bordillos, líneas, barreras con colisión, bosque Low Poly y montañas;
no usa librerías de editor ni assets externos. Los boxes y señales son escenas
reutilizables (`green_valley_pit_building.tscn` y
`green_valley_track_sign.tscn`). `resources/tracks/green_valley_coin_layout.tres`
define 30 orbes con IDs sectoriales y valores 1–3. La escena cablea
`RaceManager`, `CoinField`, `RaceHUD` y `RaceAudioController` igual que la pista
de regresión, con `race_reward_id = "green_valley"`.
La configuración y las escenas se comprobaron con Godot 4.7.2 y Compatibility.

## Etapa 9 — Menú principal, catálogo y navegación

- `project.godot` inicia en `scenes/menus/main_menu.tscn` y registra cuatro
  autoloads: `AudioSettings`, `CoinBank`, `PlayerProfile` y `GameFlow`.
- `TrackDefinition` y `TrackCatalog` definen los circuitos mediante recursos
  `.tres` en `resources/tracks/catalog/` (`green_valley.tres` disponible;
  `neon_city.tres` y `mountain_rush.tres` marcados como próximamente).
- `VehicleDefinition` y `VehicleCatalog` definen los vehículos del garaje en
  `resources/vehicles/catalog/` (`apex_gt.tres` apuntando a `player_car.tscn`).
- `PlayerProfile` (`scripts/economy/player_profile.gd`) guarda estadísticas
  reales en `user://racing_3d_profile.cfg` (carreras completadas, victorias,
  récord personal, mejor vuelta y selección activa), evitando escribir en la
  ruta real cuando se ejecutan escenas de `res://tests/`.
- `GameFlow` (`scripts/managers/game_flow.gd`) centraliza transiciones suaves
  entre escenas, un único reproductor `MenuMusicPlayer` (`Music`) y un único
  `UISfxPlayer` (`SFX`), deteniendo la música del menú antes de cargar una
  carrera y recordando la sub-pantalla destino al volver desde pista.
- `MainMenu` (`scenes/menus/main_menu.tscn`) combina el fondo 3D animado
  `ShowroomBackdrop` (`scenes/menus/showroom_backdrop.tscn`) con cinco vistas
  modulares (`HomeView`, `CircuitSelectorView`, `GarageView`, `ProfileView` y
  `OptionsView`) y el tema compartido `RacingUITheme` (`scripts/ui/ui_theme.gd`).
- `TrackPreviewArt` (`scripts/ui/track_preview_art.gd`) dibuja vistas previas
  Low Poly originales, incluyendo la silueta real de los 33 waypoints de Green
  Valley.
- `RaceHUD` incorpora el menú de pausa (`Esc` / `PAUSA (ESC)`) y botones en
  resultados y pausa para reintentar la carrera, volver al selector de
  circuitos o regresar al menú principal.
