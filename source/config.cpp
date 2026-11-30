#include "config.h"
#include "paths.h"
#include <cstdio>
#include <cstring>

static const std::vector<OptionChoice> OFFON = {{"Desactivado", "disabled"}, {"Activado", "enabled"}};
static const std::vector<OptionChoice> ONOFF = {{"Activado", "enabled"}, {"Desactivado", "disabled"}};

#define C_VIDEO   "Video"
#define C_GS      "Gráficos PS2"
#define C_TEX     "Texturas y filtros"
#define C_CPU     "CPU y rendimiento"
#define C_SYS2    "PS2 y BIOS"
#define C_INPUT   "Controles"
#define C_SYS     "Sistema"
#define C_AA      "Antialiasing"

static void assignFlags(std::vector<OptionDef>& defs);

Config& Config::get() { static Config c; return c; }

Config::Config() {
    defs_ = {
    // ---------------------------------------------------------------- VIDEO
    {"gfx_preset", "Perfil gráfico", C_VIDEO, nullptr,
        {{"Personalizado", "custom"}, {"Rendimiento", "performance"}, {"Equilibrado (recomendado)", "balanced"},
         {"Calidad máxima", "quality"}}, 2,
        "Ajusta de un toque las mejoras gráficas. Rendimiento: resolución nativa y mezcla básica. Equilibrado: "
        "2x (≈720p) con filtrado trilineal. Calidad máxima: 3x (≈1080p), mezcla alta y anisotrópico 8x "
        "(la protección de rendimiento la bajará si hace falta). Si cambias una opción a mano pasa a Personalizado.", false},
    {"renderer", "Renderizador", C_VIDEO, nullptr,
        {{"Vulkan (recomendado)", "hardware_vk"}, {"Software (pruebas)", "software"}}, 0,
        "Vulkan dibuja el GS de la PS2 en la GPU de la Switch 2, con escalado interno y filtros. Software es "
        "exacto pero muy lento: solo para comprobar errores gráficos. Cambiarlo requiere reiniciar el emulador.", true},
    {"internal_res", "Resolución interna", C_VIDEO, "armsx2_upscale",
        {{"1x  nativa (640x448)", "1x"}, {"2x  (1280x896 ~720p)", "2x"}, {"3x  (1920x1344 ~1080p)", "3x"},
         {"4x  (2560x1792 ~1440p)", "4x"}}, 1,
        "Multiplica la resolución a la que se dibuja el GS de la PS2. 3x da 1080p nítido en el dock; 4x pide "
        "mucha GPU. Si un juego baja de su velocidad, usa 2x.", false},
    {"output_res", "Resolución de salida", C_VIDEO, nullptr,
        {{"Automática (según modo)", "auto"}, {"720p", "720"}, {"1080p", "1080"}, {"1440p", "1440"}, {"2160p (4K)", "2160"}}, 0,
        "Tamaño del framebuffer final. Automática: 1080p en portátil y 2160p (4K) en el dock. Si el "
        "sistema rechaza la resolución se vuelve a 1080p (ver log).", false},
    {"screen_mode", "Modo de pantalla", C_VIDEO, nullptr,
        {{"Pantalla original (4:3)", "original"}, {"Pantalla completa", "fullscreen"},
         {"Panorámico 16:9 (parches)", "exclusive"}, {"Escalado entero (píxel perfecto)", "integer"}}, 0,
        "Original: 4:3 como la PS2, con bandas a los lados. Completa: estira la imagen a toda la pantalla. "
        "Panorámico: activa los parches de pantalla ancha de la base de datos de juegos (los que tienen) y "
        "muestra 16:9 sin deformar. Los juegos con modo 16:9 propio lo ponen desde su menú.", false},
    {"upscale_shader", "Filtro de escalado", C_VIDEO, nullptr,
        {{"Ninguno (píxel nítido)", "nearest"}, {"Bilineal", "bilinear"}, {"Sharp Bilinear", "sharp"},
         {"Bicúbico Catmull-Rom", "bicubic"}, {"ScaleFX (pixel art 2D)", "scalefx"}, {"Scale2x", "scale2x"},
         {"Scale3x", "scale3x"}, {"Eagle 2x", "eagle2x"}}, 1,
        "Cómo se agranda la imagen hasta la pantalla. Con resolución interna 2x o más, bilineal es lo más "
        "limpio; los escaladores de píxel (ScaleFX, Scale2x...) son para 1x.", false},
    {"screen_fx", "Efecto de pantalla", C_VIDEO, nullptr,
        {{"Ninguno", "none"}, {"Scanlines", "scanlines"}, {"CRT (rejilla de apertura)", "crt"}, {"LCD", "lcd"},
         {"Subpíxel LCD", "subpixel"}}, 0,
        "Imita la pantalla donde se jugaba. Scanlines: las líneas oscuras de una tele. CRT: además, las franjas "
        "de color de un tubo Trinitron. Se ven mejor en el dock o a 1080p.", false},
    {"deinterlace", "Desentrelazado", C_VIDEO, "armsx2_deinterlacing",
        {{"Automático", "Automatic"}, {"Desactivado", "Off"}, {"Weave (campo superior)", "Weave TFF"},
         {"Bob (campo superior)", "Bob TFF"}, {"Blend (campo superior)", "Blend TFF"},
         {"Adaptativo (campo superior)", "Adaptive TFF"}}, 0,
        "Muchos juegos de PS2 dibujan medio cuadro en cada refresco. Automático elige el modo de la base de "
        "datos de juegos. Si ves temblor de líneas, prueba Adaptativo o activa los parches sin entrelazado.", false},
    {"no_interlace", "Parches sin entrelazado", C_VIDEO, "armsx2_no_interlacing_patches", OFFON, 0,
        "Usa los parches de la base de datos que hacen que el juego dibuje cuadros completos: imagen estable "
        "y nítida en los juegos que los tienen. Se aplica al reiniciar el juego.", true},
    {"vsync", "VSync", C_VIDEO, nullptr, ONOFF, 0, "", false},
    {"display_120", "Pantalla 120 Hz", C_VIDEO, nullptr,
        {{"Desactivada (60 Hz)", "off"}, {"VRR a la frecuencia del juego", "vrr"},
         {"Negro intercalado (BFI, menos desenfoque)", "bfi"}, {"Frames intermedios (experimental)", "interp"}}, 0,
        "Aprovecha la pantalla de 120 Hz de la consola en modo portátil. VRR: la pantalla va a la frecuencia "
        "exacta del juego (los PAL a 50 Hz sin saltos). BFI: un frame negro entre cada frame, menos "
        "desenfoque de movimiento. Requiere Vulkan y VSync activado.", false},
    {"show_fps", "Monitor de rendimiento", C_VIDEO, nullptr,
        {{"Desactivado", "disabled"}, {"Solo FPS", "enabled"}, {"Detallado", "detailed"}}, 0,
        "Detallado: muestra cuánto tarda cada parte del frame (emulación, interfaz, espera de la GPU y envío "
        "a la pantalla), una gráfica de los últimos 2 s y la memoria usada.", false},

    // ---------------------------------------------------------------- ANTIALIASING
    {"aa_post", "Antialiasing de pantalla", C_AA, nullptr,
        {{"Desactivado", "off"}, {"FXAA (rápido)", "fxaa"}, {"TAA temporal (estilo TXAA)", "taa"},
         {"FXAA + TAA (máximo suavizado)", "fxaa_taa"}}, 0,
        "FXAA suaviza los bordes de la imagen final casi sin coste. TAA mezcla cada frame con el anterior y "
        "elimina el parpadeo de bordes. Requiere Vulkan.", false},

    // ---------------------------------------------------------------- GS (gráficos de la PS2)
    {"blending", "Precisión de mezcla (blending)", C_GS, "armsx2_blending_accuracy",
        {{"Mínima", "Minimum"}, {"Básica (recomendada)", "Basic"}, {"Media", "Medium"}, {"Alta", "High"},
         {"Completa (muy lenta)", "Full"}}, 1,
        "Cómo de fiel es la mezcla de colores (transparencias, niebla, luces). Básica va bien en casi todo; "
        "Media o Alta corrigen efectos de juegos concretos a cambio de GPU.", false},
    {"hw_download", "Lecturas de la GPU", C_GS, "armsx2_hw_download_mode",
        {{"Exactas", "Accurate"}, {"Sin lecturas", "Disable Readbacks"}, {"Sin sincronizar (rápido)", "Unsynchronized"}}, 0,
        "Cuando el juego lee lo que dibujó el GS (efectos, capturas internas). Exactas es lo correcto; "
        "Sin sincronizar evita parones en algunos juegos con riesgo de errores visuales.", false},
    {"gpu_compat", "Compatibilidad de GPU", C_GS, "armsx2_s2_gpu",
        {{"Segura (recomendada)", "safe"}, {"Máxima", "max"}, {"Completa (experimental)", "full"}}, 0,
        "Qué caminos de Vulkan usa el GS en la GPU de la Switch 2. Segura: los clásicos de PCSX2. Máxima: además "
        "lee el destino por copias, más lento pero lo más fiable si la imagen falla o la GPU se cae. Completa: los "
        "caminos experimentales de ARMSX2, sin probar aún en Switch 2. Se aplica al volver a cargar el juego.", true},
    {"widescreen", "Parches de pantalla ancha", C_GS, "armsx2_widescreen_patches", OFFON, 0,
        "Panorámico real (16:9) en los juegos que tienen parche en la base de datos. El modo de pantalla "
        "Panorámico lo activa solo. Se aplica al reiniciar el juego.", true},

    // ---------------------------------------------------------------- TEXTURAS
    {"tex_filter", "Filtrado de texturas", C_TEX, "armsx2_texture_filtering",
        {{"Bilineal (como la PS2)", "Bilinear (PS2)"}, {"Nearest", "Nearest"}, {"Bilineal forzado", "Bilinear (Forced)"},
         {"Bilineal forzado salvo sprites", "Bilinear (Forced excluding sprites)"}}, 0, "", false},
    {"trilinear", "Filtrado trilineal", C_TEX, "armsx2_trilinear_filtering",
        {{"Automático", "Automatic"}, {"Desactivado", "Off"}, {"Trilineal (PS2)", "Trilinear (PS2)"},
         {"Trilineal forzado", "Trilinear (Forced)"}}, 0, "", false},
    {"aniso", "Filtrado anisotrópico", C_TEX, "armsx2_anisotropic_filtering",
        {{"Desactivado", "0"}, {"2x", "2"}, {"4x", "4"}, {"8x", "8"}, {"16x", "16"}}, 0,
        "Texturas nítidas en suelos y paredes vistos de lado. Cuesta poca GPU en la Switch 2.", false},
    {"mipmapping", "Mipmapping por hardware", C_TEX, "armsx2_mipmapping", ONOFF, 0, "", false},
    {"dithering", "Dithering", C_TEX, "armsx2_dithering",
        {{"Sin escalar (como la PS2)", "Unscaled"}, {"Desactivado", "Off"}, {"Escalado", "Scaled"}}, 0,
        "Desactivado quita la trama de puntos que algunos juegos usan para simular más colores.", false},

    // ---------------------------------------------------------------- CPU
    {"mtvu", "VU1 en su propio hilo (MTVU)", C_CPU, "armsx2_mtvu", ONOFF, 0,
        "Ejecuta la VU1 (geometría) en otro núcleo de la CPU de la Switch 2. Acelera mucho los juegos 3D; "
        "desactívalo solo para un juego que se cuelgue o parpadee.", true},
    {"instant_vu1", "VU1 instantánea", C_CPU, "armsx2_instant_vu1", ONOFF, 0,
        "Reduce el coste de sincronizar la VU1. Desactívalo si un juego da errores de geometría.", false},
    {"ee_cycle_rate", "Velocidad del EE (ciclos)", C_CPU, "armsx2_ee_cycle_rate",
        {{"100% (nativa)", "100%"}, {"50% (subreloj, más rápido)", "50%"}, {"60%", "60%"}, {"75%", "75%"},
         {"130% (overclock)", "130%"}, {"180%", "180%"}, {"300%", "300%"}}, 0,
        "Bajar el reloj del EE (50-75%) ahorra mucha CPU en juegos pesados a costa de que el juego "
        "pueda ir algo más lento internamente. Overclock reduce bajones del juego original.", false},
    {"ee_cycle_skip", "Saltar ciclos del EE", C_CPU, "armsx2_ee_cycle_skip",
        {{"Desactivado", "disabled"}, {"Suave", "mild"}, {"Moderado", "moderate"}, {"Máximo", "maximum"}}, 0,
        "Otra forma de quitar trabajo al EE. Puede romper la sincronía de algunos juegos.", false},
    {"audio_sync", "Sincronización", C_CPU, nullptr,
        {{"Automática (VSync + audio dinámico)", "enabled"}, {"Sin sincronizar (pruebas)", "disabled"}}, 0,
        "Automática: la imagen va al ritmo de la pantalla y el audio se ajusta solo para que no haya cortes.", false},
    {"perf_guard", "Protección de rendimiento", C_CPU, nullptr,
        {{"Automática (baja la resolución si hace falta)", "auto"}, {"Solo avisar", "warn"}, {"Desactivada", "off"}}, 0,
        "Si el juego cae por debajo de su velocidad durante 3 segundos, prueba a bajar un nivel la mezcla o la "
        "resolución interna de ese juego (se recuerda en sus ajustes) y lo deshace si no sirve.", false},

    // ---------------------------------------------------------------- PS2 / BIOS
    {"fast_boot", "Arranque rápido (sin logo de la BIOS)", C_SYS2, "armsx2_fast_boot", ONOFF, 0,
        "Salta la animación de la BIOS al abrir un juego. Para ver el navegador de la PS2 usa "
        "«Arrancar BIOS» en la biblioteca.", true},
    {"cheats", "Trucos (.pnach)", C_SYS2, "armsx2_cheats", OFFON, 0,
        "Carga los trucos de la carpeta cheats/ (formato .pnach de PCSX2, por CRC del juego).", true},
    {"multitap", "Multitap", C_SYS2, "armsx2_multitap",
        {{"Desactivado", "disabled"}, {"Puerto 1", "port1"}, {"Puerto 2", "port2"}, {"Ambos", "both"}}, 0,
        "Para jugar hasta 8 personas en los juegos que lo admiten.", true},
    {"autosave", "Guardado automático de memcard", C_SYS2, nullptr,
        {{"Cada 5 s si cambia", "5"}, {"Cada 30 s si cambia", "30"}, {"Solo al salir", "0"}}, 0,
        "Las tarjetas de memoria de PS2 las escribe el núcleo en memcards/ al momento.", false},

    // ---------------------------------------------------------------- CONTROLES
    {"pad1_type", "Mando jugador 1", C_INPUT, nullptr,
        {{"DualShock 2 (analógico)", "dualshock"}, {"Ninguno", "none"}}, 0, "", true},
    {"pad2_type", "Mando jugador 2", C_INPUT, nullptr,
        {{"DualShock 2 (analógico)", "dualshock"}, {"Ninguno", "none"}}, 0, "", true},
    {"stick_dpad", "Stick izquierdo como cruceta", C_INPUT, nullptr,
        {{"Nunca", "off"}, {"Siempre", "on"}, {"Automático", "auto"}}, 0,
        "Útil en juegos que solo usan la cruceta en los menús.", false},
    {"rumble", "Vibración", C_INPUT, nullptr, ONOFF, 0, "", false},
    {"face_layout", "Distribución de botones", C_INPUT, nullptr,
        {{"Por posición (B=X, A=O, Y=□, X=△)", "position"}, {"Nintendo (A=X, B=O)", "nintendo"}}, 0, "", false},

    // ---------------------------------------------------------------- BIBLIOTECA
    {"ui_background", "Fondo de la interfaz", "Biblioteca", nullptr,
        {{"Degradado animado", "animated"}, {"Imagen propia (fondo.png / fondo.jpg)", "image"}, {"Liso", "plain"}}, 0,
        "Lo que se ve detrás del menú cuando no hay juego cargado. Imagen propia: copia una imagen llamada "
        "fondo.png o fondo.jpg en sdmc:/switch/ps2k2/ (mejor 1920x1080).", false},
    {"library_view", "Vista de la biblioteca", "Biblioteca", nullptr,
        {{"Cuadrícula con portadas", "grid"}, {"Lista", "list"}}, 0, "", false},
    {"covers_auto", "Descargar portadas automáticamente", "Biblioteca", nullptr, ONOFF, 0,
        "Con internet, descarga la portada de cada juego (por su nombre) y la guarda en la carpeta covers/. "
        "Para usar una tuya, copia una imagen .png o .jpg con el mismo nombre que el juego en esa carpeta.", false},
    {"covers_verify", "Verificar certificados (HTTPS)", "Biblioteca", nullptr, ONOFF, 0,
        "Recomendado. Desactívalo solo si las portadas no descargan aunque tengas internet.", false},

    // ---------------------------------------------------------------- SISTEMA
    {"cpu_boost", "Modo de rendimiento (boost)", C_SYS, nullptr, OFFON, 0,
        "Sube el reloj de la CPU, pero la consola baja a la vez el de la GPU. Solo compensa en juegos "
        "limitados por CPU con resolución interna 1x.", false},
    {"state_slot", "Ranura de estado rápido", C_SYS, nullptr,
        {{"0","0"},{"1","1"},{"2","2"},{"3","3"},{"4","4"},{"5","5"},{"6","6"},{"7","7"},{"8","8"},{"9","9"}}, 0, "", false},
    };
    assignFlags(defs_);
}

