# Pruebas

## Etapa 1

| Prueba | Resultado |
|---|---|
| Inspección inicial del directorio | Correcta; no había proyecto previo ni archivos de juego que preservar. |
| Búsqueda de `godot` / `godot4` en PATH | No encontrado. |
| Localización de copia portátil | Godot 4.7.2 encontrado en `Downloads`. |
| Importación del proyecto (`--headless --editor --path . --quit`) | Correcta; sin errores reportados. |
| Ejecución de escena (`--headless --path . --quit-after 2`) | Correcta; sin errores reportados. |
| Inspección visual interactiva | Pendiente; las pruebas se ejecutaron en modo headless. |

## Etapa 2

Ejecutado con Godot 4.7.2:
`--headless --fixed-fps 60 --path . --scene res://tests/vehicle_smoke_test.tscn`

| Prueba | Resultado |
|---|---|
| Importación de scripts y escenas | Correcta. |
| Aceleración y desplazamiento hacia delante | Pasó. |
| Límite de velocidad máxima | Pasó (34 m/s configurados). |
| Frenado y marcha atrás | Pasó. |
| Límite de velocidad en reversa | Pasó (11 m/s configurados). |
| Dirección progresiva | Pasó. |
| Orientación visual de las ruedas delanteras | Pasó; se comprobaron sus pivotes de dirección. |
| Freno de mano y velocidad lateral de derrape | Pasó. |
| Recuperación de estabilidad al soltar el freno de mano | Pasó. |
| Colisión con obstáculo de pista | Pasó. |
| Recolocación mediante la acción asignada a R | Pasó. |
| Inspección visual del coche | Comprobada en la ventana gráfica; teclado físico pendiente. |

## Etapa 3

Se volvió a ejecutar el mismo smoke test de escena con Godot 4.7.2 y
`--fixed-fps 60`. El test ahora incluye verificaciones de cámara.

| Prueba | Resultado |
|---|---|
| Tercera persona activa al iniciar | Pasó. |
| Cambio C a primera persona y vuelta a tercera | Pasó. |
| Cámara primera persona sigue al vehículo al frenar | Pasó. |
| Cámara tercera persona sigue durante aceleración y giro | Pasó. |
| Cámara tercera persona acorta distancia ante una barrera | Pasó. |
| Importación y ejecución headless de la escena de inicio | Pasó, sin errores reportados. |
| Inspección visual de encuadre, interior y suavidad | Comprobada mediante capturas de la ventana gráfica; el interior/tablero sigue siendo provisional. |

## Corrección visual e integración de teclado

| Prueba | Resultado |
|---|---|
| Carga de escenas mejoradas y HUD con Compatibility | Pasó en Godot 4.7.2, sin errores en el log. |
| Input Map: W/↑, S/↓, A/←, D/→, Espacio, C y R | Todos los códigos físicos coinciden con sus acciones. |
| Smoke test con `InputEventKey` y códigos físicos | Pasó: aceleración, frenado/reversa, giro a ambos lados, freno de mano, C, R y colisiones. |
| Ventana gráfica real: evento W dirigido al HWND | Pasó: el HUD recibió W y mostró cambio de velocidad (0 → 44 km/h). |
| Ventana gráfica real: evento C dirigido al HWND | Pasó: el HUD confirmó el cambio a primera persona. |
| Capturas de tercera y primera persona | Pasó visualmente; ambas muestran la carretera y el HUD. |
| Activar la ventana mediante el sistema operativo | No permitido por el entorno de ejecución (`SetForegroundWindow` rechazado). El teclado físico real requiere prueba manual con la ventana enfocada. |

El Input Map tenía `device=16`, valor predeterminado de `InputEventKey` en esta
versión y coincidente con eventos físicos construidos por Godot; no se identificó
como causa. La limitación reproducida aquí fue el foco del sistema operativo,
no la lectura de acciones dentro del controlador.

## Etapa 4 — IA de rivales

Ejecutado en Godot 4.7.2:
`--headless --fixed-fps 60 --quit-after 1200 --path . --scene res://tests/ai_smoke_test.tscn`

