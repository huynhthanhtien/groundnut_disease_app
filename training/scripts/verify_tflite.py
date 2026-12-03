import argparse
import time
import numpy as np
import cv2
from pathlib import Path
from ultralytics import YOLO

def parse_args():
    parser = argparse.ArgumentParser(description="Test inference on TFLite model")
    parser.add_argument("--model", type=str, default="exports/best_saved_model/best_float16.tflite", help="Path to .tflite model or YOLO model")
    parser.add_argument("--source", type=str, default="data/test/images", help="Image path or directory for inference")
    parser.add_argument("--imgsz", type=int, default=640, help="Input size")
    return parser.parse_args()

def main():
    args = parse_args()
    print(f"--> Loading model: {args.model}")
    model = YOLO(args.model)

    print(f"--> Running test inference on: {args.source}")
    start = time.time()
    results = model.predict(source=args.source, imgsz=args.imgsz, save=True, conf=0.25)
    elapsed = (time.time() - start) * 1000
    print(f" Inference completed in {elapsed:.2f} ms")

if __name__ == "__main__":
    main()
