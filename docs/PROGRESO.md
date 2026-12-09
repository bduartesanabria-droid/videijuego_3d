# Progreso del proyecto

## Etapa 1 — Preparación

- [x] Inspeccionar el directorio y los archivos existentes.
- [x] Localizar y comprobar la versión del motor: Godot 4.7.2 portátil.
- [x] Crear la configuración inicial para Godot 4 y el renderer Compatibility.
- [x] Configurar ventana horizontal de 1280 × 720.
- [x] Crear estructura base de carpetas.
- [x] Declarar las acciones de entrada previstas.
- [x] Crear escena principal 3D de prueba.
- [x] Crear documentación inicial.
- [x] Importar el proyecto y ejecutar la escena en modo headless con Godot 4.7.2.
- [ ] Comprobar visualmente la ventana y la escena en el editor: pendiente de
  verificación interactiva.

**Estado:** Etapa 1 completada y validada en Godot 4.7.2 en modo headless. La
comprobación visual interactiva sigue pendiente.

## Etapa 2 — Vehículo

- [x] Crear coche provisional Low Poly con cuatro ruedas independientes.
- [x] Implementar controlador propio basado en `CharacterBody3D`.
- [x] Añadir aceleración, frenado, reversa, límite de velocidad y giro progresivo.
- [x] Añadir freno de mano, derrape lateral y recuperación de estabilidad.
- [x] Implementar colisiones, amortiguación de impactos y recolocación con R.
- [x] Crear pista de pruebas amplia con límites y obstáculos físicos.
- [x] Añadir smoke test automatizado de los controles y la física.
- [x] Inspeccionar visualmente el modelo en la ventana gráfica.
- [ ] Confirmar conducción con teclado físico en una ventana enfocada.

**Estado:** implementación funcional verificada con pruebas automatizadas de
física en Godot 4.7.2; el teclado físico todavía requiere confirmación manual.

## Etapa 3 — Sistema de cámaras

- [x] Añadir cámara de tercera persona detrás y elevada respecto al vehículo.
- [x] Añadir cámara de primera persona colocada en el puesto de conducción.
- [x] Cambiar la cámara activa con C durante la conducción.
- [x] Suavizar posición y orientación de ambas cámaras.
- [x] Recortar la cámara trasera con raycast ante obstáculos físicos.
- [x] Probar seguimiento durante aceleración, frenado y giro.
- [x] Verificar cambios entre cámaras y ajuste frente a una barrera con smoke
  test automatizado.
- [x] Verificar visualmente ambas vistas con capturas de la ventana gráfica.

**Estado:** cámaras y pruebas automatizadas completadas en Godot 4.7.2. La
inspección de ambas vistas se realizó; la prueba con teclado físico sigue
pendiente.

## Corrección de las etapas 2 y 3

- [x] Verificar todos los códigos físicos del Input Map con `event_is_action`.
- [x] Cambiar el smoke test para inyectar eventos físicos, no solo acciones
  sintéticas.
- [x] Añadir captura de tecla, indicador de cámara y velocidad al HUD; solicitar
  foco a la ventana al iniciar.
- [x] Mejorar carrocería, ventanas, ruedas, luces, materiales y alerón con mallas
  Low Poly locales.
- [x] Ampliar la pista de prueba con césped, tramos de giro, bordillos,
  señalización, árboles, iluminación y cielo.
- [x] Abrir una ventana gráfica Godot 4.7.2 y comprobar visualmente ambas vistas.
- [x] Enviar eventos de teclado a la ventana del juego: W cambió la velocidad
  mostrada y C cambió la cámara.
- [ ] Probar con teclado físico en una ventana enfocada por el usuario.

**Diagnóstico:** no se reprodujo un fallo del Input Map ni del controlador. Se
confirmó que los eventos físicos corresponden a sus acciones y que la ventana
procesa mensajes de teclado dirigidos a ella. El entorno de esta sesión rechazó
la activación de la ventana como ventana de primer plano; por eso la prueba con
teclado físico real sigue pendiente y se añadió una indicación para hacer clic
en el juego si las teclas no responden.

## Etapa 4 — Inteligencia artificial de rivales

- [x] Crear ruta cerrada con waypoints Low Poly visibles.
- [x] Crear agente reutilizable con avance por waypoint, steering y control de
  velocidad según curvas.
- [x] Añadir evasión de obstáculos etiquetados y recuperación ante falta de
  progreso, incluyendo marcha atrás y recolocación.
