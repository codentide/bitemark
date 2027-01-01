# Bitemark: roadmap

App de capturas open source escrita en Blood. Primero macOS; después Windows y Linux.

## Carpetas

```text
bitemark/
  main.blood        arranque
  core/             documento, shapes, export (sin ventana ni sistema)
  app/              editor y ventana
  platform/         interfaz única: capturar, copiar, atajo
    macos.blood     lo que se implementa ahora
    windows.blood   responde "no soportado"
    linux.blood     responde "no soportado"
  docs/ROADMAP.md
```

## Reglas de arquitectura

- `core/` y `app/` no preguntan en qué sistema operativo están.
- La interfaz sale en español si el idioma del sistema es español, y en inglés si no. No hay selector.
- Todo lo específico de un sistema entra por `platform/`. Sumar Windows o Linux es completar un archivo.
- La imagen original no se modifica: anotaciones, recorte y pixelado son datos que se aplican al exportar.
- Undo quita el último elemento de la lista de anotaciones.
- El núcleo no depende de la ventana, para poder sumar un CLI para agentes.

## Milestones del MVP

| Hito | Se termina cuando |
|---|---|
| M0. Base | Carpetas armadas y una captura con flecha se copia al clipboard. Programa de prueba del atajo global |
| M1. Editor | Cuadro, texto y undo |
| M1a. Estilo | El editor con el aspecto de Bitemark: barra, flecha, etiqueta y tipografía |
| M1b. Ajustar | Mover, arrastrar y agrandar lo ya puesto |
| M2. Acabado | Recorte, pixelado y fondo con degradado, esquinas redondeadas y sombra |
| M3. MVP | Atajo global y `.app`: se usa sin terminal |
| M4. Liviana | En espera usa de 11 a 17 MB, y una captura se puede pegar sin esperar al editor |

Cada hito exige `blood check`, `blood lint` y `blood test` en verde.

## Arquitectura

```text
evento -> Msg -> on() cambia State -> draw() pinta

app/  ->  core/
  \->  platform/
```

- `app/` usa `core/` y `platform/`. `core/` no usa ninguno de los dos.
- El documento de `core/` es: imagen original + lista de anotaciones en coordenadas de la imagen.
- `platform/` expone capturar un área (con resultado "cancelado") y copiar un PNG al clipboard.
- Los nombres y firmas exactos se cierran en `/blueprint` y quedan en los specs.

## M0. Base

Queda: el código de la prueba de viabilidad repartido en `core/`, `app/` y `platform/`, y un botón `Copiar`.

Se verifica:

1. `blood check`, `blood lint`, `blood test` y `blood build` pasan.
2. `core/` y `app/` no mencionan ningún sistema. `platform/` tiene `macos` y los stubs de `windows` y `linux`.
3. Copiar deja un PNG en el clipboard (`osascript -e 'clipboard info'`), con las medidas de la captura.
4. `Guardar PNG` sigue funcionando. Un `capture.png` viejo no se abre si la captura se cancela.
5. Existe un programa mínimo que registra el atajo global e imprime cuando se aprieta.

Lo prueba Marco al final (un agente no puede):

- Capturar un área real, arrastrar la flecha, `Copiar` y pegar en otra app.
- Apretar el atajo con otra app al frente. Se anota `funciona` o `no funciona`; no frena M1.

Fuera: texto, cuadros, undo, pixelado y `.app`.

## M1. Editor

Queda: se elige entre flecha, cuadro y texto, se ponen varias anotaciones y se deshace la última.

Decidido por Marco al probar M0:

- Flecha, cuadro y texto son modos que se activan, como en Shottr.
- Empezar otra flecha no borra la anterior (en M0 la reemplaza).
- La flecha se mejora visualmente, con Shottr como referencia.
- Mover y estirar una anotación ya puesta espera a M1b.
- La barra ocupa la franja del título: modos y deshacer con ícono, Copiar y Guardar PNG con texto.
- El texto se escribe sobre la imagen, donde se hizo clic. Enter confirma y Escape cancela.
- La captura va pegada a los bordes de la ventana y, si es más chica, centrada sobre un fondo a cuadros
  (M1a los cambia por puntos).
- Lo que se dibuja o escribe fuera de la captura agranda el PNG, en gris muy oscuro (`#1c1c1e`; M1a lo cambia por los puntos).
- Tipografía: Arial Bold del sistema. M1a la cambia por JetBrains Mono.

Decidido al construir:

