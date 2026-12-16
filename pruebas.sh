#!/usr/bin/env bash
# ============================================================================
# pruebas.sh — Práctica 5: pruebas de la API de incidencias con curl.
#
# Ejecutar desde este directorio:  bash pruebas.sh
# Requisitos: curl y jq. Nginx en http://localhost:8086 (backend directo :3000).
# En el apartado 6 se vuelve a ejecutar para comparar (antes.txt / despues.txt),
# también con PostgreSQL: los comandos no cambian, solo el almacenamiento.
#
# Los tokens se guardan en variables y NO se muestran en la salida (para que
# el diff antes/después no se llene de ruido). El id de la incidencia nueva se
# extrae de la cabecera Location, así el script funciona con memoria o Postgres.
# ============================================================================
API=http://localhost:8086

# ---------------------------------------------------- apartado 2. Métodos HTTP

echo
echo "===== 2.1 GET: lista completa, filtrada e incidencia 2 ====="
echo "-- lista completa"
curl -s "$API/api/incidencias" | jq .
echo "-- filtrada: ?estado=abierta&prioridad=alta"
curl -s "$API/api/incidencias?estado=abierta&prioridad=alta" | jq .
echo "-- incidencia 2"
curl -s "$API/api/incidencias/2" | jq .
echo "-- estado 'en curso' (el espacio se codifica: %20)"
curl -s "$API/api/incidencias?estado=en%20curso" | jq .

echo
echo "===== 2.2 HEAD sobre la incidencia 2 ====="
curl -s -I "$API/api/incidencias/2"

echo
echo "===== 2.3 OPTIONS sobre /api/incidencias y /api/incidencias/1 ====="
echo "-- /api/incidencias"
curl -s -i -X OPTIONS "$API/api/incidencias"
echo "-- /api/incidencias/1"
curl -s -i -X OPTIONS "$API/api/incidencias/1"

echo
echo "===== 2.4 POST sin token, login y creación con token ====="
echo "-- POST sin token (esperado 401)"
curl -s -i -X POST "$API/api/incidencias" \
  -H "Content-Type: application/json" \
  -d '{"titulo":"Prueba sin token","prioridad":"baja"}'
echo "-- login como tecnico (el token se guarda en TOKEN, no se muestra)"
TOKEN=$(curl -s -X POST "$API/api/login" \
  -H "Content-Type: application/json" \
  -d '{"usuario":"tecnico","clave":"tecnico123"}' | jq -r .token)
echo "login correcto"
echo "-- POST con token (esperado 201 + Location)"
CREACION=$(curl -s -i -X POST "$API/api/incidencias" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"titulo":"La caja de herramientas del aula 10 no abre","descripcion":"Tiene un candado oxidado que no cede.","prioridad":"alta"}')
echo "$CREACION"
ID=$(printf '%s\n' "$CREACION" | tr -d '\r' | sed -n 's/^[Ll]ocation:.*\/api\/incidencias\/\([0-9][0-9]*\).*/\1/p')
echo "-- id extraido de Location: $ID"
echo "-- GET a la URL de Location (esperado 200)"
curl -s -i "$API/api/incidencias/$ID"

echo
echo "===== 2.5 PUT y PATCH ====="
echo "-- PUT enviando solo el titulo (esperado 400: PUT exige los cuatro campos)"
curl -s -i -X PUT "$API/api/incidencias/$ID" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"titulo":"Titulo sustituido"}'
echo "-- PUT con los cuatro campos (esperado 200)"
curl -s -i -X PUT "$API/api/incidencias/$ID" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"titulo":"La caja de herramientas del aula 10 no abre","descripcion":"Bombín oxidado; sustituido.","estado":"en curso","prioridad":"media"}'
echo "-- PATCH cambiando solo el estado (esperado 200)"
curl -s -i -X PATCH "$API/api/incidencias/$ID" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"estado":"resuelta"}'

echo
echo "===== 2.6 Comentarios ====="
echo "-- POST comentario (esperado 201)"
curl -s -i -X POST "$API/api/incidencias/$ID/comentarios" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"texto":"Revisada: el bombín esta oxidado y se ha cambiado."}'
echo "-- GET comentarios de la incidencia"
curl -s "$API/api/incidencias/$ID/comentarios" | jq .

echo
echo "===== 2.7 DELETE: tecnico, admin y repetido ====="
echo "-- DELETE con token de tecnico (esperado 403: requiere rol admin)"
curl -s -i -X DELETE "$API/api/incidencias/$ID" \
  -H "Authorization: Bearer $TOKEN"
echo "-- login como admin (el token se guarda en ADMIN_TOKEN, no se muestra)"
ADMIN_TOKEN=$(curl -s -X POST "$API/api/login" \
  -H "Content-Type: application/json" \
  -d '{"usuario":"admin","clave":"admin123"}' | jq -r .token)
