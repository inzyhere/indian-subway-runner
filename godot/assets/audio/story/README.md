# Original synthetic Hindi story voices

All ten MP3s are original dialogue written for Indian Subway Runner, synthesized offline using the publisher-permitted commercial-use **Mithi v1 Edge** text-to-speech model. They are not CID recordings, recognisable actor voices, or music. No CID audio, dialogue samples, performer voice cloning, or noncommercial prototype voices are included.

Source: [Oomni/mithi-v1-edge](https://huggingface.co/Oomni/mithi-v1-edge/tree/7daa03162a35644293950c8db367d9690e9552ee), exact revision `7daa03162a35644293950c8db367d9690e9552ee`. Publisher model card explicitly allows commercial use; Apache-2.0 license retained in this folder. Voice IDs: Satvik (fictional detective), Charvi (fictional station PA), Vasant (fictional chai seller). Model/dataset acknowledgement (from publisher): Maya2-native by Maya Research; Kokoro-82M by hexgrad; AI4Bharat indic-bert; Maya text normaliser; misaki and eSpeak NG. Model weights and Python runtime are **not** shipped with the game. Model file provenance: decoder `69b5f20939c3f55b1f239ca029bcd5c316befbf4b60b7b4bf6d1c1b0992f2470`, speaker weights `f4412a2acff7e3791369220d1914f084647e44f2e56b6b5fe9682ee75d8311cb`, writer `5e477026bb35bca514d6f977eb6fc5c2f8b0561537d77d25f37dbcebfaa6755f`, Indic encoder `19665613cdaeac7611eb391b56f8183c3737ad640dbb477f08d396cc5b05e96d`, upstream inference script `5147c3e72e0340c65dff0e148a8019c21dc4b94c5dd475ea42b4518534ed606d` (SHA-256).

Reproduction: local licensed model directory, Python 3.12, torch 2.8.0 CPU, publisher-listed dependencies (plus en_core_web_sm 3.8.0 for the phonemizer), then `python tools/audio/render_original_voices.py --model-dir <local-Mithi-edge> --lines tools/audio/story_lines.json --output <private-output>`. Mithi seed 731; ffmpeg loudness target -22 LUFS, 24 kHz mono MP3 64 kbps. Only the reviewed MP3s, not intermediates, go here.

All clips decoded with FFmpeg and were checked for non-silent levels and non-clipping peaks. Independent offline Whisper tiny multilingual ASR broadly recognized the intended spoken wording on all 10 clips (mostly romanized Hindi with phonetic errors, not a human intelligibility or quality review); two cues were shortened and regenerated after the first ASR pass. The Hindi in-game captions are the exact original input text, not the imperfect ASR.

| Cue | SHA-256 |
|---|---|
| case_intro | 28a7c56584dd9630b63df6ccb530a92e417ee07cc4bf340b7fcd3c20c0c101b9 |
| express_coach | 793e2ca78b18174c954d964aad63f2c9cb0b07314b735663d5e41cef9d8f6c6a |
| gained_ground | 2f5834dbbf4ff09a32e348cc05724f898e3902f27df8ac7a53ce76dc985e50cb |
| caught | 26921e021f61837babb60ad6e79f328129674a588341db197d2d1d5c4702c63c |
| platform_seven | a0f39e5ecbf224d3c2a39c2bc3215164910787cf3f47f481a170f7adffe0f5a0 |
| next_station | fa9768ae375d1575f79a89ffaa2dd23f00a1869265ed52914a33b3eae358c450 |
| night_yard | 56363f87d444f2386b9ca0fcfe61659db9adb37aecf0568e8d50f62736107540 |
| bridge_ahead | c9bad3cfa96d7443ae3a85ef90c906379dee882d51455ebf67e0475741af4494 |
| incoming_train | b910c9cfcb85abbe9aa9e5f70f010df87ee39daf240a39bdcd6f07d4f075e892 |
| vendor_chai | a1e62ed4a918f0615b53e9c6a211b7bd7c54a0418d2a5d824b9bfa6e285ba617 |
