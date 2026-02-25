#!/bin/bash
sudo sed -i 's/https/http/g' /etc/apt/sources.list
sudo apt-get update
sudo apt-get install -y haproxy unzip wget

# Instalar Consul
wget --no-check-certificate http://releases.hashicorp.com/consul/1.15.4/consul_1.15.4_linux_amd64.zip
unzip consul_1.15.4_linux_amd64.zip
sudo mv consul /usr/local/bin/

# Configurar HAProxy (Igual al anterior)
cat <<EOF | sudo tee /etc/haproxy/haproxy.cfg
global
    log /dev/log local0
defaults
    mode http
    timeout connect 5000
    timeout client 50000
    timeout server 50000
    errorfile 503 /etc/haproxy/errors/503.http
frontend http_front
    bind *:80
    default_backend web_servers
backend web_servers
    balance roundrobin
    server web1 192.168.101.3:3000 check
    server web2 192.168.101.4:3000 check
listen stats
    bind *:1936
    stats enable
    stats uri /
    stats auth admin:admin
EOF

# Página error 503
sudo mkdir -p /etc/haproxy/errors/
echo -e "HTTP/1.0 503 Service Unavailable\r\nContent-Type: text/html\r\n\r\n<html><body><h1>Error 503: Servicio No Disponible</h1><p>Los dos servidores que existen para este servicio estan presentando fallas</p></body></html>" | sudo tee /etc/haproxy/errors/503.http
sudo systemctl restart haproxy

# CREAR SERVICIO PARA CONSUL SERVER
cat <<EOF | sudo tee /etc/systemd/system/consul.service
[Unit]
Description=Consul Service Discovery
After=network.target

[Service]
ExecStart=/usr/local/bin/consul agent -server -bootstrap-expect=1 -data-dir=/tmp/consul -node=lb -bind=192.168.101.2 -client=0.0.0.0 -ui
Restart=always

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable consul
sudo systemctl start consul