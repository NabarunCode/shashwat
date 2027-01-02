# Depth for Living Listen (D123)

Makes `assets/living/` from the pictures in `assets/cards/` and
`assets/murals/`. Run it again when a picture is new or changed. It runs on an
ordinary processor and costs nothing.

1. `pip install onnxruntime opencv-python-headless numpy pillow`
2. Put the Depth Anything v2 **Small** model (Apache 2.0) here as `d.onnx`
   (Hugging Face: `onnx-community/depth-anything-v2-small`, `onnx/model.onnx`).
   Not the Base or Large model: their licence is non-commercial.
3. From this folder: `python3 depth.py`, `python3 seg.py`, `python3 prep.py`,
   `python3 export.py`.

`prep.py` writes `v0.jpg` and on: every picture as the phone shows it, at both
ends of its slow movement. **Look at each new one** before `export.py`.

`cfg.json` holds the choices made by eye, per picture:
- `cut: false`: no cut-out, the picture only bends softly. Use it wherever a
  cut-out leaves a smudge: thin shapes, feathers, wheels, glows.
- `u`: what sits in the middle of the phone's screen, 0 left to 1 right.
- `add`: shapes the cut-out missed (the farmer's boots and hoe in 2.47).
