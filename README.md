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

### 3.1 Capture réseau (Wireshark) et analyse hors ligne (`.pcap`)
1. **Sur VM2 (`cliente`) — Capturer et transférer le trafic :**
   ```bash
   wireshark &
   # Sélectionner ens33, générer du trafic (YouTube, Wikipedia), arrêter et enregistrer sous /home/cliente/capture_test.pcap
   scp /home/cliente/capture_test.pcap ndpi@192.168.203.10:~/
   ```
2. **Sur VM1 (`pcdemah`) — Analyser la capture avec `ndpiReader` :**
   ```bash
   ndpiReader -i /home/ndpi/capture_test.pcap -v 2 > /home/ndpi/bilan_capture.txt
   cat /home/ndpi/bilan_capture.txt
   ```

### 3.2 Analyse du trafic en temps réel et trafic chiffré (ETA / JA4)
1. **Sur VM1 (`pcdemah`) — Écouter en direct l'interface interne `ens38` pendant 30 secondes :**
   ```bash
   ndpiReader -i ens38 -s 30 -v 2
   ```
2. **Sur VM2 (`cliente`) — Générer du trafic applicatif chiffré :**
   ```bash
   curl -I https://www.youtube.com
   curl -I https://www.facebook.com
   curl -I https://www.whatsapp.com
   curl -I https://netflix.com
   ```

### 3.3 Détection de protocoles personnalisés (`protos.txt`)
1. **Sur VM1 (`pcdemah`) — Simuler une application interne sur le port `9090` et lancer la détection :**
   ```bash
   python3 -m http.server 9090 &
   ndpiReader -i ens38 -p configs/ndpi/protos.txt -s 30 -v 1
   ```
2. **Sur VM2 (`cliente`) — Interroger l'application interne et le domaine de test :**
   ```bash
   curl -I http://192.168.203.10:9090
   curl -I http://example.com
   ```
   *(Nettoyage sur VM1 après le test : `pkill -f "http.server"`)*

### 3.4 Supervision graphique avec `ntopng`
1. **Sur VM1 (`pcdemah`) — Vérifier l'écoute sur le port TCP `3000` :**
   ```bash
   ss -tulnp | grep 3000
   ```
2. **Sur VM2 (`cliente`) — Accéder au tableau de bord web :**
   * Ouvrir Firefox sur **`http://192.168.203.10:3000`** et consulter les vues *Active Flows* (`SSL.YouTube`, `SSL.Wikipedia`) et *Hosts*.

### 3.5 Blocage applicatif en mode IPS (Suricata + nDPI)
1. **Sur VM1 (`pcdemah`) — Activer le filtrage `NFQUEUE` et observer les logs en direct :**
   ```bash
   sudo bash scripts/03_demo_ips_block.sh
   tail -f /var/log/suricata/fast.log
   ```
2. **Sur VM2 (`cliente`) — Vérifier le filtrage sélectif :**
   * `https://www.youtube.com` → **Bloqué (`[Drop]`)**
   * `https://wikipedia.org` → **Autorisé**
3. **Sur VM1 (`pcdemah`) — Restaurer le réseau :**
   ```bash
   sudo bash scripts/04_stop_ips_restore.sh
   ```



