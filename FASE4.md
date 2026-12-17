# Too Much Cheese · Extracción y balance

Esta página conserva las mediciones de la fase 4. El inicio vigente figura en [README](README.md).

## Probar la granja

Abre project.godot en Godot 4.7.2 con Forward+ y pulsa F5. Para ver la curva nueva sin tocar valle.sav usa una instancia de depuración desde la raíz con este comando.

```powershell
godot --path . --script tests/preview.gd
```

1. Acércate al Brie, pulsa una vez y repite el clic mientras barres el borde. Mantener el clic requiere completar el Cheddar del Henil. Compara los dedos al cerrar, la respuesta de la superficie y el sonido de llegada. El primer golpe mueve 1 g. El HUD agrupa golpes separados por menos de 0,82 s.
2. Vende con E en el puesto rojo. Tras dos mochilas elige fuerza o capacidad en el verde. Comprueba el cambio de valor, el nodo y los enlaces. Con menos del 5 % del bloque sigue la guía y mantén F. La primera pasiva amplía esta recogida de 2,8 a 3,4 m.
3. En el puesto violeta compra el cuchillo. Queda equipado. Compara 1 y 2 sobre una misma cara. El filo usa el patrón orientado existente. Mantén R para cortar lo almacenado. Con 3 y R ralla lo cortado. Soltar cancela el lote incompleto. La veta dorada de Henil es visual y solo aparece al cruzar el 63 % extraído. Su estado se deduce de la masa restante.
4. En J → Ajustes se pueden anular por separado el balanceo y la sacudida, reducir movimiento de herramientas, partículas, efectos y ambiente, variar sensibilidad y desactivar la repetición del clic. Se guardan al salir en user://sensaciones.cfg. Las pruebas por script parten de valores normales.
5. F3 en depuración permite sumar fuerza, gramos y frecuencia, variar precios de compra e intensidad, escuchar variedades con el utensilio equipado, alternar migas y sacudida, inspeccionar estadísticas, desbloquear herramientas y ejecutar el simulador. Los ajustes temporales se pierden al reiniciar. Las compras, el dinero y el terreno sí se guardan en la partida normal. Si la carga excede la capacidad permanente se rechaza el guardado. Usa la vista de prueba para experimentar. I muestra diagnóstico de entrada.

## Resultados de Godot

Cada par indica antes → ahora en minutos y segundos. La última columna cuenta ventas hasta liquidar la granja.

| Perfil | Primera compra | Brie | Cuchillo | Rallador | 100 % | Viajes |
|---|---|---|---|---|---|---|
| Casual | 1:24 → 1:24 | 3:12 → 2:33 | 16:48 → 19:28 | 24:23 → 38:38 | 39:34 → 45:27 | 48 → 53 |
| Equilibrado | 1:01 → 0:59 | 2:16 → 1:55 | 11:12 → 12:56 | 17:48 → 25:42 | 31:27 → 36:24 | 53 → 61 |
| Optimizador | 0:27 → 0:24 | 1:14 → 1:02 | 6:20 → 7:28 | 10:49 → 18:57 | 23:29 → 27:17 | 60 → 69 |
| Ineficiente | 1:01 → 0:59 | 2:29 → 1:59 | 15:04 → 17:35 | 20:51 → 31:06 | 32:47 → 37:31 | 62 → 73 |

El perfil equilibrado completaba Cheddar en 9:40. Ahora tarda 14:56. A los diez minutos pasa de 11.377 a 9.181 g y de 19 a 15 g efectivos por acción. Ninguno supera dos bloques a esa hora. El optimizador corre, prioriza fuerza, compra antes el filo y busca el bloque abierto más grande. Llega a 54 g efectivos con cuchillo a los diez minutos. El ensayo original de 40 g no se reprodujo exactamente. El perfil ineficiente penaliza mochila, fuerza y herramientas al decidir compras.

Los cuatro perfiles agotan las existencias sin saldo negativo. El caso adicional sin compras termina en 4 h 23 min. Sigue siendo posible progresar sin suerte. El corte y el rallado son rentables con cargas grandes. El perfil equilibrado corta 105.625 g y ralla 50.638 g. Camina 212 s entre bloques y venta frente a 190 s antes. La espera máxima entre compras pasa de 3:29 a 6:12 al ahorrar para el rallador. Durante ese tramo se completa Ladera y se abre el taller. Es un riesgo para el ritmo, en especial para casuales. La proyección de cinco horas con pedidos alcanza 82 habilidades en el perfil equilibrado. No se ha ajustado la duración total de la campaña.

### Qué cambió y dónde ajustar

