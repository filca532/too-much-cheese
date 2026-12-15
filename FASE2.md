# Economía de la granja

[Controles y pruebas](README.md) · [Informe de 30 minutos](tests/progression.json)

## Cómo ajustar una partida

En Godot 4.7.2 abre el recurso de la columna izquierda en el Inspector. Los importes se guardan en céntimos enteros y las masas en gramos. `base_cents × growth ^ nivel_actual` se redondea una vez al céntimo más cercano, con mitades hacia arriba. La lista opcional `prices` prevalece para los niveles que cubre. Su primer elemento paga el paso de 0 a 1. El resto sigue la curva con el índice original.

| Recurso en data/ | Precio inicial | Factor | Tope | Efecto por nivel | Visible / disponible tras vender |
| --- | ---: | ---: | ---: | --- | ---: |
| bag.tres | 1 € | tabla | 16 | Capacidad absoluta según tabla | 0 / 0 € |
| power.tres | 1,50 € | tabla | 8 | +40 puntos de potencia sobre la base | 0 / 0 € |
| speed.tres | 2 € | 1,80 | 6 | +12 puntos de frecuencia | 0 / 0 € |
| reach.tres | 1,80 € | 1,80 | 4 | +18 cm | 3 / 5 € |
| move.tres | 3,50 € | 1,85 | 4 | +8 puntos de velocidad al caminar y correr | 5 / 7 € |
| sale.tres | 5 € | 1,90 | 6 | +6 puntos sobre todas las tarifas | 8 / 10 € |
| knife.tres | 68 € | — | 1 | Cuchillo y corte manual | 12 / 55 € |
| grater.tres | 425 € | — | 1 | Rallador, requiere cuchillo | 60 / 350 € |

### De 100 g a una tonelada

La capacidad inicial se configura en Inventory. En [bag.tres](data/bag.tres), cada posición de `capacity_targets_g` corresponde al precio de la misma posición en `prices`. Mantén las capacidades crecientes y ambas longitudes iguales a `maximum`. Se aplica el objetivo absoluto antes de sumar posibles bonificaciones externas. [power.tres](data/power.tres) también fija sus ocho precios a mano. La interfaz cambia de unidad a 1.000 g y 1.000.000 g sin redondear las existencias.

| Nivel | Capacidad | Coste | Nivel | Capacidad | Coste |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 150 g | 1 € | 9 | 10 kg | 400 € |
| 2 | 250 g | 1,75 € | 10 | 20 kg | 900 € |
| 3 | 400 g | 3 € | 11 | 40 kg | 1.500 € |
| 4 | 600 g | 5 € | 12 | 80 kg | 2.400 € |
| 5 | 1 kg | 12 € | 13 | 150 kg | 3.500 € |
| 6 | 1,5 kg | 28 € | 14 | 300 kg | 4.800 € |
| 7 | 2,5 kg | 60 € | 15 | 500 kg | 6.200 € |
| 8 | 5 kg | 150 € | 16 | 1 t | 8.000 € |

La mochila completa cuesta 27.960,75 € acumulados. Los niveles superiores a 5 kg son provisionales. Las pruebas verifican aritmética, compra, llenado y venta de una tonelada con crédito de prueba. Su ritmo depende de las futuras fuentes de producción.

Los umbrales usan ventas acumuladas. Gastar dinero no oculta ofertas. Para añadir una mejora, crea un recurso Upgrade con un id único, título, descripción, categoría, icono opcional, visibilidad, precios, modificadores y dependencias por id y nivel. Regístralo en `Progression.CATALOG`. Para una estadística nueva añade su cálculo en `stats`, su aplicación y su formato en la tienda. Las ranuras actuales corresponden a tres herramientas concretas.

## De la extracción a la venta

- El jugador empieza con 0 €, 100 g, 4,8 m/s al caminar y 7,8 m/s al correr. El puesto está a 5,73 m del origen de la granja. Los valores base de capacidad y movimiento proceden de Inventory y Farmer.
- `Progression.stats` crea una copia de la herramienta y suma las contribuciones de niveles, pasivas, efectos temporales y robots por clave. Los últimos tres diccionarios están vacíos. Capacidad y alcance se suman en unidades físicas. Potencia y movimiento multiplican su base una sola vez por 1 + puntos / 100. El radio escala con la raíz cúbica del factor de potencia. El intervalo se divide por el factor de frecuencia y se redondea hacia arriba a un paso de física. Mínimo 0,2 s, máximo 4,2 m de alcance y +35 % de movilidad. El alcance comercial es de 1,8 m.
- [Manos](tools/hands.tres) extrae hasta 10 g cada 0,5 s a 1,5 m. Diez golpes completos llenan la mochila. La primera venta de 100 g paga exactamente 1 €. El [cuchillo](tools/knife.tres) extrae hasta 24 g cada 0,45 s a 1,9 m. Su corte estrecho se orienta con la cámara. Ambos entregan solo la masa retirada, siempre en bruto.
- Mantener R detiene el desplazamiento activo y la extracción. El cuchillo corta 200 g en 1,15 s. El [rallador](tools/grater.tres) ralla 200 g cortados en 1,65 s. Un último lote parcial tarda lo mismo. Soltar R o cambiar de herramienta cancela el lote pendiente sin consumir masa.
- `data/raw.tres`, `cut.tres` y `grated.tres` fijan 1.000, 2.000 y 5.500 céntimos/kg. Market suma gramos por tarifa, aplica la bonificación global una sola vez y redondea el total al céntimo.

