# TRIAL ONLY: three runs on the started emulator; prints the LIVING lines.
adb install -r build/app/outputs/flutter-apk/app-x86_64-profile.apk
sleep 20
for n in 1 2 3; do
  adb logcat -c
  adb shell monkey -p in.shashwat.gita.trial -c android.intent.category.LAUNCHER 1 > /dev/null
  for s in $(seq 90); do adb logcat -d | grep -q 'LIVING DONE' && break; sleep 1; done
  echo "RUN $1 $n"
  adb logcat -d | grep -E 'LIVING|Impeller|E/flutter|FATAL' | sed 's/^/TRIAL /'
  adb shell am force-stop in.shashwat.gita.trial
done
adb shell monkey -p in.shashwat.gita.trial -c android.intent.category.LAUNCHER 1 > /dev/null
for s in $(seq 60); do adb logcat -d | grep -c 'LIVING SHOT' | grep -q '[2-9]\|1' && break; sleep 1; done
sleep 4
adb exec-out screencap -p > shot.png
python3 -c "
import base64
from PIL import Image
i=Image.open('shot.png').convert('RGB');i.thumbnail((400,900));i.save('s.jpg',quality=70)
b=base64.b64encode(open('s.jpg','rb').read()).decode()
for k in range(0,len(b),3000):print('SHOTB64',b[k:k+3000])" || pip install pillow
