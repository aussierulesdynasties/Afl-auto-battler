"""town_aerial.py OUT.npy HALF PX Z : the aerial of the town round Mars Stadium, same source and same function as near/mars_aerial.jpg, a coarser zoom; to look at and measure only."""
import sys, numpy as np; sys.path.insert(0,'D:/Temp/claude/wt_two/tools/grounds')
import near_land as nl
out,half,px,z=sys.argv[1],float(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
nl.SRC=dict(nl.SRC,g=(z,nl.SRC['g'][1]))
import cv2
im=nl.aerial(-37.539307,143.848166,half,px,'D:/Temp/claude/s/650216572181/scratchpad/two/mars/tiles%d'%z); print(im.shape); cv2.imwrite(out,im)