static const struct { const char* id; unsigned flags; } kFlags[] = {
    {"internal_res", OPT_HW_ONLY}, {"blending", OPT_HW_ONLY}, {"hw_download", OPT_HW_ONLY},
    {"tex_filter", OPT_HW_ONLY}, {"trilinear", OPT_HW_ONLY}, {"aniso", OPT_HW_ONLY}, {"mipmapping", OPT_HW_ONLY},
    {"display_120", OPT_VULKAN_ONLY}, {"aa_post", OPT_VULKAN_ONLY},
};

bool Config::appliesToRenderer(const OptionDef& d) const {
    bool vk = !strcmp(activeRenderer(), "hardware_vk");
    if ((d.flags & OPT_VULKAN_ONLY) && !vk) return false;
    if ((d.flags & OPT_HW_ONLY) && !strcmp(activeRenderer(), "software")) return false;
    return true;
}

// Perfiles: id -> índice de opción para cada perfil (Rendimiento, Equilibrado, Calidad)
static const struct { const char* id; int perf, bal, qual; } kPreset[] = {
    {"internal_res", 0, 1, 2}, {"blending", 1, 1, 3}, {"trilinear", 0, 0, 0}, {"aniso", 0, 0, 3},
    {"mipmapping", 0, 0, 0},
};

