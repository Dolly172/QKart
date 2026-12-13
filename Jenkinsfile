
pipeline {
    agent any

    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out QKart source code'
                git branch: 'master',
                    url: 'https://github.com/Dolly172/QKart.git'
            }
        }

        stage('Build and Deploy') {
            steps {
                echo 'Building and deploying QKart'

                sh '''
                    set -e

                    cp /opt/qkart/backend/.env backend/.env

                    docker compose -p qkart build
                    docker compose -p qkart up -d
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    set -e

                    docker compose -p qkart ps
                    curl -fsS http://localhost/
                    curl -fsS http://localhost/api/v1/products > /dev/null

                    echo "QKart deployment verified successfully"
                '''
            }
        }
    }
}
