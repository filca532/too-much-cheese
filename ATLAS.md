# Atlas de habilidades de Too Much Cheese

En la tienda verde se abre el atlas. Las cuatro especialidades del personaje están abiertas desde el inicio. La tienda violeta vende el cuchillo por 68 € y el rallador por 780 € antes del cupón. El rallador requiere el cuchillo. El puesto rojo solo vende la carga. No se exige completar ninguna estrella para comprar herramientas.

Selecciona una estrella con el ratón o con las flechas y Enter. La rueda acerca el punto bajo el cursor, el arrastre desplaza y C centra. Q y E recorren estrellas abiertas. Esc vuelve al atlas y otra pulsación cierra. Dentro de la estrella, las flechas eligen nodo. Enter compra la selección asequible o busca la próxima mejora disponible. El botón de compra indica el coste.

El centro identifica la especialidad. La marca de verificación indica que el nodo está completo. Los puntos representan rangos y el doble borde interior señala progreso parcial. El signo + indica que se puede comprar. Un precio sin + ni candado indica saldo insuficiente. Los candados con icono muestran requisitos pendientes y los interrogantes ocultan habilidades futuras. Cada compra ilumina sus enlaces, muestra el beneficio y reproduce la señal de habilidad.

## Catálogo

Los 49 nodos contienen 117 compras independientes. Cada línea representa una posición. Las flechas entre nombres indican rangos sucesivos en esa misma posición. Las conexiones entre posiciones se leen de las dependencias de cada recurso. El panel permite revisar los rangos anteriores.

### Extracción manual

- Presa · Buen agarre → Presa de pinza → Agarre envolvente → Presión de palma → Manos de cantera → Pulso de montaña → Estrella de la feria
- Presa · Presión firme
- Alcance · Brazo largo → Brazo extendido → Borde lejano → Brazo de palanca → Fondo de rueda → Última cavidad
- Presa · Extracción experta
- Ritmo · Dedos veloces
- Ritmo · A buen compás
- Ritmo · Sin pausa → Oficial de la granja
- Superficie · Palma abierta
- Presa · Pulso de hierro
- Superficie · Fuerza colosal

### Transporte y capacidad

- Bolsas · Bolsa de tela → Bolsillos
- Bolsas · Bandolera → Bolsa doble
- Bolsas · Mochila → Mochila de viaje
- Bolsas · Alforjas
- Bolsas · Mochila reforzada → Cesta de mimbre → Alforjas de reparto → Cajón de feria → Cesta de reparto → Carga de montaña
- Restos · A ras de suelo
- Restos · Última miga
- Puestos · Entrega fácil → Mostrador cercano → Puesto de camino → Venta al paso → Ruta de reparto → Entrega a distancia
- Puestos · Sin rodeos

### Agilidad

- Marcha · Paso ligero
- Marcha · Buen ritmo
- Carrera · Cuesta abajo
- Carrera · Zancada larga
- En marcha · Manos libres
- En marcha · Paso de artesano → Paso corto → Paso seguro → Paso de feria → Marcha constante → Marcha libre

### Comercio

- Ventas · Trato justo
- Ventas · Clientela fiel → Venta directa → Clientela fija → Precio de feria → Red de tiendas → Sello de origen
- Cupón · Cupón del gremio
- Elaborados · Delicatessen → Cata local → Surtido de casa → Selección del jurado → Reserva artesana → Gran reserva
- Ventas · Día de feria
- Elaborados · Comerciante experto → Maestría comarcal
- Entrega · Hasta el borde → Cesta completa → Pedido vecinal → Caja de exposición → Envío comarcal → Pedido de la cumbre
- Entrega · Pedido del día

### Cuchillo

- Filo · Filo I
- Filo · Filo II → Cuña de corte → Hoja ancha → Corte en bloque → Sección profunda → Corte de cantera
- Filo · Corte amplio
- Pulso · Muñeca ágil
- Pulso · Corte limpio
- Corte · Filo ágil → Corte de mesa → Láminas iguales → Corte cruzado → Filo preciso → Corte magistral
- Corte · Manos hábiles → Tabla doble → Bandeja de servicio → Mesa de feria → Banco de trabajo → Obrador de altura
- Acero · Acero templado
- Acero · Maestro del filo → Leyenda del queso

### Rallador

- Cadencia · Virutas finas → Rallado fino → Rallado continuo → Virutas largas → Copos uniformes → Rallado experto
- Cadencia · Diente fino
- Carga · Boca ancha
- Carga · Tolva grande → Proveedor de la aldea
- En marcha · A dos manos
- En marcha · Rallado en ruta
- Carga · Lote magistral

## Arquitectura y compatibilidad

