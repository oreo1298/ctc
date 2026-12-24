# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
# A tile of riveted mail: height, then normal and albedo.
import numpy as np, sys
from PIL import Image
N=512; R=8; y,x=np.mgrid[0:N,0:N]/N*R
h=np.zeros((N,N)); 
for r in range(-1,2*R+2):
    for c in range(-1,R+2):
        cx=c+(.5 if r%2 else 0); cy=r*.5
        d=np.hypot((x-cx),(y-cy)); ring=np.clip(1-((d-.40)/.105)**2,0,1)**.5
        lean=.55+.45*np.sin(np.arctan2(y-cy,x-cx))*(1 if r%2 else -1)
        h=np.maximum(h,ring*(.45+.55*lean))
gx=(np.roll(h,-1,1)-np.roll(h,1,1))*9; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*9
n=np.dstack([-gx,gy,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
Image.fromarray(((n*.5+.5)*255).astype('u1')).save(sys.argv[1]+'/mail_n.png')
g=np.random.default_rng(1).normal(0,.03,(N,N)); a=np.clip(.05+h*.55+g,0,1)
Image.fromarray((np.dstack([a,a*.98,a*.95])*255).astype('u1')).save(sys.argv[1]+'/mail.png')
