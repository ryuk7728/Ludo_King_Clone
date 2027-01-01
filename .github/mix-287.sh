set -euo pipefail
src="$1"
out="$2"
count=$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$src" |wc -l)
test "$count" = 37
inputs=""
for ((i=0; i<count; i++)); do inputs+="[0:a:$i]"; done
ffmpeg -nostdin -v error -y -i "$src" -filter_complex "${inputs}amix=inputs=$count:normalize=0:duration=longest,alimiter=limit=0.94:level=0[a]" -map 0:v:0 -map '[a]' -c:v copy -c:a aac -b:a 160k -movflags +faststart "$out"
ffmpeg -v error -xerror -i "$out" -fps_mode passthrough -enc_time_base:v 1:60000 -f null -
