const express = require('express');
const { exec } = require('child_process');
const Consul = require('consul');

const app = express();
const port = process.env.PORT || 3000;

// Configuración de Consul
const consul = new Consul({
  host: '192.168.101.2', // IP del Load Balancer (donde corre el Consul Server)
  port: 8500
});

// Obtener IP de la interfaz eth1 (la red privada de Vagrant)
exec("hostname -I | awk '{print $2}'", (error, stdout) => {
  const ip = stdout.trim();
  const serviceId = `web-${ip}-${port}`;

  // Registro del servicio en Consul
  consul.agent.service.register({
    name: 'mymicroservice',
    id: serviceId,
    address: ip,
    port: parseInt(port),
    check: {
      http: `http://${ip}:${port}/health`,
      interval: '10s'
    }
  }, (err) => {
    if (err) throw err;
    console.log(`Servicio registrado: ${serviceId} en ${ip}:${port}`);
  });

  // Ruta principal
  app.get('/', (req, res) => {
    res.send(`Hola desde el servidor en ${ip}:${port}`);
  });

  // Ruta de salud para Consul
  app.get('/health', (req, res) => {
    res.status(200).send('OK');
  });

  app.listen(port, () => {
    console.log(`Aplicación corriendo en puerto ${port}`);
  });
});