# Tests de Validation (Projet P06)

- **Passerelle NAT (VM2 -> VM1) :** `ping -c 2 youtube.com` -> `0% packet loss` via `192.168.203.10`.
- **Analyse DPI (`ndpiReader`) :** Identification des protocoles L7 (`TLS`, `YouTube`, `Google`, `DNS`), extraction SNI et empreintes JA4.
- **Supervision graphique (`ntopng`) :** Accès sur `http://192.168.203.10:3000` (interface `ens38`).
- **Blocage IPS Suricata + nDPI :** Règle `drop ... ndpi-protocol:YouTube` validée (`[Drop]` dans `/var/log/suricata/fast.log`).
