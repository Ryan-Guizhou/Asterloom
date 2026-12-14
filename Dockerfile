FROM node:22-bookworm-slim AS ui
WORKDIR /ui
COPY asterloom-ui/package*.json ./
RUN npm ci
COPY asterloom-ui/ ./
RUN npm run build

FROM maven:3.9.11-eclipse-temurin-21 AS backend
WORKDIR /source
COPY . .
COPY --from=ui /ui/dist asterloom-ui/dist
RUN mvn -B -ntp -Pweb-assets clean verify

FROM eclipse-temurin:21-jre-jammy
RUN apt-get update && apt-get install --no-install-recommends -y curl && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=backend /source/asterloom-server/target/asterloom-server-*.jar app.jar
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=65.0", "-jar", "/app/app.jar"]
