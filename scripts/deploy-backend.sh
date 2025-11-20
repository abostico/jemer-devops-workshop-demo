#!/bin/bash
# set -e # Salir si un comando falla
SCRIPT_DIR=$(dirname "$(readlink -f "$0")")
BACKEND_DIR=$SCRIPT_DIR/../backend

# --- Script para Despliegue Manual del Backend a ECS ---
# Este script simula los pasos del Módulo 2.

# --- Configuración ---
# ¡¡CAMBIAR ESTOS VALORES!!
AWS_ACCOUNT_ID="123456789012"
AWS_REGION="us-east-1"
ECR_REPO_NAME="demo-backend"
ECS_CLUSTER_NAME="mi-cluster-demo"
ECS_SERVICE_NAME="mi-servicio-backend"
ECS_TASK_DEFINITION_NAME="demo-backend-task" # Nombre de la familia de la task definition

echo "Iniciando despliegue del Backend..."

# --- 1. Generar un tag único para la imagen ---
# NO CAMBIAR ESTOS
IMAGE_TAG=$(date +%Y%m%d%H%M%S)
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
IMAGE_URI="${ECR_REGISTRY}/${ECR_REPO_NAME}:${IMAGE_TAG}"
LATEST_URI="${ECR_REGISTRY}/${ECR_REPO_NAME}:latest"

echo "Nuevo tag de imagen: ${IMAGE_TAG}"

# --- 2. Autenticar Docker con ECR ---
echo "Paso 1: Autenticando con ECR..."
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin $ECR_REGISTRY

# --- 3. Buildear la imagen de Docker ---
echo "Paso 2: Construyendo la imagen Docker..."
docker build \
  -t ${ECR_REPO_NAME}:${IMAGE_TAG} -t ${ECR_REPO_NAME}:latest \
  --platform linux/amd64 \
  -f ${BACKEND_DIR}/Dockerfile ${BACKEND_DIR}

# --- 4. Subir la imagen a ECR ---
echo "Paso 3: Subiendo la imagen a ECR..."
docker tag $ECR_REPO_NAME:$IMAGE_TAG $IMAGE_URI
docker tag $ECR_REPO_NAME:$IMAGE_TAG $LATEST_URI
docker push $IMAGE_URI
docker push $LATEST_URI

echo "Imagen subida a ${IMAGE_URI}"

# --- 5. Actualizar la Task Definition ---
echo "Paso 4: Actualizando la Task Definition..."

# Obtener la definición de la task definition actual
TASK_DEF_JSON=$(aws ecs describe-task-definition --task-definition $ECS_TASK_DEFINITION_NAME --region $AWS_REGION)

# Crear una nueva definición de task, actualizando solo la imagen
# Esto es complejo, por eso se usan herramientas como `jq` o se hace en CI/CD
# Para la demo, asumimos que el contenedor se llama 'demo-backend-container'

# Usamos `jq` para manipular el JSON (requiere `jq` instalado)
# Omitimos campos no necesarios para el register
NEW_TASK_DEF_JSON=$(echo $TASK_DEF_JSON | jq --arg IMAGE_URI "$IMAGE_URI" '
  .taskDefinition | 
  .containerDefinitions[0].image = $IMAGE_URI | 
  {
    family: .family,
    taskRoleArn: .taskRoleArn,
    executionRoleArn: .executionRoleArn,
    networkMode: .networkMode,
    containerDefinitions: .containerDefinitions,
    requiresCompatibilities: .requiresCompatibilities
  }
')

# Registrar la nueva versión de la task definition
NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
  --region $AWS_REGION \
  --family $ECS_TASK_DEFINITION_NAME \
  --cli-input-json "$NEW_TASK_DEF_JSON" \
  --query "taskDefinition.taskDefinitionArn" --output text)

echo "Nueva Task Definition registrada: ${NEW_TASK_DEF_ARN}"

# --- 6. Actualizar el Servicio de ECS ---
echo "Paso 5: Actualizando el servicio de ECS..."
aws ecs update-service \
  --region $AWS_REGION \
  --cluster $ECS_CLUSTER_NAME \
  --service $ECS_SERVICE_NAME \
  --task-definition $NEW_TASK_DEF_ARN

echo "¡Despliegue del Backend iniciado! Monitorea el servicio en la consola de ECS."