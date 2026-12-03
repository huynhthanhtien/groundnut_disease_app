import argparse
from pathlib import Path
from ultralytics import YOLO

def parse_args():
    parser = argparse.ArgumentParser(description="Train YOLOv8 model for Android deployment")
    parser.add_argument("--model", type=str, default="yolov8n.pt", help="Pretrained model (yolov8n.pt, yolov8s.pt)")
    parser.add_argument("--data", type=str, default="data/data.yaml", help="Path to data.yaml")
    parser.add_argument("--epochs", type=int, default=100, help="Number of training epochs")
    parser.add_argument("--batch", type=int, default=16, help="Batch size")
    parser.add_argument("--imgsz", type=int, default=640, help="Image size (e.g., 640, 416, 320)")
    parser.add_argument("--device", type=str, default="", help="Device to run on, e.g. '0', 'cpu', or leave empty for auto-detect")
    parser.add_argument("--project", type=str, default="runs/train", help="Save project directory")
    parser.add_argument("--name", type=str, default="exp_groundnut_v1", help="Experiment name")
    return parser.parse_args()

def main():
    args = parse_args()
    
    # Auto-detect device if not specified or empty
    device = args.device if args.device else None
    
    print(f"--> Initializing YOLO model: {args.model}")
    model = YOLO(args.model)

    print(f"--> Starting training with dataset: {args.data}")
    results = model.train(
        data=args.data,
        epochs=args.epochs,
        batch=args.batch,
        imgsz=args.imgsz,
        device=device,
        project=args.project,
        name=args.name,
        save=True,
        plots=True
    )
    print(f"\n Training finished! Best weights saved at: {Path(args.project) / args.name / 'weights' / 'best.pt'}")

if __name__ == "__main__":
    main()