| Prueba | Resultado |
|---|---|
| Cinco rivales instanciados con posiciones separadas del jugador | Pasó. |
| Desplazamiento por waypoints y avance de índices | Pasó. |
| Cambios de orientación en la ruta curva | Pasó. |
| Perfiles y colores diferenciados | Pasó. |
| Detección de obstáculo delante y evasión | Pasó. |
| Recuperación al teletransportar un rival fuera de ruta | Pasó; se redujo la distancia a la ruta. |
| Detección de atasco, marcha atrás y escape de barrera | Pasó. |
| W/R del jugador no conducen ni recolocan un rival | Pasó con eventos físicos inyectados. |
| Smoke test del jugador y las cámaras después de integrar IA | Pasó por separado en `vehicle_smoke_test.tscn`. |
| Ventana gráfica del circuito con cinco rivales | Comprobada; los cinco colores y la formación son visibles. |
| Ventana gráfica: W dirigido al jugador mientras corren los rivales | Pasó; HUD mostró velocidad del jugador y los rivales siguieron su ruta. |
| Teclado físico del usuario | Sigue requiriendo prueba manual con la ventana enfocada. |

## Etapa 5 — Sistema de carreras

Ejecutado en Godot 4.7.2:
`--headless --fixed-fps 60 --quit-after 600 --path . --scene res://tests/race_smoke_test.tscn`

| Prueba | Resultado |
|---|---|
| Cuenta regresiva y bloqueo del acelerador antes de salida | Pasó. |
| Salida libera jugador y cinco IA | Pasó. |
| Checkpoint físico Area3D registra el paso esperado | Pasó. |
| Checkpoint fuera de orden y sector omitido se rechazan | Pasó; no avanzó vuelta. |
| Vuelta, tiempo y mejor tiempo | Pasó. |
| Clasificación de seis coches por progreso validado | Pasó; se comprobó que la distancia física no adelanta posiciones. |
| Los seis participantes completan las vueltas | Pasó en el test automatizado. |
| Cinco rivales completan tres vueltas cruzando checkpoints físicos `Area3D` en orden | Pasó en `race_ai_lap_test.tscn`; sin registrar checkpoints desde señales virtuales de waypoint. |
| Final de carrera y pantalla de resultados | Pasó. |
| Botón reinicia parrilla, vueltas, progreso y countdown | Pasó. |
| Smoke tests previos de conducción, cámara e IA | Pasaron al repetirlos tras la integración. |
| Inspección gráfica de parrilla, cuenta regresiva, HUD y resultados | Comprobada con capturas de la ventana gráfica. |
| Teclado físico real | Sigue pendiente de prueba manual con la ventana enfocada; W/C ya se verificaron enviando mensajes a la ventana. |

## Etapa 6 — Monedas y recompensas

Ejecutado en Godot 4.7.2:
`--headless --fixed-fps 60 --path . --scene res://tests/coin_system_smoke_test.tscn`

| Prueba | Resultado |
|---|---|
| Instanciación del layout de 20 monedas con IDs estables | Pasó. |
| Contacto del jugador recoge y acredita una moneda | Pasó con el `Area3D` físico. |
| Contador HUD se actualiza al recoger | Pasó (`MONEDAS: 001`). |
| El rival no recoge la moneda del jugador | Pasó al poner una IA en contacto con otra moneda disponible. |
| Prevención de una segunda recompensa por el mismo ID | Pasó; el saldo no aumentó. |
| Desaparición tras animación de recogida | Pasó. |
| Saldo e IDs pagados sobreviven a recarga del `ConfigFile` | Pasó en un archivo temporal aislado. |
| Resultados separan recogidas, bono de meta, ganancia y saldo | Pasó. |
| Reiniciar conserva el saldo y no reaparece una moneda pagada | Pasó. |
| Repetir la carrera no vuelve a pagar el bono de meta | Pasó. |
| Regresión de carrera, IA, vehículo y cámaras | Pasaron los smoke tests tras integrar monedas. |
| Inspección visual de monedas en pista, contador HUD y panel ampliado de resultados | Comprobada con capturas de la ventana gráfica. |

