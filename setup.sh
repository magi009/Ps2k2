#!/usr/bin/env bash
# Prepara todo lo que necesita Ps2k2 (emulador de PS2 para Switch 2 con kaiHEN) antes de `make dist`:
#   0) ounce-devkit (libounce + OunceVK + libkaihen)
#   1) libkaihen: kaihen.h y kaihen-jit.o (JIT de kaiHEN)
#   2) ARMSX2 en el commit fijado + parche de la plataforma Switch 2 (core/armsx2-switch2.patch)
#   3) dependencias del núcleo compiladas para Switch 2 (deps/build-deps.sh)
#   4) núcleo libretro de ARMSX2 -> third_party/lib/armsx2_core.o (un objeto, solo retro_* globales)
#   5) interfaz: Dear ImGui, stb, shaders SPIR-V, libarchive
# Variables útiles: JOBS (hilos), PS2K2_DEPS (prefijo de dependencias, se puede cachear).
# `./setup.sh deps` hace solo los pasos 0-3 (para guardar la caché de dependencias aparte en el CI).
set -euo pipefail
cd "$(dirname "$0")"
TOP="$PWD"
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
: "${DEVKITPRO:?Define DEVKITPRO, p.ej. export DEVKITPRO=/opt/devkitpro}"
export DEVKITPRO
JOBS="${JOBS:-$(nproc)}"; export JOBS
ARMSX2_REPO="https://github.com/ARMSX2/ARMSX2.git"
ARMSX2_COMMIT="$(cat core/ARMSX2_COMMIT)"

# 0) ounce-devkit desde el repositorio [ounce] de dkp-pacman (igual que PSX-K2)
if [ ! -f "$DEVKITPRO/libounce/switch2_rules" ]; then
  echo "Instalando ounce-devkit..."
  curl -fsSLO https://pkg.ouncebrew.org/ounce.gpg
  $SUDO dkp-pacman-key --add ounce.gpg
  $SUDO dkp-pacman-key --lsign-key DFEAE7FA965D1E6C0D41D4D75DB9FDBFA4A4DE29
  CONF="$DEVKITPRO/pacman/etc/pacman.conf"
  awk '/^\[/{ if ($0 != "[options]") exit } { print }' "$CONF" > /tmp/ounce-pacman.conf
  printf '\n[ounce]\nServer = https://pkg.ouncebrew.org\n' >> /tmp/ounce-pacman.conf
  for try in 1 2 3; do
    $SUDO dkp-pacman --config /tmp/ounce-pacman.conf -Sy --noconfirm --needed libounce ouncevk libkaihen && break
    echo "reintento $try..."; sleep 15
  done
  [ -f "$DEVKITPRO/libounce/switch2_rules" ] || { echo "No se pudo instalar ounce-devkit"; exit 1; }
fi
source "$DEVKITPRO/switch2vars.sh"
export PATH="$DEVKITPRO/devkitA64/bin:$PATH"

# Opciones de CPU de Switch 2 tal como las define libounce ($(SWITCH2_CPU))
CPU_MK=$(find "$DEVKITPRO/libounce" -maxdepth 2 -name switch2_cpu.mk | head -1 || true)
if [ -n "$CPU_MK" ]; then
  PS2K2_CPU_FLAGS=$(printf 'p:\n\t@echo $(SWITCH2_CPU)\n' | make -s -f "$CPU_MK" -f - p)
else
  PS2K2_CPU_FLAGS=$(printf 'p:\n\t@echo $(SWITCH2_CPU)\n' | make -s -f "$DEVKITPRO/libounce/switch2_rules" -f - p 2>/dev/null || true)
fi
export PS2K2_CPU_FLAGS
echo "SWITCH2_CPU = ${PS2K2_CPU_FLAGS:-(por defecto del toolchain)}"

mkdir -p third_party/lib third_party/imgui_backend third_party/kaihen/include

