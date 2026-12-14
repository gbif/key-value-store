@Library('gbif-common-jenkins-pipelines') _

pipeline {
  agent any
  tools {
    maven 'Maven 3.9.9'
    jdk 'OpenJDK17'
  }
  options {
    buildDiscarder(logRotator(numToKeepStr: '10'))
    skipStagesAfterUnstable()
    timestamps()
  }
  parameters {
    separator(name: "release_separator", sectionHeader: "Release Project Parameters")
    booleanParam(name: 'RELEASE', defaultValue: false, description: 'Do a Maven release')
    string(name: 'RELEASE_VERSION', defaultValue: '', description: 'Release version (optional)')
    string(name: 'DEVELOPMENT_VERSION', defaultValue: '', description: 'Development version (optional)')
    booleanParam(name: 'DRY_RUN_RELEASE', defaultValue: false, description: 'Dry Run Maven release')
  }
  environment {
    POM_VERSION = readMavenPom().getVersion()
  }
  stages {

    stage('Validate') {
      when {
        allOf {
          expression { params.RELEASE }
            not {
                branch 'master'
            }
        }
      }
      steps {
        script {
          error('Releases are only allowed from the master branch.')
        }
      }
    }

    stage('Maven build') {
      when {
          allOf {
              not { expression { params.RELEASE } };
          }
      }
      steps {
        withMaven(traceability: true) {
            configFileProvider([configFile(fileId: 'org.jenkinsci.plugins.configfiles.maven.GlobalMavenSettingsConfig1387378707709', variable: 'MAVEN_SETTINGS')]) {
              sh 'mvn -s $MAVEN_SETTINGS clean verify deploy -B -U'
            }
        }
      }
    }

    stage('Maven release: Main project') {
      when {
          allOf {
              expression { params.RELEASE };
              branch 'master';
          }
      }
      environment {
          RELEASE_ARGS = utils.createReleaseArgs(params.RELEASE_VERSION, params.DEVELOPMENT_VERSION, params.DRY_RUN_RELEASE)
      }
      steps {
          configFileProvider(
                  [configFile(fileId: 'org.jenkinsci.plugins.configfiles.maven.GlobalMavenSettingsConfig1387378707709',
                          variable: 'MAVEN_SETTINGS_XML')]) {
              git 'https://github.com/gbif/key-value-store.git'
              sh 'mvn -s $MAVEN_SETTINGS_XML -B -Denforcer.skip=true release:prepare release:perform $RELEASE_ARGS'
          }
      }
    }

    stage('Build and push Docker image') {
      when {
        not { expression { params.RELEASE && params.DRY_RUN_RELEASE } }
      }
      steps {
        script {
          if (params.RELEASE) {
            // release:perform builds the released version from target/checkout
            def version = utils.getReleaseVersion(params.RELEASE_VERSION, POM_VERSION)
            withEnv(['IS_M2RELEASEBUILD=true']) {
              sh "build/kvs-indexing-docker-build.sh ${version} target/checkout/kvs-indexing"
            }
          } else {
            sh "build/kvs-indexing-docker-build.sh ${POM_VERSION}"
          }
        }
      }
    }

  }

    post {
      success {
        echo 'KVS executed successfully!'
      }
      failure {
        echo 'KVS execution failed!'
    }
  }
}
