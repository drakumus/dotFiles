# spear picture with the stone's shade where it goes in: sink.py <src> <dst> <edge x, logical>
import subprocess,sys,numpy as np
W,H=600,248; src,dst,e=sys.argv[1],sys.argv[2],float(sys.argv[3])
a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',src,'-f','rawvideo','-pix_fmt','rgba','-'],capture_output=True,check=True).stdout,np.uint8).reshape(H,W,4).astype(float)
x=(np.arange(W)+.5)/4; m=1-0.72*np.exp(-np.clip(x-e,0,None)/3.2)
a[...,:3]*=m[None,:,None]
subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s',f'{W}x{H}','-i','-',dst],input=a.round().astype(np.uint8).tobytes(),check=True)