# 1) libkaihen (JIT de kaiHEN): objeto kaihen-jit.o y cabeceras
KJ=$(find "$DEVKITPRO" -name kaihen-jit.o 2>/dev/null | head -1 || true)
KH=$(find "$DEVKITPRO" -name kaihen.h -path "*/include/*" 2>/dev/null | head -1 || true)
if [ -z "$KJ" ] || [ -z "$KH" ]; then
  echo "libkaihen no está en el devkit: se compila desde ouncebrew/kaihen"
  [ -d third_party/kaihen-src ] || git clone --depth 1 https://github.com/ouncebrew/kaihen.git third_party/kaihen-src
  make -C third_party/kaihen-src/libkaihen build/kaihen-jit.o DEVKITPRO="$DEVKITPRO"
  KJ=third_party/kaihen-src/libkaihen/build/kaihen-jit.o
  KH=third_party/kaihen-src/libkaihen/include/kaihen.h
fi
echo "libkaihen: $KJ / $KH"
cp "$KJ" third_party/lib/kaihen-jit.o
cp -r "$(dirname "$KH")"/. third_party/kaihen/include/

# Cabeceras que el núcleo necesita además de las de PCSX2: switch.h (libounce), kaihen.h y los
# sustitutos de dlfcn.h y sys/mman.h (compat/).
SWITCH_H=$(find "$DEVKITPRO/libounce" "$DEVKITPRO/portlibs/switch2" -path "*/include/switch.h" 2>/dev/null | head -1 || true)
[ -n "$SWITCH_H" ] || { echo "No se encontró switch.h de libounce"; exit 1; }
export PS2K2_EXTRA_INC="$(dirname "$SWITCH_H");$TOP/third_party/kaihen/include;$TOP/compat"
echo "PS2K2_EXTRA_INC=$PS2K2_EXTRA_INC"

# 2) ARMSX2 fijado + parche de Switch 2
A=third_party/armsx2
if [ ! -d "$A/.git" ] || [ "$(git -C "$A" rev-parse HEAD 2>/dev/null || true)" != "$ARMSX2_COMMIT" ]; then
  rm -rf "$A"; mkdir -p "$A"
  git -C "$A" init -q
  git -C "$A" remote add origin "$ARMSX2_REPO"
  git -C "$A" fetch -q --depth 1 origin "$ARMSX2_COMMIT"
  git -C "$A" checkout -q FETCH_HEAD
fi
if ! git -C "$A" diff --quiet HEAD -- || [ -n "$(git -C "$A" status --porcelain)" ]; then
  echo "Restaurando ARMSX2 limpio antes de parchear"
  git -C "$A" reset -q --hard HEAD; git -C "$A" clean -qfd
fi
git -C "$A" apply --whitespace=nowarn "$TOP/core/armsx2-switch2.patch"
echo "ARMSX2 $ARMSX2_COMMIT parcheado para Switch 2"

# Recursos del núcleo que van en la microSD (fuentes del OSD y bases de datos de juegos; nada de Sony)
rm -rf third_party/resources && mkdir -p third_party/resources/fonts
cp "$A"/bin/resources/fonts/Roboto-Regular.ttf "$A"/bin/resources/fonts/Roboto-Regular-copyright \
   "$A"/bin/resources/fonts/RobotoMono-Medium.ttf "$A"/bin/resources/fonts/fa-solid-900.ttf \
   "$A"/bin/resources/fonts/promptfont.otf "$A"/bin/resources/fonts/promptfont-license third_party/resources/fonts/
cp "$A"/bin/resources/GameIndex.yaml "$A"/bin/resources/RedumpDatabase.yaml third_party/resources/

# 3) Dependencias del núcleo (se pueden cachear entre compilaciones)
export PS2K2_DEPS_PREFIX="${PS2K2_DEPS:-$TOP/third_party/deps}"
bash deps/build-deps.sh "$PS2K2_DEPS_PREFIX" "$A"
if [ "${1:-}" = "deps" ]; then echo "Dependencias listas."; exit 0; fi