echo "login admin correcto"
echo "-- DELETE con token de admin (esperado 204)"
curl -s -i -X DELETE "$API/api/incidencias/$ID" \
  -H "Authorization: Bearer $ADMIN_TOKEN"
echo "-- DELETE repetido con admin (esperado 404: ya no existe)"
curl -s -i -X DELETE "$API/api/incidencias/$ID" \
  -H "Authorization: Bearer $ADMIN_TOKEN"

# ------------------------------------------------ apartado 3. Códigos y errores

echo
echo "===== 3. Códigos de estado y errores ====="
echo "-- 400 forma 1: id no numerico"
curl -s -i "$API/api/incidencias/abc"
echo "-- 400 forma 2: JSON malformado en el cuerpo"
curl -s -i -X POST "$API/api/incidencias" -H "Content-Type: application/json" -d '{invalido}'
echo "-- 401 sin token"
curl -s -i -X POST "$API/api/incidencias" -H "Content-Type: application/json" -d '{"titulo":"X","prioridad":"baja"}'
echo "-- 401 con token inventado"
curl -s -i -X POST "$API/api/incidencias" -H "Authorization: Bearer token-inventado-123" -H "Content-Type: application/json" -d '{"titulo":"X","prioridad":"baja"}'
echo "-- login tecnico (para el 403 y el 415)"
TOKEN=$(curl -s -X POST "$API/api/login" -H "Content-Type: application/json" -d '{"usuario":"tecnico","clave":"tecnico123"}' | jq -r .token)
echo "-- 403: DELETE con token de tecnico (rol insuficiente)"
curl -s -i -X DELETE "$API/api/incidencias/1" -H "Authorization: Bearer $TOKEN"
echo "-- 404 forma 1: incidencia inexistente"
curl -s -i "$API/api/incidencias/999"
echo "-- 404 forma 2: ruta inexistente bajo /api"
curl -s -i "$API/api/ruta-inventada"
echo "-- 405 forma 1: DELETE en la coleccion /api/incidencias"
curl -s -i -X DELETE "$API/api/incidencias"
echo "-- 405 forma 2: GET en /api/login"
curl -s -i "$API/api/login"
echo "-- 406: Accept no soportado"
curl -s -i "$API/api/incidencias" -H "Accept: application/xml"
echo "-- 415: -d sin Content-Type (curl envia application/x-www-form-urlencoded)"
curl -s -i -X POST "$API/api/incidencias" -H "Authorization: Bearer $TOKEN" -d "titulo=Hola"
echo "-- 3.1 /no-existe (200) vs /api/no-existe (404)"
curl -s -o /dev/null -w "/no-existe -> %{http_code}\n" "$API/no-existe"
curl -s -i "$API/api/no-existe"

# NOTA: la prueba 3.2 (parar el backend y ver el 502 de nginx) NO va en este
# fichero porque exige docker compose stop backend (no es un comando curl) y
# alteraría el estado para la comparacion del apartado 6. Se hace aparte.

# ------------------------------------------------ apartado 4. Cabeceras y CORS

echo
echo "===== 4.1 Cabeceras: backend directo (3000) vs via Nginx (8086) ====="
echo "-- backend directo"
curl -s -D - -o /dev/null "$API/api/incidencias"
echo "-- via Nginx"
curl -s -D - -o /dev/null "$API/api/incidencias"
echo "-- logs del backend (IP y X-Forwarded-For)"
docker compose logs backend --tail 2

echo
echo "===== 4.2 Caché con ETag e If-None-Match ====="
ETAG=$(curl -s -D - -o /dev/null "$API/api/incidencias/1" | grep -i etag | tr -d '\r' | cut -d' ' -f2)
echo "-- ETag actual: $ETAG"
echo "-- If-None-Match con el ETag vigente (esperado 304)"
curl -s -i -H "If-None-Match: $ETAG" "$API/api/incidencias/1"
echo "-- PATCH al estado de la incidencia 1 (esperado 200)"
TOKEN=$(curl -s -X POST "$API/api/login" -H "Content-Type: application/json" \
  -d '{"usuario":"tecnico","clave":"tecnico123"}' | jq -r .token)
curl -s -o /dev/null -w "PATCH -> %{http_code}\n" -X PATCH "$API/api/incidencias/1" \
  -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"estado":"resuelta"}'
ETAG_NUEVO=$(curl -s -D - -o /dev/null "$API/api/incidencias/1" | grep -i etag | tr -d '\r' | cut -d' ' -f2)
echo "-- ETag nuevo: $ETAG_NUEVO"
echo "-- repito con el ETag ANTIGUO (esperado 200 con cuerpo)"
curl -s -i -H "If-None-Match: $ETAG" "$API/api/incidencias/1"

