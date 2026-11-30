// Pilas de hilos más grandes para todo el proceso.
//
// libounce (como libnx) da 128 KB de pila a cualquier hilo creado con pthread_create sin atributos, y
// así es como std::thread crea los suyos. PCSX2 crea varios con std::thread (el hilo de la CPU emulada
// del núcleo libretro, el del GS en segundo plano, el de escritura de cachés...) y algunos se pasan de
// 128 KB (análisis de YAML, glslang al compilar shaders). El Makefile enlaza con
// -Wl,--wrap=pthread_create, así que toda llamada (del frontend, del núcleo y de libstdc++) pasa por aquí.
#include <pthread.h>
#include <cstddef>

static constexpr size_t kMinStack = 4u << 20;   // 4 MB

extern "C" int __real_pthread_create(pthread_t* thread, const pthread_attr_t* attr, void* (*fn)(void*), void* arg);

extern "C" int __wrap_pthread_create(pthread_t* thread, const pthread_attr_t* attr, void* (*fn)(void*), void* arg) {
    pthread_attr_t a;
    if (attr) a = *attr; else pthread_attr_init(&a);
    size_t sz = 0;
    pthread_attr_getstacksize(&a, &sz);
    if (sz < kMinStack) pthread_attr_setstacksize(&a, kMinStack);
    int r = __real_pthread_create(thread, &a, fn, arg);
    if (!attr) pthread_attr_destroy(&a);
    return r;
}
