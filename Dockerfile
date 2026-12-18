FROM maven:3.9.6-eclipse-temurin-17 AS build
WORKDIR /app

# Create standard Maven directories inside the container
RUN mkdir -p src/main/java/com/velvet/config \
             src/main/java/com/velvet/service \
             src/main/java/com/velvet/controller \
             src/main/resources/static

# Copy flat files from GitHub root into their proper Maven paths
COPY pom.xml .
COPY VelvetApplication.java src/main/java/com/velvet/
COPY SecurityConfig.java src/main/java/com/velvet/config/
COPY PdfOrderInvoiceService.java src/main/java/com/velvet/service/
COPY OrderEmailService.java src/main/java/com/velvet/service/
COPY OrderController.java src/main/java/com/velvet/controller/
COPY index.html src/main/resources/static/
COPY app.js src/main/resources/static/

RUN mvn -B clean package -DskipTests

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY --from=build /app/target/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
