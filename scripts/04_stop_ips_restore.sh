#!/bin/bash
pkill -9 suricata 2>/dev/null || true
iptables -F FORWARD
iptables -P FORWARD ACCEPT
systemctl start ntopng