void Config::applyPreset(int idx) {
    if (idx <= 0) return;
    applyingPreset_ = true;
    for (auto& p : kPreset) setIndex(p.id, idx == 1 ? p.perf : idx == 2 ? p.bal : p.qual);
    applyingPreset_ = false;
}

static void assignFlags(std::vector<OptionDef>& defs) {
    for (auto& d : defs) for (auto& f : kFlags) if (!strcmp(d.id, f.id)) d.flags = f.flags;
}

std::vector<std::string> Config::categories() const {
    std::vector<std::string> out;
    for (auto& d : defs_) {
        bool found = false;
        for (auto& c : out) if (c == d.category) found = true;
        if (!found) out.push_back(d.category);
    }
    return out;
}

const OptionDef* Config::find(const char* id) const {
    for (auto& d : defs_) if (!strcmp(d.id, id)) return &d;
    return nullptr;
}

int Config::index(const char* id) const {
    const OptionDef* d = find(id);
    if (!d) return 0;
    auto g = game_.find(id);
    if (hasGame() && g != game_.end()) return g->second;
    auto it = global_.find(id);
    return it != global_.end() ? it->second : d->defIndex;
}

const char* Config::value(const char* id) const {
    const OptionDef* d = find(id);
    return d ? d->choices[index(id)].value : "";
}

