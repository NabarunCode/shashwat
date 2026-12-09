"""Render Shashwat picture cards with Qwen-Image (fast 8-step mode) on a GPU.

Meant to run as a Hugging Face Job (A100), e.g. via `hf jobs uv run`:
  uv run tools/cards/hf_batch.py --repo <user>/shashwat-card-samples --tag batch1 [ids...]
It reads design/picture-cards/cards.json from a public URL or a local path,
renders 4 tries per verse with fixed seeds, and uploads them to a private
Hugging Face dataset for the hand check. Cost: about 6 s per picture on an
A100 (US$2.50 an hour), so 108 cards x 4 tries is about US$2.
"""
# /// script
# dependencies = ["torch", "diffusers @ git+https://github.com/huggingface/diffusers.git",
#   "transformers", "accelerate", "sentencepiece", "protobuf", "pillow", "huggingface_hub", "peft"]
# ///
import argparse, json, math, os, urllib.request

import torch
from diffusers import FlowMatchEulerDiscreteScheduler, QwenImagePipeline
from huggingface_hub import HfApi


def build_prompt(pack, card):
    parts = [card["subject"], pack["framing"][card["framing"]], pack["key_colour"][card["key"]]]
    if card.get("people"):
        parts.append(pack["people_rule"])
    parts.append(pack["style"])
    return " ".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*")
    ap.add_argument("--pack", default="design/picture-cards/cards.json")
    ap.add_argument("--repo", required=True)
    ap.add_argument("--tag", default="batch")
    ap.add_argument("--tries", type=int, default=4)
    a = ap.parse_args()
    src = a.pack
    pack = json.loads(urllib.request.urlopen(src).read() if src.startswith("http") else open(src, encoding="utf-8").read())
    cards = [c for c in pack["cards"] if not a.ids or c["id"] in a.ids]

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
    for n, c in enumerate(cards, 1):
        ch, v = (int(x) for x in c["id"].split("."))
        prompt = build_prompt(pack, c)
        for k in range(a.tries):
            seed = ch * 1000 + v * 10 + k
            img = pipe(prompt=prompt, width=1664, height=832, num_inference_steps=8, true_cfg_scale=1.0,
                       generator=torch.Generator("cuda").manual_seed(seed)).images[0]
            if c.get("flip_vertical"):  # e.g. 15.1: draw a normal tree, then turn it upside down
                img = img.transpose(1)  # Image.FLIP_TOP_BOTTOM
            img.save(f"out/{c['id']}-s{seed}.jpg", "JPEG", quality=90)
        print("done", c["id"], flush=True)
        if n % 12 == 0 or n == len(cards):  # upload as we go, so a crash loses little
            api.upload_folder(folder_path="out", repo_id=a.repo, repo_type="dataset", path_in_repo=a.tag)
    print("DONE")


if __name__ == "__main__":
    main()
