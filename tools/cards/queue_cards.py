"""Queue Shashwat picture cards in a local ComfyUI (FLUX.1 [schnell]).

Superseded on 9 Dec 2026: cards are rendered with Qwen-Image on Hugging Face
(tools/cards/hf_batch.py). Kept for local experiments on a 12 GB card.

Usage (ComfyUI running on this PC at http://127.0.0.1:8188):
  python tools/cards/queue_cards.py                 # all 108 cards, 4 seeds each
  python tools/cards/queue_cards.py 2.58 6.19       # only these verses
  python tools/cards/queue_cards.py --no-lora       # before the style LoRA exists
  python tools/cards/queue_cards.py --seeds 2

Images land in ComfyUI/output/shashwat/<verse>-s<seed>_00001_.png.
Nothing is downloaded or uploaded; it only talks to your own ComfyUI.
"""
import argparse, copy, json, pathlib, urllib.request

HERE = pathlib.Path(__file__).resolve().parent
PACK = HERE.parent.parent / "design" / "picture-cards" / "cards.json"


def build_prompt(pack, card):
    return " ".join([
        card["subject"],
        pack["framing"][card["framing"]],
        pack["key_colour"][card["key"]],
        pack["people_rule"] if card.get("people") else "",
        pack["style"],
    ]).replace("  ", " ")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("verses", nargs="*")
    ap.add_argument("--seeds", type=int, default=4)
    ap.add_argument("--no-lora", action="store_true")
    ap.add_argument("--lora-strength", type=float, default=0.8)
    ap.add_argument("--host", default="http://127.0.0.1:8188")
    a = ap.parse_args()

    pack = json.loads(PACK.read_text(encoding="utf-8"))
    base = json.loads((HERE / "flux_schnell_api.json").read_text(encoding="utf-8"))
    if a.no_lora:
        del base["4"]
        base["8"]["inputs"]["model"] = ["1", 0]
    else:
        base["4"]["inputs"]["strength_model"] = a.lora_strength

    cards = [c for c in pack["cards"] if not a.verses or c["id"] in a.verses]
    for c in cards:
        ch, v = (int(x) for x in c["id"].split("."))
        for k in range(a.seeds):
            seed = ch * 1000 + v * 10 + k  # fixed, so any card can be re-made exactly
            wf = copy.deepcopy(base)
            wf["5"]["inputs"]["text"] = build_prompt(pack, c)
            wf["8"]["inputs"]["seed"] = seed
            wf["10"]["inputs"]["filename_prefix"] = f"shashwat/{c['id']}-s{seed}"
            req = urllib.request.Request(
                a.host + "/prompt",
                data=json.dumps({"prompt": wf}).encode(),
                headers={"Content-Type": "application/json"},
            )
            urllib.request.urlopen(req).read()
        print(f"queued {c['id']} x{a.seeds}  {c['title']}")


if __name__ == "__main__":
    main()
