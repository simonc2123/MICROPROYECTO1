#!/bin/bash

# 1. Configuración de Repositorios (Tu requisito de HTTP)
sudo sed -i 's/https/http/g' /etc/apt/sources.list

# 2. Esperar a que el sistema libere los bloqueos de APT (Evita el error de "Could not get lock")
echo "Esperando a que el gestor de paquetes esté libre..."
while sudo fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do sleep 3; done

# 3. Instalación de Dependencias
# Quitamos 'npm' porque el paquete 'nodejs' de Nodesource ya lo incluye (evita el conflicto)
sudo apt-get update
sudo apt-get install -y unzip wget build-essential nodejs

# 4. Instalación de Consul
echo "Instalando Consul..."
rm -f consul_1.15.4_linux_amd64.zip consul
wget --no-check-certificate http://releases.hashicorp.com/consul/1.15.4/consul_1.15.4_linux_amd64.zip

if [ -f "consul_1.15.4_linux_amd64.zip" ]; then
    unzip -o consul_1.15.4_linux_amd64.zip
    sudo mv consul /usr/local/bin/
    sudo chmod +x /usr/local/bin/consul
    echo "Consul instalado correctamente en /usr/local/bin/"
else
    echo "ERROR: Falló la descarga de Consul"
    exit 1
fi

# 5. Preparar la Aplicación Node.js
sudo mkdir -p /home/vagrant/app
sudo chown -R vagrant:vagrant /home/vagrant/app
cd /home/vagrant/app

# Instalamos las librerías necesarias para que la app se comunique con Consul
if [ ! -d "node_modules" ]; then
    sudo -u vagrant npm install consul express
fi

# 6. Detección dinámica de la IP (Red Privada 192.168.101.x)
IP_LOCAL=$(hostname -I | tr ' ' '\n' | grep '192.168.101' | head -n 1)

# 7. Configuración del Servicio Consul Agent (Systemd)
cat <<EOF | sudo tee /etc/systemd/system/consul-agent.service
[Unit]
Description=Consul Agent
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/consul agent -data-dir=/tmp/consul -node=$(hostname) -bind=$IP_LOCAL -retry-join=192.168.101.2 -enable-local-script-checks
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# 8. Configuración del Servicio de la App Node (Systemd)
cat <<EOF | sudo tee /etc/systemd/system/node-app.service
[Unit]
Description=NodeJS Application
After=consul-agent.service

[Service]
Type=simple
User=vagrant
WorkingDirectory=/home/vagrant/app
Environment=NODE_IP=$IP_LOCAL
ExecStart=/usr/bin/node /home/vagrant/app/index.js
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# 9. Activación y Arranque
echo "Reiniciando servicios..."
sudo systemctl daemon-reload
sudo systemctl enable consul-agent node-app

# Arrancamos Consul y esperamos a que el puerto 8500 esté activo
sudo systemctl restart consul-agent
echo "Esperando a que Consul Agent esté listo..."
sleep 5

# Arrancamos la App
sudo systemctl restart node-app

echo "¡Aprovisionamiento completado para $(hostname)!"