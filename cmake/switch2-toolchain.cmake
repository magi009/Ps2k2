# Ps2k2 — CMake para Nintendo Switch 2 (Horizon) con devkitA64 + libounce (ounce-devkit).
#
# Lo usan setup.sh y deps/build-deps.sh. Variables de entorno:
#   DEVKITPRO          raíz de devkitPro (obligatoria)
#   PS2K2_CPU_FLAGS    $(SWITCH2_CPU) de libounce (setup.sh la lee de switch2_cpu.mk)
#   PS2K2_DEPS_PREFIX  prefijo de las dependencias compiladas por deps/build-deps.sh
#   PS2K2_EXTRA_INC    rutas de cabeceras extra separadas por ';' (kaihen.h)
#
# No hay ejecutables "de verdad" aquí: el núcleo se enlaza como objeto reubicable (-r) y el .nro
# final lo enlaza el Makefile con las reglas de libounce.

set(CMAKE_SYSTEM_NAME Switch2)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_SYSTEM_VERSION 1)
list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_LIST_DIR}")

if(NOT DEFINED ENV{DEVKITPRO})
	message(FATAL_ERROR "Define DEVKITPRO (p. ej. /opt/devkitpro)")
endif()
set(DEVKITPRO "$ENV{DEVKITPRO}")
set(_S2_TOOLS "${DEVKITPRO}/devkitA64/bin/aarch64-none-elf-")

set(CMAKE_C_COMPILER "${_S2_TOOLS}gcc")
set(CMAKE_CXX_COMPILER "${_S2_TOOLS}g++")
set(CMAKE_ASM_COMPILER "${_S2_TOOLS}gcc")
set(CMAKE_AR "${_S2_TOOLS}gcc-ar" CACHE FILEPATH "")
set(CMAKE_RANLIB "${_S2_TOOLS}gcc-ranlib" CACHE FILEPATH "")
set(CMAKE_OBJCOPY "${_S2_TOOLS}objcopy" CACHE FILEPATH "")
set(CMAKE_NM "${_S2_TOOLS}nm" CACHE FILEPATH "")
set(CMAKE_STRIP "${_S2_TOOLS}strip" CACHE FILEPATH "")

set(_S2_CPU "$ENV{PS2K2_CPU_FLAGS}")
if(_S2_CPU STREQUAL "")
	# Cortex-A78C, igual que SWITCH2_CPU de libounce
	set(_S2_CPU "-march=armv8.2-a+crc+crypto+fp16+rcpc+dotprod -mtune=cortex-a78c")
endif()

set(_S2_INC "-isystem ${DEVKITPRO}/libounce/include -isystem ${DEVKITPRO}/portlibs/switch2/include")
set(_S2_EXTRA "$ENV{PS2K2_EXTRA_INC}")
foreach(_dir IN LISTS _S2_EXTRA)
	if(NOT _dir STREQUAL "")
		string(APPEND _S2_INC " -isystem ${_dir}")
	endif()
endforeach()

# -mtp=soft: el puntero de hilo lo da libounce (TLS en software), igual que PSX-K2.
# IMGUI_DISABLE_DEFAULT_SHELL_FUNCTIONS: el ImGui del núcleo no intenta abrir URLs con fork/exec.
set(_S2_FLAGS "${_S2_CPU} -mtp=soft -fPIE -ffunction-sections -fdata-sections -D__SWITCH__ -D__SWITCH2__ -DIMGUI_DISABLE_DEFAULT_SHELL_FUNCTIONS ${_S2_INC}")
set(CMAKE_C_FLAGS_INIT "${_S2_FLAGS}")
set(CMAKE_CXX_FLAGS_INIT "${_S2_FLAGS}")
set(CMAKE_ASM_FLAGS_INIT "${_S2_FLAGS}")

# Las comprobaciones de CMake no pueden enlazar un ejecutable de Horizon sin specs: compilan una biblioteca.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

set(CMAKE_FIND_ROOT_PATH "$ENV{PS2K2_DEPS_PREFIX}" "${DEVKITPRO}/portlibs/switch2" "${DEVKITPRO}/libounce")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
set(PKG_CONFIG_EXECUTABLE "/usr/bin/false" CACHE FILEPATH "")

set(BUILD_SHARED_LIBS OFF CACHE BOOL "")
set(SWITCH2 TRUE)
