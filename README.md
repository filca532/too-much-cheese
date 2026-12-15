# Too Much Cheese · La granja

Abre [project.godot](project.godot) con Godot 4.7.2 y pulsa **F5**. La escena principal es [farm/farm.tscn](farm/farm.tscn). Usa Forward+, Jolt y GDScript sin complementos. Si lo abres por primera vez, espera a que el editor termine de importar las clases.

Consulta [Fase 3, partida, zonas y pruebas](FASE3.md) y [Árbol de habilidades y simulación de cinco horas](ARBOL.md) para ver la progresión actual. [Tiendas y habilidades](HABILIDADES.md) y [Fase 2](FASE2.md) describen las versiones anteriores.

## Recorrido de prueba

1. Avanza con **WASD** y mira con el ratón. **Shift** permite correr, **Espacio** salta y **Esc** libera el cursor. Un clic recupera el control sin arrancar queso.
2. Acércate al bloque central hasta ver la indicación. Pulsa o mantén **clic izquierdo**. Mueve la mira entre extracciones para ensanchar una cavidad. Acércate si el fondo queda fuera de alcance.
3. Con las manos se extraen 1 g por acción al inicio cada 0,5 s a 1,5 m. Prueba a llenar los 100 g y a seguir extrayendo. El peso y la geometría deben permanecer iguales.
4. Sigue el camino hacia la derecha. Apunta al puesto rojo y pulsa **E**. La mochila queda vacía y el saldo sube 1 €. Otra pulsación no paga.
5. Pulsa **E** en el puesto verde contiguo. Arrastra el árbol, usa la rueda para el zoom o pulsa **Centrar**. Con 98 g de práctica llegas a 10 g por golpe. Con la primera venta puedes comprar Buen agarre y Bolsa de tela por 0,50 € cada una para llegar a 11 g por golpe y 150 g de capacidad. Sal con **Esc**.
6. Cada habilidad revela las siguientes. En el puesto violeta a espaldas del punto de inicio, compra el cuchillo y mantén **R** para cortar el queso de la mochila. Con el rallador, **R** convierte porciones cortadas en ralladas. Suelta para parar. Usa **1** para volver a las manos, **2** para el cuchillo y **3** para el rallador.
7. Completa los 625 g de Prado para elegir entre Molino y Henil. Cuando quede menos del 5 %, sigue la guía y mantén **F** cerca de los restos. Usa **J** para abrir el diario, guardar, recargar o empezar de nuevo. **F5** guarda dentro del juego.
8. En desarrollo, **F3** abre o cierra el panel económico. **I** conserva el diagnóstico de entrada.

## Archivos y responsabilidades

Se modificó `project.godot` para definir la escena de inicio, resolución y acciones del Input Map. Se añadieron este README y los siguientes archivos. Godot crea además un archivo auxiliar `.uid` por script y shader.

| Carpeta | Archivos principales | Función |
| --- | --- | --- |
| player | player.tscn, player.gd | CharacterBody3D, cámara, movimiento, captura del cursor y composición de componentes |
| interaction | probe.gd, target.gd | RayCast3D desde el centro, foco, alcance, acción y repetición. Para añadir un objeto se extiende InteractionTarget |
| cheese | block.tscn, block.gd, volume.gd, profile.gd, batch.gd, surface.gd, chunk.gd, rind.gdshader | Bloque reutilizable, datos de masa, extracción local, superficies, colisiones y material |
| tools | tool.gd, hands.tres, hands.gd, crumbs.gd, crumbs.tscn | Recurso de herramienta, presentación de manos, animación y partículas de un solo uso |
| data | product.gd, raw.tres | Variedad, estado de procesamiento y tarifa por kg |
| systems | inventory.gd, wallet.gd, market.gd, tones.gd | Existencias por recurso, saldo, venta y tonos provisionales |
| farm | farm.tscn, farm.gd, landscape.gd, geometry.gd, stall.tscn, stall.gd | Escenario, conexiones, generación de formas y puesto interactivo |
| ui | hud.gd | Dinero, peso, barra, mira, foco, progreso y avisos mediante señales |
| tests | economy.gd, volume.gd, surface.gd, collision.gd, loop.gd | Comprobaciones de los datos, la física y el recorrido |

## Parámetros del inspector

