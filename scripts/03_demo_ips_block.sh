#!/bin/bash
set -e
systemctl stop ntopng
iptables -F FORWARD
iptables -I FORWARD -j NFQUEUE --queue-num 0
suricata -c /etc/suricata/suricata.yaml -q 0 -D
