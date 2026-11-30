#pragma once
#include <functional>
#include <string>
#include <vector>

// Estructura en la microSD:
//   sdmc:/switch/ps2k2/
//     ps2k2.nro
//     bios/            BIOS de PS2 volcada de tu consola (cualquier nombre, .bin/.rom0 de 4 MB)
//     roms/            .iso .chd .cso .zso .gz .bin/.cue .elf .m3u, en subcarpetas o dentro de .zip/.rar/.7z
//     memcards/        tarjetas de memoria de 8 MB (las gestiona el núcleo: Mcd001.ps2, Mcd002.ps2)
//     saves/states/    estados rápidos (10 ranuras por juego)
//     screenshots/     capturas .bmp
//     cheats/          trucos .pnach
//     config/          ps2k2.ini (global)  games/<juego>.ini (por juego)
//     inis/ cache/     ajustes y cachés del núcleo ARMSX2 (shaders, programas de VU)
//     logs/            ps2k2.log
namespace paths {
extern std::string root, bios, roms, memcards, states, screenshots, cheats, config, gameConfigs, logs;

void init();
bool exists(const std::string& p);
// Ruta para el núcleo: sin el prefijo "sdmc:" (PCSX2 solo reconoce como absolutas las que empiezan por
// '/', y libounce resuelve "/..." en la microSD igualmente)
std::string corePath(const std::string& p);
std::string stem(const std::string& path);          // "roms/RE2 (Disc 1).cue" -> "RE2 (Disc 1)"
std::string ext(const std::string& path);
std::string statePath(const std::string& stem, int slot);   // estado rápido (+ ".png" = su miniatura)           // en minúsculas, con punto
std::vector<std::string> scanRoms();                // rutas completas, ordenadas ("x.zip|Juego.cue" si va comprimido)
// De una lista de rutas relativas, solo los archivos de lanzamiento (oculta pistas de .cue/.ccd/.m3u)
std::vector<std::string> pickLaunchFiles(const std::vector<std::string>& files,
                                         const std::function<std::string(const std::string&)>& readText);
std::vector<std::string> missingBios();             // lista vacía si hay al menos una BIOS de PS2
bool readFile(const std::string& p, std::vector<unsigned char>& out);
bool writeFile(const std::string& p, const void* data, size_t size);
}