- El texto de pantalla y el del PNG salen de la misma función (`core.text_bitmap`), que lee la fuente con
  `text.font` y la pinta con `svg`.
- El PNG mezcla los bordes suavizados en luz lineal, igual que la ventana.
- No se aceptan caracteres que la fuente no tiene (emoji, chino, japonés): la barra avisa.

Se verifica:

1. Los checks de M0 siguen en verde.
2. Dos o más anotaciones conviven en pantalla y en el PNG exportado.
3. Undo quita solo la última, y sin anotaciones no hace nada.
4. El texto exportado coincide en posición y tamaño con el de pantalla.
5. Hay tests de `core/` para cada tipo de anotación y para undo.

Fuera: mover o editar una anotación ya puesta, elegir color o grosor, texto de varios renglones, tooltips,
recorte y pixelado.

Límites conocidos:

- En una imagen de unos 15000 píxeles de alto, una flecha que la cruza casi entera hace fallar Copiar y Guardar:
  `svg` no pinta más de 256 MiB de una vez.
- Una imagen de más de 16384 píxeles de lado se abriría en blanco, y un texto así de ancho no se vería en
  pantalla. Visto solo en el código de `ui`.
- `ș`, `ț`, `Ǻ` y similares pierden de 1 a 3 píxeles arriba o abajo. Las letras del español salen enteras.
- El hebreo y el árabe saldrían en orden invertido. Visto solo en el código.
- macOS redondea las esquinas de la ventana y tapa las puntas de abajo de una captura que la llena. El PNG sale entero.

## M1a. Estilo

Queda: el editor con el aspecto de Bitemark, sin funciones nuevas. Las reglas están en `.claude/skills/bitemark-design/`.

Decidido por Marco:

- Flecha fina de cuerpo parejo, en lugar de la cola fina de M1.
- El texto es una etiqueta roja con letra casi negra, con cuatro cortes que se alternan.
- Fondo de puntos, y marcas en las esquinas y en el medio de cada lado de lo que sale en el PNG. Lo que el PNG crece lleva los mismos puntos, en el
  mismo lugar que en la ventana. Las marcas no se exportan.
- La barra mide 52, la altura de la barra unificada de macOS: así los botones de la ventana quedan centrados con las herramientas.
- Al copiar, unas mandíbulas muerden el botón, que pasa a decir Copiado. Guardar y los errores se avisan abajo, con una etiqueta roja.
  La mordida va por pasos y el aviso se desliza, sin fundidos. Los dos se van solos.
- La ventana se abre con 32 puntos de aire a cada lado de la captura, y mide al menos 840 por 500. El aire se puede quitar
  achicando la ventana.
- JetBrains Mono en la barra y en las etiquetas, e íconos Phosphor Bold. Guardar va primero, como botón secundario, y Copiar al final, en rojo.

Decidido al construir:

- Las fuentes viajan en `assets/fonts/`. La app las busca junto al binario y en `../Resources/fonts/`: la `.app` de M3 tiene
  que copiarlas ahí, con `OFL.txt`. Sin ellas abre igual, sin la herramienta de texto.
- Los íconos están dentro del código. Los originales y su licencia MIT quedan en `assets/icons/`.
- El rojo de las anotaciones sale de una sola constante, `core.RED`.

Se verifica:

1. Los checks de M1 siguen en verde.
2. La flecha tiene cuerpo parejo y cabeza simétrica, igual en pantalla y en el PNG.
3. El rojo sale de una sola constante: 220, 34, 60.
4. La barra parte del mock aprobado, con los cambios que pidió Marco al probarla, y entra completa.
5. El texto sale como etiqueta roja, respeta lo que se escribió y coincide en pantalla y en el PNG.

Lo prueba Marco: anotar una captura clara, una oscura y una con rojo, y pegarlas en otra app.

Fuera: mover o agrandar anotaciones, elegir color, tema claro e ícono de la app.

Límites conocidos:

- Sobre una captura del mismo rojo, las flechas y los cuadros no se ven.
- Si la ventana se achica mientras se escribe cerca del borde de arriba, las letras se separan de su etiqueta hasta confirmar.
- `platform/` nombra una función de macOS para encontrar el programa: falta ver si enlaza en Windows y Linux.

## M1b. Ajustar

Queda: mover, arrastrar y agrandar una anotación ya puesta. Se cierra en `/blueprint:plan`.

## M2. Acabado

Queda: recortar la captura, pixelar una zona y ponerle un fondo para publicarla.

Se verifica:

