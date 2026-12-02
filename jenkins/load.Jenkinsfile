// The default load of staging: workload-driver runs SCENARIO of pouw-workload
// again and again, off = no load (make load-start / load-stop). Job
// PouwZK-staging/load, through the Deploy workflow (scripts/gh-deploy.sh →
// remote.sh load).
// Watch it in Grafana: PoUW · Load test.

pipeline {
    agent { label 'docker' }

    options {
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '30'))
        disableConcurrentBuilds()
    }

    stages {
        stage('Switch the default load') {
            steps {
                script {
                    currentBuild.description = "staging: ${params.SCENARIO}"
                    withCredentials([usernamePassword(credentialsId: 'github-app',
                            usernameVariable: 'GH_APP', passwordVariable: 'GH_TOKEN')]) {
                        sh './scripts/gh-deploy.sh staging load "$SCENARIO"'
                    }
                }
            }
        }
    }

    post {
        cleanup {
            cleanWs()
        }
    }
}