echo
echo "===== 4.3 Negociación de contenido ====="
echo "-- Accept: text/csv (esperado 200 con Content-Type: text/csv)"
curl -s -i "$API/api/incidencias" -H "Accept: text/csv"
echo "-- Accept: application/xml (esperado 406)"
curl -s -i "$API/api/incidencias" -H "Accept: application/xml"
echo "-- Vary en la respuesta normal"
curl -s -D - -o /dev/null "$API/api/incidencias" | grep -i vary

echo
echo "===== 4.4 Compresión gzip ====="
echo "-- sin Accept-Encoding"
curl -s -o /dev/null -w "size_download=%{size_download}\n" "$API/api/incidencias"
echo "-- con Accept-Encoding: gzip"
curl -s -o /dev/null -w "size_download=%{size_download}\n" -H "Accept-Encoding: gzip" "$API/api/incidencias"
echo "-- cabeceras con gzip"
curl -s -D - -o /dev/null -H "Accept-Encoding: gzip" "$API/api/incidencias" | grep -iE 'content-encoding|vary'
echo "-- backend directo con gzip (no comprime: Express sin middleware)"
curl -s -o /dev/null -w "size_download=%{size_download}\n" -H "Accept-Encoding: gzip" "${API/8086/3000}/api/incidencias"

echo
echo "===== 4.5 CORS: preflight desde origen permitido y no permitido ====="
echo "-- desde http://localhost:5500 (permitido)"
curl -s -i -X OPTIONS "$API/api/incidencias" \
  -H "Origin: http://localhost:5500" \
  -H "Access-Control-Request-Method: POST"
echo "-- desde http://ataque.example (no permitido: sin cabeceras Access-Control-*)"
curl -s -i -X OPTIONS "$API/api/incidencias" \
  -H "Origin: http://ataque.example" \
  -H "Access-Control-Request-Method: POST"
echo "-- GET normal con Origin permitido (ACAO y Vary: Origin, Accept)"
curl -s -D - -o /dev/null "$API/api/incidencias" -H "Origin: http://localhost:5500" \
  | grep -iE 'access-control|vary'

# ------------------------------------------------ apartado 5. HTTPS en el proxy

HTTPS="https://localhost:8446"

echo
echo "===== 5.1 HTTPS: sin opciones, con -k y con --cacert ====="
echo "-- sin opciones (esperado: fallo de certificado autofirmado, exit 60)"
curl -s "$HTTPS/api/salud" || echo "curl termino con error $?"
echo "-- con -k (esperado 200, ignora la validacion)"
curl -s -k -i "$HTTPS/api/salud"
echo "-- con --cacert al certificado propio (esperado 200, validacion OK)"
curl -s --cacert nginx/certs/incidencias.crt -i "$HTTPS/api/salud"

echo
echo "===== 5.2 Detalle TLS y version de HTTP ====="
echo "-- TLS, cifrado, ALPN, subject/issuer y HSTS"
curl -v -k -o /dev/null "$HTTPS/api/salud" 2>&1 \
  | grep -iE 'ALPN|SSL connection|subject:|issuer:|expire|HTTP/2|strict-transport'
echo "-- version de HTTP por 8086 (esperado 1.1)"
curl -s -o /dev/null -w "%{http_version}\n" "$API/api/salud"
echo "-- version de HTTP por 8446 (esperado 2)"
curl -s -k -o /dev/null -w "%{http_version}\n" "$HTTPS/api/salud"

echo
echo "===== 5.3 HTTP plano al puerto TLS ====="
echo "-- http:// al puerto 8446 (esperado 400 'plain HTTP request was sent to HTTPS port')"
curl -s -i http://localhost:8446/ | head -6
echo "-- la clave privada esta en .gitignore"
grep key .gitignore

# ------------------------------------------------ apartado 6. PostgreSQL

echo
echo "===== 6. Almacen PostgreSQL ====="
echo "-- /api/salud debe indicar almacen: postgresql"
curl -s "$API/api/salud" | jq .
echo "-- tablas en la base de datos"
docker exec incidencias-db psql -U incidencias -d incidencias -c '\dt'
echo "-- incidencias guardadas"
docker exec incidencias-db psql -U incidencias -d incidencias \
  -c 'SELECT id, estado, prioridad, left(titulo, 40) AS titulo FROM incidencias ORDER BY id;'
echo "-- comentarios guardados"
docker exec incidencias-db psql -U incidencias -d incidencias \
  -c 'SELECT id, incidencia, autor, left(texto, 40) AS texto FROM comentarios ORDER BY id;'

# NOTA apartados 6.5-6.7: los ensayos de persistencia (down -v, down/up,
# stop db) no van en este fichero porque cambian el estado de los
# contenedores; se documentan en respuestas.md con sus comandos.
