# Velvet V12.3 — Flat Root Release (Zero Subfolders)

All files live directly in the repository root with NO subfolders needed.
The `Dockerfile` automatically arranges the Maven structure (`src/main/...`) inside the Docker build container, completely eliminating `"src": not found` errors on Render.