- **Player** en player.tscn permite ajustar speed, sprint_speed, acceleration, braking, jump_speed, sensitivity en radianes por píxel y bob_enabled, bob_amplitude y bob_frequency. La gravedad procede del proyecto. Las teclas se editan en Proyecto → Ajustes del proyecto → Mapa de entrada.
- **Camera/Probe** tiene alcance comercial de 1,8 m. Para extraer se aplica también el límite de la herramienta. **Inventory** tiene capacity en gramos, inicialmente 100.
- **tools/hands.tres** define power_g (1 g), radius (0,047 m), practice_thresholds_g (hitos de práctica), strength_scale_g (10 g por 100 puntos de fuerza), reach (1,5 m), interval (0,5 s), pattern, animation, particles y sound. Los tonos son provisionales. El jugador usa copias efectivas de los recursos de herramientas.
- **data/world.gd** define las zonas, los cinco bloques y sus regalos. Cada muestra sólida pesa 1 g y el espaciado es de 4 cm.
- **profile** (CheeseProfile) define shape_seed, corner_radius y roughness_m en metros. El método outline permite especializar la forma. holes activa las cavidades, hole_count fija el número de intentos, hole_radii_m el intervalo de radios y surface_fraction la probabilidad de situarlas junto a una cara. Los radios se limitan según la resolución y el lado menor. Los huecos pueden unirse. Los perfiles se crean a partir de la variedad y la semilla.
- **chunk_size** define las celdas por lado de cada región (8). **update_interval** limita la frecuencia de envío al trabajador (0,016 s entre lotes como mínimo). La frecuencia de los golpes se sigue ajustando en la herramienta.

- **data/raw.tres** define variety, processing y cents_per_kg (1000). Cada recurso de producto identifica una entrada de inventario. La venta suma gramos por tarifa de todas las entradas y redondea una vez al céntimo más cercano, con los empates hacia arriba. El Brie en bruto vale inicialmente un céntimo por gramo.

## Extracción y límites

El campo escalar muestrea un bloque redondeado con ruido y resta cavidades mediante un mínimo suavizado. El signo positivo identifica las muestras con masa. La extracción ordena los centros por distancia al impacto en un elipsoide perturbado y adapta el corte a la potencia y la capacidad. Una muestra parcialmente consumida conserva el saldo y sigue siendo positiva hasta agotarse. El inventario recibe exactamente la diferencia de masa. El volumen de los triángulos es aproximado, sobre todo para detalles del tamaño de una celda. Las migas reutilizan tres mallas.

Surface Nets interpola los cruces de signo y comparte un vértice por celda mixta. Cada arista genera caras en una sola región. Una muestra de margen permite calcular posiciones y normales idénticas a ambos lados de las uniones. Los cambios se agrupan por región, incluidas las vecinas diagonales. WorkerThreadPool prepara el bloque y las mallas. En las actualizaciones recibe copias locales. Godot instala las mallas y sus colisiones triangulares en el hilo principal, por lotes completos para cada corte.

La carga inicial se reparte entre fotogramas y el bloque aparece al terminar. La masa se actualiza al instante, la colisión y la imagen pueden tardar varios fotogramas. Los dos vectores densos usan 8 bytes por muestra, más el margen, las copias temporales y las mallas. Los radios grandes aumentan el coste de buscar muestras y aplicar colisiones en el hilo principal. Las islas aisladas quedan suspendidas. Se conserva la geometría parcial en user://valle.sav.

## Pruebas

Con el ejecutable de consola de Godot 4.7.2 en PATH bajo el nombre godot, desde la raíz en PowerShell se puede ejecutar lo siguiente. También se puede sustituir godot por la ruta del ejecutable con el operador &.

```powershell
godot --headless --import
godot --headless --script tests/catalog.gd
godot --headless --quit-after 600 --script tests/economy.gd
godot --headless --quit-after 600 --script tests/volume.gd
godot --headless --quit-after 600 --script tests/surface.gd
godot --headless --quit-after 200000 --script tests/collision.gd
godot --headless --fixed-fps 60 --quit-after 10000 --script tests/loop.gd
godot --headless --fixed-fps 60 --quit-after 3000 --script tests/phase2.gd
godot --headless --script tests/simulator.gd
```

Comprueba que aparecen PASS economy, PASS volume, PASS surface, PASS collision, PASS repeated impacts, PASS tunnel, PASS finite stock, PASS fill, PASS sale and first upgrade, PASS complete 2223 y PASS reset sin errores de aserción. El límite de fotogramas evita que una prueba fallida se quede abierta. Usa el editor o el ejecutable de depuración para activar las aserciones.

Sin --headless, tests/loop.gd guarda capturas en .godot/spawn.png, .godot/grab.png, .godot/carved.png, .godot/sale.png y .godot/first_shop.png. Automatiza acciones, orientación y desplazamientos. La prueba verifica dos golpes de 1 g y la compra con el dinero de la primera venta. Para comprobar el agotamiento de Small usa después el cuchillo mejorado y 5 kg de capacidad. Durante el llenado reposiciona al jugador lateralmente para repartir los impactos. El trayecto al puesto y la vuelta usan el controlador físico.
