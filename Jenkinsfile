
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
                    docker build -t "$FRONTEND_IMAGE" .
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

                    echo "Waiting for QKart frontend and API to become healthy..."

                    for i in $(seq 1 12); do
                        if curl -fsS --max-time 5 http://localhost:30798/ > /dev/null &&
                           curl -fsS --max-time 5 http://localhost:30798/api/v1/products > /dev/null; then
                            echo "QKart frontend and API are responding successfully"
                            exit 0
                        fi

                        echo "Attempt $i failed. Retrying in 5 seconds..."
                        sleep 5
                    done

                    echo "QKart deployment verification failed after 12 attempts"
                    exit 1
                '''
            }
        }

        stage('Ansible Health Check') {
            steps {
                sh '''
                    set -e

                    echo "Running Ansible health checks..."

                    /usr/bin/ansible-playbook \
                        -i ansible/inventory.ini \
                        ansible/jenkins-health.yml
                '''
            }
        }
    }
}