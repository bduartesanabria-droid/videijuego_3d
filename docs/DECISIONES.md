# Decisiones técnicas

- Se comprobó el proyecto con Godot 4.7.2 (copia portátil). Se mantiene el
  formato y las APIs básicas de Godot 4 para no añadir dependencias de versiones
  recientes sin necesidad.
- Se utiliza el renderer `gl_compatibility`, adecuado al requisito de
  Compatibility y a una base de hardware amplia.
- El primer coche usa `CharacterBody3D`, como requiere la especificación: ofrece
  movimiento controlado por script y colisiones deslizantes predecibles para un
  prototipo arcade, sin introducir una simulación de ruedas más compleja.
- El modelo provisional se construye con mallas primitivas integradas y nodos de
  rueda independientes; así se pueden dirigir y animar visualmente sin assets
  externos.
- La escena principal de Etapa 1 se conserva. La configuración de inicio apunta
  a la nueva pista de pruebas para facilitar la validación del coche.
- El rig de cámaras se coloca como nodo hermano del vehículo en la escena de
  pista. Así interpola sus propias transformaciones en espacio global y evita
  copiar bruscamente el giro/posición del coche.
- La tercera persona usa un raycast desde el punto de enfoque hasta la posición
  deseada y acerca la cámara al vehículo cuando encuentra una obstrucción. La
  primera persona usa un desplazamiento local del coche, delante y por encima
  del capó provisional.
- Se mantiene el Input Map con códigos físicos de Godot. Las pruebas ahora
  despachan `InputEventKey` en vez de llamar únicamente `Input.action_press`,
  para recorrer el mapeo de teclas. La ventana intenta tomar foco al iniciar y
  el HUD da una señal visible de las teclas que recibe; el foco del sistema
  operativo todavía depende de la ventana activa.
- Los rivales reutilizan el controlador de vehículo y reciben comandos externos
  de aceleración/freno/dirección. Cada agente desactiva su modo de teclado; no
  existe lectura global de input en sus decisiones de navegación.
- La ruta es una secuencia cerrada de `Marker3D` bajo `WaypointRoute`. Los
  perfiles `.tres` parametrizan velocidad, frenado, conducción en curvas,
  desplazamiento lateral, evasión y recuperación sin duplicar la lógica.
- Los checkpoints de carrera son `Area3D` orientados según el segmento de ruta.
  Solo se acepta el índice esperado, a distancia válida y con velocidad en la
  dirección de carrera. Así el HUD y el ranking no dependen de la distancia
  directa entre coches ni permiten saltar sectores.
- En carrera, los seis coches conservan colisión con la pista y el escenario,
  pero no entre participantes. Así la parrilla y las líneas de trazada de la IA
  no se bloquean por contacto entre `CharacterBody3D`; las áreas de checkpoint
  usan la capa de colisión específica de los coches de carrera.
- La distribución de monedas es un `CoinLayout` por pista; el ID de pista y los
  IDs individuales son persistentes y no dependen de la posición ni del orden de
  la lista. `CoinBank` registra saldo, monedas pagadas y bonos reclamados en un
  `ConfigFile` bajo `user://`; reiniciar conserva lo ya ganado y no vuelve a
  habilitar monedas pagadas.
- El bono de meta se reclama una sola vez por `race_reward_id`. Las recogidas del
  intento actual y el bono se muestran como conceptos separados en resultados;
  no se implementan gastos ni desbloqueos en esta etapa.
- Los efectos y la música son WAV originales sintetizados localmente con la
  biblioteca estándar de Python; no se usan clips externos ni se atribuye una
  licencia de terceros. La síntesis no forma parte del runtime: el juego solo
  carga los WAV y sigue escrito en GDScript. No hay escena de menú en el proyecto,
  por lo que solo se añade música de carrera; la música de menú queda para cuando
  exista ese flujo.
- `AudioSettings` asegura en runtime los buses Master/Music/SFX, permite sliders
  independientes para Music y SFX, y silencia Master de forma global. Los WAV
  opcionales se cargan dinámicamente y se omiten con aviso si faltan.
- El giro del coche aproxima el modelo de bicicleta con wheelbase y ángulo de
  rueda configurable. Se reduce ese ángulo con velocidad y se limita la tasa de
  guiñada; el freno de mano baja el agarre lateral y aplica fuerza de derrape,
  mientras que el agarre normal recupera estabilidad al soltarlo.
- El resultado aparece cuando los seis participantes terminan las vueltas
  configuradas. Si el jugador llega antes, queda detenido y se muestra su puesto
  mientras la IA finaliza; esto mantiene la misma distancia de carrera para todos.
- La carrera finaliza cuando todos los participantes completan las vueltas
  configuradas; si el jugador termina antes, se conserva su resultado mientras
  los rivales siguen corriendo.
- Green Valley se genera por código a partir de 33 waypoints: Catmull-Rom
  suaviza la ruta y el constructor crea calzada, arcenes, bordillos, líneas,
  barreras con colisión, bosque y montañas. Evita depender de herramientas de
  editor y mantiene el estilo Low Poly con recursos primitivos.
- La calzada mide 22 m de ancho para permitir adelantamientos entre seis
  vehículos; los rivales usan la misma `RivalDriver` y la misma validación de
  checkpoints que las pistas anteriores.
- Los coleccionables de Green Valley son orbes dorados Low Poly que flotan y
  giran, no monedas planas. Reutilizan `CoinPickup`/`CoinField`/`CoinBank` y el
  `CoinLayout` de la pista, con IDs sectoriales y valores 1–3.
- `CoinField` distingue `coin_touched` (contador, HUD y sonido inmediatos) de
  `coin_collected` (pago confirmado por `CoinBank`). Así el HUD responde al
  contacto aunque el orbe ya estuviera pagado en una ejecución anterior.
- `respawn_paid_coins = true` restaura visualmente todos los orbes al reiniciar,
  pero `CoinBank` conserva los IDs pagados y el bono de meta; no se crea un
  segundo sistema de monedas ni otro archivo de saldo.
- Los boxes, señales, línea de meta y barreras son decorativos o físicos, pero
  no alteran la decisión existente de no colisión entre vehículos participantes.
- No se instala software ni se descargan dependencias automáticamente.
- El catálogo de circuitos (`TrackCatalog` + `TrackDefinition`) y el de vehículos
  (`VehicleCatalog` + `VehicleDefinition`) usan recursos `.tres` independientes de
  las escenas; así los próximos circuitos (`Neon City`, `Mountain Rush`) y
  coches pueden añadirse sin modificar la lógica del selector ni del garaje.
- `GameFlow` es un autoload con una sola capa de transición y un único
  `MenuMusicPlayer` (`Music`) + `UISfxPlayer` (`SFX`), lo que evita duplicar
  reproductores al navegar entre pantallas o repetir carreras.
- `AudioSettings` incorpora `master_volume` sobre el bus `Master` manteniendo
  intacta la señal `settings_changed(music_volume, sfx_volume, muted)` y el
  archivo `user://racing_3d_audio.cfg` para no entrar en conflicto con el panel
  de audio en carrera.
- `PlayerProfile` guarda en `user://racing_3d_profile.cfg` únicamente datos
  reales obtenidos al cruzar la meta; mientras no existan registros, el perfil
  muestra estados vacíos explícitos (`0` / `Sin registro`) sin inventar cifras.
- Las vistas previas de circuitos (`TrackPreviewArt`) y los temas (`RacingUITheme`)
  se generan proceduralmente en código usando la silueta real de waypoints de
  Green Valley y paletas Low Poly originales para los mapas en desarrollo.
