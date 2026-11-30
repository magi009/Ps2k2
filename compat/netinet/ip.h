/* netinet/ip.h mínimo para Switch 2 (lo que nombra el DEV9 de PCSX2). */
#ifndef PS2K2_NETINET_IP_H
#define PS2K2_NETINET_IP_H
#include <stdint.h>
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
/* Cabecera IPv4 (disposición BSD) */
struct ip {
#if __BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__
	uint8_t ip_hl:4, ip_v:4;
#else
	uint8_t ip_v:4, ip_hl:4;
#endif
	uint8_t ip_tos;
	uint16_t ip_len;
	uint16_t ip_id;
	uint16_t ip_off;
	uint8_t ip_ttl;
	uint8_t ip_p;
	uint16_t ip_sum;
	struct in_addr ip_src, ip_dst;
};
#endif
