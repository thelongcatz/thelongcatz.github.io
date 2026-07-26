---
layout: post
tags: [mikrotik, ipv6]
---
# 464XLAT on Mikrotik RouterOS 7

## Introduction

I have been using Deutsche Telekom's MagentaMobil Prepaid XL for my home internet connection with the nifty Mikrotik Chateau 5G R17 ax for a while now, but recently I decided to change to a contract (MagentaMobil Young XL) due to a rather attractive World Cup campaign (5 years of fixed promotional price of €35/mth and a €300 device discount? Good thing I'm not that old yet). One of the perks of being a contract customer is the ability to book for the pure 5G Standalone Access (SA) connection, which should significantly reduce the overhead latency associated with the older LTE core infrastructure and somewhat higher bandwidth thanks to network slicing.

However, Telekom does not offer a direct IPv4 connection over such scheme (see [this discussion](https://telekomhilft.telekom.de/conversations/mobilfunk/5g-gaming-option-kein-ipv4/67fd509cb1d4506806ffe5d3) and note that the IPv4 APN `internet.telekom.de` no longer issues an IPv4 address once you have the SA connectivity booked) and everything **must** be routed over IPv6. For most mobile devices, this shouldn't pose a huge problem due to a transition mechanism called 464XLAT ([RFC6877](https://datatracker.ietf.org/doc/rfc6877/)) where IPv4 packets are translated to IPv6 with an NAT64 prefix (typically `64:ff9b::/96`), which are subsequently translated back to IPv4 over at the ISP side.

```
+--------+        TRANSPARENT TO IPv4 APPS        +--------+
|IPv4 LAN| -- ===============================> -- |IPv4 WAN|
+--------+  |                                  |  +--------+
            |                                  |
            -- |CLAT| >> |IPv6 WAN| >> |PLAT| --
            v4        v6            v6        v4

= Apparent packet path
- Actual packet path
```

The beauty of this approach is that legacy programs that leverage pure IPv4 calls will still work without relying on the extra logic built for the classical DNS64+NAT64 combo. So direct connection to say `1.1.1.1` will work as if you are still on a legacy IPv4 network. The diagram in [this blog post](https://henschel.network/nat464xlat-with-clatd-on-ubuntu-18-04-lts/) is a pretty good illustration of the difference between the two approaches.

And here lies the problem – Mikrotik, in their infinite wisdom, does not support 464XLAT natively.

## How 464XLAT works

464XLAT consists of two components, a Customer-side transLATor (CLAT) and a Provider-side transLATor (PLAT), the latter being the good old NAT64 endpoint that most people should be familiar with at this point.

CLAT is also called stateless NAT46 since what it does is stateless translation of IPv4 addresses to the corresponding NAT64 addresses. From [this blog post](https://anderstb.dk/posts/nat64-for-the-homelab/), there are 2 ways of discovering the NAT64 prefix: the (vastly preferred) PREF64 option in router advertisements or querying for AAAA record of `ipv4only.arpa`. In my case however, I opted to not perform any NAT64 prefix discovery as Telekom uses the default NAT64 prefix of `64:ff9b::/96`.

The picture in the LAN side is a little bit more complicated. There are two ways of running a CLAT per [§7.1 of this IETF Internet-draft](https://www.ietf.org/archive/id/draft-ietf-v6ops-claton-00.html#name-clat-ipv4-addresses):
- Dedicated prefix model: the CLAT extends to the entire downstream network;
- Single-address model: the CLAT exists as a standalone network device for a host node only, so NAT44 is required for the downstream network to reach IPv4 WAN.

As a proof of concept, I opted for the single-address model, so a single IPv4/IPv6 address pair is sufficient. The IPv4 address should be chosen from the CGNAT address range `192.0.0.0/29`, and the IPv6 address may be sourced via SLAAC, however as a CLAT should perform Duplicate Address Detection there, I shall be using a ULA and the evil NAT66 here for simplicity sake.

## Tayga and Mikrotik container

Fortunately, a user-space program called `tayga` exists solely to perform such mapping. By leveraging the container feature of RouterOS, we should be able to construct a CLAT with relative ease. And it seems that there is already a container built for RouterOS and [here](https://github.com/apalrd/tayga/blob/main/docs/container/mikrotik.md) are the quick start docs. It appears that at first glance, all we had to do is to just rename the interfaces in the guide to indicate that we are creating a CLAT:
```
/interface bridge
add comment="Tayga CLAT" mlag-peer-port=ether1 name=\
    bridge-nat46
/ip address
add address=192.168.210.1/24 comment="Tayga CLAT" \
    interface=bridge-nat46 network=192.168.210.0
/ipv6 address
add address=fd46:c1a7::1 advertise=no comment=\
    "Tayga CLAT" interface=bridge-nat46
/ip route
add check-gateway=ping comment="Tayga CLAT" \
    disabled=no distance=99 dst-address=0.0.0.0/0 \
    gateway=192.168.210.2 routing-table=main
/interface veth
add address=192.168.210.2/24,fd46:c1a7::2/64 \
    comment="Tayga CLAT" dhcp=no gateway=\
    192.168.210.1 gateway6=fd46:c1a7::1 \
    name=veth-nat46
/interface bridge port
add bridge=bridge-nat46 comment="Tayga CLAT" \
    interface=veth-nat46
```

_Howeva_! The documentation up there is only for NAT64, i.e. PLAT. It seems that a little more work is required to make `tayga` work in the NAT46 mode.

{% img align="center" caption="Cecilia Immergreen, the patroness of Howeva and Immerhater-isms 🍵" url="https://immerhate.holofun.net/" width="25%" src="immergreen_weee" %}

Well, a quick inspection of the container image and the Containerfile shows that all the image does is to call `tayga` with different configurations as set up by the entrypoint script, which is easily overridden:
```
/container
add comment="Tayga CLAT" entrypoint=\
    "/bin/sh /app/custom/launch-clat.sh" envlists=\
    tayga-nat46 interface=veth-nat46 layer-dir="" \
    mount=/tayga-nat46-mount:/app/custom:ro name=\
    tayga-nat46 remote-image=ghcr.io/apalrd/tayga \
    root-dir=/tayga-nat46 start-on-boot=yes
/container envs
add key=TAYGA_ADDR4 list=tayga-nat46 value=192.0.0.2
add key=TAYGA_ADDR6 list=tayga-nat46 value=\
    fd46:c1a7::3
add key=TAYGA_GW4 list=tayga-nat46 value=""
add key=TAYGA_LOG list=tayga-nat46 value=""
add key=TAYGA_MAP4 list=tayga-nat46 value=192.0.0.1
add key=TAYGA_MAP6 list=tayga-nat46 value=\
    fd46:c1a7::4
add key=TAYGA_MTU list=tayga-nat46 value=""
add key=TAYGA_PREF64 list=tayga-nat46 value=""
add key=TAYGA_WKPF_STRICT list=tayga-nat46 value=""
```

Content of `/tayga-nat46-mount/launch-clat.sh`:
```
## Launch tayga within a container


# Enable Forwarding
echo "Enabling IPv4 and IPv6 forwarding"
echo 1 > /proc/sys/net/ipv4/conf/all/forwarding
echo 1 > /proc/sys/net/ipv6/conf/all/forwarding
#echo 1 > /proc/sys/net/ipv6/conf/all/proxy_ndp <- No ndppd in Alpine though! Hardcoded ND in Mikrotik instead.

# Default environment variables
TAYGA_PREF64="${TAYGA_PREF64:-64:ff9b::/96}"
TAYGA_WKPF_STRICT="${TAYGA_WKPF_STRICT:-no}"
TAYGA_MTU="${TAYGA_MTU:-65535}"
TAYGA_LOG="${TAYGA_LOG:-drop reject icmp self dyn}"
#Default address for tayga s in the DS-Lite range for CLAT use
TAYGA_ADDR4="${TAYGA_ADDR:-192.0.0.2}"
#Must specify ADDR6 for clat
WILLEXIT=""
#if [ -z "$TAYGA_ADDR6" ]; then echo "TAYGA_ADDR6 must be set"; WILLEXIT="1"; fi
#Must specify MAP4 and MAP6
if [ -z "$TAYGA_MAP4" ]; then echo "TAYGA_MAP4 must be set"; WILLEXIT="1"; fi
if [ -z "$TAYGA_MAP6" ]; then echo "TAYGA_MAP6 must be set"; WILLEXIT="1"; fi

#Exit on validation error
if [ -n "$WILLEXIT" ]; then exit 1; fi

# Delete default v4 route if we have one
ip -4 route del default || true

# Generate tayga.conf file
cat << EOF > /app/tayga.conf
# tayga.conf
# This file is generated by launch-clat.sh

tun-device clat
wkpf-strict ${TAYGA_WKPF_STRICT}
ipv4-addr ${TAYGA_ADDR4}
#ipv6-addr ${TAYGA_ADDR6}
prefix ${TAYGA_PREF64}
log ${TAYGA_LOG}
map ${TAYGA_MAP4} ${TAYGA_MAP6}
EOF

# Make tunnel adapter
echo "Creating tunnel adapter"
/app/tayga -c /app/tayga.conf -d --mktun || exit 1

# Bring up the interface
echo "Bringing up the interface"
ip link set up dev clat
echo "Setting MTU to ${TAYGA_MTU}"
ip link set clat mtu ${TAYGA_MTU}
echo "Adding default route"
ip -4 address add ${TAYGA_MAP4} dev clat
ip -4 route add default dev clat
echo "Adding IPv6 map route"
ip -6 route add ${TAYGA_MAP6} dev clat
if [ -n "$TAYGA_GW4" ]; then
    echo "Adding IPv4 map route"
    ip -4 route add ${TAYGA_MAP4} via ${TAYGA_GW4}
fi

# Setup masquerading via nftables
nft add table nat
nft 'add chain nat postrouting { type nat hook postrouting priority 100 ; }'
nft add rule nat postrouting ip saddr 192.168.210.1 oifname clat snat to 192.0.0.1

# Start tayga
echo "Starting tayga"
# Use debug mode instead of syslog since containers log to stdout
/app/tayga -c /app/tayga.conf -d

# Delete tunnel adapter on exit
echo "Deleting tunnel adapter on exit"
ip link del clat
```

Static NDP entries here:
```
/ipv6 neighbor
add address=fd46:c1a7::2 interface=bridge-nat46
add address=fd46:c1a7::3 interface=bridge-nat46
add address=fd46:c1a7::4 interface=bridge-nat46
```

Do note that my current implementation is rather sloppy – I made use of NAT to translate all LAN source addresses to that of the router before forwarding the traffic to the container. And another NAT is applied to translate the router address to that of the container before the CLAT. One immediate future goal is to replace all these ugly NATs with a proper static map, as stipulated by the dedicated prefix model.

And yes the evil NAT rules are down here:
```
/interface list member
add comment="Tayga CLAT" interface=bridge-nat46 \
    list=LAN
/ip firewall filter
add action=accept chain=forward comment=\
    "Allow LAN-LAN" in-interface-list=LAN \
    out-interface-list=LAN
/ip firewall nat
add action=masquerade chain=srcnat \
    in-interface-list=LAN out-interface=bridge-nat46
/ipv6 firewall nat
add action=masquerade chain=srcnat in-interface=\
    bridge-nat46 out-interface-list=WAN
/ipv6 firewall filter
add action=accept chain=forward comment=\
    "Allow LAN-LAN" in-interface-list=LAN \
    out-interface-list=LAN
```

## Performance penalty?

Because of the double NAT, the routing performance is severely hampered. Testing shows ~50-70% throughput penalty compared to the direct NAT64 connection.
