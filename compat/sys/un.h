/* sys/un.h mínimo para Switch 2: no hay sockets locales (AF_UNIX). PINE (control remoto de PCSX2)
 * compila pero no puede abrir su socket y queda desactivado. */
#ifndef PS2K2_SYS_UN_H
#define PS2K2_SYS_UN_H
#include <sys/socket.h>
#ifndef AF_UNIX
#define AF_UNIX 1
#endif
struct sockaddr_un {
	sa_family_t sun_family;
	char sun_path[108];
};
#endif
