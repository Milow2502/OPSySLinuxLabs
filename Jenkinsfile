pipeline {
    agent { label 'linux' }

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        PACKAGE_NAME    = 'count-files'
        PACKAGE_VERSION = '1.0'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'ls -la'
            }
        }

        stage('Lint') {
            steps {
                sh '''
                    bash -n count_files.sh
                    bash -n count_files_ext.sh
                    bash -n packaging/rpm/build-rpm.sh
                    bash -n packaging/deb/build-deb.sh
                    shellcheck count_files.sh count_files_ext.sh \
                               packaging/rpm/build-rpm.sh packaging/deb/build-deb.sh
                '''
            }
        }

        stage('Test Script') {
            steps {
                sh '''
                    chmod +x count_files.sh count_files_ext.sh
                    ./count_files.sh
                    ./count_files_ext.sh
                '''
            }
        }

        stage('Build RPM') {
            steps {
                sh '''
                    rm -rf "$HOME/rpmbuild"
                    mkdir -p "$HOME/rpmbuild/BUILD" \
                             "$HOME/rpmbuild/RPMS/noarch" \
                             "$HOME/rpmbuild/SOURCES" \
                             "$HOME/rpmbuild/SPECS" \
                             "$HOME/rpmbuild/SRPMS"

                    mkdir -p "$HOME/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}"
                    cp count_files.sh packaging/count-files.conf \
                       packaging/man/count_files.1 \
                       "$HOME/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}/"

                    tar -C "$HOME/rpmbuild/SOURCES" -czf \
                        "$HOME/rpmbuild/SOURCES/${PACKAGE_NAME}-${PACKAGE_VERSION}.tar.gz" \
                        "${PACKAGE_NAME}-${PACKAGE_VERSION}"

                    cp packaging/rpm/count-files.spec "$HOME/rpmbuild/SPECS/"
                    rpmbuild -ba "$HOME/rpmbuild/SPECS/count-files.spec"

                    mkdir -p dist/rpm
                    cp "$HOME"/rpmbuild/RPMS/noarch/*.rpm dist/rpm/
                    rpm -qip dist/rpm/*.rpm
                '''
            }
        }

        stage('Build DEB') {
            steps {
                sh '''
                    rm -rf build
                    mkdir -p "build/${PACKAGE_NAME}-${PACKAGE_VERSION}"
                    cd "build/${PACKAGE_NAME}-${PACKAGE_VERSION}"

                    cp ../../count_files.sh count_files
                    mkdir -p packaging/man packaging
                    cp ../../packaging/man/count_files.1 packaging/man/
                    cp ../../packaging/count-files.conf packaging/
                    cp -r ../../packaging/deb/debian debian
                    chmod +x debian/rules

                    dpkg-buildpackage -us -uc -b

                    cd ../..
                    mkdir -p dist/deb
                    mv build/*.deb dist/deb/
                    dpkg -I dist/deb/*.deb
                '''
            }
        }

        stage('Verify Packages') {
            steps {
                sh '''
                    ls -lh dist/rpm dist/deb
                    rpm -qlp dist/rpm/*.rpm
                    dpkg -c dist/deb/*.deb
                '''
            }
        }

        stage('Test RPM Installation') {
            steps {
                // Пакет передається у контейнер через stdin (tar):
                // bind-mount шлях workspace агента не існує на хості,
                // де крутиться Docker-демон (sibling container).
                sh '''
                    tar -C dist/rpm -cf - . | docker run --rm -i fedora:latest \
                        bash -euo pipefail -c '
                            mkdir -p /packages
                            tar -xf - -C /packages
                            dnf install -y -q findutils
                            rpm -ivh --nosignature /packages/*.rpm
                            ls -l /usr/bin/count_files /etc/count-files.conf
                            count_files
                            rpm -e count-files
                            echo "RPM install test OK"
                        '
                '''
            }
        }

        stage('Test DEB Installation') {
            steps {
                // Пакет передається у контейнер через stdin (tar) — див. RH-Fedora stage вище.
                sh '''
                    tar -C dist/deb -cf - . | docker run --rm -i ubuntu:latest \
                        bash -euo pipefail -c '
                            mkdir -p /packages
                            tar -xf - -C /packages
                            export DEBIAN_FRONTEND=noninteractive
                            apt-get update -qq
                            apt-get install -y -qq findutils
                            dpkg -i /packages/*.deb
                            ls -l /usr/bin/count_files /etc/count-files.conf
                            count_files
                            dpkg -r count-files
                            echo "DEB install test OK"
                        '
                '''
            }
        }
    }

    post {
        success {
            echo 'Збірка завершена успішно'
        }
        failure {
            echo 'Збірка завершилась помилкою'
        }
        always {
            script {
                // cleanWs потребує виділеного вузла: якщо агент не запускався — пропускаємо
                if (env.WORKSPACE) {
                    archiveArtifacts artifacts: 'dist/**/*.rpm, dist/**/*.deb',
                                    fingerprint: true,
                                    allowEmptyArchive: true
                    cleanWs()
                }
            }
        }
    }
}