Las pruebas usan una ruta `user://` temporal, eliminada al finalizar, y no
modifican el monedero real del usuario. La comprobación manual con teclado físico
sigue pendiente; no se implementaron garaje, compras ni selección de pistas.

## Etapa 7 — Audio y conducción

Ejecutado en Godot 4.7.2:
`--headless --path . --scene res://tests/audio_system_smoke_test.tscn`
`--headless --fixed-fps 60 --path . --scene res://tests/handling_smoke_test.tscn`

| Prueba | Resultado |
|---|---|
| Buses `Master`, `Music` y `SFX` inicializados | Pasó. |
| Música y motor empiezan; motor usa una instancia en bucle | Pasó. |
| Motor cambia tono según velocidad/aceleración | Pasó. |
| Freno y derrape responden a sus controles; el derrape se detiene al soltar | Pasó. |
| Efectos de moneda, countdown, salida, final y victoria | Pasaron por `AudioStreamPlayer`/`AudioStreamPlayer3D`. |
| Sliders separados, botón de silencio y atajo M | Pasaron; el volumen de cada bus se comprueba por separado. |
| Stream opcional no disponible | Se omite con `WARNING`, sin error ni intento de reproducción. |
| Giros a baja/media velocidad, derrape y recuperación de agarre | Pasaron en `handling_smoke_test.tscn`. |
| Conducción, cinco rivales y sus tres vueltas físicas | Pasaron. |
| Monedas, carreras, cámaras y pruebas de vehículo | Pasaron en sus smoke tests de regresión. |
| Ventana gráfica y controles AUDIO | Comprobados visualmente; el sonido digital se reproduce y los players quedan activos. |
| Escucha mediante altavoces/auriculares reales | Pendiente de confirmación manual; las pruebas automatizadas no pueden demostrar la salida física del dispositivo. |

Los nueve WAV son originales, sintetizados por `tools/generate_original_audio.py`
con Python estándar; no se usan archivos vacíos ni clips de licencia externa.
No se añadió música de menú porque el proyecto aún no tiene una escena de menú.
Prueba manual pendiente: ejecutar F5 con altavoces/auriculares activos, abrir
`AUDIO (M)`, comprobar música y motor, variar ambos sliders, silenciar/desilenciar,
y escuchar freno, derrape, recogida, countdown y resultado de carrera. Las pruebas
headless verifican carga y estado de reproducción, no la escucha física.

## Etapa 8 — Green Valley

Ejecutado en Godot 4.7.2/Compatibility:

```powershell
godot --headless --fixed-fps 60 --path . --scene res://tests/green_valley_smoke_test.tscn
godot --headless --fixed-fps 60 --path . --scene res://tests/green_valley_ai_lap_test.tscn
godot --path . --scene res://tests/green_valley_visual_capture.tscn
```

| Prueba | Resultado |
|---|---|
| Carga de la escena completa con jugador, cinco rivales, pista, HUD, audio y orbes | Pasó sin errores de script ni de escena. |
| Ruta cerrada de 33 waypoints y malla de pista suavizada y continua | Pasó; la malla generada supera los 150 muestras. |
| Bosque Low Poly sin invadir la calzada | Pasó; más de 20 árboles generados con limpieza de pista. |
| Colisión de calzada y barreras | Pasó; ambos `StaticBody3D` existen con formas cóncavas. |
| Checkpoints físicos `Area3D` en orden para los 33 waypoints | Pasó. |
| 30 orbes dorados con IDs estables y valores 1–3 | Pasó; el layout suma 58 monedas. |
| Recogida inmediata del orbe por el jugador | Pasó; el orbe se oculta en el contacto y desaparece tras la ráfaga. |
| HUD actualizado en el mismo contacto | Pasó (`MONEDAS: 001`). |
| Acreditación del valor en el monedero persistente | Pasó; valor 3 del orbe de prueba. |
| Contacto duplicado del mismo orbe | Pasó; no añade saldo. |
| Rival IA sobre un orbe disponible | Pasó; no lo recoge ni modifica el contador. |
| Los orbes no recogidos permanecen en la carrera | Pasó; quedan 29 tras la primera recogida. |
| Resultados separan recogidas, valor, bono y total | Pasó (`001`, `003`, `012`, `015` en la prueba). |
| Saldo y bono de meta persisten al recargar el monedero | Pasó con archivo `user://` temporal. |
| Reinicio limpia contadores y restaura visualmente los 30 orbes | Pasó; el saldo ya cobrado no cambia. |
| Repetición: tocar un orbe ya pagado no duplica la recompensa | Pasó; valor nuevo 0 y saldo intacto. |
| Repetición: el bono de meta no se duplica | Pasó; bono nuevo 0. |
| Cinco rivales completan tres vueltas físicas sin atascarse | Pasó; 0 recuperaciones y checkpoints aceptados en orden. |
| Regresiones de vehículo, IA, carrera, monedas, audio y conducción | Pasaron sus smoke tests tras integrar Green Valley. |
| Capturas gráficas de parrilla, vista general, cenital, boxes, chicanas, bosque, bucle oeste, cámaras y resultados | Generadas en `user://green_valley_capture_*.png`; revisadas visualmente. |
| Composición del trazado en la captura cenital | Pasó; calzada cerrada, bordillos y línea central visibles, sin huecos apreciables. |
| Teclado físico y escucha real de audio | Pendiente de sesión manual con ventana enfocada y altavoces/auriculares. |

