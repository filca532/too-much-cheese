# La granja · Fase 3

[Controles](README.md) · [Catálogo territorial](data/world.gd) · [Primeros 30 minutos](tests/progression.json) · [Solo la granja](tests/farm_only.json) · [Proyección con pedidos](tests/campaign.json)

## Primera partida

Avanza hasta Prado, mantén el clic izquierdo y mueve la mira. Lleva la primera mochila de 100 g al puesto de venta de la derecha y pulsa E. El puesto verde ofrece el árbol de habilidades y el violeta vende herramientas. Usa J para consultar el Diario del Quesero, el inventario por variedad y las opciones de partida. F5 dentro del juego guarda. Recargar y empezar de nuevo requieren confirmar la acción.

| Lugar | Queso | Masa sólida | €/kg en bruto | Acceso | Pasiva |
|---|---|---:|---:|---|---|
| Prado | Brie | 625 g | 10 | Inicio | Manos de campo, +10 puntos de potencia |
| Molino | Gouda | 2,223 kg | 10,50 | Prado | Bolsillo extra, +50 g |
| Henil | Cheddar | 7,788 kg | 11 | Prado | Trato justo, +5 puntos de venta |
| Ladera | Emmental | 25,911 kg | 11,50 | Dos bloques | Buen ritmo, +10 puntos de frecuencia |
| Cumbre | Parmesano | 73,588 kg | 12,50 | Tres bloques | Mano artesana, +15 puntos al cortar y rallar |

Cada bloque aporta hasta 20 puntos al porcentaje de la granja. Así, terminar las cuatro piezas menores y extraer el 30 % de Cumbre abre el taller al 86 %. El orden es libre dentro de los requisitos. Al 100 % se registra Plano de robótica I. La puerta, la señal de apertura y el plano quedan preparados para la siguiente fase. No hay robots funcionales. Los pedidos opcionales del árbol ampliado usan su propia mesa detrás de Molino. Ningún objetivo de la granja depende de esos pedidos.

Por debajo del 5 % se iluminan los restos. El indicador apunta a una componente conexa por caras. Mantén F con manos o cuchillo para recoger muestras a 2,8 m o menos. Se aplica el intervalo, la potencia ajustada por dureza y el espacio disponible. Los fragmentos pueden flotar. La finalización exige cero gramos.

## Arquitectura y ampliación

- El catálogo contiene datos sin progreso mutable. Territory mantiene saldos, campos modificados, accesos, tiempo, regalos y premios aunque no haya una malla. El estado se deduce de la apertura y la masa. Cada extracción aceptada pasa por remove. Al agotar el saldo se descarta el volumen, se registra el regalo por identificador, se recalculan los accesos y se emite finished una vez. Los pedidos tienen una cuenta independiente.
- Farm conecta los eventos con el escenario, los puestos, el diario, el guardado y las celebraciones. Los cinco bloques de esta zona compacta se generan en trabajadores. Se suspenden los procesos sin trabajo y solo se vuelven a activar al cambiar el volumen. Las mallas y colisiones usan las mismas superficies de Surface Nets. La ayuda de restos solo recorre bloques con residuos.
- Inventory mantiene productos por variedad y proceso. Los lotes pueden mezclar variedades y conservan sus gramos por separado. Market sigue redondeando una vez por venta. Progression combina las pasivas con el árbol y las demás fuentes. Los puntos porcentuales son aditivos sobre las bases del sistema. La dureza divide el presupuesto de gramos por un factor de 1 a 1,19. Con cuchillo solo se aplica el 35 % del exceso de resistencia.

### Añadir una zona

