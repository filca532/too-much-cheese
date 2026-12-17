# Venta de queso

## Prueba rápida

En una compilación de desarrollo, acércate al puesto rojo y mira la bandeja derecha. Abre **F3 → Ensayo de venta**. Elige peso, variedad, proceso e importe en euros. El panel calcula la intensidad según tu progreso. **Probar** cierra el panel y lanza el efecto. **× 20** envía veinte muestras a intervalos de unos 90 ms. El simulador omite el mercado, el inventario, el récord real y el guardado. Para comprobar un cobro real, lleva queso al puesto y pulsa E.

Con la mochila inicial de 100 g y sin ingresos previos, selecciona 100 g de bruto y cambia solo el importe. Son importes ficticios de prueba.

| Nivel | Importe | Acción | Piezas | Monedas |
|---|---:|---:|---:|---:|
| Pequeña | 1 € | 0,38 s | 3 | 1 |
| Normal | 4 € | 0,58 s | 8 | 3 |
| Grande | 10 € | 0,86 s | 17 | 5 |
| Masiva | 20 € | 1,18 s | 31 | 7 |
| Extraordinaria | 25 € | 1,62 s | 52 | 10 |

También hay muestras de 500 g, 1, 5, 25 y 100 kg y 1, 10 y 100 t. Repite con las tres preparaciones. Marca **Récord** con 1 € o más para superar el récord ficticio de un céntimo y el mínimo de mejora. La vista previa muestra el nivel de una venta individual. Al acumularse las ventas puede subir.

## Archivos y flujo

| Archivo | Responsabilidad |
|---|---|
| systems/market.gd | Conserva la cotización, el vaciado, el abono y la señal sold. Emite completed con el lote ya vendido. |
| systems/sale.gd (nuevo) | Recibo con identificador de instancia para la sesión, gramos, céntimos, saldo, origen, posición, récord previo y nuevo y líneas por variedad y preparación. |
| systems/wallet.gd y systems/save.gd | Guardan best_sale en céntimos. Los archivos antiguos sin ese campo parten de cero. |
| farm/farm.gd, farm/stall.gd y farm/stall.tscn | Conectan el puesto al controlador, solicitan guardado al batir el récord y retiran la campana anterior. |
| systems/sale_feedback.gd (nuevo) | Coordina una presentación activa y otra acumulada por producto. El contador activo termina en su importe exacto. Los cobros reales tienen prioridad sobre la simulación. |
| systems/sale_flow.gd (nuevo) | Bandeja, geometría facetada, colores de la pulpa, trayectorias y destellos reutilizables. Reserva una muestra por producto si hay espacio y reparte el resto por peso. |
| systems/sale_audio.gd (nuevo) | Seis voces reutilizables, golpe de madera, impactos o roce, monedas afinadas, acorde final y arpegio de récord. |
| ui/hud.gd y ui/sale_reward.gd (nuevo este último) | El saldo sigue a Wallet.changed. Solo se interpola la ganancia. Las monedas son dibujos del HUD. |
| ui/debug.gd y tests/sales.gd (nuevo este último) | Ensayos de desarrollo y pruebas automatizadas. |
| data/sale_profile.gd y data/sale_feedback.tres (nuevos) | Parámetros editables en el inspector. |

El récord registra cada máximo manual, incluido el primero. Solo se celebra cuando había una marca previa y la mejora alcanza tanto el 15 % como 0,50 €. Se compara cada recibo individual, nunca el acumulado visual. Los orígenes MOUSE y VILLAGE de Market.Sale.Origin usan el tercer argumento de sell y agrupan ingresos en un aviso discreto cada dos segundos. El procesado es independiente del origen. Para futuras reacciones, conectar la señal celebrated del controlador. No hay IA ni nuevos personajes.

## Ajustes en Godot

Edita **data/sale_feedback.tres** o asigna otro perfil en la raíz de la granja. Reinicia la escena tras editar los límites de instancias o la bandeja.

- **Escala**. El peso relativo aporta un 60 % y el importe relativo un 40 %. El denominador crece con la capacidad elevada a progression y con el logaritmo de los ingresos históricos. Se aplica logaritmo en base dos a la suma ponderada más uno y se añade hasta 0,18 por la proporción procesada. thresholds contiene los cuatro cortes en orden ascendente. reference_cents_per_kg fija la referencia visual. record_gain y record_min_cents regulan el aviso.
- **Ritmo**. seconds contiene cinco duraciones en orden creciente de nivel. speed acelera el conjunto. flight_ease y count_ease controlan el movimiento y el conteo. La cantidad final permanece otros 0,55 s con desvanecimiento incluido, regulables en hold_seconds.
- **Puesto**. receiver es el centro local de la bandeja. fragments y coins fijan topes. size, particles y celebration ajustan tamaño, densidad y reacción. Hasta 36 destellos. camera_kick parte de cero y solo interviene a partir de masiva con el ajuste personal de vibración.
- **Sonido y automáticas**. volume se multiplica por el volumen de efectos. pitch_variation y beats_per_second regulan afinación y cadencia. show_auto y auto_interval controlan los avisos colectivos.

## Verificación

Desde la raíz, con Godot 4.7.2 disponible como godot, en una compilación de desarrollo.

```powershell
godot --headless --script tests/economy.gd
godot --headless --fixed-fps 60 --script tests/loop.gd
godot --audio-driver Dummy --resolution 1280x720 --script tests/sales.gd -- --benchmark --sound
```

Pasaron economía, interacción, primera mejora, lote mixto con bonificaciones, segundo intento con mochila vacía, gasto durante el conteo, récord significativo y mejora mínima, migración y escritura/lectura temporal, agrupación automática, formas de los tres procesos, simulación y ráfagas. El archivo temporal usa una ruta independiente en user://.

En una ejecución local con Forward+, D3D12 y RTX 3050 Laptop, 1.000 recibos sintéticos de 100 t y 220 actualizaciones manuales del controlador tardaron 28,39 ms en conjunto sin renderizado intermedio. El árbol mantuvo 1.577 nodos. La comparación gráfica tomó 180 intervalos entre fotogramas por condición con cámara fija y un recibo por fotograma durante la carga.

| Medida | Reposo | Ventas continuas |
|---|---:|---:|
| Mediana | 6,922 ms | 6,931 ms |
| Percentil 95 | 7,478 ms | 7,499 ms |

Es una medición breve del intervalo total entre fotogramas, sin aislar el tiempo de GPU. No cubre sesiones prolongadas, otros equipos ni costes de guardar miles de ventas reales.

La prueba gráfica escribe .godot/sale-preview.png. Con --sound graba .godot/sale-demo.wav desde las voces del juego. En esta ejecución el pico fue 9.582 de 32.768 en 4,64 s. Se usó salida Dummy. Falta valorar la mezcla escuchándola en altavoces y auriculares. El sonido es síntesis original provisional. Para una versión grabada conviene captar bandeja de madera, golpes de corteza, roce de virutas y monedas metálicas suaves. Las mallas son procedurales y no requieren texturas externas. Los procesos futuros tienen geometría y timbre de reserva hasta definir su aspecto propio.
