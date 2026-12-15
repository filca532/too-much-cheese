# Too Much Cheese · Guía de arte y validación

Abre `farm/farm.tscn` en Godot 4.7.2 y pulsa F5. La granja de pruebas conserva los dos bloques y los puestos de venta, habilidades y herramientas. Mira hacia la derecha y hacia atrás para recorrer los puestos. Usa E dentro del alcance. La tienda se diseñó a partir del texto disponible y de los iconos del proyecto. El adjunto no incluía la imagen conceptual.

## Ajustes

| Dónde | Control | Resultado |
| --- | --- | --- |
| Nodo Farm, script `farm/farm.gd` | Outlines, F6 | Sin líneas, suaves al 48 % o definidas. Desactivar oculta la pasada y quita el trazo de las cavidades. |
| Farm | Sun Shadows, F7 | Activa o desactiva los mapas de sombras del sol. Se mantienen las bandas de iluminación. |
| `art/ink.tres` | ink, thickness, strength, sensitivity | Tinta cálida, radio de muestreo en píxeles, opacidad y sensibilidad. Empieza por 2 px a 720p. |
| `art/matte.tres` | levels, low, high | Dos o tres bandas. Para tres, mantén low por debajo de high. |
| Large o Small | Variety | Asigna un material de queso antes de ejecutar. Cada bloque duplica una vez el recurso para aislar tamaño, foco y pulso. |
| `ui/alpine.tres` | Theme global | Tipografía, estilos de paneles y estados de botón. La fuente utiliza Nunito o Segoe UI con alternativas del sistema. |

Los atajos afectan a la sesión. Guarda los valores iniciales en la escena. El proyecto conserva Forward+ y D3D12. `project.godot` activa FXAA y el Theme. La cámara utiliza perspectiva. El nodo Ink dibuja un QuadMesh en espacio de recorte, con margen de descarte amplio y sin proyectar sombras.

## Luz y color

- `art/palette.gd` concentra los tonos de referencia. `farm/geometry.gd` guarda un material por color y aplica el par verde prado y verde sombra o amarillo y ocre. Los recursos de queso, tinta y Theme guardan sus propios valores editables. Al cambiar la paleta comprueba también esos recursos.
- `art/cel.gdshaderinc` contiene la iluminación común. `art/cel.gdshader` la aplica a superficies mates. La base ambiental viene de shadow_color, ambient y shadow_strength. La luz suma la diferencia hasta base_color según la normal, el color del sol y la atenuación cuantificada. variation añade manchas discretas en coordenadas locales. glint controla el brillo y parte de cero. El color de contorno general se configura en la pasada de pantalla.
- `farm/farm.tscn` ajusta cielo, niebla, sol y sombras. Se retiró SSAO para evitar que oscureciese las cavidades dos veces. El ambiente del WorldEnvironment sirve a materiales convencionales. Los materiales cel controlan su propio nivel mínimo. El diseño se calibró con un sol. Varias luces superpuestas pueden saturar los tonos.
- `cheese/rind.gdshader` comparte las bandas y calcula la distancia a la caja original en coordenadas del bloque. Mezcla corteza y pulpa según rind_depth e interior. Un trazo con anchura ajustada por derivadas sigue el paso a 24 mm de profundidad incluso en cortes redondeados. ink y lip_strength regulan ese detalle. Las excavaciones más profundas dependen de la geometría visible para sus aristas. `cheese/block.gd` entrega el mismo material a cada chunk nuevo. Se conservan Surface Nets, las normales compartidas y la publicación localizada por lotes.
- `art/emmental.tres`, `cheddar.tres`, `azul.tres`, `parmesano.tres` y `gouda.tres` son variantes cromáticas. No añaden productos ni cambian el volumen o la economía.

## Contornos y coste

