# Progresión de habilidades

El árbol contiene 96 habilidades. El cuchillo y el rallador se compran aparte. El selector muestra cuántas habilidades quedan en cada capítulo. **Próxima mejora** centra la opción disponible más barata. El acceso depende de las compras previas, sin esperas por tiempo jugado.

## Primeros minutos

Las [manos](tools/hands.tres) empiezan en 1 g cada 0,5 s. Al recoger 10 g en total pasan a 2 g por acción. La práctica aumenta la potencia en pasos de 1 g hasta llegar a 10 g durante la primera mochila. El brie se vende a 10 €/kg. Los primeros 100 g dan 1 € y permiten pagar dos mejoras de 0,50 €. En la simulación equilibrada se compran la mochila a los 61 s y Buen agarre a los 68 s, incluyendo 28 s de orientación.

## Capítulos

Cada ampliación ofrece tres compras por rama y una maestría que requiere completar las cuatro ramas. Las ramas permiten elegir entre extracción, transporte, procesamiento y venta. El precio en céntimos, los efectos y las dependencias se editan por habilidad en los recursos enlazados. Los tiempos indican cuándo el perfil equilibrado compra cada maestría.

| Capítulo | Habilidades acumuladas | Maestría |
|---|---:|---:|
| [Inicial](data/catalog.tres) | 31 | 28 min |
| [Prado](data/prado.tres) | 44 | 1 h 05 min |
| [Aldea](data/aldea.tres) | 57 | 1 h 55 min |
| [Feria](data/feria.tres) | 70 | 2 h 49 min |
| [Comarca](data/comarca.tres) | 83 | 3 h 50 min |
| [Cumbre](data/cumbre.tres) | 96 | 4 h 53 min |

Cada capítulo avanzado permite caminar un 20 % adicional de la velocidad normal mientras se procesa, interactuar con el puesto desde 25 cm más lejos y ganar 6 puntos porcentuales adicionales al vender una mochila llena. La capacidad del árbol sube de 5 a 6, 8, 11, 15 y 20 kg, más los regalos de la granja.

## Suministro y balance

Los cinco bloques suman 110,135 kg. Por sí solos se agotan con unas 32 habilidades en la ruta equilibrada. Al completar la granja, una mesa independiente detrás de Molino recibe 96 ruedas de parmesano de 73,588 kg, unas 7,06 t en total. Hay que alejarse de la mesa para que aparezca la siguiente. Solo se carga una rueda a la vez. Cada gramo exige extracción física. El diario muestra la reserva y el guardado conserva la geometría parcial y el total extraído. Las ruedas no vuelven a otorgar los regalos de los bloques. El tamaño de la reserva se configura en [world.gd](data/world.gd).

### Habilidades compradas por tiempo jugado

| Perfil | 30 min | 1 h | 2 h | 3 h | 4 h | 5 h | Mayor intervalo entre compras |
|---|---:|---:|---:|---:|---:|---:|---:|
| Casual | 28 | 39 | 54 | 66 | 78 | 88 | 10,7 min |
| Equilibrado | 31 | 42 | 58 | 73 | 85 | 96 | 9,1 min |
| Optimizador | 35 | 47 | 65 | 80 | 94 | 96 | 7,9 min |

Una primera proyección situaba el final equilibrado cerca de 3 h 13 min. Se subieron los precios avanzados y se repitió la prueba limitando cada viaje a la masa restante de su rueda. El optimizador completa el árbol en 4 h 10 min. El casual aún tiene ocho compras pendientes al terminar las cinco horas.

El simulador usa las estadísticas y precios del juego. Estima la puntería, los recorridos y las decisiones de compra. No reproduce cada colisión, los restos difíciles de alcanzar ni el tiempo de explorar. Los cinco capítulos son etapas del árbol. La fase avanzada sigue usando pedidos de parmesano y no incluye nuevas zonas ni robots. Hace falta medir la variedad y el ritmo en partidas reales.

## Reproducir con Godot 4.7.2

```sh
godot --headless --script tests/simulator.gd -- --compare-start
godot --headless --fixed-fps 60 --script tests/skills.gd
godot --headless --fixed-fps 60 --script tests/deliveries.gd
godot --headless --fixed-fps 60 --script tests/loop.gd
```

La comparación repite los primeros 30 minutos con el catálogo inicial en el mismo mundo y comprueba identificador, coste y tiempo de cada compra hasta la primera maestría o el final de la muestra. [Primeros 30 minutos](tests/progression.json) y [cinco horas](tests/campaign.json) incluyen siete estrategias. La opción `--farm-only` permite aislar el efecto de agotar los cinco bloques.