1. Los checks de M1 siguen en verde.
2. El PNG recortado mide exactamente lo elegido, y las anotaciones quedan en su lugar.
3. En la zona pixelada, el PNG exportado no conserva los píxeles originales.
4. El fondo agrega degradado, esquinas redondeadas y sombra, y se puede apagar.
5. Undo también deshace recorte y pixelado.

Fuera: elegir colores del fondo, OCR y scrolling capture.

Por decidir: cuántos fondos trae y cuál va por defecto.

## M3. MVP

Queda: `Bitemark.app`, que vive en la barra de menú y captura con un atajo global, sin terminal. Se hizo antes que M1b y M2.

Decidido por Marco:

- El atajo de fábrica es `⇧⌘2` y se cambia en Ajustes. Lleva dos teclas modificadoras o más.
- Las capturas van a la carpeta que usa macOS, o a la que se elija. Cada guardado crea un archivo nuevo con fecha y hora.
- El ícono de la barra de menú es la ventana con colmillos. El Dock aparece solo con una ventana abierta.
- El menú trae área, pantalla completa, pantalla completa a los 3 segundos, abrir archivo, portapapeles, inicio de sesión, Ajustes y salir.
- Cada captura abre su propia ventana.
- La barra de abajo muestra tamaño, zoom, si está guardado y los atajos.
- Se firma con un certificado local, para no dar el permiso en cada compilación.

Decidido al construir:

- Si un guardado falla, la ventana no se cierra ni la app termina hasta que el aviso se haya visto.
- Una ventana oculta es la dueña del atajo, y dice la densidad de la pantalla antes de abrir un editor. (M4 le sacó el atajo.)
- Los errores salen en una alerta. Desde la terminal siguen en `stderr`.

Cómo se arma: `scripts/certificate.sh` una sola vez, y `scripts/app.sh` cada vez. Queda en `build/Bitemark.app`.

Se verifica:

1. Los checks siguen en verde.
2. `scripts/app.sh` arma la `.app` y `open` la abre.
3. La `.app` captura varias veces seguidas sin reiniciarse.
4. Sin permiso de grabación de pantalla, la app lo explica en vez de fallar en silencio.
5. La tabla contra Shottr está completa, con el método anotado.

Lo prueba Marco: el permiso real, el atajo desde otra app, cambiar atajo y carpeta, el inicio de sesión, y usarla un día entero.

Fuera: actualizaciones automáticas y firma de Apple Developer. Sin ella, macOS avisa al abrir una app descargada.

Límites conocidos:

- Con dos pantallas, el editor se abre en la principal, y Pantalla completa capturaría solo esa. La de 3 segundos,
  también. No se probó: falta una segunda pantalla.
- En un teclado que no es QWERTY, el atajo grabado puede caer en otra tecla.
- Con dos ventanas abiertas o más, el editor se despierta unas 60 veces por segundo: lo hace `ui`.
- Registrar el atajo puede salir bien aunque otra app ya lo use.

Ideas de las preferencias de Shottr, sin aprobar: inicio de sesión en Ajustes y guardar a 1x. Con M2, el fondo de las capturas
de ventana.

## M4. Liviana

Queda: Bitemark en dos procesos, con la captura copiada apenas se suelta el mouse, y un benchmark contra Shottr. Se hizo antes que
M1b y M2.

Decidido por Marco:

- Ajustes dice qué hacer al capturar: Mostrar, Copiar y Guardar. De fábrica, Mostrar y Copiar.
- El ícono de la barra de menú muerde cada vez que algo se copió o se guardó.
- Ajustes también dice si copiar desde el editor lo cierra, como en Shottr. De fábrica, sí. Si la copia falla, queda abierto. Al
  cerrarse, las marcas ya no se pueden editar, y muerde el ícono en vez del botón.
- No hay texto de color suelto. La fila del permiso sale solo si falta, y "guardado" y "sin guardar" van en gris y blanco.

Cómo funciona:

- **El proceso fijo** tiene el menú y el atajo. Captura, copia el PNG original y guarda. Nunca abre `ui`: por eso usa de 11 a 17 MB.
- **El editor** es el mismo programa con `--editor`. Tiene todas las ventanas, arranca al apretar el atajo y termina con la última.
- Se hablan por un socket, con una línea por mensaje (`app/wire.blood`). El editor confirma cada pedido: si se va sin confirmar,
  otro lo recibe.
- Una captura no se pierde: si no se pudo copiar ni guardar y ningún editor la muestra, queda en la carpeta y la app avisa.
- Los ajustes que valen son los del proceso fijo. El editor los guarda en el archivo y se los dice.

