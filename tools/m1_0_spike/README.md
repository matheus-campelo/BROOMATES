# M1.0 spike: network, voice and broom smoothing

Throwaway probes behind the numbers in `docs/CONTRACTS.md` section 7 and the choices in `docs/DEPENDENCIES.md`.
Nothing here is part of the game: no production scene, setting or addon folder uses it, and it can be deleted once M1.6 is done.

`prepare.sh` copies the repository into a folder of your choice and adds the pinned candidate addons there, never here.
It needs Linux with `curl`, `unzip` and `rsync`.

```bash
bash tools/m1_0_spike/prepare.sh ~/spike netfox twovoip
cd ~/spike/project/tools/m1_0_spike
```

## Broom

One host flies the game's own broom straight for three clients, each in its own network namespace.
It needs `nft`, `tc` and unprivileged user namespaces, but no root.

```bash
# method, one way delay in ms, jitter in ms, loss in %, seconds
bash run_broom.sh ~/spike/project ~/spike/godot out/manual manual 75 10 2 30 speech=$HOME/speech.wav
bash run_broom.sh ~/spike/project ~/spike/godot out/raw raw 75 10 2 30 speech=$HOME/speech.wav
python3 analyze_broom.py out/manual out/raw
```

The methods are `manual`, `netfox` and `raw`, which is the control without smoothing.
Without `speech=` the host carries no voices.

## Voice

One game speaks a recording into two-voip and another plays it, in a container without network.
Any 48 kHz mono WAV of speech works, with its words in a text file.
The recorded numbers used the Piper voice `pt_BR-faber-medium`.

```bash
docker build -t spike-voice - < voice.Dockerfile
bash run_voice.sh ~/spike spike-voice out/near.wav ~/speech.wav 75 10 2 listener=host distance=2 buffer=0.06
python3 analyze_voice.py ~/speech.txt out/near.wav # needs numpy and faster-whisper
```

`listener=client` sends the voice through the host, `voice=off` is the silent control, and `buffer=0.6 lead=0.15` is two-voip as shipped.

## Steam relay

Two machines connect through Valve's relay with test app 480 and anonymous sessions, with direct connections turned off.
Copy `steam_relay.yml` into `.github/workflows` on a throwaway branch named `tmp/...`, push it, read the run and delete the branch.
To try the script on one machine without logging on to Steam:

```bash
bash tools/m1_0_spike/prepare.sh ~/spike-steam steam-server
cd ~/spike-steam/project/tools/m1_0_spike
bash run_relay.sh ~/spike-steam host role=host offline=yes seconds=10 &
sleep 5
bash run_relay.sh ~/spike-steam client role=client offline=yes seconds=10
```
