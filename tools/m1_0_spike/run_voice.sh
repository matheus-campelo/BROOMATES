#!/usr/bin/env bash
# Speaks a recording into one game's microphone and records another game's
# speaker, both through one virtual PulseAudio device: left is the mouth, right
# the ear, so one sample clock times both. Runs in a container without network.
# Usage: run_voice.sh DIR IMAGE OUT_WAV SPEECH_WAV ONE_WAY_MS JITTER_MS LOSS_PCT ARGUMENT...
# DIR comes from prepare.sh; arguments go to voice_spike.gd as they are.
set -euo pipefail
if [ "${SPIKE_INNER:-}" != 1 ]; then
  dir=$(cd "$1" && pwd) image=$2 out=$(realpath -m "$3") speech=$(realpath "$4")
  mkdir -p "$(dirname "$out")"
  exec docker run --rm --network none --cap-add NET_ADMIN -e SPIKE_INNER=1 -e OWNER="$(id -u):$(id -g)" \
    -v "$dir:$dir" -v "$(dirname "$out"):/out" -v "$speech:/speech.wav:ro" "$image" \
    bash "$dir/project/tools/m1_0_spike/run_voice.sh" "$dir" - "/out/$(basename "$out")" /speech.wav "${@:5}"
fi
dir=$1 out=$3 delay=$5 jitter=$6 loss=$7
shift 7
tc qdisc add dev lo root netem delay "${delay}ms" "${jitter}ms" loss "${loss}%"
export HOME=/tmp XDG_RUNTIME_DIR=/tmp/run
mkdir -p -m 700 /tmp/run
pulseaudio --daemonize --exit-idle-time=-1 --log-target=file:/tmp/pulse.log 2>/dev/null
until pactl info >/dev/null 2>&1; do sleep 0.1; done
pactl load-module module-null-sink sink_name=wire rate=48000 channels=2 >/dev/null
pactl load-module module-remap-sink sink_name=mouth master=wire channels=1 master_channel_map=front-left channel_map=mono remix=no >/dev/null
pactl load-module module-remap-sink sink_name=ear master=wire channels=1 master_channel_map=front-right channel_map=mono remix=no >/dev/null
pactl load-module module-remap-source source_name=microphone master=wire.monitor channels=1 master_channel_map=front-left channel_map=mono remix=no >/dev/null
pactl set-default-sink ear
pactl set-default-source microphone

game() {
  "$dir/godot" --display-driver headless --audio-driver PulseAudio --path "$dir/project" \
    res://tools/m1_0_spike/voice_spike.tscn -- "$@" >"$out.$1.log" 2>&1 &
}
game role=host "$@"
sleep 1
game role=talker "$@"
[[ " $* " != *" listener=client "* ]] || game role=listener "$@"
until ! grep -L "SPIKE READY" "$out".*.log | grep -q .; do sleep 0.2; done
sleep 1
parecord --device=wire.monitor --latency-msec=20 --rate=48000 --channels=2 --format=s16le --file-format=wav "$out" &
recorder=$!
sleep 1
paplay --device=mouth --latency-msec=20 /speech.wav
sleep 2
kill -INT "$recorder"
wait "$recorder" || true
chown "$OWNER" "$out" "$out".*
