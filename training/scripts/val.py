import argparse
from ultralytics import YOLO

def parse_args():
    parser = argparse.ArgumentParser(description="Validate YOLOv8 model")
    parser.add_argument("--weights", type=str, default="runs/train/exp_groundnut_v1/weights/best.pt", help="Path to trained weights (.pt)")
    parser.add_argument("--data", type=str, default="data/data.yaml", help="Path to data.yaml")
    parser.add_argument("--split", type=str, default="test", choices=["val", "test"], help="Dataset split to evaluate")
    parser.add_argument("--imgsz", type=int, default=640, help="Image size")
    return parser.parse_args()

def main():
    args = parse_args()
    print(f"--> Loading model from: {args.weights}")
    model = YOLO(args.weights)

    print(f"--> Validating on split: {args.split}")
    metrics = model.val(data=args.data, split=args.split, imgsz=args.imgsz)
    print(f"mAP50-95: {metrics.box.map:.4f}")
    print(f"mAP50:    {metrics.box.map50:.4f}")

if __name__ == "__main__":
    main()
