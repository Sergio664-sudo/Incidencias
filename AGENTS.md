# AGENTS.md — Práctica 5: API de incidencias con Docker y opencode

Instrucciones acordadas entre el usuario y el agente para este repositorio.

## Alcance y límites

- Trabajar exclusivamente dentro del directorio de esta práctica. No modificar nada fuera de él.
- No instalar software sin autorización explícita. Verificado: Docker, Compose, curl, jq, openssl y git ya están instalados.
- No usar sudo, ni tocar configuraciones del sistema operativo, del escritorio o del entorno.
- No generar, editar ni rellenar el PDF de entrega, ni hacer capturas de pantalla: esas tareas las realiza el usuario.

## División del trabajo

- Agente: implementación, pruebas, Dockerfile, pruebas.sh, respuestas.md, prompts.md, commits de Git y cambio a PostgreSQL.
- Usuario: capturas de pantalla y relleno del PDF de entrega.

## Flujo de trabajo

- Avanzar apartado a apartado (1 → 6). No pasar al siguiente apartado sin confirmación explícita del usuario (capturas realizadas y respuestas rellenadas).
- Si se necesita una captura antes de modificar el estado del proyecto, detenerse y esperar la confirmación del usuario.
- Las respuestas de respuestas.md se numeran exactamente como aparecen en el enunciado y se entregan listas para copiar al PDF.
- prompts.md se mantiene actualizado desde el inicio de la práctica, incluyendo la planificación inicial; una fila por prompt importante.

## Docker

- Autorizadas únicamente las operaciones sobre contenedores, redes y volúmenes de esta práctica: `incidencias-backend`, `incidencias-nginx`, la red `incidencias-net` y el volumen de datos del apartado 6 (`db_data`).
- No tocar, parar ni eliminar contenedores, redes o volúmenes de otros proyectos.
- Esta práctica publica en el anfitrión **8086→80** y **8446→443** (backend 3000:3000): el puerto 8085 lo ocupa un proceso ajeno (`tintero.py`) y no se debe usar ni tocar. Antes de desplegar, comprobar que los puertos 3000, 8086 y 8446 están libres; si hay conflicto, avisar al usuario sin detener ningún servicio ajeno.

## Verificación

- La evidencia es la salida de los comandos, no la respuesta del agente: verificar cada cambio ejecutando.
- Revisar cada cambio con `git diff` antes de aceptarlo; si se toca un fichero fuera de lo previsto, justificar o deshacer.
