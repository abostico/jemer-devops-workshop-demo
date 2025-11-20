// Cargar variables de entorno (para desarrollo local)
require('dotenv').config();
const express = require('express');
const cors = require('cors'); // Importar cors

const app = express();
// El puerto 8080 es estándar para contenedores de aplicaciones
const PORT = process.env.PORT || 8080;

// Habilitar CORS para que el frontend (en otro dominio/puerto) pueda llamar
app.use(cors());

// --- Textos de la Demo ---

// 1. Texto estático que cambiaremos en el código para una demo de CI/CD
const staticText = "¡Hola Taller de DevOps! (v1 - desde el código)";

// 2. Texto dinámico que cambiaremos en ECS sin redesplegar
const dynamicText = process.env.WELCOME_MESSAGE || "El mensaje dinámico no está configurado.";

// --- Endpoint de la Demo ---
app.get('/api/hello', (req, res) => {
  console.log("Petición recibida en /api/hello");
  res.json({
    static_text: staticText,
    dynamic_text: dynamicText
  });
});

app.listen(PORT, () => {
  console.log(`Backend escuchando en el puerto ${PORT}`);
});