bool Config::isOverridden(const char* id) const { return hasGame() && game_.count(id); }

void Config::removeOverride(const char* id) {
    const OptionDef* d = find(id);
    if (!d || !game_.erase(id)) return;
    if (d->coreKey || !strcmp(id, "screen_mode")) coreDirty_ = true;
    if (!d->coreKey) feDirty_ = true;
}

void Config::setIndex(const char* id, int idx) {
    const OptionDef* d = find(id);
    if (!d || idx < 0 || idx >= (int)d->choices.size()) return;
    if (editScope == Scope::Game && hasGame()) game_[id] = idx; else global_[id] = idx;
    if (!strcmp(id, "gfx_preset")) applyPreset(idx);
    else if (!applyingPreset_) {
        // Tocar a mano una opción del perfil lo convierte en "Personalizado"
        for (auto& p : kPreset)
            if (!strcmp(p.id, id)) {
                if (editScope == Scope::Game && hasGame()) game_["gfx_preset"] = 0; else global_["gfx_preset"] = 0;
                break;
            }
    }
    if (d->coreKey || !strcmp(id, "screen_mode")) coreDirty_ = true;   // exclusiva activa el panorámico del núcleo
    if (!d->coreKey) feDirty_ = true;
}

const char* Config::coreValue(const char* coreKey) const {
    // El núcleo dibuja con el renderizador que arrancó el frontend (Vulkan compartido o software)
    if (!strcmp(coreKey, "armsx2_renderer")) return !strcmp(activeRenderer(), "software") ? "Software" : "Vulkan";
    if (!strcmp(coreKey, "armsx2_bios")) return "auto";
    if (!strcmp(coreKey, "armsx2_show_fps")) return "disabled";      // el monitor es del frontend
    if (!strcmp(coreKey, "armsx2_fxaa")) return "disabled";          // el FXAA es del frontend (aa_post)
    if (!strcmp(coreKey, "armsx2_sw_threads")) return "2";
    if (!strcmp(coreKey, "armsx2_upscale") && !strcmp(activeRenderer(), "software")) return "1x";
    // Panorámico: parches de pantalla ancha y salida 16:9 del núcleo
    bool wide = !strcmp(value("screen_mode"), "exclusive");
    if (!strcmp(coreKey, "armsx2_aspect_ratio")) return wide ? "16:9" : "Auto 4:3/3:2";
    if (!strcmp(coreKey, "armsx2_widescreen_patches") && wide) return "enabled";
    for (auto& d : defs_)
        if (d.coreKey && !strcmp(d.coreKey, coreKey)) return d.choices[index(d.id)].value;
    return nullptr;
}

