# Proyecto Demo - Workshop DevOps
Este proyecto contiene el código para el frontend y backend de la aplicación de demo.

## Estructura 
* `/backend`: Aplicación Node.js (Express)
* `/frontend`: Aplicación React (CRA)
* `/.github/workflows`: Pipelines de CI/CD para GitHub Actions
* `/scripts`: Scripts para despliegues manuales

## Prueba local Sin Docker
1. **Backend**: `WELCOME_MESSAGE="Hello from Environment Variable" npm start &`
2. **Frontend**: `REACT_APP_BACKEND_URL=http://localhost:8080 npm run start`

## Prueba local Con Docker
### Build
1. **Backend**:  `docker build -t workshop-demo-backend -f backend/Dockerfile backend`
2. **Frontend**: `docker build -t workshop-demo-frontend -f frontend/Dockerfile frontend`

### Run
1. **Backend**:  `docker run -d --rm -p 8080:8080 -e WELCOME_MESSAGE="Hello from Environment Variable" workshop-demo-backend:latest`
2. **Frontend**: `docker run -d --rm -p 80:80 workshop-demo-frontend:latest`

### Test
1. **Backend**: `curl http://localhost:8080/api/hello`
2. **Frontend**: `curl http://localhost:80`


## Módulo 1: Docker
1. Asegúrate de tener Docker Desktop corriendo.
2. Abre una terminal en la raíz del proyecto.
3. Ejecuta: `docker-compose up --build`
4. Abre tu navegador en `http://localhost`.

El frontend (Nginx) corre en el puerto 80 y el backend (Node) en el 8080.

## Módulo 2: Despliegue Manual

### Backend
1. Configurar variables de entorno:
```bash
# ¡¡CAMBIAR ESTOS VALORES!!
export AWS_ACCESS_KEY_ID="ASIAAPIKEY"
export AWS_SECRET_ACCESS_KEY="SECRETACCESSKEY123"
export AWS_SESSION_TOKEN="LONGTOKEN"

export AWS_ACCOUNT_ID="123456789012"
export AWS_REGION="us-east-1"
export ECR_REPO_NAME="demo-backend"
export ECS_CLUSTER_NAME="mi-cluster-demo"
export ECS_SERVICE_NAME="mi-servicio-backend"
export ECS_TASK_DEFINITION_NAME="demo-backend-task" # Nombre de la familia de la task definition

# NO CAMBIAR ESTOS
export IMAGE_TAG=$(date +%Y%m%d%H%M%S)
export ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
export IMAGE_URI="${ECR_REGISTRY}/${ECR_REPO_NAME}:${IMAGE_TAG}"
export LATEST_URI="${ECR_REGISTRY}/${ECR_REPO_NAME}:latest"

echo "IMAGE_URI="$IMAGE_URI
echo "LATEST_URI="$LATEST_URI
```

2. Nos logueamos en ECR para subir las imágenes:
```bash
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin $ECR_REGISTRY
```

3. Buildear la imagen para AMD64:
```bash
cd backend
docker build -t ${ECR_REPO_NAME}:${IMAGE_TAG} -t ${ECR_REPO_NAME}:latest --platform linux/amd64 .
```

4. Tagear y pushear las imágenes a ECR:
```bash
docker tag $ECR_REPO_NAME:$IMAGE_TAG $IMAGE_URI
docker tag $ECR_REPO_NAME:$IMAGE_TAG $LATEST_URI
docker push $IMAGE_URI
docker push $LATEST_URI
```

5. Actualizamos la Task Definition para usar la última versión de la imagen subida.
Se puede hacer desde la consola de AWS o se pueden usar los siguientes comandos:
```bash
# Bajamos la versión más reciente de task definition
TASK_DEF_JSON=$(aws ecs describe-task-definition --task-definition $ECS_TASK_DEFINITION_NAME --region $AWS_REGION)
#Actualizamos el JSON con el tag de la versión que buildeamos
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
echo $NEW_TASK_DEF_JSON
# Enviamos el cambio de la task definition a ECS
NEW_TASK_DEF_ARN=$(aws ecs register-task-definition \
  --region $AWS_REGION \
  --family $ECS_TASK_DEFINITION_NAME \
  --cli-input-json "$NEW_TASK_DEF_JSON" \
  --query "taskDefinition.taskDefinitionArn" --output text)
```
 6. Actualizamos el service para que use la versión de task definition que acabamos de crear. 
 Se puede hacer desde la consola de AWS o se puede usar el siguiente comando:
 ```bash
aws ecs update-service 
  --region $AWS_REGION \
  --cluster $ECS_CLUSTER_NAME \
  --service $ECS_SERVICE_NAME \
  --task-definition $NEW_TASK_DEF_ARN
 ```

### Frontend
1. Configurar las variables de entorno
```bash
# ¡¡CAMBIAR ESTOS VALORES!!
export S3_BUCKET_NAME="mi-bucket-de-frontend-demo-xyz"
export CLOUDFRONT_DISTRIBUTION_ID="E123ABCDEF456"
export REACT_APP_BACKEND_URL="https://api.mi-dominio.com" # URL del backend en ECS

# NO CAMBIAR ESTOS
export APP_VERSION="manual-$(date +%Y%m%d%H%M%S)"
```

2. Compilar el proyecto React
```bash
cd frontend # entramos al directorio frontend
npm install
REACT_APP_VERSION=${APP_VERSION} npm run build
```

3. Crear el archivo de configuración 'env.js'
```bash
# Creamos el archivo de configuración en el directorio de build
echo "window.env = { REACT_APP_BACKEND_URL: '${REACT_APP_BACKEND_URL}' }" > build/env.js
```

4. Subir archivos a S3
```bash
aws s3 sync build s3://$S3_BUCKET_NAME --delete
```

3. Invalidamos cache de CloudFront
```bash
aws cloudfront create-invalidation \
  --distribution-id $CLOUDFRONT_DISTRIBUTION_ID \
  --paths "/*"
```

### Scripts de despliegue
También se pueden usar los scripts. Configurar las variables en los scripts:
* `scripts/deploy-frontend.sh`: Despliega el frontend a S3/CloudFront.
* `scripts/deploy-backend.sh`: Despliega el backend a ECS/ECR.

*Nota: El script `deploy-backend.sh` requiere `jq` (https://stedolan.github.io/jq/) para manipular el JSON de la Task Definition.*

## Módulo 3: CI/CD
Configura los siguientes secretos en tu repositorio de GitHub (`Settings > Secrets and variables > Actions`):
* `AWS_ACCESS_KEY_ID`
* `AWS_SECRET_ACCESS_KEY`
* `AWS_ACCOUNT_ID`
* `S3_BUCKET_NAME`
* `CLOUDFRONT_DISTRIBUTION_ID`
* `REACT_APP_BACKEND_URL` (la URL pública de tu API en ECS, ej: `https://api.mi-dominio.com`)

Al hacer `push` a `main` en las carpetas `frontend` o `backend`, los pipelines se dispararán automáticamente.