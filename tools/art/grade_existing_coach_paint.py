"""Improve already-loaned CC0 coach-paint derivative; preserve its authored livery.
Read original from a clean checkout, not the output, for reproducible grading.
No new external asset or per-coach texture allocation.
"""
from PIL import Image, ImageOps
from pathlib import Path
import argparse
p=argparse.ArgumentParser(); p.add_argument("source"); p.add_argument("output");args=p.parse_args()
im=Image.open(args.source).convert("L")
hist=im.histogram()
def percentile(q):
 total=sum(hist);seen=0
 for i,n in enumerate(hist):
  seen+=n
  if seen>=total*q:return i
low,high=percentile(.035),percentile(.985)
graded=im.point(lambda i:round(112+132*max(0,min(1,(i-low)/max(1,high-low)))))
Image.merge("RGB",(graded,graded,graded)).save(args.output,quality=91,subsampling=0,optimize=True)
print("Original percentile range",low,high,"output",graded.getextrema())