1. Crea una escena derivada de farm/farm.tscn con el mismo controlador y sus nodos de jugador, tiendas, iluminación y HUD. Ajusta el terreno y la decoración. En ZONES añade una clave estable y única, name, description, scene, entry, links, requires, reward y prize. Añade el enlace de vuelta y el de salida en zonas vecinas. Una escena vacía identifica una futura zona. El diario permite viajar entre vecinas abiertas con escena y guarda antes de cambiar. El paso de montaña es provisional.
2. En KINDS selecciona la silueta wheel, round_box, wedge o rustic. Define material desde art, colores opcionales rind y pulp, pitch, price en céntimos/kg, hard, density en gramos por muestra y rough en metros. Para agujeros usa eyes, radii en metros y surface como fracción superficial. Para una silueta nueva amplía CheeseProfile.outline.
3. En BLOCKS añade una clave distinta de las zonas y de delivery. Asigna zone, name, kind, pos en el centro de la base, size en muestras, seed, grams, requires y passive. El paso espacial es STEP. Obtén grams de CheeseVolume.new(b.size,D.STEP,D.KINDS[b.kind].density,D.profile(b)).total. Solo cuentan muestras sólidas. El simulador verifica la igualdad. Cambiar una forma publicada requiere revisar la migración de sus partidas.
4. En GIFTS añade una clave única por bloque, name, effect, icon sin extensión dentro de data/icons, mods con claves de Progression.ZERO y when. Una condición vacía aplica siempre. El origen se obtiene de BLOCKS y se conserva en gifts. Para efectos futuros está disponible passive_acquired. Los premios de zona se comunican mediante awarded.
5. Las condiciones admiten done, count, progress de 0 a 1, grams acumulados, skill para una compra o herramienta, y reward. Las condiciones se combinan. El coste opcional cents se paga en el diario. Mantén una ruta gratuita hasta una nueva fuente de ingresos. No hay peajes en la granja. Las zonas nuevas necesitan su propio recorrido de simulación y una prueba de transición.

## Guardado local

Una ranura en user://valle.sav. Se carga al iniciar y se guarda cada 60 s de juego, al comprar, abrir accesos, conseguir premios, terminar bloques, viajar o recibir la solicitud normal de cierre. Las peticiones del mismo fotograma se agrupan. Detener por fuerza el proceso puede perder los últimos cambios.

La versión 1 lleva 32 bytes de SHA-256 seguidos de un diccionario binario Variant sin objetos. Se guardan posición y ángulos, zona, céntimos actuales y acumulados, práctica, niveles por ID incluidas herramientas, ranura, inventario de ternas variedad/proceso/gramos, segundos, accesos, regalos y procedencia, premios, saldos, gramos extraídos y entregas. Cero identifica un bloque terminado. Los lotes de procesamiento en curso se cancelan sin consumir el producto.

Los bloques intactos se reconstruyen con los datos y la semilla. Cada bloque parcial conserva su campo Float32 con margen, comprimido con Zstandard. El signo basta para reconstruir la masa de 1 g. Con densidad superior se incluye el saldo Int32 por muestra. No se almacenan triángulos, colisiones ni el historial de impactos. La carga comprueba tipos, IDs, límites, suma de masas y ocupación frente al perfil inicial antes de aplicar el estado. Para una versión nueva añade una conversión por versión en read antes de validate. Las versiones desconocidas se rechazan.

La escritura cierra y relee .tmp antes de rotar el archivo anterior a .bak y sustituir el principal. Si falla la carga, se intenta la copia y después el temporal. Se bloquean los autoguardados hasta confirmar Guardar en el diario. Conserva los archivos antes de probar una migración. El límite de lectura es 64 MiB. La compresión, la validación y la restauración de campos parciales son síncronas. Para zonas con muchos volúmenes grandes convendrá guardar solo regiones modificadas y diferir la descompresión.


## Balance medido en el simulador

Tiempos en minutos y segundos, redondeados. Los viajes cuentan ventas hasta liquidar la granja, sin pedidos. El 100 % marca la última extracción.

| Perfil | Primera compra | Brie | Cuchillo | Rallador | Taller | 100 % | Viajes |
|---|---:|---:|---:|---:|---:|---:|---:|
| Casual | 1:24 | 3:12 | 16:48 | 24:23 | 29:56 | 39:34 | 48 |
| Equilibrado | 1:01 | 2:16 | 11:12 | 17:48 | 22:39 | 31:27 | 53 |
| Optimizador | 0:27 | 1:14 | 6:20 | 10:49 | 17:26 | 23:29 | 60 |
| Bloques | 1:01 | 2:17 | 11:51 | 18:20 | 23:00 | 31:17 | 47 |
| Herramientas | 1:01 | 2:16 | 8:25 | 15:41 | 24:12 | 31:50 | 56 |
| Personaje | 1:01 | 2:16 | 13:02 | 19:23 | 22:21 | 31:31 | 53 |
| Solo manos y sin compras | — | 1:59 | — | — | 107:17 | 205:46 | 746 |