void Config::parseIni(const std::string& path, std::map<std::string, int>& out) {
    out.clear();
    FILE* f = fopen(path.c_str(), "r");
    if (!f) return;
    char line[512];
    while (fgets(line, sizeof line, f)) {
        if (line[0] == '#' || line[0] == ';' || line[0] == '[') continue;
        char* eq = strchr(line, '=');
        if (!eq) continue;
        *eq = 0;
        std::string key = line, val = eq + 1;
        auto trim = [](std::string& s) {
            while (!s.empty() && (s.back() == '\n' || s.back() == '\r' || s.back() == ' ' || s.back() == '"')) s.pop_back();
            while (!s.empty() && (s.front() == ' ' || s.front() == '"')) s.erase(0, 1);
        };
        trim(key); trim(val);
        const OptionDef* d = find(key.c_str());
        if (!d) continue;
        for (size_t i = 0; i < d->choices.size(); i++)
            if (val == d->choices[i].value) out[key] = (int)i;
    }
    fclose(f);
}

void Config::writeIni(const std::string& path, const std::map<std::string, int>& m, bool full) {
    FILE* f = fopen(path.c_str(), "w");
    if (!f) return;
    fprintf(f, "# Ps2k2 configuración%s\n", full ? " global" : " por juego (solo overrides)");
    std::string cat;
    for (auto& d : defs_) {
        auto it = m.find(d.id);
        if (!full && it == m.end()) continue;
        if (cat != d.category) { cat = d.category; fprintf(f, "\n[%s]\n", cat.c_str()); }
        int idx = it != m.end() ? it->second : d.defIndex;
        fprintf(f, "%s = \"%s\"\n", d.id, d.choices[idx].value);
    }
    fclose(f);
}

