# Dockerfile del backend de la API de incidencias (apartado 1 de la práctica).
FROM node:22-alpine

# Directorio de trabajo dentro de la imagen.
WORKDIR /app

# Se copian primero los ficheros de paquetes y después el código: así la capa
# de dependencias se reutiliza (caché de capas) si solo cambia el código.
COPY package*.json ./
RUN npm install --omit=dev

# Copia del código fuente de la API.
COPY src ./src

# Se ejecuta con el usuario sin privilegios que ya trae la imagen (no root).
USER node

# Puerto que escucha la API.
EXPOSE 3000

# Arranque de la aplicación.
CMD ["node", "src/server.js"]
