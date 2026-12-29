# Created builder image for compiling
FROM eclipse-temurin:21-jdk-jammy AS builder
WORKDIR /build

# Copying files
COPY gradlew .
COPY gradle gradle
COPY build.gradle* settings.gradle* gradle.properties ./
COPY app/build.gradle* app/
RUN chmod +x ./gradlew
RUN ./gradlew dependencies --no-daemon

# Copying folder files to container
COPY app/src app/src
RUN ./gradlew shadowJar --no-daemon

# Runtime image
FROM eclipse-temurin:21-jre-jammy
WORKDIR /build

# Creating user to not interact as root
RUN useradd -m appuser
USER appuser

# Copying application build
COPY --from=builder /build/app/build/libs/*-all.jar app.jar

# Openning port and initializing entrypoint
EXPOSE 8080
ENTRYPOINT ["java","-jar","app.jar"]