Se verifica:

1. Los checks siguen en verde.
2. Después de tres capturas y de cerrar las ventanas queda un solo proceso, de 13 MB o menos y con 0 de procesador en 10 s.
3. Salir, desde el menú o desde afuera, termina los dos. No queda ninguna captura en la carpeta temporal.
4. `scripts/bench.sh` compara tamaño, memoria, procesador y tiempos.

Lo prueba Marco: el permiso con los dos procesos, el atajo real, la mordida, apagar la Mac con la app abierta, y los tiempos.

Límites conocidos:

- Con uso real la memoria en espera queda en 17 MB, más que los 13 del criterio 2, que se midió sin abrir el menú. Abrir el menú suma
  unos 4 MB la primera vez, los usa macOS para dibujarlo y no los devuelve. No sube más: medido con 8 aperturas seguidas. El resto de la
  diferencia no está explicado.
- Si se cambian los Ajustes desde `./bitemark foto.png` con la app abierta, la app no se entera y puede pisarlos.
- Si el proceso fijo se cae con un editor abierto, quizá el ícono no vuelva hasta cerrar ese editor. No se vio pasar.

## Después del MVP

1. CLI para agentes
2. Windows
3. Linux
4. OCR y scrolling capture
5. Grabación de pantalla
6. Editor de la landing en Blood

### Editor de la landing en Blood

Idea de Marco, para después: que el editor de prueba de la landing sea el de Blood compilado a WebAssembly, en vez de la copia en
JavaScript de `site/main.js`. Así la página puede decir que es la app real, y se actualiza al recompilar. El resto sigue en HTML.

Primer paso: compilar solo `arrow_outline` de `core/` y dibujar la flecha en una página. Se sigue con el editor solo si funciona y la
descarga pesa poco. Si no sale, queda la copia en JavaScript.

Según la guía de Blood 0.0.28, sin probar: `blood build --target wasm32-unknown-unknown --emit cdylib`, y `ui.web.Surface<Msg>` para
la interfaz. En WebAssembly hay un solo hilo.

Sin resolver: clipboard, teclado, texto y fuentes, pantallas táctiles, y abrir la Content-Security-Policy de la página con
`'wasm-unsafe-eval'`.

Por decidir: el límite de peso de la descarga.

## Competidor: Shottr

Mismas pruebas, en la misma Mac, varias corridas, reportando la mediana:

| Métrica | Bitemark | Shottr |
|---|---|---|
| Del atajo a poder seleccionar | sin medir | sin medir |
| De la selección al clipboard | sin medir | sin medir |
| Memoria en espera | 11 MB al abrir, 17 MB con uso real | 101 a 107 MB |
| Procesador en espera, en 10 s | 0 ms | 0,2 ms |
| Tamaño de la app | 3,9 MB | 6,6 MB |

Memoria: `footprint`, 2027-01-01. Bitemark, medida en una copia de prueba después de tres capturas de pantalla completa y de cerrar
las ventanas. Shottr llevaba casi dos días abierta, así que no es una comparación pareja. Tamaño: `du -sk`.

Para repetirlo, con las dos apps abiertas: `scripts/bench.sh --idle`, o con los tiempos `scripts/bench.sh --shottr-key <atajo>`, que usa
el mouse y el teclado y reemplaza el clipboard.

Dónde estaba la memoria: un ícono vacío en la barra de menú usa 10 MB. M3 usaba 19 al abrir y 32 después de capturar, casi todo por la
ventana oculta de `ui`.

Referencia de la prueba de viabilidad (no comparable todavía): abrir una imagen de 3456x1944 tarda 159 a 232 ms, guardar el PNG 175 a 195 ms, memoria 113 MB con la imagen cargada, binario 2,7 MB.

## Sin verificar

- Separación por sistema con `@target`.
- Compilación en Windows (soporte `experimental` en Blood) y Linux (necesita Vulkan y `wgpu-native`).
- Clipboard de imágenes de `ui` en Windows.
- Grabación de pantalla desde Blood.
- El PNG exportado pierde la resolución (DPI) y el perfil de color: `image.png.encode` solo escribe `IHDR`,
  `IDAT` e `IEND`. Al pegar, una captura Retina podría verse al doble de tamaño. Se comprueba pegando una real.

## Pendiente de decidir

- Cuándo hacer público el repo. Ya decidido: licencia MIT, README en inglés y, por ahora, repo privado en GitHub.
