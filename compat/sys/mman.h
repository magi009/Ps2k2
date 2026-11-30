/* sys/mman.h mínimo para Switch 2 (Horizon no tiene mmap).
 * Lo incluyen ARMSX2 (FileSystem, GS) y algunas dependencias, pero en Ps2k2 nunca proyectan nada:
 * las funciones (common/Switch2/S2Misc.cpp) siempre fallan y quien llama usa su ruta normal. */
#ifndef PS2K2_SYS_MMAN_H
#define PS2K2_SYS_MMAN_H
#include <stddef.h>
#include <sys/types.h>
#define PROT_NONE      0x0
#define PROT_READ      0x1
#define PROT_WRITE     0x2
#define PROT_EXEC      0x4
#define MAP_FILE       0x00
#define MAP_SHARED     0x01
#define MAP_PRIVATE    0x02
#define MAP_FIXED      0x10
#define MAP_ANONYMOUS  0x20
#define MAP_ANON       MAP_ANONYMOUS
#define MAP_NORESERVE  0x4000
#define MAP_FAILED     ((void *)-1)
#define MADV_NORMAL    0
#define MADV_RANDOM    1
#define MADV_SEQUENTIAL 2
#define MADV_WILLNEED  3
#define MADV_DONTNEED  4
#define MADV_HUGEPAGE  14
#ifdef __cplusplus
extern "C" {
#endif
void *mmap(void *addr, size_t len, int prot, int flags, int fd, off_t off);
int munmap(void *addr, size_t len);
int mprotect(void *addr, size_t len, int prot);
int madvise(void *addr, size_t len, int advice);
#ifdef __cplusplus
}
#endif
#endif
