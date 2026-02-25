Vagrant.configure("2") do |config|
  # Configuración global para evitar errores de Guest Additions
  if Vagrant.has_plugin? "vagrant-vbguest"
    config.vbguest.no_install = true
    config.vbguest.auto_update = false
  end

  config.vm.box = "prueba-vagrant/mynewbox"
  config.vm.box_version = "0.0.2"

  # --- 1. Nodo Balanceador (HAProxy + Consul Server) ---
  config.vm.define :lb do |lb|
    lb.vm.network :private_network, ip: "192.168.101.2"
    lb.vm.hostname = "loadbalancer"
    lb.vm.provision "shell", path: "haproxy.sh"
  end

  # --- 2. Servidor Web 1 (NodeJS + Consul Agent) ---
  config.vm.define :web1 do |web1|
    web1.vm.network :private_network, ip: "192.168.101.3"
    web1.vm.hostname = "web1"
    web1.vm.synced_folder ".", "/home/vagrant/app"
    web1.vm.provision "shell", path: "servidores.sh"
  end

  # --- 3. Servidor Web 2 (NodeJS + Consul Agent) ---
  config.vm.define :web2 do |web2|
    web2.vm.network :private_network, ip: "192.168.101.4"
    web2.vm.hostname = "web2"
    web2.vm.synced_folder ".", "/home/vagrant/app"
    web2.vm.provision "shell", path: "servidores.sh"
  end
end