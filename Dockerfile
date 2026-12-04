# Imagem da API MedTime (Spring Boot). Usada no Render (Web Service com Docker).
# Etapa 1: compila o jar com Maven e JDK 17.
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
# Primeiro só o pom.xml: as dependências ficam em cache e não são baixadas de novo a cada mudança no código.
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q -DskipTests package

# Etapa 2: só o JRE 17 e o jar (imagem menor).
FROM eclipse-temurin:17-jre
WORKDIR /app
COPY --from=build /app/target/viverbem-api-*.jar app.jar
# O Render informa a porta na variável PORT (application.properties: server.port=${PORT:8080}).
EXPOSE 8080
# MaxRAMPercentage: a JVM usa no máximo 75% da memória do container (plano gratuito tem 512 MB).
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]