- En tools/hands.tres se sustituyó el inicio de 1 g con nueve aumentos en 98 g por 10 g cada 0,5 s desde el principio. Se conserva el contador antiguo. La rama de fuerza suma 10, 20, 30, 40 y 50 puntos sobre 10 g. La serie da 11, 13, 16, 20 y 25 g. Las habilidades posteriores siguen sumando. El conjunto inicial completo pasa de 53 a 39 g manuales.
- tools/knife.tres pasa de 24 a 40 g cada 0,45 s. Cada 100 puntos de fuerza suman 12 g frente a 24 anteriores. Con las primeras tres mejoras son 47 g antes de dureza. La fórmula divide por uno más el exceso de dureza ponderado por resistance_factor. No se encontró una cadena exponencial dentro de una categoría. Sí se combinaban una base creciente, compras de 0,50 €, práctica, pasiva y velocidad. La venta y las primas siguen siendo aditivas. Los recursos de data definen base_cents y modifiers. El filo cuesta 68 € y el rallador 1.100 € antes del cupón. Se redujo el precio de Comerciante experto para que pueda preceder al rallador.
- data/world.gd contiene KINDS, BLOCKS, GIFTS y DISCOVERIES. La masa sólida queda en 625, 4.446, 15.576, 25.911 y 73.588 g. Solo se duplicó la densidad de Gouda y Cheddar. Así se conservan distancias, siluetas y cavidades de Emmental. La granja pasa de 110.135 a 120.146 g. Los guardados v1 se leen como v2 con legacy y conservan la densidad anterior de 1 g por muestra en toda esa partida. Los precios, estadísticas y efectos sí se actualizan.
- tools/tool.gd reúne patrón, radio, alcance, potencia, cadencia, respuesta a dureza, animación, sonido, virutas, dispersión y lotes. Se reutilizan seis emisores CPU, tres porciones y ocho voces espaciales. La cantidad acreditada procede exclusivamente del volumen. systems/foley.gd sintetiza tres variantes por material y gesto con ruido filtrado y tonos, además de señales y viento. Faltan grabaciones definitivas, mezcla con auriculares y revisión del agarre y del filo en distintas relaciones de aspecto.
- La búsqueda de islas se limita al sistema existente de restos. Recorrer todo el volumen en cada golpe haría depender el coste de la pieza completa. Para un desprendimiento futuro, examinar solo regiones sucias y vecinas, descartar componentes que toquen el borde de búsqueda y retirar exclusivamente celdas que quepan completas en el presupuesto y en la mochila. Revalidar la ocupación antes de aplicar el cambio en el hilo principal y guardar el mismo campo. Hoy las islas pueden quedar flotando.
- El taller y el plano anuncian el poblado. Se conservan blueprint, workshop, Kind.ROBOTICS y Progression.robots por compatibilidad. El último es un origen de modificadores reservado para los ratones. Faltan reconstrucción, profesiones, modelos y animaciones. No se han añadido automatización ni herramientas industriales.

## Reproducción y límites

```powershell
godot --headless --script tests/simulator.gd -- --audit --farm-only
godot --headless --script tests/simulator.gd -- --farm-only
godot --headless --script tests/simulator.gd -- --compare-start
godot --headless --fixed-fps 60 --quit-after 10000 --script tests/harvest.gd
godot --windowed --resolution 1280x720 --fixed-fps 60 --quit-after 2000 --script tests/art.gd -- --measure
godot --headless --fixed-fps 60 --quit-after 10000 --script tests/phase3.gd -- --phase3-test
godot --headless --fixed-fps 60 --quit-after 10000 --script tests/phase3.gd -- --phase3-test --resume
```

Los JSON tests/before_* son la medición previa tras corregir la lectura de transform del puesto. tests/audit_* contiene la nueva. Ambas series usan los mismos perfiles y los minutos 1, 3, 5, 10, 15, 20, 30, 45 y 60. g_min es la media desde el punto anterior, power aplica la dureza del objetivo y queda a cero al agotar la granja. walk_s suma ida y vuelta a venta. Las visitas comerciales se imputan a shop. next_goal_s mide hasta la siguiente compra o hito registrado y queda nulo si ya no quedan. El simulador comparte catálogo, herramientas, mercado y territorio. Supone impactos completos, rutas directas y selección del proceso más rentable por segundo. No modela el tiempo real de localizar restos, errores de puntería ni diversión.

Se verificaron catálogo, economía, volumen, costuras, colisiones repetidas, túnel, reservas, recorrido, tiendas, 96 habilidades, pedidos, arte y extracción. Dos sesiones con phase3-test.sav probaron campos parciales, inventario mixto, copia dañada, partida nueva y conversión de un campo sintético v1. Tres recargas mantuvieron 23.216 bytes, escritura de 8,6 a 13,6 ms y lectura de 20,4 a 20,8 ms.

Con el equipo inicial maximizado, la extracción programática pasó de 1.029 golpes a 1.856. Mediana y p95 por llamada pasaron de 2,51 y 3,56 ms a 2,03 y 3,73 ms. No incluyen reconstrucción asíncrona. En una segunda prueba gráfica con Godot 4.7.2, Forward+, D3D12 y RTX 3050 Laptop a 1280 × 720, 16 golpes continuos retiraron 1.072 g. Tres ventanas de 120 fotogramas dieron medianas de 6,93 a 6,95 ms y p95 de 7,26 a 11,03 ms. Otra ejecución llegó a 18,45 ms de p95. Un corte aislado tardó 28,89 ms hasta publicar la malla. El paso fijo de 60 Hz es de simulación. Estas muestras locales no garantizan fluidez en equipos modestos.

Probar con jugadores nuevos y experimentados durante 40–50 minutos. Anotar cuándo descubren F, si distinguen el sonido de recogida del golpe, la primera elección de compra, cansancio con el rallado, viajes, tiempo sin decisión y ganas de volver a extraer. Comparar sesión con cámara a cero y normal. Validar en especial el intervalo entre Comerciante experto y el rallador antes de tocar precios de nuevo.

## Archivos de esta fase

- Nuevos elementos en FASE4.md, systems/foley.gd y su .uid, tests/preview.gd y las ocho series before_* y audit_*.
- Juego en cheese/{block.gd,rind.gdshader}, farm/{farm,grounds,stall}.gd, interaction/probe.gd, player/player.gd, systems/{progression,save,territory}.gd, tools/{crumbs,hands,tool}.gd y tools/{hands,knife,grater}.tres.
- Balance en data/world.gd y data/{bag,bag2,depth,expert,force,giant,grater,master,merchant,power,press,sale,speed}.tres.
- Interfaz en ui/{debug,hud,journal,shop,skill_map,skills}.gd.
- Guía y verificación en README.md, tests/{art,catalog,economy,loop,phase2,phase3,simulator,skills}.gd y tests/{campaign,farm_only,progression}.json.
