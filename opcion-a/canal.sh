#!/bin/bash
# Canal 1: varias películas en ciclo, sincronizado con el reloj
set -u

CARPETA="$HOME/canales/canal1"
PELICULAS=(
  "/srv/peliculas/Home Alone 2 Lost in New York (1992)/Home Alone 2 Lost in New York (1992).mp4"
  "/srv/peliculas/Jingle All the Way (1996)/Jingle All the Way (1996).mp4"
)

# 1. Duración de cada película y del ciclo completo
DURACIONES=()
TOTAL=0
for p in "${PELICULAS[@]}"; do
  d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$p")
  d=${d%.*}
  DURACIONES+=("$d")
  TOTAL=$(( TOTAL + d ))
done
N=${#PELICULAS[@]}

# 2. Punto del ciclo en el que estamos
INICIO=$(date -d "today 00:00" +%s)
AHORA=$(date +%s)
POS=$(( (AHORA - INICIO) % TOTAL ))

# 3. Qué película está sonando y en qué segundo
IDX=0
while (( POS >= DURACIONES[IDX] )); do
  POS=$(( POS - DURACIONES[IDX] ))
  IDX=$(( IDX + 1 ))
done
echo "Ciclo: $TOTAL s. Sonando: ${PELICULAS[$IDX]##*/}, segundo $POS"

cd "$CARPETA"
rm -f seg*.ts index.m3u8

# 4. Lista para FFmpeg
{
  echo "ffconcat version 1.0"
  echo "file '${PELICULAS[$IDX]}'"
  echo "inpoint $POS"
  for (( i = IDX + 1; i < N; i++ )); do
    echo "file '${PELICULAS[$i]}'"
  done
  for (( v = 0; v < 50; v++ )); do
    for p in "${PELICULAS[@]}"; do
      echo "file '$p'"
    done
  done
} > lista.txt

exec ffmpeg -re -f concat -safe 0 -i lista.txt \
  -map 0:v:0 -map 0:a:0 -c copy \
  -f hls -hls_time 6 -hls_list_size 6 \
  -hls_flags delete_segments \
  -hls_segment_filename "seg%05d.ts" \
  index.m3u8
