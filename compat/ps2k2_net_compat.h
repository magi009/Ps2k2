/* Incluido a la fuerza en las fuentes del DEV9 (red de la PS2) al compilar para Switch 2.
 * libnx tiene sockets BSD, pero no todo lo que esas fuentes esperan de un POSIX completo. */
#ifndef PS2K2_NET_COMPAT_H
#define PS2K2_NET_COMPAT_H
#include <errno.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <pthread.h>
#include <sched.h>
#ifndef ESHUTDOWN
#define ESHUTDOWN 108
#endif
/* Sin net/if_dl.h: que el DEV9 tome la ruta de SIOCGIFHWADDR (falla limpia y sigue sin MAC). */
#ifdef AF_LINK
#undef AF_LINK
#endif
/* Prioridades de hilos POSIX: Horizon las gestiona aparte; el hilo de red se queda como está. */
#define sched_get_priority_max(policy) (0)
#define pthread_getschedparam(thread, policy, param) (-1)
#define pthread_setschedparam(thread, policy, param) (-1)
#endif
