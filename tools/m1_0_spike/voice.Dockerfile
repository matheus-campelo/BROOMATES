# Sound server, network shaping and Godot's libraries for run_voice.sh.
FROM ubuntu:24.04
RUN apt-get update -qq \
  && apt-get install -y -qq --no-install-recommends \
    pulseaudio pulseaudio-utils iproute2 \
    libfontconfig1 libasound2t64 libgl1 libdbus-1-3 \
  && rm -rf /var/lib/apt/lists/*
