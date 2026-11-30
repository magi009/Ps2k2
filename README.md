# Ps2k2

Emulador de **PlayStation 2** para **Nintendo Switch 2** con kaiHEN, empaquetado como `.nro`.
Es el hermano de [PSX-K2](https://github.com/magi009/PSXK2) (PS1): comparte su interfaz y le cambia el núcleo.

| | |
|---|---|
| Núcleo | [ARMSX2](https://github.com/ARMSX2/ARMSX2) (PCSX2 con recompiladores nativos ARM64), como núcleo libretro enlazado estáticamente |
| CPU | Recompiladores EE, IOP, microVU y VIF de ARMSX2 sobre el **JIT de kaiHEN** |
| Memoria | Sin fastmem (Horizon no permite espejos): camino **vtlb** de PCSX2 |
| GS | **Vulkan** con el contexto del frontend (OunceVK), igual que Beetle en PSX-K2 |
| Interfaz | La de PSX-K2: biblioteca con portadas, botón Load con estados y miniaturas, .zip/.rar/.7z, filtros y efectos, protección de rendimiento |
| Estado | **En desarrollo.** Compila entero en GitHub Actions; pendiente de la primera prueba en consola (hito: arrancar la BIOS de PS2) |

## Cómo está hecho

- `core/armsx2-switch2.patch` — plataforma Switch 2 para ARMSX2 (commit fijado en `core/ARMSX2_COMMIT`):
  - `common/Switch2/`: memoria del anfitrión, hilos (cada hilo del núcleo en su propio núcleo de CPU) y el puente
    con el JIT de kaiHEN (`S2Jit`).
  - JIT: kaiHEN da una zona RX y otra de *staging* en direcciones distintas. Es el mismo modelo que el doble mapeo
    de iOS que ARMSX2 ya soporta: los recompiladores calculan todo en RX y escriben por `armGetWritableCodePtr`
    (RX + desplazamiento); `HostSys::FlushInstructionCache` publica con `kaihenJitPublishRanges`.
  - Sin protección de páginas (no hay manejador de excepciones de usuario): el EE comprueba el código de cada
    bloque de RAM (modo manual de PCSX2).
  - Sin SDL, cubeb, curl ni pcap. Vulkan llega del frontend (`ps2k2_vk_get_instance_proc_addr`).
  - cpuinfo describe la CPU de Switch 2 (Cortex-A78C) a mano.
  - Se compila con GCC (devkitA64). ARMSX2 exige clang por `preserve_most` en las rutas lentas del vtlb: aquí el
    JIT llama a unos puentes en ensamblador que guardan x9-x15 (`arm64/VtlbSlowPath-arm64.cpp`), mismo contrato.
  - Hilos: cada hilo del núcleo (EE, GS, VU1, IOP) se fija a su propio núcleo de CPU; todos los hilos del proceso
    tienen al menos 4 MB de pila (`-Wl,--wrap=pthread_create`, libounce da 128 KB).
- `deps/build-deps.sh` — zlib, libpng, libjpeg-turbo, zstd, lz4, libwebp, freetype, plutovg/plutosvg y shaderc
  para Switch 2 (mismas versiones que el CI de ARMSX2).
- `setup.sh` — compila el núcleo con CMake (`cmake/switch2-toolchain.cmake`) como **un único objeto reubicable**
  y deja globales solo las funciones `retro_*`, así el ImGui, zlib o los punteros Vulkan del núcleo no chocan con
  los del frontend.
- `source/` — frontend de PSX-K2 adaptado.

## Compilar

Se compila en GitHub Actions (`.github/workflows/build.yml`, contenedor `devkitpro/devkita64` + ounce-devkit).
En local:

```bash
export DEVKITPRO=/opt/devkitpro
./setup.sh       # ounce-devkit, dependencias, núcleo ARMSX2, ImGui (la primera vez tarda bastante)
make dist        # deja todo en dist/ para copiar a la raíz de la microSD
```

Los registros de cada compilación se publican en la rama `ci-logs`.

## Estructura en la microSD

```
sdmc:/switch/ps2k2/
├── ps2k2.nro
├── bios/          la BIOS de TU PS2 (4 MB, cualquier nombre)
├── roms/          .iso .chd .cso .zso .gz .cue/.bin .elf .m3u (o en .zip/.rar/.7z)
├── memcards/      Mcd001.ps2 / Mcd002.ps2 (las crea el núcleo)
├── saves/states/  estados rápidos con miniatura
├── cheats/        .pnach
├── covers/        portadas
├── config/        ps2k2.ini y games/<juego>.ini
├── inis/ cache/   ajustes y cachés del núcleo (shaders Vulkan, programas de VU)
└── logs/ps2k2.log
```

## Uso

- Con kaiHEN activo, abre un juego de Switch 2 manteniendo **R** para entrar al Homebrew Menu y lanza Ps2k2.
- **Arrancar BIOS** (arriba en la biblioteca) abre el navegador de la PS2 sin disco: es la primera prueba.
- Atajos en juego (mantén **−**): **+** menú · **R** guardar estado · **L** cargar estado · **ZR** avance rápido · **Y** captura.
- Salida de emergencia: mantén **− y +** durante 2 segundos.

## Limitaciones conocidas

- Sin fastmem: el vtlb hace cada acceso a memoria con una consulta de tabla (más lento que en PC/Android).
- Sin protección de páginas: los bloques del EE en RAM llevan comprobación manual.
- La memoria local del GS no tiene espejos: el atajo por CPU de los sprites del renderer HW solo se usa dentro de
  la primera copia; el renderer por software no está pensado para Switch 2.
- No se incluyen BIOS, juegos ni logotipos de Sony. Usa volcados de tu propia consola y de tus propios discos.

## Licencia

GPLv3 (por ARMSX2/PCSX2). Ver `LICENSE`.