### Precisión del corte y existencia finita

En [farm.tscn](farm/farm.tscn) cada muestra sólida representa 1 g y el espaciado es de 4 cm en ambos bloques. Con los 30 g anteriores un golpe podía dejar intacto el signo de la muestra. Ahora desaparecen diez muestras con un golpe completo desde el primer contacto. El radio de búsqueda de las manos baja de 14 a 8,5 cm y el del cuchillo es de 10 cm. En aristas o huecos puede salir menos. La báscula usa masa entera. En la prueba plana de [superficie](tests/surface.gd) la malla cerrada pierde un volumen equivalente a 9,78 muestras por la interpolación de Surface Nets. La escala espacial es estilizada.

Hay 463,330 kg en el bloque central y 3,413 kg en el pequeño. El campo central de 88 × 60 × 92 celdas utiliza unos 4 MiB entre masa y campo con margen, aparte de mallas y copias. Solo se reconstruyen las regiones afectadas. `stock_count` incluye el bloque visible. Con ocho grandes y uno pequeño la oferta total es 3.710,053 kg. El juego prepara el siguiente grande al agotar el anterior, reutiliza las regiones y espera a que el jugador se aparte antes de activar la colisión. No se repone una reserva agotada. En el JSON, `on_field_g` mide los dos bloques iniciales e `initial_g` incluye la reserva.

## Simulación reproducible

Desde la raíz, ejecuta `godot --headless --import` y después `godot --headless --script tests/simulator.gd`. El panel F3 también permite lanzar el simulador en el proyecto local. [El JSON](tests/progression.json) se sobrescribe en cada ejecución. El simulador instancia la escena sin arrancar la partida y genera los dos volúmenes con los perfiles reales. Usa las mismas estadísticas, costes, compras, dependencias, lotes y cotizaciones que el juego.

Cada perfil cuenta una ida a venta por mochila, un regreso desde la segunda, tiempo de apuntado, extracción, venta y visita al taller si compra. El procesamiento se hace antes de caminar. El modelo compara ciclos completos en euros/minuto, incluidos los cambios de herramienta. Solo permite una compra por visita. Los tiempos de observación y los recorridos son hipótesis del simulador y nunca se imponen al jugador.

| Hipótesis | Casual | Equilibrado | Optimizador |
| --- | ---: | ---: | ---: |
| Orientación inicial, s | 40 | 28 | 5 |
| Distancia por tramo respecto al origen | ×1,35 | ×1,08 | ×0,82 corriendo |
| Tiempo de extracción ideal multiplicado por | 1,55 | 1,25 | 1,05 |
| Apuntado base, s, ajustado por alcance | 3,5 | 2 | 0,8 |
| Venta / tienda, s | 2,4 / 11 | 1,4 / 7 | 0,65 / 2 |

El casual busca variedad y ofertas baratas, da prioridad a ahorrar para utensilios y procesa alrededor del 65 % y 50 % de la carga en lotes enteros. El equilibrado ordena por incremento de céntimos/s más 0,45, dividido por coste, para favorecer también inversiones pequeñas. El optimizador usa retorno marginal y descarta inversiones que no prevé amortizar antes del minuto 30. Ambos comparan vender en bruto, cortar o rallar la carga completa. Son heurísticas locales.

| Perfil | Primera compra | Cuchillo | Rallador | Ventas | Inversión | Saldo | Media €/min |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Casual | 1 min 06 s | 13 min 55 s | 25 min 38 s | 1.245,64 € | 1.153,13 € | 92,51 € | 41,52 |
| Equilibrado | 46 s | 9 min 03 s | 17 min 30 s | 2.965,48 € | 1.258,49 € | 1.706,99 € | 98,85 |
| Optimizador | 14 s | 5 min 26 s | No compra | 5.602,94 € | 1.025,47 € | 4.577,47 € | 186,76 |

