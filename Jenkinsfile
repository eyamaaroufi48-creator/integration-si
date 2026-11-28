
pipeline {
    agent any

    stages {
        stage('Checkout') {
            steps {
                echo 'Starting deployment pipeline...'
                checkout scm
            }
        }

        stage('Build Nginx Image') {
            steps {
                sh 'docker build -t bis-nginx-deploy ./nginx'
            }
        }

        stage('Deploy New Nginx Container') {
            steps {
                sh '''
                    docker rm -f nginx-deployed || true

                    docker run -d \
                        --name nginx-deployed \
                        --network bis_network \
                        -p 8085:80 \
                        bis-nginx-deploy
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh 'docker ps --filter name=nginx-deployed'
                echo 'Deployment completed!'
            }
        }
    }
}
