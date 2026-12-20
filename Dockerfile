FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml VelvetApplication.java OrderPdf.java index.html config.js ./
COPY resources/ ./resources/
RUN mkdir -p src/main/java/com/velvet src/main/resources/static && cp VelvetApplication.java OrderPdf.java src/main/java/com/velvet/ && cp index.html config.js src/main/resources/static/ && cp resources/* src/main/resources/
RUN mvn clean package -DskipTests
FROM eclipse-temurin:17-jre
RUN apt-get update && apt-get install -y --no-install-recommends fontconfig fonts-dejavu-core && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app/target/velvet-14.0.0.jar app.jar
ENV PORT=8080
EXPOSE 8080
CMD ["sh","-c","java -Djava.awt.headless=true -jar app.jar --server.port=$PORT"]
