# Too Much Cheese · Fase 1

Abre [project.godot](project.godot) con Godot 4.7.2 y pulsa **F5**. La escena principal es [farm/farm.tscn](farm/farm.tscn). Usa Forward+, Jolt y GDScript sin complementos. Si lo abres por primera vez, espera a que el editor termine de importar las clases.

## Recorrido de prueba

1. Avanza con **WASD** y mira con el ratón. **Shift** permite correr, **Espacio** salta y **Esc** libera el cursor. Un clic recupera el control sin arrancar queso.
2. Acércate al bloque central hasta ver la indicación. Pulsa o mantén **clic izquierdo**. Mueve la mira entre extracciones para ensanchar una cavidad. Acércate si el fondo queda fuera de alcance.
3. Puedes vender desde 5 g para recibir el primer céntimo. Llenar la mochila a 1 g cada 0,4 s requiere unos 33 minutos de extracción continua. Con 5 kg, intenta sacar más. El peso y la geometría deben permanecer iguales.
4. Sigue el camino hacia la derecha. Apunta al puesto del toldo rojo y pulsa **E**. La mochila queda vacía y el saldo sube 5 €. Otra pulsación no paga.
5. Regresa al bloque pequeño de la izquierda. Mira hacia abajo y recorre todas las caras hasta agotar sus 4.320 g. Cabe entero en una mochila vacía. Al terminar desaparece y se muestra el aviso de finalización. Reiniciar restaura el escenario.

## Archivos y responsabilidades

Se modificó `project.godot` para definir la escena de inicio, resolución y acciones del Input Map. Se añadieron este README y los siguientes archivos. Godot crea además un archivo auxiliar `.uid` por script y shader.

| Carpeta | Archivos nuevos | Función |
| --- | --- | --- |
| player | player.tscn, player.gd | CharacterBody3D, cámara, movimiento, captura del cursor y composición de componentes |
| interaction | probe.gd, target.gd | RayCast3D desde el centro, foco, alcance, acción y repetición. Para añadir un objeto se extiende InteractionTarget |
| cheese | block.tscn, block.gd, volume.gd, chunk.gd, rind.gdshader | Bloque reutilizable, datos de masa, extracción local, superficies, colisiones y material |
| tools | tool.gd, hands.tres, hands.gd, crumbs.tscn | Recurso de herramienta, presentación de manos, animación y partículas de un solo uso |
| data | product.gd, raw.tres | Variedad, estado de procesamiento y tarifa por kg |
| systems | inventory.gd, wallet.gd, market.gd, tones.gd | Existencias por recurso, saldo, venta y tonos provisionales |
| farm | farm.tscn, farm.gd, landscape.gd, geometry.gd, stall.tscn, stall.gd | Escenario, conexiones, generación de formas y puesto interactivo |
| ui | hud.gd | Dinero, peso, barra, mira, foco, progreso y avisos mediante señales |
| tests | economy.gd, volume.gd, collision.gd, loop.gd | Comprobaciones de los datos, la física y el recorrido |

## Parámetros del inspector

- **Player** en player.tscn permite ajustar speed, sprint_speed, acceleration, braking, jump_speed, sensitivity en radianes por píxel y bob_enabled, bob_amplitude y bob_frequency. La gravedad procede del proyecto. Las teclas se editan en Proyecto → Ajustes del proyecto → Mapa de entrada.
- **Camera/Probe** tiene alcance general de 3,5 m. Para extraer se aplica también el límite de la herramienta. **Inventory** tiene capacity en gramos, inicialmente 5000.
- **tools/hands.tres** define power_g (1 g, un vóxel por golpe con los bloques actuales), radius (0,05 m), reach (3,2 m), interval (0,4 s), pattern (esfera o caja), animation (grab), particles (escena CPUParticles3D) y sound (AudioStream opcional). Si falta el audio se sintetiza un tono. Solo se incluye la animación de agarre.
- **Large y Small** en farm.tscn usan dimensions en celdas, voxel_size en metros, grams_per_voxel y product. El origen es la esquina mínima local. Usa dimensiones positivas. El peso total es el producto de las tres dimensiones por los gramos por celda. Los valores iniciales son 72 × 48 × 48 y 18 × 15 × 16, con celdas de 5 cm y 1 g. Al cambiar la resolución reajusta las dimensiones y la masa según el tamaño y peso deseados.
- **data/raw.tres** define variety, processing y cents_per_kg (100). Cada recurso de producto identifica una entrada de inventario. La venta suma gramos por tarifa de todas las entradas y redondea una vez al céntimo más cercano, con los empates hacia arriba. Una venta de 1 a 4 g a la tarifa inicial da 0 céntimos.

## Extracción y límites

El volumen usa un vector de masas enteras. Cada acción examina solo la zona de impacto y prioriza las celdas más cercanas. Se limita por la potencia, la masa disponible y el espacio libre. Las migas son decorativas. Si se configura más de 1 g por celda, una celda parcialmente consumida conserva su superficie hasta agotarse.

Cada región de 8 × 8 × 8 celdas comparte una malla y una forma de colisión bajo el mismo cuerpo estático del bloque. Solo se generan caras expuestas. Las regiones interiores se crean cuando quedan expuestas. Al vaciar celdas se actualiza la región afectada y las vecinas que compartan caras modificadas. El tamaño de región se define en CheeseVolume.SIDE.

Los datos ocupan memoria proporcional al volumen completo (4 bytes por celda, más las mallas). La generación de superficies y colisiones es síncrona. Conviene medir el tiempo de fotograma antes de aumentar mucho la resolución o el radio. Las islas aisladas quedan suspendidas. Los poros redondos son decorativos y las cavidades extraídas sí modifican la física. Los modelos y sonidos son provisionales. No hay persistencia entre sesiones.

## Pruebas

Con el ejecutable de consola de Godot 4.7.2 en PATH bajo el nombre godot, desde la raíz en PowerShell se puede ejecutar lo siguiente. También se puede sustituir godot por la ruta del ejecutable con el operador &.

```powershell
godot --headless --import
godot --headless --quit-after 600 --script tests/economy.gd
godot --headless --quit-after 600 --script tests/volume.gd
godot --headless --quit-after 600 --script tests/collision.gd
godot --headless --fixed-fps 60 --quit-after 3000 --script tests/loop.gd
```

Comprueba que aparecen PASS economy, PASS volume, PASS collision, PASS fill, PASS sale y PASS complete 4320 sin errores de aserción. El límite de fotogramas evita que una prueba fallida se quede abierta. Usa el editor o el ejecutable de depuración para activar las aserciones.

Sin --headless, la última prueba guarda capturas en .godot/spawn.png, .godot/grab.png y .godot/sale.png. Automatiza acciones, orientación y desplazamientos. Tras verificar dos golpes de 1 g, la prueba usa una herramienta temporal de 250 g por acción para acelerar el resto del recorrido. Durante el llenado reposiciona al jugador lateralmente para repartir los impactos. El trayecto al puesto y la vuelta usan el controlador físico.
