#!/bin/bash
# set -e # Salir si un comando falla

# --- Configuración ---
# ¡¡CAMBIAR ESTOS VALORES!!
S3_BUCKET_NAME="mi-bucket-de-frontend-demo-xyz"
CLOUDFRONT_DISTRIBUTION_ID="E123ABCDEF456"
REACT_APP_BACKEND_URL="https://api.mi-dominio.com" # URL del backend en ECS
# NO CAMBIAR ESTOS
APP_VERSION="manual-$(date +%Y%m%d%H%M%S)"

echo "Iniciando despliegue del Frontend..."

# --- 1. Compilar el proyecto React (Pasando el ARG de build) ---
echo "Paso 1: Compilando la aplicación React (Versión: $APP_VERSION)..."
cd ../frontend
npm install
# Así es como pasamos el argumento al build de React
REACT_APP_VERSION=${APP_VERSION} npm run build
cd ../scripts

echo "Build de React completado."

# --- 2. Crear el archivo de configuración 'env.js' ---
echo "Paso 2: Creando archivo env.js..."
BUILD_DIR="../frontend/build"
# Creamos el archivo de configuración en el directorio de build
echo "window.env = { REACT_APP_BACKEND_URL: '${REACT_APP_BACKEND_URL}' }" > $BUILD_DIR/env.js

echo "Archivo env.js creado con la URL del backend."

# --- 3. Sincronizar archivos con S3 ---
echo "Paso 3: Sincronizando archivos con S3 (Bucket: $S3_BUCKET_NAME)..."
# Sincronizamos todo, incluyendo nuestro nuevo env.js
aws s3 sync $BUILD_DIR s3://$S3_BUCKET_NAME --delete

echo "Sincronización con S3 completada."

# --- 4. Invalidar caché de CloudFront ---
echo "Paso 4: Invalidando caché de CloudFront..."
# Invalidamos todo
aws cloudfront create-invalidation \
  --distribution-id $CLOUDFRONT_DISTRIBUTION_ID \
  --paths "/*"

echo "¡Despliegue del Frontend completado!"