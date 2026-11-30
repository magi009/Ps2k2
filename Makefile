#---------------------------------------------------------------------------------
# Ps2k2 — Emulador de PlayStation 2 para Switch 2 con kaiHEN (homebrew .nro)
# Núcleo: ARMSX2 (PCSX2 con recompiladores ARM64), libretro, enlazado estático.
# Requiere devkitPro + ounce-devkit (libounce, OunceVK, libkaihen).
# Antes de compilar ejecuta ./setup.sh (dependencias, núcleo ARMSX2, ImGui...).
#---------------------------------------------------------------------------------
.SUFFIXES:

ifeq ($(strip $(DEVKITPRO)),)
$(error "Define DEVKITPRO en tu entorno: export DEVKITPRO=/opt/devkitpro")
endif

TOPDIR ?= $(CURDIR)
# libounce sustituye a libnx: mismas APIs, adaptadas a Switch 2
include $(DEVKITPRO)/libounce/switch2_rules

TARGET      := ps2k2
BUILD       := build
SOURCES     := source third_party/imgui
DATA        :=
INCLUDES    := source third_party/imgui third_party/imgui_backend third_party/stb third_party/gen \
               third_party/kaihen/include third_party/libretro third_party/archive/include
APP_TITLE   := Ps2k2
APP_AUTHOR  := Ps2k2 Team
APP_VERSION := 0.1.0
ICON        := icon.jpg

# CPU de Switch 2 (Cortex-A78C)
ARCH     := $(SWITCH2_CPU) -mtp=soft -fPIE
DEFINES  := -D__SWITCH__ -D__SWITCH2__ -DIMGUI_IMPL_OPENGL_LOADER_CUSTOM -DIMGUI_DISABLE_OBSOLETE_FUNCTIONS \
            -DIMGUI_DISABLE_DEMO_WINDOWS -DIMGUI_DISABLE_DEFAULT_SHELL_FUNCTIONS -DPS2K2_VERSION=\"$(APP_VERSION)\"
CFLAGS   := -g -Wall -O2 -ffunction-sections $(ARCH) $(DEFINES)
CFLAGS   += $(INCLUDE)
CXXFLAGS := $(CFLAGS) -std=gnu++17 -fno-exceptions -fno-rtti
ASFLAGS  := -g $(ARCH)
LDFLAGS   = -specs=$(DEVKITPRO)/libnx/switch.specs -g $(ARCH) -Wl,-Map,$(notdir $*.map) -Wl,--gc-sections \
            -Wl,--wrap=pthread_create

# armsx2_core.o lo genera setup.sh: el núcleo entero (PCSX2 + dependencias) con solo retro_* globales.
# -lnx enlaza libounce; -lEGL (libouncevk-gl) trae EGL/OpenGL y también Vulkan completo.
ARCHIVE_LIBS := $(shell cat $(TOPDIR)/third_party/archive/libs.txt 2>/dev/null)
ifneq ($(strip $(ARCHIVE_LIBS)),)
CFLAGS   += -DHAVE_LIBARCHIVE
CXXFLAGS += -DHAVE_LIBARCHIVE
endif
LIBS    := $(TOPDIR)/third_party/lib/armsx2_core.o $(TOPDIR)/third_party/lib/kaihen-jit.o $(ARCHIVE_LIBS) \
           -lglad -lEGL -lz -lnx -lm -lstdc++
LIBDIRS := $(PORTLIBS) $(DEVKITPRO)/libounce $(TOPDIR)/third_party/lib

#---------------------------------------------------------------------------------
ifneq ($(BUILD),$(notdir $(CURDIR)))
#---------------------------------------------------------------------------------
export OUTPUT  := $(CURDIR)/$(TARGET)
export TOPDIR  := $(CURDIR)
export VPATH   := $(foreach dir,$(SOURCES),$(CURDIR)/$(dir)) $(foreach dir,$(DATA),$(CURDIR)/$(dir))
export DEPSDIR := $(CURDIR)/$(BUILD)

CFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.c)))
CPPFILES := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.cpp)))
SFILES   := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.s)))

export LD := $(CXX)
export OFILES_SRC := $(CPPFILES:.cpp=.o) $(CFILES:.c=.o) $(SFILES:.s=.o)
export OFILES     := $(OFILES_SRC)
export INCLUDE    := $(foreach dir,$(INCLUDES),-I$(CURDIR)/$(dir)) \
                     $(foreach dir,$(LIBDIRS),-I$(dir)/include) -I$(CURDIR)/$(BUILD)
export LIBPATHS   := $(foreach dir,$(LIBDIRS),-L$(dir)/lib) -L$(TOPDIR)/third_party/lib -L$(TOPDIR)/third_party/archive/lib

ifneq ($(wildcard $(TOPDIR)/$(ICON)),)
export APP_ICON := $(TOPDIR)/$(ICON)
endif
export NROFLAGS += --icon=$(APP_ICON)

.PHONY: $(BUILD) clean all dist

all: $(BUILD)

$(BUILD):
	@[ -d $@ ] || mkdir -p $@
	@$(MAKE) --no-print-directory -C $(BUILD) -f $(CURDIR)/Makefile

clean:
	@rm -fr $(BUILD) $(TARGET).nro $(TARGET).nacp $(TARGET).elf dist

# Estructura lista para copiar a la raíz de la microSD
dist: all
	@rm -rf dist && cp -r sdcard dist && cp $(TARGET).nro dist/switch/ps2k2/
	@cp config/ps2k2.ini dist/switch/ps2k2/config/
	@if [ -d third_party/resources ]; then mkdir -p dist/switch/ps2k2/resources && cp -r third_party/resources/. dist/switch/ps2k2/resources/; fi
	@echo "Copia el contenido de dist/ a la raíz de tu microSD"

#---------------------------------------------------------------------------------
else
.PHONY: all
DEPENDS := $(OFILES:.o=.d)

all: $(OUTPUT).nro

$(OUTPUT).nro: $(OUTPUT).elf $(OUTPUT).nacp
$(OUTPUT).elf: $(OFILES)

-include $(DEPENDS)
endif
