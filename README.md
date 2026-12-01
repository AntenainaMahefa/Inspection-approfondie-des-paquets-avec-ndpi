# P06 - Inspection Approfondie des Paquets (DPI) avec nDPI, ntopng et Suricata

Projet de veille technologique (L2 RSI) démontrant l'analyse applicative de couche 7 (OSI), la supervision graphique du trafic chiffré et le blocage applicatif en mode IPS.

---

## 1. Schéma d'Architecture du Laboratoire

```text
+-------------------------------------------------------------------+

|                        INTERNET (WAN)                             |
+---------------------------------+---------------------------------+
                                  |
                            [ens33 - DHCP]
                                  |
+---------------------------------v---------------------------------+

|  VM1 : pcdemah (Ubuntu Server - Passerelle NAT & Sonde DPI/IPS)   |
|  - Moteur nDPI + ndpiReader                                       |
|  - Supervision Web : ntopng (http://192.168.203.10:3000)          |
|  - IPS Inline : Suricata 9.0.0-dev + plugin ndpi.so (NFQUEUE 0)   |
+---------------------------------+---------------------------------+
                                  |
                    [ens38 : 192.168.203.10/24]
                          (VMnet2 Host-Only)
                                  |
                    [ens33 : 192.168.203.2/24]
+---------------------------------v---------------------------------+

|  VM2 : cliente (Ubuntu Desktop - Poste Client)                    |
|  - Génération de trafic (Firefox : YouTube, Wikipedia, curl)      |
|  - Capture réseau : Wireshark (.pcap)                             |
+-------------------------------------------------------------------+
```

---

## 2. Procédure d'Installation Complète

### Étape 1 : Déploiement de la passerelle NAT et des outils (Automatisé)
```bash
git clone https://github.com
cd P06-Inspection-approfondie-des-paquets-avec-ndp
sudo bash scripts/01_setup_nat_gateway.sh
```

### Étape 2 : Compilation et installation de nDPI (Manuel)
```bash
sudo apt update && sudo apt install -y build-essential git autoconf automake libtool pkg-config libpcap-dev libjson-c-dev libnuma-dev libpcre2-dev libmaxminddb-dev librrd-dev
git clone https://github.com /root/nDPI
cd /root/nDPI && ./autogen.sh && ./configure && make -j\$(nproc) && sudo make install && sudo ldconfig
```

### Étape 3 : Installation et configuration de ntopng (ou via Docker Compose)
* **Option A (Installation native sur Ubuntu) :**
  ```bash
  sudo apt install -y ntopng redis-server
  sudo cp configs/ntopng/ntopng.conf /etc/ntopng.conf
  sudo systemctl restart redis-server ntopng
  ```
* **Option B (Déploiement conteneurisé via Docker Compose) :**
  ```bash
  docker compose up -d
  ```
* **Accès interface graphique :** `http://192.168.203.10:3000`

### Étape 4 : Déploiement des règles Suricata + nDPI
```bash
sudo cp configs/suricata/local.rules /etc/suricata/rules/local.rules
sudo suricata -T -c /etc/suricata/suricata.yaml
```

---

## 3. Tests de Validation et Démonstration Fonctionnelle

1. **Analyse de capture `.pcap` et trafic chiffré (ETA / JA4) :**
   ```bash
   ndpiReader -i capture_test.pcap -v 2
   ```
2. **Détection de protocole interne personnalisé (`protos.txt`) :**
   ```bash
   ndpiReader -i ens38 -p configs/ndpi/protos.txt -s 15
   ```
3. **Activation du blocage applicatif IPS (Blocage YouTube) :**
   ```bash
   sudo bash scripts/03_demo_ips_block.sh
   tail -f /var/log/suricata/fast.log
   ```
4. **Restauration du réseau :**
   ```bash
   sudo bash scripts/04_stop_ips_restore.sh
   ```

---

