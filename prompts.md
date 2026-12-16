# prompts.md — Práctica 5: API de incidencias con Docker, curl y PostgreSQL

Registro de prompts del agente: qué se pidió, qué hizo y qué se corrigió.
Se mantiene actualizado desde el inicio de la práctica, incluyendo la planificación inicial.

## Planificación inicial (acuerdo previo al apartado 1)

Plan acordado entre el usuario y el agente:

- **Flujo:** apartado a apartado (1 → 6). No avanzar sin confirmación explícita del usuario de que ha realizado las capturas y rellenado las respuestas correspondientes.
- **División del trabajo:** el agente implementa, prueba y redacta (respuestas.md, prompts.md, pruebas.sh, Dockerfile, commits de Git, cambio a PostgreSQL); el usuario realiza las capturas de pantalla y rellena el PDF de entrega.
- **Condiciones añadidas por el usuario:**
  - Crear `AGENTS.md` en el repositorio con todas las instrucciones acordadas.
  - Mantener `prompts.md` actualizado desde este momento, incluyendo la planificación inicial.
  - Limitar las modificaciones exclusivamente al directorio de esta práctica.
  - Autorizar Docker únicamente sobre los contenedores, redes y volúmenes de esta práctica.
  - Comprobar que el puerto 8085 no está ocupado antes de iniciar el despliegue; si hay conflicto, avisar sin detener ningún servicio ajeno.
  - Entregar las respuestas numeradas exactamente como aparecen en el enunciado, listas para copiar al PDF.
  - No avanzar sin confirmación.
- **Estado verificado previamente:** Docker 29.10.2, Compose 5.8.1, curl, jq, openssl y git ya instalados (no se instala nada); el proyecto está en `recursos/incidencias/`; falta el `Dockerfile` del backend (lo crea el agente en el apartado 1); puertos previstos: 8085 (HTTP), 8445 (HTTPS), 3000 (backend directo).

## Notas de estado

- **Puertos del anfitrión:** el 8085 estaba ocupado por un proceso ajeno a la práctica (`tintero.py`, PID 22873, escuchando en 127.0.0.1:8085). El usuario decidió cambiar los puertos de la práctica: `docker-compose.yml` publica ahora **8086→80** y **8446→443** (el backend sigue 3000:3000). No se detuvo ningún servicio ajeno. Donde el enunciado dice 8085/8445, en esta práctica se usa 8086/8446.

## Registro de prompts

| Nº | Prompt (resumido) | Qué hizo el agente | Qué corregí yo |
|----|-------------------|--------------------|----------------|
| 0 | Plan general de la práctica: flujo de trabajo, división de tareas y puntos de pausa por apartado | Plan por apartados 1–6 con división agente/usuario, pause points antes de cambios de estado y entregables | Añadí condiciones: AGENTS.md en el repo, prompts.md desde el inicio con la planificación, límite al directorio de la práctica, Docker solo para esta práctica, comprobación del puerto 8085 y respuestas numeradas como el enunciado |
| 1 | "Comienza exclusivamente con el apartado 1", con las condiciones adicionales | Creé `backend/Dockerfile`, `AGENTS.md` y `prompts.md`; comprobé los puertos y detecté el 8085 ocupado por tintero.py; consulté al usuario; desplegué con `docker compose up -d --build`; verifiqué backend healthy, nginx Up (8086/8446) y `GET /api/salud` → 200 `{"estado":"ok","almacen":"memoria","incidencias":3}`; redacté las respuestas del apartado 1 en `respuestas.md` | Elegí cambiar los puertos del anfitrión de la práctica a 8086/8446 en lugar de liberar el 8085 |
| 2 | "Comienza exclusivamente el apartado 2: Métodos HTTP" (8 preguntas; pruebas.sh reutilizable con PostgreSQL; sin modificar el código de la API; puerto 8086; almacenamiento en memoria) | Escribí `pruebas.sh` (apartado 2) con variables para tokens e id extraído de `Location`, sin mostrar tokens; ejecuté el script completo y verifiqué los 8 códigos (401, 201+Location, 400 en PUT incompleto, 200, 204, 403, 404); reinicié el backend para dejar datos limpios (id=4); añadí las respuestas 1–8 a `respuestas.md` | — |
| 3 | "Comienza exclusivamente el apartado 3: Códigos de estado y errores" (tabla 400×2, 401×2, 403, 404×2, 405×2, 406, 415; preguntas 3.1 y 3.2; comandos adaptados a fish; pruebas reproducibles) | Verifiqué cada código con peticiones reales; añadí el bloque del apartado 3 a `pruebas.sh` (la prueba 3.2 queda fuera del fichero porque exige parar el backend); comprobé la reproducibilidad ejecutando el script entero; reinicié el backend (datos limpios, id=4); redacté la tabla y la respuesta 3.1 en `respuestas.md` | — |
| 4 | "Continúa exclusivamente con el apartado 3.2. Detén el backend, verifica el error devuelto por Nginx y déjalo detenido hasta que realice la captura" (tras rechazar la primera llamada, el usuario confirmó que lo ejecutara yo) | Ejecuté `docker compose stop backend`; verifiqué que `GET /api/incidencias` devuelve **502 Bad Gateway** con página HTML de Nginx (`Server: nginx/1.27.5`) y que la web sigue respondiendo 200; redacté la respuesta 3.2 en `respuestas.md`; **dejo el backend detenido** hasta confirmación del usuario | — |
| 5 | "Arranca el backend y comprueba healthy y /api/salud 200. Comienza exclusivamente el apartado 4: Cabeceras, caché, negociación y CORS" (5 preguntas; variables dinámicas para tokens y ETag; sin modificar el código; pruebas reproducibles; comandos en fish) | Arranqué el backend (healthy, /api/salud 200); verifiqué con peticiones reales los 5 ejercicios (cabeceras 3000 vs 8086 + logs con XFF; 304/PATCH/ETag; CSV 200 y XML 406 con Vary: Accept; gzip 554→319 por Nginx; preflight CORS permitido vs no permitido); añadí el bloque 4 a `pruebas.sh`; ejecuté el script completo; reinicié el backend (datos limpios, id=4); redacté las respuestas 1–5 en `respuestas.md` | — |
| 6 | "Comienza exclusivamente el apartado 5: HTTPS" (certificados, configuración de Nginx y comprobaciones; puertos 8086/8446; sin tocar Tintero; sin instalar dependencias; conservar apartados anteriores; comandos en fish) | Generé el certificado autofirmado con openssl (CN=localhost, SAN DNS:localhost+IP:127.0.0.1); renombré `https.conf.desactivado` → `https.conf`; reinicié nginx; verifiqué: exit 60 sin opciones, 200 con -k y con --cacert; TLS 1.3/TLS_AES_256_GCM_SHA384, ALPN h2 (HTTP/2 en 8446 vs 1.1 en 8086), subject=issuer=CN=localhost, HSTS max-age=300; 400 "plain HTTP request was sent to HTTPS port" en http://:8446; añadí el bloque 5 a `pruebas.sh`; ejecuté el script completo; reinicié el backend (datos limpios) y verifiqué HTTP y HTTPS funcionando | — |