# 4) Núcleo ARMSX2 (libretro) -> un objeto reubicable
B=third_party/armsx2-build
cmake -S "$A" -B "$B" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$TOP/cmake/switch2-toolchain.cmake" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="$PS2K2_DEPS_PREFIX" \
  -DCMAKE_C_COMPILER_LAUNCHER="$(command -v ccache || true)" \
  -DCMAKE_CXX_COMPILER_LAUNCHER="$(command -v ccache || true)" \
  -DENABLE_QT_UI=OFF -DENABLE_SDL_FRONTEND=OFF -DENABLE_LIBRETRO=ON -DENABLE_GSRUNNER=OFF \
  -DENABLE_TESTS=OFF -DENABLE_RECOMPILER_TEST_HOOKS=OFF -DENABLE_SETCAP=OFF -DUSE_BACKTRACE=OFF \
  -DX11_API=OFF -DWAYLAND_API=OFF -DUSE_OPENGL=OFF -DUSE_VULKAN=ON -DDISABLE_ADVANCE_SIMD=TRUE \
  -DENABLE_GS_DEBUG_LABELS=OFF -DCMAKE_DISABLE_PRECOMPILE_HEADERS=ON -DBUNDLE_EMOJI_FONT=OFF \
  -DENABLE_MOBILE_GAMEDB_OVERLAY=OFF -DCMAKE_OPTIMIZE_DEPENDENCIES=ON -Wno-dev
ninja -C "$B" -j"$JOBS" -k 0 pcsx2-libretro 2>&1 | tee third_party/core-build.log | grep -E '^\[|error|Error|FAILED' | grep -v '^\[[0-9]*/[0-9]*\] Building' || true
CORE_O=$(find "$B" -name 'armsx2_libretro_switch2.o' | head -1)
[ -n "$CORE_O" ] || { echo "El núcleo no compiló: mira third_party/core-build.log"; grep -E 'error|FAILED' third_party/core-build.log | head -100; exit 1; }

# Solo las funciones retro_* quedan globales (lo que hace link.T en Linux): el resto del núcleo
# (ImGui 1.92, fmt, zstd, zlib, los punteros vkXxx...) no puede chocar con el frontend.
# Ojo con las plantillas: GCC las emite en grupos COMDAT y el enlazador se queda con la primera copia de
# cada grupo. Las de la biblioteca estándar (std::, __gnu_cxx::) se dejan globales para que se unan con
# las de libstdc++ y del frontend; el resto de símbolos débiles se renombran (ps2k2c.*) para que sus
# grupos no coincidan con nada de fuera, y luego todo se vuelve local.
python3 - "$CORE_O" third_party/core-keep.txt third_party/core-rename.txt <<'PY'
import re, subprocess, sys
core, keep_path, ren_path = sys.argv[1:4]
nm = subprocess.run(["aarch64-none-elf-nm", "--defined-only", "-g", core], capture_output=True, text=True, check=True).stdout
std = re.compile(r'^_Z(?:N|NK)?(?:St|Sa|Ss|Si|So|Sd|9__gnu_cxx|10__cxxabiv1)|^_ZT[ISVT]St|^_ZT[ISV]N(?:St|9__gnu_cxx)|^_ZGVZN?K?St')
keep, ren = [], []
for line in nm.splitlines():
    parts = line.split()
    if len(parts) != 3:
        continue
    _, typ, name = parts
    if name.startswith("retro_"):
        keep.append(name)
    elif typ in "WVuw" and std.match(name):
        keep.append(name)
    elif typ in "WVuw":
        ren.append(f"{name} ps2k2c.{name}")
open(keep_path, "w").write("\n".join(sorted(set(keep))) + "\n")
open(ren_path, "w").write("\n".join(ren) + "\n")
print(f"núcleo: {sum(1 for k in keep if k.startswith('retro_'))} retro_*, {len(keep)} globales en total, {len(ren)} débiles renombrados")
PY
aarch64-none-elf-objcopy --redefine-syms=third_party/core-rename.txt "$CORE_O" third_party/lib/armsx2_core.tmp.o
aarch64-none-elf-objcopy --keep-global-symbols=third_party/core-keep.txt third_party/lib/armsx2_core.tmp.o third_party/lib/armsx2_core.o
rm -f third_party/lib/armsx2_core.tmp.o
echo "símbolos que el núcleo pide al frontend/sistema:"
aarch64-none-elf-nm -u third_party/lib/armsx2_core.o | awk '{print $2}' | grep -vE '^(_Z|__aeabi)' | sort -u | tr '\n' ' ' | head -c 4000; echo
cp "$A/3rdparty/libretro/libretro.h" "$A/3rdparty/libretro/libretro_vulkan.h" third_party/kaihen/include/ 2>/dev/null || true
mkdir -p third_party/libretro && cp "$A/3rdparty/libretro/"*.h third_party/libretro/