`art/ink.gdshader` usa cinco posiciones de profundidad inversa y normales de Forward+. Las diferencias opuestas reducen las marcas en planos inclinados. El salto de profundidad distingue objetos solapados y la diferencia de normales recupera pliegues. La tinta se atenúa a distancia y se mezcla sobre la imagen sin copiar el color de pantalla. Un inverted hull repetiría geometría por chunk y podría separar bordes abiertos al expandirlos. La profundidad sola perdería pliegues suaves. Los índices de los triángulos y los límites de los chunks no participan en el filtro.

`farm/landscape.gd` agrupa árboles, flores, arbustos, rocas, nubes y detalles del camino con MultiMesh por forma y tono. El camino es una tira continua y los picos comparten borde con su nieve. `farm/stall.gd` añade travesaños, remates y color. `tools/hands.gd` usa la paleta común y orienta el efecto de impacto. `tools/crumbs.gd` comparte material y fragmentos e incorpora tres trazos breves. `ui/hud.gd`, `ui/shop.gd`, `ui/skills.gd` y `ui/skill_map.gd` aplican el estilo a los indicadores, las compras y el mapa de habilidades.

Large utiliza chunks de 12 celdas por lado. Al pasar de 8 a 12 la captura inicial intermedia bajó de 2842 a 1352 llamadas. Se reconstruye más geometría por chunk afectado. El bloque pequeño conserva 8. Para un mapa mayor conviene dividir los lotes de vegetación por zona para mejorar el descarte fuera de cámara.

## Pruebas

Ejecutadas en Windows con Godot 4.7.2, Forward+, D3D12, RTX 3050 Laptop y ventana de 1280 × 720. Sustituye godot por el ejecutable de consola si no está en PATH.

```powershell
godot --headless --script tests/economy.gd
godot --headless --script tests/volume.gd
godot --headless --script tests/surface.gd
godot --headless --script tests/collision.gd
godot --headless --fixed-fps 60 --script tests/phase2.gd
godot --fixed-fps 60 --script tests/loop.gd
godot --disable-vsync --script tests/art.gd -- --measure
```

Pasaron economía, volumen, superficies, colisiones, golpes repetidos, túnel, reposición finita, dependencias, procesamiento, venta mixta y reinicio. El recorrido gráfico verificó movimiento, golpes de 10 g, mochila llena, venta, primera mejora y agotamiento del bloque pequeño de 3413 g. La prueba de colisión necesita tiempo real para los trabajadores. Una ejecución acelerada con límite de fotogramas terminó prematuramente. La ejecución independiente sin ese límite completó las cuatro comprobaciones.

`tests/art.gd` verifica los materiales compartidos antes y después de cortar, los cinco recursos, la visibilidad del filtro y ambas pantallas. Genera en `.godot/` las capturas art_start, art_plain, art_cut, art_farm, art_grater, art_shop y art_skills en PNG. Se revisaron también grab y carved del recorrido. No se apreciaron costuras ni una retícula de triángulos en esas vistas.

| Vista inicial final | Llamadas de dibujo | Mediana | Percentil 95 |
| --- | ---: | ---: | ---: |
| Sin contornos | 1388 | 1,62 ms | 2,77 ms |
| Con contornos | 1389 | 1,51 ms | 2,40 ms |

Son intervalos de pared entre señales process_frame con 30 fotogramas de calentamiento y 120 medidos por ajuste. La diferencia pequeña queda dentro de la variabilidad de una sola ejecución. No mide tiempo exclusivo de GPU. Un corte sintético de hasta 90 g tardó 10,97 ms en la llamada y 25,80 ms hasta publicar las mallas, incluidas esperas.

Queda por medir la carga de muchos robots, otros equipos y resoluciones. FXAA reduce dientes de sierra, pero rasgos subpíxel, sombras en movimiento y coincidencias de profundidad aún pueden parpadear. El filtro requiere el búfer de normales de Forward+ y cubre principalmente geometría opaca. No se validaron otros renderizadores.
