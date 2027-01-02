import onnxruntime as ort,numpy as np,glob,os,time
from PIL import Image
os.makedirs('d',exist_ok=True)
s=ort.InferenceSession('d.onnx');i=s.get_inputs()[0];print(i.name,i.shape,i.type,[o.shape for o in s.get_outputs()])
M=np.array([.485,.456,.406],'f4');S=np.array([.229,.224,.225],'f4')
t=time.time()
for f in sorted(glob.glob('../../assets/cards/*.webp')+glob.glob('../../assets/murals/*.webp')):
    o='d/'+os.path.basename(f)[:-5]+'.npy'
    if os.path.exists(o): continue
    a=(np.asarray(Image.open(f).convert('RGB').resize((1036,518),3),'f4')/255-M)/S
    d=s.run(None,{i.name:a.transpose(2,0,1)[None].astype('f4')})[0].squeeze()
    d=(d-d.min())/(d.max()-d.min());np.save(o,d.astype('f4'))
print('done',time.time()-t)
