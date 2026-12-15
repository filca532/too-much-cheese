# Tiendas y habilidades

Este documento describe el árbol inicial. Consulta [las 96 habilidades, los pedidos y el balance actualizado](ARBOL.md).

[Controles y pruebas](README.md) · [Catálogo editable](data/catalog.tres) · [Resultados completos](tests/progression.json)

## Recorrido

Desde el bloque, sigue el camino hasta el toldo rojo. La mochila inicial de 100 g se llena en 47 acciones con potencia creciente a intervalos de 0,5 s. Puedes mantener pulsado el clic. A 10 €/kg la primera venta produce 1 €. El saldo inicial es cero. En el puesto verde contiguo puedes comprar Buen agarre y Bolsa de tela por 0,50 € cada una tras esa venta.

Las manos ganan 1 g por golpe al acumular 10, 50, 150, 350, 700, 1300, 2200, 3600 y 5500 g extraídos a mano. La práctica se conserva al vender y cambiar de herramienta. Cada hito aparece en pantalla. El cuchillo y el procesamiento no suman práctica. En **tools/hands.tres**, practice_thresholds_g define estos hitos y strength_scale_g fija la referencia de 10 g para los porcentajes de fuerza. Buen agarre suma 1 g por golpe y permite pasar de 3 a 4 g tras la primera carga. Con práctica completa las manos extraen 10 g sin mejoras y hasta 50 g con el árbol completo.

Pulsa E para abrir el árbol. Arrastra para recorrerlo, gira la rueda para acercar o alejar y usa Centrar para volver a las raíces. Selecciona un medallón para comparar estadísticas. El borde de color indica que puedes pagar, el gris con precio indica que falta dinero y la marca blanca sobre fondo de color confirma la compra. Un medallón atenuado con «Requisitos» espera a que completes otra ruta. Los interrogantes ocultan las habilidades lejanas. Las líneas se iluminan al adquirir el nodo de origen. Esc devuelve el control al personaje.

El puesto violeta queda detrás del punto de aparición. El cuchillo cuesta 32 € y permite extraer láminas de hasta 24 g cada 0,45 s con 1,9 m de alcance base. Mantener R convierte 200 g en queso cortado en 1,15 s. El rallador cuesta 450 €, requiere el cuchillo y convierte 200 g cortados en rallados en 1,65 s. Las tarifas base son 20 y 55 €/kg respectivamente. Comprar equipa la herramienta. Se puede volver a equipar desde su tarjeta o usar 1, 2 y 3 para manos, cuchillo y rallador.

## Datos y código

