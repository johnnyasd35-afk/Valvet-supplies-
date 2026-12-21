FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml ./
COPY VelvetApplication.java OrderPdf.java index.html config.js manifest.webmanifest sw.js velvet-icon-192.png velvet-icon-512.png velvet-icon-180.png velvet-icon-maskable.png ./
RUN mkdir -p src/main/java/com/velvet src/main/resources/static && \
    cp VelvetApplication.java OrderPdf.java src/main/java/com/velvet/ && \
    cp index.html config.js manifest.webmanifest sw.js velvet-icon-192.png velvet-icon-512.png velvet-icon-180.png velvet-icon-maskable.png src/main/resources/static/ && \
    mvn -B clean package -DskipTests
FROM eclipse-temurin:17-jre
RUN apt-get update && apt-get install -y --no-install-recommends fontconfig fonts-dejavu-core && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app/target/velvet-14.0.0.jar app.jar
ENV PORT=8080
EXPOSE 8080
CMD ["sh","-c","exec java -Djava.awt.headless=true -jar app.jar --server.port=${PORT:-8080}"]
