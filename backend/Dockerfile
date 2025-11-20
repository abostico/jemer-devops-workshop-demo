# --- Dockerfile Multi-Stage (La forma correcta) ---
# Para la demo del Módulo 1: "Cómo optimizar nuestros builds"

# --- ETAPA 1: Build (Builder) ---
# Usamos una imagen completa de Node para construir
FROM node:24.5.0 AS builder

WORKDIR /usr/src/app

# Copiar solo package.json y package-lock.json
# Esto aprovecha el caché de Docker. ¡El paso clave de optimización!
COPY package*.json ./

# Instalar dependencias
RUN npm ci --only=production

# --- ETAPA 2: Run (Final) ---
# Usamos una imagen ligera solo para correr la app
FROM node:24.5.0-alpine

WORKDIR /usr/src/app

# Copiar las dependencias instaladas y el código desde la etapa 'builder'
COPY --from=builder /usr/src/app/node_modules ./node_modules
COPY --from=builder /usr/src/app/package*.json ./
COPY src ./src

# Exponer el puerto de la aplicación
EXPOSE 8080

# Comando para iniciar la aplicación
CMD [ "npm", "start" ]