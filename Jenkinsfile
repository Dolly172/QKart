
pipeline {
    agent any

    environment {
        BACKEND_IMAGE = "docker.io/library/qkart-backend:${BUILD_NUMBER}"
        FRONTEND_IMAGE = "docker.io/library/qkart-frontend:${BUILD_NUMBER}"
        K3S_BIN = "/usr/local/bin/k3s"
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out QKart source code'
                git branch: 'master',
                    url: 'https://github.com/Dolly172/QKart.git'
            }
        }


        stage('Build Images') {
            steps {
                sh '''
                    set -e

                    docker build -t "$BACKEND_IMAGE" ./backend
                    docker build -t "$FRONTEND_IMAGE" ./frontend
                '''
            }
        }

        stage('Import Images into K3s') {
            steps {
                sh '''
                    set -e

                    docker save "$BACKEND_IMAGE" -o backend-image.tar
                    docker save "$FRONTEND_IMAGE" -o frontend-image.tar

                    sudo -n "$K3S_BIN" ctr images import backend-image.tar
                    sudo -n "$K3S_BIN" ctr images import frontend-image.tar

                '''
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                sh '''
                    set -e

                    kubectl set image deployment/qkart-backend \
                        backend="$BACKEND_IMAGE"

                    kubectl set image deployment/qkart-frontend \
                        frontend="$FRONTEND_IMAGE"

                    kubectl rollout status deployment/qkart-backend \
                        --timeout=180s

                    kubectl rollout status deployment/qkart-frontend \
                        --timeout=180s
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    set -e

                    kubectl get deployments
                    kubectl get pods

                    curl -fsS http://localhost:30798/ > /dev/null
                    curl -fsS http://localhost:30798/api/v1/products > /dev/null

                    echo "QKart Kubernetes deployment verified successfully"
                '''
            }
        }
    }
}