# 5) Interfaz: Dear ImGui (MIT) con backends OpenGL3 y Vulkan
if [ ! -d third_party/imgui ]; then
  git clone --depth 1 --branch v1.91.5 https://github.com/ocornut/imgui.git third_party/imgui
fi
for f in imgui_impl_opengl3.h imgui_impl_opengl3.cpp imgui_impl_opengl3_loader.h imgui_impl_vulkan.h imgui_impl_vulkan.cpp; do
  cp third_party/imgui/backends/$f third_party/imgui_backend/
done

# stb_image (dominio público) para portadas
[ -d third_party/stb ] || git clone --depth 1 https://github.com/nothings/stb.git third_party/stb

# Shaders de posprocesado (GLSL -> SPIR-V embebido)
command -v glslangValidator >/dev/null || { echo "Falta glslangValidator (apt install glslang-tools)"; exit 1; }
mkdir -p third_party/gen
glslangValidator -V --vn spv_fullscreen_vert -o third_party/gen/spv_fullscreen_vert.h shaders/fullscreen.vert
glslangValidator -V --vn spv_present_frag   -o third_party/gen/spv_present_frag.h   shaders/present.frag
glslangValidator -V --vn spv_taa_frag       -o third_party/gen/spv_taa_frag.h       shaders/taa.frag
glslangValidator -V --vn spv_blend_frag     -o third_party/gen/spv_blend_frag.h     shaders/blend.frag
glslangValidator -V --vn spv_pixelscale_frag -o third_party/gen/spv_pixelscale_frag.h shaders/pixelscale.frag
for i in 0 1 2 3 4; do
  glslangValidator -V --vn spv_scalefx${i}_frag -o third_party/gen/spv_scalefx${i}_frag.h shaders/scalefx${i}.frag
done

# libarchive (zip, rar, 7z) de los portlibs de Switch: misma ABI aarch64/newlib que Switch 2
SWPL="$DEVKITPRO/portlibs/switch"
rm -rf third_party/archive && mkdir -p third_party/archive/include third_party/archive/lib
[ -f "$SWPL/lib/libarchive.a" ] || $SUDO dkp-pacman -S --noconfirm --needed switch-libarchive || true
if [ -f "$SWPL/lib/libarchive.a" ]; then
  cp "$SWPL/include/archive.h" "$SWPL/include/archive_entry.h" third_party/archive/include/
  LIBSPRIV=$(sed -n 's/^Libs.private: *//p; s/^Libs: *//p' "$SWPL/lib/pkgconfig/libarchive.pc" | tr ' ' '\n' | sed -n 's/^-l//p' | sort -u)
  FLAGS="-larchive"
  cp "$SWPL/lib/libarchive.a" third_party/archive/lib/
  for l in $LIBSPRIV; do
    case "$l" in archive|z|nx|m|pthread|c) continue;; esac
    if [ -f "$SWPL/lib/lib$l.a" ]; then cp "$SWPL/lib/lib$l.a" third_party/archive/lib/; FLAGS="$FLAGS -l$l"; fi
  done
  # zlib para libarchive y el frontend (la del núcleo quedó local dentro de armsx2_core.o)
  [ -f "$SWPL/lib/libz.a" ] && cp "$SWPL/lib/libz.a" third_party/archive/lib/
  echo "$FLAGS" > third_party/archive/libs.txt
  echo "libarchive: $FLAGS"
else
  echo "AVISO: sin libarchive; los juegos en .zip/.rar/.7z no estarán disponibles"
fi

echo "Listo. Ahora ejecuta: make dist"
