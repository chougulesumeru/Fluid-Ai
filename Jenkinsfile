// create a jenkins pipeline
pipeline {
    agent any 

    environment {
        APP_NAME = 'demo-app'
        IMAGE_TAG = '${BUILD_NUMBER}'
        NAMESPACE = 'demo'
    }

    stages{
        stage('Checkout'){
            steps{
                echo 'Pulling source code....'
                checkout scm
            }
        }

        stage('Build docker image'){
            steps{
                echo 'Building image: ${APP_NAME}:${IMAGE_TAG}....'
                sh '''
                   eval $(minikube docker-env)
                   docker build -t ${APP_NAME}:${IMAGE_TAG} .
                   docker tag ${APP_NAME}:%{IMAGE_TAG} ${APP_NAME}:latest
                '''
            }
        }

        stage('verify image'){
            steps{
                sh '''
                   eval $(minikube docker-env)
                   docker images | grep demo-app
                '''
            }
        }

        stage('Deploy to Kubernetes'){
            steps{
                echo 'Applying kubernetes manifests'
                sh '''
                    kubectl apply -f k8s/namespace.yml
                    kubectl apply -f k8s/postgres-secret.yml
                    kubectl apply -f k8s/postgres.yml
                    kubectl apply -f k8s/postgres-service.yml

                    kubectl rollout status deployment/postgres-deployment -n ${NAMESPACE}
                    kubectl apply -f k8s/app_deployment.yml
                    kubectl apply -f k8s/app_service.yml
                '''
            }
        }

        stage('Deploy to kubernetes'){
            steps{
                echo 'Updating deployment to use image tag'
                sh '''
                    kubectl set image deployment/${APP_NAME} ${APP_NAME}=${APP_NAME}:${IMAGE_TAG} -n ${NAMESPACE}
                    kubectl rollout status deployment/${APP_NAME} - n ${NAMESPACE} 
                '''
            }
        }

        stage('Smoke Test'){
            steps{
                echo 'Running smoke test...'
                sh '''
                    sleep 5
                    MINIKUBE_IP= ${minikube ip}
                    STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://${MINIKUBE_IP}:30080/health)
                    if [ "$STATUS" = "200" ]; then
                        echo "SUCCESS: App is healthy"
                    else
                        echo "FAILED: Got HTTP $STATUS"
                        exit 1
                    fi
                '''
            }
        }
    }

    post {
        success {
            echo 'Pipeline completed.'
        }
        failure {
            echo 'Pipeline failed. Rolling back....'
            sh 'kubectl rollout undo deployment/app-deployment -n demo || true'
        }
    }
}