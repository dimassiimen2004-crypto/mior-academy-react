
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        DOCKER_PATH = 'C:\\Users\\LENOVO\\AppData\\Local\\Programs\\DockerDesktop\\resources\\bin'
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Checking out develop branch...'
                checkout scm
                bat 'git branch'
            }
        }

        stage('Setup') {
            steps {
                echo 'Checking required tools...'

                bat '''
    set "PATH=%DOCKER_PATH%;%PATH%"
    docker version
    docker compose version
'''

                bat '''
                    if not exist artifacts mkdir artifacts
                '''
            }
        }

        
        stage('Build') {
            parallel {
                stage('Build with Node 18') {
                    steps {
                        echo 'Building with Node 18...'
                        bat '''
                            set "PATH=%DOCKER_PATH%;%PATH%"
                            docker build --progress=plain --build-arg NODE_VERSION=18 -t mior-backend:node18 ./backend > artifacts\\backend-node18.log 2>&1
                            if errorlevel 1 exit /b 1
                            docker build --progress=plain --build-arg NODE_VERSION=18 -t mior-frontend:node18 ./frontend > artifacts\\frontend-node18.log 2>&1
                            if errorlevel 1 exit /b 1
                        '''
                    }
                }

                stage('Build with Node 20') {
                    steps {
                        echo 'Building with Node 20...'
                        bat '''
                            set "PATH=%DOCKER_PATH%;%PATH%"
                            docker build --progress=plain --build-arg NODE_VERSION=20 -t mior-backend:node20 ./backend > artifacts\\backend-node20.log 2>&1
                            if errorlevel 1 exit /b 1
                            docker build --progress=plain --build-arg NODE_VERSION=20 -t mior-frontend:node20 ./frontend > artifacts\\frontend-node20.log 2>&1
                            if errorlevel 1 exit /b 1
                        '''
                    }
                }
            }
        }
        
        stage('Run (Docker)') {
            steps {
                echo 'Starting application with Docker Compose...'
                bat '''
                    set "PATH=%DOCKER_PATH%;%PATH%"
                    docker compose -p mior-ci up -d --build > artifacts\\docker-run.log 2>&1
                    if errorlevel 1 exit /b 1
                    docker compose -p mior-ci ps
                '''
            }
        }
        
        stage('Smoke Test') {
            steps {
                echo 'Testing Backend and Frontend...'

                catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
                    powershell '''
                        $failed = 0
                        $log = @()

                        $log += "Testing Backend..."

                        try {
                            Invoke-WebRequest http://localhost:3999/health -UseBasicParsing -TimeoutSec 30 | Out-Null
                            $log += "BACKEND: PASSED"
                        } catch {
                            $log += "BACKEND: FAILED"
                            $failed = 1
                        }

                        $log += "Testing Frontend..."

                        try {
                            Invoke-WebRequest http://localhost:8081/ -UseBasicParsing -TimeoutSec 30 | Out-Null
                            $log += "FRONTEND: PASSED"
                        } catch {
                            $log += "FRONTEND: FAILED"
                            $failed = 1
                        }

                        if ($failed -eq 0) {
                            $log += "RESULT: PASSED"
                        } else {
                            $log += "RESULT: FAILED"
                        }

                        $log | Tee-Object -FilePath "artifacts\\smoke-test-result.txt"

                        if ($failed -ne 0) {
                            exit 1
                        }
                    '''
                }
            }
        }


        stage('Archive Artifacts') {
            steps {
                echo 'Archiving build logs and test results...'

                bat '''
                    echo Pipeline: %BUILD_TAG% > artifacts\\pipeline-report.txt
                    echo Branch: develop >> artifacts\\pipeline-report.txt
                    echo Build Number: %BUILD_NUMBER% >> artifacts\\pipeline-report.txt
                '''

                archiveArtifacts artifacts: 'artifacts/**', allowEmptyArchive: false
            }
        }
    }

    post {
        always {
            echo 'Cleaning up Docker containers...'

            bat '''
                set "PATH=%DOCKER_PATH%;%PATH%"
                docker compose -p mior-ci down
            '''
        }

        success {
            echo 'PIPELINE RESULT: PASSED'
        }

        failure {
            echo 'PIPELINE RESULT: FAILED'
        }
    }
}




