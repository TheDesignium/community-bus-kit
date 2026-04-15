FROM eclipse-temurin:17-jre-jammy

ARG JAR_FILE=target/output-gtfs-rt-batch.jar

WORKDIR /app

COPY ${JAR_FILE} app.jar

ENTRYPOINT ["java", "-jar", "app.jar"]