void Config::resetCategory(const char* category) {
    std::map<std::string, int>& m = (editScope == Scope::Game && hasGame()) ? game_ : global_;
    for (auto& d : defs_) {
        if (category && strcmp(d.category, category)) continue;
        if (!strcmp(d.id, "state_slot")) continue;
        m.erase(d.id);
    }
    coreDirty_ = feDirty_ = true;
    if (&m == &global_) saveGlobal(); else saveGame();
}

void Config::loadGlobal() { parseIni(paths::config + "/ps2k2.ini", global_); coreDirty_ = feDirty_ = true; }
void Config::saveGlobal() { writeIni(paths::config + "/ps2k2.ini", global_, true); }

void Config::loadGame(const std::string& gameStem) {
    gameStem_ = gameStem;
    parseIni(paths::gameConfigs + "/" + gameStem + ".ini", game_);
    coreDirty_ = feDirty_ = true;
}
void Config::saveGame() {
    if (!hasGame()) return;
    std::string p = paths::gameConfigs + "/" + gameStem_ + ".ini";
    if (game_.empty()) remove(p.c_str()); else writeIni(p, game_, false);
}
void Config::clearGame() { game_.clear(); saveGame(); coreDirty_ = feDirty_ = true; }
void Config::unloadGame() { gameStem_.clear(); game_.clear(); editScope = Scope::Global; coreDirty_ = feDirty_ = true; }
