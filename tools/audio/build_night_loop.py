"""Create the seamless night field-recording loop from the curated licensed recording.
Usage: python build_night_loop.py input.mp3 output.ogg
No music synthesis, source is an actual credited Kolkata field recording.
"""
import sys,subprocess,numpy as np
source,output=sys.argv[1:3]
rate=32000
raw=subprocess.check_output(['ffmpeg','-v','error','-ss','30','-i',source,'-t','34','-ac','2','-ar',str(rate),'-f','f32le','-'])
samples=np.frombuffer(raw,dtype='<f4').reshape(-1,2).copy()
n=2*rate
assert len(samples)==34*rate
theta=np.linspace(0,np.pi/2,n,dtype=np.float32)[:,None]
blend=samples[-n:]*np.cos(theta)+samples[:n]*np.sin(theta)
loop=np.concatenate((samples[n:-n],blend))
rms=np.sqrt(np.mean(loop**2));peak=np.max(np.abs(loop))
gain=min(10**(-26/20)/max(rms,1e-8),10**(-4/20)/max(peak,1e-8))
loop=(loop*gain).astype('<f4')
assert np.max(np.abs(loop))<0.7
subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(rate),'-ac','2','-i','-','-c:a','libvorbis','-q:a','3',output],input=loop.tobytes(),check=True)
print('loop duration',len(loop)/rate,'boundary_delta',float(np.max(np.abs(loop[-1]-loop[0]))),'rms',float(np.sqrt(np.mean(loop**2))))
