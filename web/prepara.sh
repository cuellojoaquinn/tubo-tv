#!/bin/bash
# Convierte una película a HLS VOD para la página de canales.
# Video: se copia (debe ser H.264 de 8 bits). Audio: se convierte siempre a AAC estéreo.
# Uso: ./prepara.sh "ruta/a/la/pelicula" nombre-corto [numero_de_pista_de_audio]
set -u

ENTRADA="$1"
NOMBRE="$2"
AUDIO="${3:-0}"
SALIDA="$HOME/canales/web/peliculas/$NOMBRE"

rm -rf "$SALIDA"
mkdir -p "$SALIDA"
ffmpeg -v error -stats -i "$ENTRADA" \
  -map 0:v:0 -map 0:a:$AUDIO \
  -c:v copy -bsf:v "h264_mp4toannexb,dump_extra=freq=keyframe" \
  -c:a aac -b:a 192k -ac 2 \
  -f hls -hls_time 6 -hls_playlist_type vod \
  -hls_segment_filename "$SALIDA/seg%04d.ts" \
  "$SALIDA/index.m3u8"

DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$ENTRADA")
echo "$NOMBRE: ${DUR%.*} segundos"
