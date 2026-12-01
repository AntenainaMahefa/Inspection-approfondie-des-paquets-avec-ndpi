#!/bin/bash
set -e
echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-nat.conf
sysctl --system
iptables -P FORWARD ACCEPT
iptables -t nat -F
iptables -t nat -A POSTROUTING -s 192.168.203.0/24 -o ens33 -j MASQUERADE