- **data/catalog.gd y catalog.tres** contienen una lista de recursos Upgrade. Crea un recurso con **data/upgrade.gd**, añádelo a items y edítalo en el Inspector. Para quitarlo, actualiza sus dependientes y retíralo del catálogo. La interfaz se genera al abrir la escena. El orden del catálogo no determina el orden de compra.
- Cada recurso guarda id único, title, description, icon, category, position en coordenadas del grafo, base_cents en céntimos enteros, dependencies como lista de identificadores, modifiers, visible, reveal_cents, required_cents y special. Los umbrales usan ventas acumuladas. Con visible desactivado se informa de un nodo inaccesible. Para preparar recursos futuros déjalos fuera de items. Los iconos vectoriales están en **data/icons/**.
- Los 31 recursos de habilidades están en **data/**. Fuerza usa power, reach, press, expert, depth, force y giant. Transporte usa bag, bag2 a bag8, move y stride. Agilidad usa speed, tempo, swift, filo (id cut), grate, artisan y rhythm. Economía usa sale, discount, trade, deli, fair y merchant. Master reúne giant, bag8, rhythm y merchant. El producto cut.tres sigue separado de la habilidad de corte.
- **data/knife.tres y grater.tres** referencian un HarvestTool en **tools/**. Asigna tool para crear una tarjeta de herramienta. El campo category admite futuras familias. Una mecánica o un atajo nuevo requerirá conectarse al controlador y a las animaciones.
- **systems/progression.gd** valida precios, umbrales, identificadores, modificadores y dependencias con una ordenación topológica. El primer predecesor adquirido revela el nodo, todos son obligatorios para comprarlo. La reserva de propiedad precede a la señal de saldo para impedir una segunda compra desde esa señal. La vista previa calcula las estadísticas sin mutar el inventario.
- **tools/tool.gd y cheese/volume.gd** aplican la profundidad al volumen de corte orientado. Potencia, intervalo, radio y alcance afectan a manos y cuchillo. El rallador solo procesa. Corte y rallado tienen velocidades propias y comparten la mejora de lote. El movimiento y la carga son globales. La serie de capacidades es 100, 150, 250, 400, 600, 1000, 1500, 2500 y 5000 g. Cada recurso suma la diferencia en gramos.
- **systems/market.gd** suma la prima de procesado solo al cortado y rallado y redondea una vez por venta. Las bonificaciones máximas del árbol son 18 puntos generales y 18 adicionales por procesado. Cupón del gremio descuenta un 5 % en herramientas pendientes, con un límite conjunto del 10 %. No devuelve dinero por compras anteriores.
- **farm/farm.tscn, farm/farm.gd y farm/stall.gd** ubican los tres puestos, conectan la interacción y actualizan las primas. Kind.ROBOTICS queda reservado sin instancia ni compras. En **farm/landscape.gd** se explicitó el tipo de un color del paisaje para la compilación.
- **ui/shop.gd, skills.gd y skill_map.gd** separan tarjetas, ficha de la habilidad y grafo interactivo. **ui/hud.gd** orienta hacia la primera compra. **ui/debug.gd** mantiene las opciones de desarrollo con F3.
- **tests/catalog.gd, economy.gd, phase2.gd y loop.gd** cubren validación, cobro simultáneo, capacidades, compra con fondos insuficientes, repetición, requisitos múltiples, interacción física, arrastre, zoom, equipamiento, conservación de masa y venta mixta. **tests/simulator.gd** regenera **tests/progression.json**. Los comandos están en el README.

## Simulación de 30 minutos

| Estrategia | Compras en 5 min | Cuchillo | Rallador | Última compra | Ventas brutas |
|---|---:|---:|---:|---:|---:|
| Fuerza | 8 | 8:46 | 16:44 | 29:12 | 5494,43 € |
| Transporte | 8 | 9:11 | 17:20 | 26:15 | 4855,63 € |
| Agilidad | 9 | 9:01 | 16:50 | 29:47 | 5224,24 € |
| Economía | 9 | 9:05 | 17:14 | 26:09 | 4854,54 € |
| Equilibrada | 11 | 8:38 | 16:47 | 29:14 | 5487,68 € |
| Ahorro para herramientas | 7 | 7:49 | 16:28 | 26:10 | 4748,80 € |

Tiempos en minutos y segundos desde el inicio. Todas las rutas compraron ambas herramientas. Fuerza, agilidad y equilibrada completaron los 31 nodos. Las otras tres rutas compraron 30. La primera compra llegó a los 69 s. Las ventas se contabilizan al entregar la carga, de modo que un viaje incompleto puede alterar la clasificación.

El simulador busca el menor precio ponderado disponible y ahorra hasta pagarlo. Las especializaciones ponderan su rama por 0,24 durante diez compras. El peso de las herramientas es 0,22 o 0,055 al priorizarlas. Las seis rutas eligen la mejor tarifa por segundo entre bruto, cortado y rallado. Se modelan 28 s de orientación, un 25 % de margen sobre el tiempo de extracción, distancia al puesto con 8 % de desvío, 1,4 s por venta y 7 s por compra. Son estimaciones del simulador. El juego no impone estas pausas.

Las raíces cuestan entre 0,50 y 0,80 €. Los precios suben con la profundidad de cada rama. Los últimos nodos de rama cuestan entre 400 y 750 € y la maestría final cuesta 1900 €. La ruta equilibrada suma 11 compras en los primeros cinco minutos y tres en los últimos cinco. Su mayor intervalo entre compras es de 242 s antes de la maestría. La estrategia de ahorro llega a 289 s sin comprar. El JSON separa el intervalo entre compras de los periodos sin opciones asequibles.

## Límites y continuación

El ritmo manual estimado al final va de 106,3 a 141,7 g/s. Para agotar los 3710,053 kg provisionales en cinco horas harían falta unos 223 g/s de media tras el minuto 30. Mantener el ciclo manual rentable proyecta entre 7,6 y 10 horas. Es una referencia para calibrar automatización y contenido posterior. El cálculo omite cambios de bloque, fallos al apuntar y geometría residual. Hace falta probar el ritmo con jugadores.

La progresión dura la partida, sin guardado entre sesiones. Los modificadores de passive, temporary y robots se suman en el mismo cálculo que las habilidades. Una futura recompensa por bloque podrá actualizar passive y emitir updated sin tocar la propiedad del árbol. Quedan fuera las recompensas, los robots, los expositores físicos y el mapa definitivo.
