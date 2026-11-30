/* sys/ioctl.h mínimo para Switch 2 (solo se usa con sockets del DEV9; libnx implementa ioctl). */
#ifndef PS2K2_SYS_IOCTL_H
#define PS2K2_SYS_IOCTL_H
#ifndef FIONBIO
#define FIONBIO 0x8004667E
#endif
#ifndef FIONREAD
#define FIONREAD 0x4004667F
#endif
#ifdef __cplusplus
extern "C" {
#endif
int ioctl(int fd, unsigned long request, ...);
#ifdef __cplusplus
}
#endif
#endif
