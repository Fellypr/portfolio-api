# syntax=docker/dockerfile:1

# ==============================================================================
# Stage 1: Dependencies (restore NuGet packages with maximal layer caching)
# ==============================================================================
FROM mcr.microsoft.com/dotnet/sdk:10.0-alpine AS dependencies
WORKDIR /src

COPY portfolioApi.csproj ./
RUN dotnet restore "portfolioApi.csproj"

# ==============================================================================
# Stage 2: Build & Publish
# ==============================================================================
FROM dependencies AS build
ARG BUILD_CONFIGURATION=Release

COPY . .
RUN dotnet publish "portfolioApi.csproj" \
    -c "${BUILD_CONFIGURATION}" \
    -o /app/publish \
    --no-restore \
    /p:UseAppHost=false

# ==============================================================================
# Stage 3: Runtime (minimal, non-root Alpine image)
# ==============================================================================
FROM mcr.microsoft.com/dotnet/aspnet:10.0-alpine AS runtime
WORKDIR /app

ENV ASPNETCORE_ENVIRONMENT=Production \
    ASPNETCORE_HTTP_PORTS=8080 \
    DOTNET_EnableDiagnostics=0

COPY --from=build --chown=$APP_UID:$APP_UID /app/publish ./

USER $APP_UID

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/swagger/v1/swagger.json || exit 1

ENTRYPOINT ["dotnet", "portfolioApi.dll"]