Las pruebas de orbes y recompensas usan un archivo de monedero temporal que se
elimina al terminar; no modifican el saldo real. La prueba de IA deja correr a
los cinco rivales con física real y falla si alguno necesita 15 recuperaciones o
no completa las tres vueltas.

## Etapa 9 — Menú principal, selector de circuitos y renovación visual

Ejecutado en Godot 4.7.2/Compatibility tras los últimos cambios:

```powershell
godot --headless --path . --quit-after 30
godot --headless --fixed-fps 60 --quit-after 1200 --path . --scene res://tests/main_menu_smoke_test.tscn
godot --path . --scene res://tests/menu_visual_capture.tscn
```

| Prueba | Resultado |
|---|---|
| Inicio del proyecto sin `--scene` abre `scenes/menus/main_menu.tscn` | Pasó sin errores de script ni escena. |
| Menú principal carga los 6 botones requeridos y un único `MenuMusicPlayer` | Pasó. |
| Apertura y cierre del selector de circuitos | Pasó. |
| Green Valley aparece disponible y habilita iniciar carrera | Pasó. |
| Neon City y Mountain Rush aparecen como próximamente y bloquean inicio | Pasó; `GameFlow.launch_track()` rechaza ambos con aviso seguro. |
| Inicio de Green Valley desde el selector y desde `JUGAR` | Pasó; carga `green_valley.tscn` con 30 orbes y 5 rivales IA. |
| Música de menú se detiene al entrar a carrera y no se duplican players | Pasó; música de carrera inicia correctamente. |
| Carrera completa, resultados, reinicio y registro real en `PlayerProfile` | Pasó en archivo temporal aislado; saldo final 18 conservado. |
| Pausa durante carrera y retorno a Selector de Circuitos y Menú Principal | Pasó; conserva saldo y mantiene un único `MenuMusicPlayer`. |
| Garaje muestra `APEX GT-01`, barras de atributos y saldo real | Pasó. |
| Perfil muestra estado vacío (`0`, `Sin registro`) antes de correr y datos reales tras completar carrera | Pasó. |
| Opciones de audio (`Master`, `Music`, `SFX` y silencio) | Pasó; sincronizado con `AudioSettings` y `AudioServer`. |
| Capturas visuales en ventana (`user://menu_capture_*.png`) | Revisadas visualmente las 8 capturas (Home, 3 circuitos, Garaje, Perfil, Opciones y Pausa en carrera) sin solapamientos ni recortes. |
| Regresiones completas (`vehicle`, `ai`, `race`, `race_ai_lap`, `coin_system`, `audio_system`, `handling`, `green_valley`, `green_valley_ai_lap`) | Todas pasaron tras los cambios finales. |
| Sesión manual con ratón/teclado físico y audio por altavoces/auriculares | Pendiente de confirmación manual por el usuario. |