- [x] Crear cinco perfiles configurables: equilibrado, agresivo, conservador,
  rápido en rectas y cuidadoso en curvas.
- [x] Integrar cinco rivales con colores y posiciones iniciales diferenciadas,
  sin reemplazar el vehículo jugador.
- [x] Comprobar navegación, curvas, evasión, recuperación, colisiones y
  aislamiento de W/R del jugador con pruebas automatizadas.
- [x] Comprobar visualmente la formación de salida y la pista con los cinco
  rivales.

**Estado:** Etapa 4 implementada y probada en Godot 4.7.2; la Etapa 5 se completó
posteriormente.

## Etapa 5 — Sistema de carreras

- [x] Crear visual y área de salida/meta a partir del primer waypoint.
- [x] Bloquear los seis coches durante cuenta regresiva y liberarlos en verde.
- [x] Implementar vueltas, cronómetros de carrera/vuelta y mejor vuelta.
- [x] Crear checkpoints ordenados, direccionales y con validación de distancia.
- [x] Calcular posiciones por vueltas, checkpoint validado y progreso sobre el
  segmento actual del circuito.
- [x] Detectar final individual y finalizar cuando los seis participantes acaban.
- [x] Añadir HUD de carrera, cuenta regresiva, resultados y botón de reinicio.
- [x] Probar inicio, checkpoints, vueltas, clasificación, resultados y reinicio.
- [x] Ejecutar a los cinco rivales durante tres vueltas completas y verificar
  que cruzan los checkpoints en orden.
- [x] Comprobar visualmente la parrilla, cuenta regresiva y carrera en ventana.
- [ ] Probar con teclado físico en una ventana enfocada por el usuario.

**Estado:** Etapa 5 implementada y probada en Godot 4.7.2. El teclado físico real
sigue pendiente de comprobación manual por la limitación de foco del entorno.

## Etapa 6 — Monedas coleccionables y recompensas

- [x] Crear moneda Low Poly con materiales dorados, giro y flotación.
- [x] Distribuir 20 monedas en grupos sobre rectas y curvas del circuito.
- [x] Configurar pista, posiciones, valor e IDs estables mediante `CoinLayout`.
- [x] Recoger por contacto únicamente con el vehículo jugador; la IA no recoge.
- [x] Desactivar la moneda al primer contacto y animar su desaparición.
- [x] Mostrar en el HUD el contador de recogidas de la carrera.
- [x] Registrar recogidas, bono de meta y saldo persistente en conceptos separados.
- [x] Guardar saldo e IDs pagados en `user://racing_3d_wallet.cfg`.
- [x] Evitar pagos duplicados al reiniciar/repetir carreras con IDs persistentes.
- [x] Probar recogida, HUD, desaparición, duplicados, persistencia, resultados,
  reinicio y aislamiento de los cinco rivales.
- [x] Repetir regresiones de carrera, IA, vehículo y cámaras.
- [x] Documentar arquitectura, configuración de pistas y pruebas.

**Estado:** Etapa 6 implementada y probada en Godot 4.7.2/Compatibility. No se
implementaron garaje, compras ni selección de niveles.

## Etapa 7 — Audio y mejora de conducción

- [x] Crear buses independientes `Master`, `Music` y `SFX`.
- [x] Añadir sliders de música/efectos, silencio global y atajo M; guardar ajustes.
- [x] Crear WAV originales para motor, freno, derrape, monedas, cuenta regresiva,
  salida, final y victoria, más música de carrera.
- [x] Variar tono/volumen del motor con velocidad y aceleración sin instancias
  superpuestas.
- [x] Integrar efectos 2D/3D y música en carrera; omitir recursos opcionales
  ausentes sin errores de ejecución.
- [x] Ajustar giro con wheelbase, ángulo efectivo reducido a velocidad alta y
  límite de guiñada.
- [x] Exponer sensibilidad, respuesta, agarre lateral, fuerza de derrape y
  recuperación de agarre.
- [x] Probar buses, reproducciones, volumen/silencio, giros, derrape y regresiones.
- [x] Inspeccionar visualmente el HUD de audio. La audición por altavoces/
  auriculares reales queda pendiente de confirmación manual.

**Estado:** Etapa 7 implementada en Godot 4.7.2/Compatibility. No existe una
escena de menú, así que no se añadió música de menú. No se inició la etapa de
nuevos circuitos, garaje ni selección de niveles.

## Etapa 8 — Green Valley

- [x] Diseñar un circuito cerrado original de bosque Low Poly con recta
  principal, chicanas, curvas amplias, sectores rápidos y aproximación a meta.
