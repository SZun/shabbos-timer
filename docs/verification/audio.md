The app uses the first 30 seconds of the owner-supplied [Shalom Aleichem by leberch](https://pixabay.com/music/solo-piano-shalom-aleichem-445179/), track 445179. The source is offered under the [Pixabay Content License](https://pixabay.com/service/license-summary/). Keep the original private. The preview and alarm reference the same mono PCM file. The excerpt fades out over two seconds. The phone controls audible volume.

Run from the repository root to reproduce the excerpt in the feature worktree.

```sh
ffmpeg -i assets/audio/shalom-aleichem-445179.mp3 -af 'atrim=duration=30,afade=t=in:d=0.08,afade=t=out:st=28:d=2' -ar 44100 -ac 1 -c:a pcm_s16le .worktrees/app/ShabbosTimer/Audio/Shalom.wav
```
