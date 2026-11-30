/* net/if.h mínimo para Switch 2 (lo que usa el DEV9 de PCSX2). */
#ifndef PS2K2_NET_IF_H
#define PS2K2_NET_IF_H
#include <sys/socket.h>
#define IFNAMSIZ 16
#define IF_NAMESIZE IFNAMSIZ
#define IFF_UP          0x1
#define IFF_BROADCAST   0x2
#define IFF_LOOPBACK    0x8
#define IFF_RUNNING     0x40
#define IFF_MULTICAST   0x1000
#ifdef __cplusplus
extern "C" {
#endif
struct ifreq {
	char ifr_name[IFNAMSIZ];
	union {
		struct sockaddr ifru_addr;
		struct sockaddr ifru_hwaddr;
		short ifru_flags;
		int ifru_ivalue;
		char ifru_slave[IFNAMSIZ];
	} ifr_ifru;
};
#define ifr_addr   ifr_ifru.ifru_addr
#define ifr_hwaddr ifr_ifru.ifru_hwaddr
#define ifr_flags  ifr_ifru.ifru_flags
unsigned int if_nametoindex(const char *ifname);
#ifdef __cplusplus
}
#endif
#endif
