"""Generate original Hindi game dialogue with the explicitly licensed local Mithi model."""
import argparse,json,sys,pathlib,subprocess,hashlib,os
p=argparse.ArgumentParser();p.add_argument('--model-dir',required=True);p.add_argument('--lines',required=True);p.add_argument('--output',required=True);args=p.parse_args()
model=pathlib.Path(args.model_dir).resolve();dest=pathlib.Path(args.output).resolve();dest.mkdir(parents=True,exist_ok=True)
sys.path.insert(0,str(model))
import torch
torch.set_num_threads(4)
from run import Mithi
tts=Mithi(str(model),device='cpu')
for row in json.loads(pathlib.Path(args.lines).read_text()):
  wav=dest/(row['id']+'.wav'); target=dest/(row['id']+'.mp3')
  audio=tts.synthesize(row['line'], lang=row['lang'], voice=row['voice'], seed=731)
  tts.save(audio,str(wav))
  subprocess.run(['ffmpeg','-v','error','-y','-i',str(wav),'-af','loudnorm=I=-22:TP=-3:LRA=7','-ar','24000','-ac','1','-c:a','libmp3lame','-b:a','64k',str(target)],check=True)
  meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration:stream=codec_name,channels,sample_rate','-of','json',str(target)]))
  print('VOICE',row['id'],meta['format']['duration'],hashlib.sha256(target.read_bytes()).hexdigest(),flush=True)