- [x] Generar calzada, arcenes, bordillos, líneas, barreras con colisión,
  árboles, montañas y césped desde una ruta de 33 waypoints.
- [x] Añadir boxes, señalización de pista y línea visible de salida/meta.
- [x] Integrar al jugador, cinco rivales IA, cuenta regresiva, vueltas,
  checkpoints físicos, cronómetro, clasificación, resultados y reinicio.
- [x] Añadir 30 orbes dorados Low Poly flotantes con valores configurables de
  1–3 monedas, distribuidos por sectores.
- [x] Hacer que solo el jugador recoja; los rivales IA no recogen.
- [x] Ocultar el orbe al instante, con ráfaga breve, sonido existente y HUD
  actualizado en el mismo contacto.
- [x] Integrar orbes con `CoinBank`/`CoinLayout`, sin un segundo sistema de
  saldo; total nuevo de 58 monedas más bono de meta de 15.
- [x] Restaurar visualmente los orbes al reiniciar sin duplicar IDs pagados ni
  el bono de meta.
- [x] Mantener separados orbes recogidos, valor nuevo, bono y saldo persistente.
- [x] Probar carga, carrera, checkpoints, vueltas, orbes, persistencia,
  anti-duplicado, reinicio y conducción de los cinco rivales durante tres
  vueltas completas sin atascos.
- [x] Repetir regresiones de vehículo, IA, carrera, monedas, audio y conducción.
- [x] Revisar visualmente la escena mediante capturas gráficas de parrilla,
  vista general, boxes, chicanas, bosque, bucle oeste, cámaras y resultados.
- [x] Actualizar README y documentación técnica.
- [ ] Confirmar con teclado físico y audio real en una sesión manual enfocada.

**Estado:** Etapa 8 implementada y validada en Godot 4.7.2/Compatibility.

## Etapa 9 — Menú principal interactivo, selección de mapas y renovación visual

- [x] Crear escena independiente de menú principal (`scenes/menus/main_menu.tscn`)
  como escena de inicio en `project.godot`, adaptable a 1280 × 720.
- [x] Construir fondo 3D `ShowroomBackdrop` con el coche deportivo Low Poly,
  iluminación dinámica, líneas de velocidad y cámara orbital suave.
- [x] Implementar los 6 apartados del menú (`JUGAR`, `SELECCIONAR CIRCUITO`,
  `GARAJE`, `PERFIL / ESTADÍSTICAS`, `OPCIONES`, `SALIR`) con botones animados y
  transiciones suaves mediante `GameFlow`.
- [x] Crear catálogo modular de circuitos (`TrackDefinition`, `TrackCatalog`,
  `.tres`) con `Green Valley` disponible y `Neon City` / `Mountain Rush` como
  próximamente sin botones falsos de lanzamiento.
- [x] Implementar vista previa grande de circuitos con `TrackPreviewArt`
  (silueta real de Green Valley y arte procedural Low Poly para los futuros).
- [x] Implementar primera versión visual de Garaje (`VehicleCatalog`, `APEX GT-01`,
  barras de rendimiento, saldo persistente y estructura para futuros desbloqueos).
- [x] Implementar Perfil / Estadísticas (`PlayerProfile` + `CoinBank` +
  `TrackCatalog`) con estados vacíos reales cuando aún no hay carreras.
- [x] Implementar Opciones reutilizando `AudioSettings` (volumen general `Master`,
  música, efectos, silencio y consulta de controles).
- [x] Añadir música original de menú (`menu_music.wav`) y sonido UI (`ui_select.wav`)
  sin duplicar reproductores al cambiar de pantalla.
- [x] Ampliar `RaceHUD` con pausa (`Esc`) y retorno desde resultados/pausa hacia
  menú principal, selector de circuitos o reinicio de carrera.
- [x] Renovar la estética coherente (azul oscuro, naranja/amarillo, blanco, gris
  y colores por circuito) en menús, selector, HUD y panel de audio.
- [x] Validar con `main_menu_smoke_test.tscn`, capturas visuales en ventana y
  regresiones completas de todas las etapas anteriores.
- [ ] Confirmar interacción física con ratón/teclado y escucha real de audio de menú
  y pista en sesión manual enfocada.

**Estado:** Etapa 9 implementada y validada en Godot 4.7.2/Compatibility. Green
Valley sigue siendo el único circuito jugable; Neon City, Mountain Rush y la
tienda del garaje quedan preparados visualmente y en arquitectura para próximas
etapas.
