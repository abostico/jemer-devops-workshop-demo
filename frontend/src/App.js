import React, { useState, useEffect } from 'react';
import { 
  Container, 
  CssBaseline, 
  Typography, 
  CircularProgress, 
  Alert, 
  Box, 
  Paper 
} from '@mui/material';
import { ThemeProvider, createTheme } from '@mui/material/styles';

// Un tema genérico simple
const theme = createTheme({
  palette: {
    mode: 'dark',
    primary: {
      main: '#90caf9',
    },
    background: {
      default: '#121212',
      paper: '#1e1e1e',
    },
  },
});

function App() {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  // Leer la versión de la app (inyectada en el build de React)
  // Nota: process.env.REACT_APP_VERSION, no window.env
  const appVersion = process.env.REACT_APP_VERSION || "local";

  useEffect(() => {
    // Leer la URL del backend desde el objeto 'window.env'
    // 'window.env' es creado por el archivo 'env.js' en tiempo de ejecución/despliegue
    const backendUrl = window.env?.REACT_APP_BACKEND_URL || 'http://localhost:8080';
    
    console.log(`Conectando a: ${backendUrl}/api/hello`);

    fetch(`${backendUrl}/api/hello`)
      .then(response => {
        if (!response.ok) {
          throw new Error('La respuesta de la red no fue OK');
        }
        return response.json();
      })
      .then(data => {
        setData(data);
        setLoading(false);
      })
      .catch(error => {
        console.error("Error al traer datos:", error);
        setError('Error: El backend no está disponible. ¿Levantaste el docker-compose?');
        setLoading(false);
      });
  }, []);

  return (
    <ThemeProvider theme={theme}>
      <CssBaseline />
      <Container maxWidth="sm">
        <Box sx={{ my: 4, textAlign: 'center' }}>
          <Typography variant="h4" component="h1" gutterBottom>
            Demo Workshop DevOps
          </Typography>
          <Paper sx={{ p: 3, mt: 3, backgroundColor: '#2a2a2a' }}>
            <Typography variant="h6" gutterBottom>
              Respuesta del Backend:
            </Typography>
            {loading && <CircularProgress />}
            {error && <Alert severity="error">{error}</Alert>}
            {data && (
              <Box sx={{ textAlign: 'left', mt: 2 }}>
                <Typography variant="body1">
                  <strong>Texto Estático:</strong> {data.static_text}
                </Typography>
                <Typography variant="body1" sx={{ mt: 1 }}>
                  <strong>Texto Dinámico:</strong> {data.dynamic_text}
                </Typography>
              </Box>
            )}
          </Paper>
          <Typography variant="caption" sx={{ mt: 3, display: 'block' }}>
            Versión del Frontend: {appVersion}
          </Typography>
        </Box>
      </Container>
    </ThemeProvider>
  );
}

export default App;