| Perfil | Viajes | Extraído kg | Cortado kg | Rallado kg | Caminar ida y vuelta | Mayor intervalo sin oferta asequible | Mochila final |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Casual | 62 | 54,7 | 28,4 | 5,6 | 9,5 % | 55,3 s | 2,5 kg |
| Equilibrado | 46 | 75,75 | 63,5 | 34,6 | 6,3 % | 38,9 s | 5 kg |
| Optimizador | 119 | 415,928 | 8,6 | 0 | 6,9 % | 16,9 s | 5 kg |

El rallado está incluido en la masa que pasó por corte. El JSON registra ventas por minuto y acumuladas, saldo e inversión en céntimos, segundos por actividad, compras y periodos sin opciones asequibles. `tools_s` recoge la compra que habilita el uso. `euros_min_after` estima el rendimiento estable de cada salida tras comprar. `payback_s` divide el coste por el aumento de ingresos por segundo manteniendo lo demás constante. Un valor nulo indica que no mejora ese ciclo. Es una estimación marginal que no incluye la pausa de compra ni cambios posteriores.

## Decisiones de balance y riesgos

1. La primera versión de esta escala daba el cuchillo por 55 € y el rallador por 225 €. El equilibrado compraba el segundo a los 13 min 44 s. Al elevar los costes y probar 2,4 s por lote de rallado de 200 g, ambos perfiles de mayor rendimiento lo descartaron. El ajuste final combina 425 €, 1,65 s y 55 €/kg. También se redujo la bonificación de venta a seis puntos por nivel y se encarecieron los últimos niveles de potencia.
2. Con la segunda ampliación a 2 €, la tercera a 4 € y la cuarta a 8 €, el casual hacía 74 viajes. A 1,75 €, 3 € y 5 € y con la quinta a 12 €, la versión final da 62. El equilibrado pasa a 250 g en 1 min 41 s, 600 g en 3 min 44 s, 1 kg en 5 min 52 s y 5 kg en 21 min 34 s. La mochila de 150 g se amortiza en unos 63 s.
3. En el equilibrado, el cuchillo eleva la mejor ruta de 24,19 a 66,60 €/min. Al adquirir el rallador se comparan 106,22 €/min en bruto, 114,60 cortando y 186,30 rallando. Los ahorros de unos tres minutos por herramienta son voluntarios. El procesado ocupa el 36,9 % de la sesión. Al final los viajes con procesamiento completo superan los 100 s. Hay que probar si mantener R durante tanto tiempo cansa.
4. El optimizador prefiere bruto tras las primeras tandas cortadas y alcanza 253,20 €/min frente a 181,88 cortando en su última configuración. Agota las inversiones que considera amortizables hacia el minuto 12. Es la principal señal para introducir nuevas mecánicas antes de alargar la curva. El casual tarda más en comprar las herramientas y dedica 6 min 36 s al taller según las pausas supuestas.
5. Se comprobó que los tres perfiles caben en la primera pareja de bloques. La reserva permite probar capacidades futuras sin cargar todos los volúmenes a la vez. No se ha simulado una campaña completa. Para equilibrar las toneladas habrá que medir la automatización y la producción de las nuevas zonas.

El simulador no mueve un cuerpo físico ni busca superficies. No mide carga gráfica, islas suspendidas, aprendizaje real, diversión ni tiempos de animación percibidos. Las pruebas automáticas cubren interacciones y geometría, sin sustituir sesiones humanas de 20 a 30 minutos. Faltan persistencia entre sesiones y validación de la curva de cinco horas. No se han añadido zonas, robots ni automatización.

## Archivos de esta fase

| Tipo | Rutas |
| --- | --- |
| Nuevos recursos | data/upgrade.gd, data/{power,speed,bag,reach,move,sale,knife,grater,cut,grated}.tres, tools/{knife,grater}.tres |
| Nueva lógica e interfaz | systems/progression.gd, ui/shop.gd, ui/debug.gd |
| Nuevas pruebas y documentación | tests/phase2.gd, tests/simulator.gd, tests/progression.json, FASE2.md |
| Modificados en juego | project.godot, farm/{farm.gd,farm.tscn,stall.gd,landscape.gd}, data/raw.tres, player/player.gd, interaction/probe.gd, cheese/{block,volume}.gd, systems/{inventory,market,wallet}.gd, tools/{hands.gd,hands.tres,tool.gd}, ui/hud.gd |
| Modificados en verificación | tests/{economy,collision,loop,surface}.gd, README.md |

Godot añade los .uid de los scripts nuevos. El panel de desarrollo solo se instancia con OS.is_debug_build(). F3 permite modificar recursos, niveles y herramientas, consultar estadísticas y ventas de los últimos 60 s y reiniciar la economía sin reponer el terreno. El crédito de pruebas también avanza los umbrales de ventas. Para restaurar los bloques, reinicia la escena.
