# --- Dockerfile Multi-Stage (La forma correcta para S3/Nginx) ---

# --- ETAPA 1: Build (React) ---
FROM node:24-alpine AS build

WORKDIR /app

# 1. Definir el argumento de build
# Le damos un valor por defecto para builds locales
ARG REACT_APP_VERSION=local-build

# 2. Copiar solo package.json para cachear las dependencias
COPY package.json ./
RUN npm install

# 3. Copiar el resto del código y buildear
COPY . .
# 4. Usar el ARG al momento del build
# Create React App tomará automáticamente cualquier variable que empiece con REACT_APP_
RUN REACT_APP_VERSION=${REACT_APP_VERSION} npm run build

# --- ETAPA 2: Serve (Nginx) ---
FROM nginx:1.29-alpine

# Copiar los archivos estáticos buildeados desde la etapa 'build'
COPY --from=build /app/build /usr/share/nginx/html

# Copiar nuestra configuración personalizada de Nginx
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Nginx corre en el puerto 80 por defecto
EXPOSE 80

# Comando para iniciar Nginx
CMD ["nginx", "-g", "daemon off;"]