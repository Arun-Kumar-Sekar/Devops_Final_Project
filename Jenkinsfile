pipeline {
    agent any

    environment {
        CONTAINER_ID   = ''                                   // filled in by the Run stage
        SUM_PY_PATH    = "${WORKSPACE}\\sum.py"
        DIR_PATH       = "${WORKSPACE}"
        TEST_FILE_PATH = "${WORKSPACE}\\test_variables.txt"
        IMAGE_NAME     = 'devops-sum'
        DOCKERHUB_REPO = 'sekararunkumar/devops-sum'
    }

    stages {
        stage('Build') {
            steps {
                script {
                    if (!fileExists(SUM_PY_PATH)) {
                        error "sum.py not found: ${SUM_PY_PATH}"
                    }
                }
                bat 'docker build -t %IMAGE_NAME% "%DIR_PATH%"'
                bat 'docker image inspect --format "Image built: {{.Id}}" %IMAGE_NAME%'
            }
        }

        stage('Run') {
            steps {
                script {
                    def output = bat(script: '@docker run -d %IMAGE_NAME%', returnStdout: true)
                    def lines = output.trim().split('\n')
                    // Plain assignment: a variable declared in environment {} cannot
                    // be changed afterwards with env.CONTAINER_ID = ...
                    CONTAINER_ID = lines[-1].trim()

                    def running = bat(script: "@docker inspect -f {{.State.Running}} ${CONTAINER_ID}", returnStdout: true).trim()
                    if (running != 'true') {
                        error "Container ${CONTAINER_ID} is not running"
                    }
                    echo "Container is running: ${CONTAINER_ID}"
                }
            }
        }

        stage('Test') {
            steps {
                script {
                    def testLines = readFile(TEST_FILE_PATH).split('\n')
                    def summary = []
                    def failed = 0

                    for (line in testLines) {
                        if (!line.trim()) {
                            continue
                        }
                        def vars = line.trim().split(/\s+/)   // handles extra spaces and CRLF
                        def arg1 = vars[0]
                        def arg2 = vars[1]
                        def expectedSum = vars[2].toDouble()

                        def output = bat(script: "@docker exec ${CONTAINER_ID} python /app/sum.py ${arg1} ${arg2}", returnStdout: true)
                        def result = output.trim().split('\n')[-1].trim().toDouble()

                        // Tolerance: 1.1 + 2.2 gives 3.3000000000000003 in floating point
                        def diff = result - expectedSum
                        def passed = diff > -0.000001 && diff < 0.000001
                        def message = "${passed ? 'PASS' : 'FAIL'}: ${arg1} + ${arg2} = ${result} (expected ${expectedSum})"
                        echo message
                        summary.add(message.toString())
                        if (!passed) {
                            failed++
                        }
                    }

                    echo "TEST SUMMARY\n" + summary.join('\n') + "\n${summary.size() - failed}/${summary.size()} tests passed"
                    if (summary.isEmpty() || failed > 0) {
                        error "Tests failed: ${failed} of ${summary.size()}"
                    }
                }
            }
        }

        stage('Deploy') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'dockerhub-credentials',
                                                  usernameVariable: 'DOCKERHUB_USER',
                                                  passwordVariable: 'DOCKERHUB_TOKEN')]) {
                    bat '@echo %DOCKERHUB_TOKEN%| docker login -u %DOCKERHUB_USER% --password-stdin'
                }
                bat 'docker tag %IMAGE_NAME% %DOCKERHUB_REPO%:latest'
                bat 'docker push %DOCKERHUB_REPO%:latest'
                // Ask DockerHub for the image to prove that the push worked
                bat 'docker buildx imagetools inspect %DOCKERHUB_REPO%:latest'
            }
            post {
                always {
                    bat(script: 'docker logout', returnStatus: true)
                }
            }
        }
    }

    post {
        always {
            script {
                if (CONTAINER_ID) {
                    // returnStatus: a cleanup problem is reported but does not stop the cleanup
                    def stopped = bat(script: "docker stop -t 2 ${CONTAINER_ID}", returnStatus: true)
                    def removed = bat(script: "docker rm -f ${CONTAINER_ID}", returnStatus: true)
                    echo(stopped == 0 && removed == 0 ? 'Container stopped and removed' : "Cleanup warning: stop=${stopped}, rm=${removed}")
                } else {
                    echo 'No container to clean up'
                }
                echo "Final pipeline status: ${currentBuild.currentResult}"
            }
        }
    }
}
