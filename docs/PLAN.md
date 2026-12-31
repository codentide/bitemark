# Bloody Cap: plan

App de capturas open source escrita en Blood. Primero macOS; después Windows y Linux.

## Carpetas

```text
bloody-cap/
  main.blood        arranque
  core/             documento, shapes, export (sin ventana ni sistema)
  app/              editor y ventana
  platform/         interfaz única: capturar, copiar, atajo
    macos.blood     lo que se implementa ahora
    windows.blood   responde "no soportado"
    linux.blood     responde "no soportado"
  docs/PLAN.md
```

## Reglas de arquitectura

- `core/` y `app/` no preguntan en qué sistema operativo están.
- Todo lo específico de un sistema entra por `platform/`. Sumar Windows o Linux es completar un archivo.
- La imagen original no se modifica: anotaciones, recorte y pixelado son datos que se aplican al exportar.
- Undo quita el último elemento de la lista de anotaciones.
- El núcleo no depende de la ventana, para poder sumar un CLI para agentes.

## Milestones del MVP

| Hito | Se termina cuando |
|---|---|
| M0. Base | Carpetas armadas y una captura con flecha se copia al clipboard. Atajo global sin ícono en la barra de menú: probado |
| M1. Editor | Cuadro, texto y undo |
| M2. Acabado | Recorte, pixelado y fondo con degradado, esquinas redondeadas y sombra |
| M3. MVP | Atajo global y `.app`: se usa sin terminal |

Cada hito exige `blood check`, `blood lint` y `blood test` en verde.

## Después del MVP

1. CLI para agentes
2. Windows
3. Linux
4. OCR y scrolling capture
5. Grabación de pantalla

## Competidor: Shottr

Mismas pruebas, en la misma Mac, varias corridas, reportando la mediana:

| Métrica | Bloody Cap | Shottr |
|---|---|---|
| Del atajo a poder seleccionar | sin medir | sin medir |
| De la selección al clipboard | sin medir | sin medir |
| Memoria en espera | sin medir | sin medir |
| Tamaño de la app | sin medir | sin medir |

Referencia de la prueba de viabilidad (no comparable todavía): abrir una imagen de 3456x1944 tarda 159 a 232 ms, guardar el PNG 175 a 195 ms, memoria 113 MB con la imagen cargada, binario 2,7 MB.

## Sin verificar

- Separación por sistema con `@target`.
- Compilación en Windows (soporte `experimental` en Blood) y Linux (necesita Vulkan y `wgpu-native`).
- Clipboard de imágenes de `ui` en Windows.
- Atajo global sin ícono en la barra de menú.
- Grabación de pantalla desde Blood.

## Pendiente de decidir

- Licencia.
- Idioma de la interfaz y del README.
- Cuándo publicar el repo en GitHub.
