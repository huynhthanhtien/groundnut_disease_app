import argparse
import shutil
from pathlib import Path
from ultralytics import YOLO

def parse_args():
    parser = argparse.ArgumentParser(description="Export trained YOLOv8 model to TFLite / ONNX for Android")
    parser.add_argument("--weights", type=str, default="runs/train/exp_groundnut_v1/weights/best.pt", help="Path to best.pt")
    parser.add_argument("--imgsz", type=int, default=640, help="Input resolution (must match inference size)")
    parser.add_argument("--format", type=str, default="tflite", choices=["tflite", "onnx", "ncnn"], help="Export format")
    parser.add_argument(
        "--quantize",
        type=str,
        default="w8a32",
        choices=["none", "8", "w8a16", "w8a32"],
        help=(
            "Quantization mode (LiteRT/TFLite no longer supports FP16 half-precision). "
            "'w8a32': INT8 weights + FP32 activations, no calibration data needed (recommended default for Android). "
            "'8': full INT8, requires --data for calibration. "
            "'w8a16': INT8 weights + FP16/INT16 activations. "
            "'none': FP32, no quantization."
        ),
    )
    parser.add_argument("--data", type=str, default="data/data.yaml", help="Path to data.yaml (used for INT8 calibration when --quantize 8)")
    parser.add_argument("--out-dir", type=str, default="exports", help="Output directory to copy exported model")
    return parser.parse_args()

def main():
    args = parse_args()
    weights_path = Path(args.weights)
    if not weights_path.exists():
        raise FileNotFoundError(f"Weights file not found at: {weights_path}")

    print(f"--> Loading model for export: {weights_path}")
    model = YOLO(weights_path)

    quantize_map = {"none": None, "8": 8, "w8a16": "w8a16", "w8a32": "w8a32"}
    quantize = quantize_map[args.quantize]

    print(f"--> Exporting to format: {args.format}, imgsz: {args.imgsz}, quantize: {quantize}")
    export_kwargs = dict(format=args.format, imgsz=args.imgsz, quantize=quantize)
    if quantize == 8:
        export_kwargs["data"] = args.data
    export_path = model.export(**export_kwargs)

    print(f" Export succeeded: {export_path}")
    
    # Copy exported file to exports/ folder
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    exported_file = Path(export_path)
    if exported_file.is_file():
        target_file = out_dir / exported_file.name
        shutil.copy(exported_file, target_file)
        print(f" Copied model to: {target_file}")
    elif exported_file.is_dir():
        target_dir = out_dir / exported_file.name
        if target_dir.exists():
            shutil.rmtree(target_dir)
        shutil.copytree(exported_file, target_dir)
        print(f" Copied model directory to: {target_dir}")

if __name__ == "__main__":
    main()