- `data/catalog.tres` registra las seis constelaciones, las mejoras sueltas y cinco lotes históricos de recursos. Los capítulos ya solo agrupan archivos. El orden de compra depende de los requisitos dentro de la constelación.
- `systems/progression.gd` concentra validación, visibilidad, disponibilidad, cobro y estadísticas. `stats(extra, slot)` sirve para jugar, previsualizar y simular. La interfaz nunca cobra directamente.
- El ámbito `hands` controla fuerza, radio, alcance y cadencia manuales. `knife` controla la lámina orientada, la resistencia, la extracción y los lotes de corte. Corte amplio cambia el semieje transversal del volumen y sus límites de búsqueda. Acero templado reduce la penalización por dureza. La fuerza del cuchillo suma sobre una escala de 12 g por 100 puntos y las manos sobre 10 g.
- El ámbito `grater` limita el tamaño de lote, la velocidad de rallado y el movimiento adicional con R al rallador. Sigue convirtiendo cortado en rallado sin extraer del bloque. El ámbito `global` controla capacidad, recogida final con F, alcance de puestos, marcha, carrera y movimiento al procesar. La capacidad sigue empezando en 100 g y llega a 20 kg antes de pasivas.
- `commerce` suma las primas de venta, elaborados y carga completa. Con todas las compras son 22, 23 y 19 puntos respectivamente. La pasiva de venta añade otros cinco. El cupón actual es del 5 % con límite del 10 %. Las primas se suman sobre el precio base, sin capitalización. Las pasivas de bloque, ajustes de depuración y el origen reservado `automation` permanecen separados de las compras. No hay automatización activa ni árboles del poblado.
- El guardado v2 ya escribe `levels`, `earned`, herramienta equipada y regalos del mundo. Los centros se deducen de ventas y propiedad de herramienta. El dominio es una compra especial identificada por `mastery` con sus propios efectos. Se reconstruye desde la misma entrada de `levels`. No hay segunda concesión al cargar. La conversión de campos v1 sigue en `systems/save.gd`.
- Se mantienen los 96 identificadores antiguos y sus compras, aunque falten requisitos nuevos. No se abonan devoluciones, se inventan compras ni se modifica el efectivo. Los efectos se recalculan con las nuevas especializaciones. Por ejemplo, `power` solo mejora las manos, `depth` pasa a Filo II, `artisan` y `master` al cuchillo y `rhythm` al rallador. Una mejora de herramienta adquirida antes de poseerla se conserva y se aprovecha al usarla. Los cinco antiguos finales de capítulo pasan a rangos avanzados de sus respectivas ramas. La cadena de bolsas conserva sus cantidades para admitir inventarios existentes.

## Añadir o recolocar una estrella

1. Duplica un recurso `data/star_*.tres` y añádelo a `constellations` en el catálogo. Dale identificadores únicos `id` y `center_id`, título, descripción, textura, color y posición. Usa una separación de 380 × 282 unidades como referencia en el atlas. Ajusta `hide_locked` para ocultar el conjunto hasta su desbloqueo.
2. En una especialidad general usa `scope` igual a `hands`, `global` o `commerce`. Puedes fijar `required_cents` sobre las ventas acumuladas. Para una herramienta registra primero un Upgrade con su recurso HarvestTool y sin modificadores. Pon su identificador en `tool_id` y `scope`, con umbral cero. La compra abre el centro automáticamente. Las mecánicas de herramientas nuevas y los futuros efectos del poblado necesitarán su propia lógica de juego.
3. Registra cada Upgrade en `items` o en uno de los lotes del catálogo y escribe su ID en `nodes` de la estrella. Indica `constellation`, `scope`, rama en `category`, icono, precio en céntimos, modificadores positivos y condiciones opcionales de revelado y ventas. Usa de tres a seis raíces con dependencias vacías y profundidad uno. Las otras posiciones requieren todas sus dependencias y profundidad máxima de sus padres más uno.
4. En la primera compra de cada nodo, `track` coincide con su ID. Pon `position` respecto al centro en unidades del mapa, con Y positiva hacia abajo. Para recolocar el nodo basta editar esa posición. Se recomienda separar vecinos al menos 130 unidades y comprobar los precios. Los rangos posteriores comparten track y profundidad, se listan en orden y dependen solo del anterior. Las conexiones siguen al nodo aunque el requisito sea un rango intermedio.
5. Marca los extremos con `special`. Para un dominio opcional indica en `mastery` el ID de una compra especial. Por ejemplo, Maestro del filo depende de Acero templado y Manos hábiles. La validación rechaza duplicados, ciclos, dependencias externas o ausentes, rangos rotos, centros ausentes, solapamientos, precios no positivos y modificadores incompatibles. Ejecuta las pruebas de catálogo y actualiza los recuentos en las pruebas de contenido al ampliar el atlas.

## Simulación de la granja

Los tiempos indican minutos y segundos desde el comienzo. La columna de gramos mide la fuerza base manual disponible a los diez minutos, antes de dureza, incluso si ya se usa cuchillo. La última rueda se mide al extraer su último gramo. [Datos de la auditoría](tests/atlas.json).

