"""Render the 18 chapter murals (D26) with Qwen-Image fast mode on a Hugging Face GPU.

  uv run tools/cards/hf_murals.py --pack design/picture-cards/murals.json --repo <user>/shashwat-card-samples --tag murals1
5 speaker-symbol variations x 3 tries per chapter = 270 pictures, about 30 min on an A100 (about US$1.40).
"""
# /// script
# dependencies = ["torch", "diffusers @ git+https://github.com/huggingface/diffusers.git",
#   "transformers", "accelerate", "sentencepiece", "protobuf", "pillow", "huggingface_hub", "peft"]
# ///
import argparse, json, math, os

import torch
from diffusers import FlowMatchEulerDiscreteScheduler, QwenImagePipeline
from huggingface_hub import HfApi


def prompt(pack, ch, sym):
    return (pack["halftone"] + "A wide panoramic scene flowing as one continuous landscape, with no panels or frames. "
            + pack["foreground"][sym] + " Behind it, smaller and faded: " + ch["scene"] + "." + pack["tail"])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("chapters", nargs="*", type=int)
    ap.add_argument("--pack", default="design/picture-cards/murals.json")
    ap.add_argument("--repo", required=True)
    ap.add_argument("--tag", default="murals")
    ap.add_argument("--tries", type=int, default=3)
    ap.add_argument("--only", default="", help="render only these symbols, e.g. A")
    a = ap.parse_args()
    pack = json.load(open(a.pack, encoding="utf-8"))
    chs = [c for c in pack["chapters"] if not a.chapters or c["chapter"] in a.chapters]
    sched = FlowMatchEulerDiscreteScheduler.from_config({
        "base_image_seq_len": 256, "base_shift": math.log(3), "invert_sigmas": False,
        "max_image_seq_len": 8192, "max_shift": math.log(3), "num_train_timesteps": 1000,
        "shift": 1.0, "shift_terminal": None, "stochastic_sampling": False,
        "time_shift_type": "exponential", "use_beta_sigmas": False, "use_dynamic_shifting": True,
        "use_exponential_sigmas": False, "use_karras_sigmas": False})
    pipe = QwenImagePipeline.from_pretrained("Qwen/Qwen-Image", scheduler=sched, torch_dtype=torch.bfloat16).to("cuda")
    pipe.load_lora_weights("lightx2v/Qwen-Image-Lightning", weight_name="Qwen-Image-Lightning-8steps-V1.0.safetensors")
    os.makedirs("out", exist_ok=True)
    api = HfApi()
    for n, c in enumerate(chs, 1):
        ch = c["chapter"]
        for v, sym in enumerate(c["variants"]):
            if a.only and sym not in a.only.split(","):
                continue
            for k in range(a.tries):
                seed = 50000 + ch * 100 + v * 10 + k
                img = pipe(prompt=prompt(pack, c, sym), width=1664, height=832, num_inference_steps=8,
                           true_cfg_scale=1.0, generator=torch.Generator("cuda").manual_seed(seed)).images[0]
                img.save(f"out/m{ch:02d}-v{v}-{sym}-s{seed}.jpg", "JPEG", quality=90)
        print("done chapter", ch, flush=True)
        if n % 3 == 0 or n == len(chs):
            api.upload_folder(folder_path="out", repo_id=a.repo, repo_type="dataset", path_in_repo=a.tag)
    print("DONE")


if __name__ == "__main__":
    main()
