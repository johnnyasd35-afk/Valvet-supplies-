FROM maven:3.9-eclipse-temurin-17 AS build

WORKDIR /app

COPY pom.xml .
COPY VelvetApplication.java .
COPY index.html .

RUN mkdir -p src/main/java/com/velvet \
    src/main/resources/static

RUN cp VelvetApplication.java src/main/java/com/velvet/ \
    && cp index.html src/main/resources/static/

RUN mvn clean package -DskipTests

FROM eclipse-temurin:17-jre

WORKDIR /app

COPY --from=build /app/target/velvet-8.0.0.jar app.jar

ENV PORT=8080

EXPOSE 8080

CMD ["sh", "-c", "java -jar app.jar --server.port=$PORT"]