El catálogo real arrancaba en 1 g. Se conserva la práctica acelerada de la primera mochila, con 10 g por golpe al acumular 98 g. La referencia de 100 g, 0 €, 0,5 s y 10 €/kg se mantiene. Las formas determinan los pesos reales. En una primera pasada con 10 g desde el inicio, el cuchillo de 32 € llegaba en 6:52 y el taller al 75 % en 14:25. Se ajustaron a 68 € y 86 %. El rallador sigue a 450 € antes de descuentos. El taller y las dos herramientas quedan dentro de las ventanas objetivo para el perfil equilibrado. El casual tarda más, especialmente en las compras. Incluso sin invertir se alcanza el final. El caso sin compras es una prueba de accesibilidad económica, no una ruta recomendada.

El modelo usa distancia a venta, velocidad, tiempo de apuntado, visitas a tiendas, práctica, dureza, capacidad, lotes, bonificaciones y precios reales. Compara los ingresos por segundo de los procesos disponibles y pondera compras según el perfil. Los perfiles de herramientas y optimización eligen el mayor bloque abierto y los demás el menor. Los tiempos de observación y los trayectos son estimaciones. El modelo no busca superficies ni reproduce fallos de puntería. La proyección de cinco horas con pedidos es una prueba económica del árbol ampliado. Quedan por validar la diversión y el ritmo mediante sesiones humanas.

## Verificación con Godot 4.7.2

Desde la raíz, usa el ejecutable de consola de depuración. Las pruebas de persistencia requieren escritura en user:// y reinician exclusivamente phase3-test.sav y sus auxiliares. Ejecuta las dos llamadas en orden.

```powershell
godot --headless --import
godot --headless --fixed-fps 60 --quit-after 2000 --script tests/phase3.gd -- --phase3-test
godot --headless --fixed-fps 60 --quit-after 2000 --script tests/phase3.gd -- --phase3-test --resume
godot --headless --fixed-fps 60 --quit-after 6000 --script tests/harvest.gd
godot --headless --script tests/simulator.gd -- --compare-start
godot --headless --script tests/simulator.gd -- --farm-only
godot --headless --quit-after 200000 --script tests/collision.gd
foreach ($test in 'catalog','economy','volume','surface','phase2','loop','skills','deliveries','art') {
    godot --headless --fixed-fps 60 --quit-after 10000 --script "tests/$test.gd"
}
godot --fixed-fps 60 --script tests/art.gd
```

Comprueba PASS y ausencia de errores de aserción. En la ejecución local, las dos sesiones recuperaron los campos parciales de Molino y Henil, la orientación, la herramienta, las compras, el inventario mixto y el saldo. Tres ciclos mantuvieron 21.384 bytes, 8,3–9,1 ms al guardar y 19,2–19,4 ms al cargar, sin contar la publicación de mallas. Se probó la copia truncando el principal, la protección de escritura, los desbloqueos y una nueva partida. La prueba de superficie reconstruyó tres veces una excavación entre ocho regiones, verificando aristas, normales y masa.

La prueba de extracción usó el cuchillo con el equipo inicial completamente mejorado, seleccionando muestras por código. Retiró 110.135 g en 1.029 acciones, con mediana de 2,76 ms y percentil 95 de 5,21 ms por llamada. Incluye la actualización de masa y señales, excluye el trabajo asíncrono posterior y el tiempo de apuntar. El recorrido físico verificó las manos, la primera venta, el árbol y la extracción completa de Molino con acceso de prueba. Se revisaron capturas a 1280 × 720 con Forward+ en D3D12. El shader de contorno requiere Forward+ y da error al forzar OpenGL Compatibility. No se probó una segunda zona real ni se cronometró una partida humana completa.

F3 en depuración abre los controles de economía, estadísticas, accesos, pasivas, finalización, archivos y simulación. Reiniciar economía conserva el terreno. Partida nueva reinicia también el mundo. Las acciones de desarrollo pueden alterar el guardado activo.

## Archivos de esta fase

| Grupo | Rutas |
|---|---|
| Nuevos | data/world.gd, systems/territory.gd, systems/save.gd, farm/grounds.gd, ui/journal.gd, tests/phase3.gd, tests/harvest.gd, FASE3.md y los .uid de scripts |
| Integración | cheese/{profile,volume,batch,block}.gd, systems/{inventory,progression}.gd, farm/{farm.gd,farm.tscn,landscape.gd}, tools/{hands.gd,hands.tres}, data/knife.tres, ui/{hud,debug}.gd |
| Pruebas e informes | tests/{art,catalog,loop,phase2,surface,simulator}.gd, tests/{progression,campaign,farm_only}.json, README.md, ARBOL.md |
| Trabajo concurrente integrado | Ampliación del catálogo y capítulos, pruebas skills.gd y deliveries.gd, curva de práctica y pedidos posteriores a la granja |
