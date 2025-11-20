import React from 'react';
import ReactDOM from 'react-dom/client';
import App from './App'; // Importa nuestro componente principal

// Encuentra el div 'root' en public/index.html
const root = ReactDOM.createRoot(document.getElementById('root'));

// Renderiza la aplicación dentro de ese div
root.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);