La potencia manual aumenta solo al comprar. La ruta Buen agarre → Presión firme → Extracción experta da 1 → 2 → 5 → 10 g antes de dureza. La tercera compra de fuerza requiere también el nodo de alcance. El clic mantenido se habilita al agotar el Cheddar del Henil (HOLD_BLOCK en data/world.gd), en cualquier orden. Las partidas anteriores conservan sus compras y se ignora su contador de práctica. Golpes cuenta las acciones efectivas estimadas hasta ese momento, suponiendo que se apunta bien y se respeta la cadencia. No incluye clics fallidos ni distingue la ayuda F para restos.

| Perfil | g a 10 min | Bloques a 10 min | Golpes | Clic continuo | Cuchillo | Rallador | Última rueda | Viajes |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Agilidad | 5 | 1 | 2955 | 33:13 | 32:17 | 48:14 | 62:41 | 75 |
| Casual | 5 | 1 | 2796 | 40:53 | 38:22 | 59:12 | 76:39 | 60 |
| Comercio | 5 | 1 | 2887 | 32:48 | 31:13 | 49:40 | 62:35 | 75 |
| Equilibrado | 5 | 1 | 2230 | 26:42 | 23:46 | 41:01 | 55:40 | 67 |
| Herramientas | 5 | 1 | 4338 | 59:03 | 21:28 | 37:31 | 59:03 | 74 |
| Ineficiente | 2 | 1 | 3574 | 37:08 | 43:36 | 58:55 | 71:01 | 87 |
| Manos | 10 | 1 | 1938 | 24:39 | 21:31 | 42:36 | 54:01 | 80 |
| Optimizador | 10 | 1 | 2448 | 24:00 | 15:03 | 28:13 | 42:29 | 71 |
| Transporte | 1 | 1 | 4059 | 42:45 | 44:18 | 65:27 | 72:30 | 56 |

Los nueve perfiles completan la granja con saldo no negativo. El perfil equilibrado compra Buen agarre en 1:43 y Presión firme en 3:29. La exigencia de completar el Cheddar retrasa el clic continuo a 26:42 y unos 2.230 golpes efectivos en esa ruta. Si se deja el Cheddar para el final, el desbloqueo puede llegar después de más de 4.000 golpes. Conviene comprobar la fatiga en una partida real.

El modelo presupone impactos completos, rutas directas y selección del proceso más rentable por segundo. No mide el beneficio geométrico de cada lámina, los fallos al apuntar ni la facilidad de recoger restos.

## Pruebas y reproducción

Desde la raíz con Godot 4.7.2 en PATH se puede repetir la auditoría y la prueba gráfica.

```powershell
godot --headless --script tests/simulator.gd -- --audit --farm-only
godot --headless --script tests/simulator.gd -- --compare-start
godot --windowed --resolution 1280x720 --fixed-fps 60 --script tests/skills.gd
godot --headless --fixed-fps 60 --script tests/phase3.gd -- --phase3-test
godot --headless --fixed-fps 60 --script tests/phase3.gd -- --phase3-test --resume
```

La auditoría escribe el resumen en `tests/atlas.json`. Las trazas por perfil y proyecciones quedan en `.godot/atlas_*.json` y `.godot/atlas-*.json`. Los informes de fases anteriores se conservan. La prueba gráfica escribe atlas.png, manual.png y knife.png en .godot. La prueba de persistencia utiliza phase3-test.sav, independiente de valle.sav.

Se ejecutaron catálogo, economía, tiendas, recorrido, volumen, superficie, extracción de los 120.146 g, pedidos, navegación, compra y vista previa de los 117 rangos, carga v1 sintética, tres recargas v2, recuperación de copia y partida nueva. Se revisaron capturas a 1280 × 720 con Forward+ y compatibilidad OpenGL. Falta validar otras resoluciones, la sensación del sonido y el ritmo con jugadores.

## Archivos de esta fase

- Nuevos recursos en `data/constellation.gd`, `data/star_{manual,transport,agility,commerce,knife,grater}.tres` y `data/{area,balance,basket,clean,coast,counter,dash,edge,fine,full,gather,glide,hopper,porter,reserve,run,slice,steel,sweep,walk,wide}.tres`.
- Modificados `data/{catalog.gd,catalog.tres,upgrade.gd}`, `data/{aldea,comarca,cumbre,feria,prado}.tres` y `data/{artisan,bag,bag2,bag3,bag4,bag5,bag6,bag7,bag8,deli,depth,discount,expert,fair,filo,force,giant,grate,grater,master,merchant,move,power,press,reach,rhythm,sale,speed,stride,swift,tempo,trade}.tres`.
- Lógica e interfaz en `systems/progression.gd`, `tools/tool.gd`, `cheese/volume.gd` y `ui/{skills,skill_map,shop,debug}.gd`.
- Pruebas modificadas en `tests/{catalog,phase2,phase3,simulator,skills}.gd`, nuevo informe `tests/atlas.json`, guía nueva `ATLAS.md` y enlace en `README.md`.
