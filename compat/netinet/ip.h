/* netinet/ip.h mínimo para Switch 2 (lo que nombra el DEV9 de PCSX2). */
#ifndef PS2K2_NETINET_IP_H
#define PS2K2_NETINET_IP_H
#include <netinet/in.h>
#ifndef IPPROTO_IP
#define IPPROTO_IP 0
#endif
#ifndef IP_TTL
#define IP_TTL 4
#endif
#ifndef IPTOS_LOWDELAY
#define IPTOS_LOWDELAY 0x10
#endif
#endif
