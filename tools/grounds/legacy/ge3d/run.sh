#!/bin/bash
# run.sh NAME LAT LON : GE 3D readouts on rays round the centre, then OCR
n=$1; mkdir -p $n
node probe.js "https://earth.google.com/web/@$2,$3,${ALT:-20}a,700d,35y,0h,0t,0r" pts.json $n/raw > $n/probe.log 2>&1
python3 ocrp.py $n/raw pts.json $n/r.json > $n/ocr.log 2>&1
echo finished $n
