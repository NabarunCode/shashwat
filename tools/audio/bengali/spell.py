"""Spoken spellings fed to the voice only (the app's text is unchanged)."""
import re
norm=lambda t:t.replace('\u09af\u09bc','\u09df').replace('\u09a1\u09bc','\u09dc').replace('\u09a2\u09bc','\u09dd')
P=lambda s:{norm(a):norm(b) for a,b in (x.split('=') for x in s.split())}
R0=P('''অজাত=অজাতো অথচ=অথচো অন্য=অন্নো অসিত=অসিতো আত্মা=আত্তা আত্মাকে=আত্তাকে আত্মায়=আত্তায় উপাসনা=উপাসোনা করত=করতো করব=করবো কামনা=কামোনা কামনাই=কামোনাই কামনার=কামোনার কামনায়=কামোনায় কৃষ্ণ=কৃষ্ণো চিনব=চিনবো ছলনার=ছলোনার ছুড়ব=ছুড়বো ছোট্ট=ছোট্টো জন্য=জন্নো জন্যই=জন্নোই তম=তমো রজ=রজো ধর্ম=ধর্মো অধর্ম=অধর্মো পরমাত্মা=পরমাত্তা ফেলছ=ফেলছো বলছ=বলছো ব্রত=ব্রতো বড়=বড়ো ভাবনা=ভাবোনা ভাবনাকে=ভাবোনাকে ভাবব=ভাববো মহাত্মারা=মহাত্তারা শান্ত=শান্তো শাশ্বত=শাশ্বতো সংযত=সংযতো সত্ত্ব=সত্তো হব=হবো হল=হলো
চিরকাল=চিরোকাল চিরকালের=চিরোকালের চিরমুক্ত=চিরোমুক্তো চিরশত্রু=চিরোশত্রু তামসিক=তামোসিক রাজসিক=রাজোসিক বলবান=বলোবান বলবানের=বলোবানের নরকে=নরোকে প্রলয়ের=প্রলোয়ের বিনয়ী=বিনোয়ী সময়ে=সময়ে মিলনে=মিলোনে পরমে=পরোমে পরমেশ্বরকে=পরোমেশ্বরকে পরলোক=পরোলোক পরলোকেও=পরোলোকেও পরলোকের=পরোলোকের পরনিন্দা=পরোনিন্দা ধনপতি=ধনোপতি জড়তা=জড়োতা স্থিরতা=স্থিরোতা তাড়নায়=তাড়োনায় স্থিত=স্থিতো অনন্ত=অনন্তো মুক্ত=মুক্তো অশান্ত=অশান্তো ছোট=ছোটো শুনেছ=শুনেছো জন্মেছ=জন্মেছো আছ=আছো মোহ=মোহো অহিংস=অহিংসো নিশ্চিন্ত=নিশ্চিন্তো নিশ্চিত=নিশ্চিতো আসক্ত=আসক্তো ব্যস্ত=ব্যস্তো দম্ভ=দম্ভো''')
R0.update(P('''তেজস্বী=তেজোস্বী তেজস্বীর=তেজোস্বীর সময়েও=সমোয়েও সময়ে=সমোয়ে কোমলতা=কোমোলতা পথপ্রদর্শক=পথোপ্রদর্শক সরলতা=সরোলতা দুর্বলতা=দুর্বলোতা দুর্বলতার=দুর্বলোতার ভেতরেও=ভেতোরেও সহজেই=সহোজেই পরমকে=পরোমকে অসৎও=অসোৎও'''))
R1={**R0,**P('''যেমন=য্যামন যেন=য্যানো দেখো=দ্যাখো ফেলো=ফ্যালো ত্যাগী=ত্যাগী মন=মোন হবে=হোবে শরীরে=শোরিরে শরীর=শোরির অর্জুন=ওর্জুন সত্যি=সোত্তি সত্য=সোত্তো বশে=বশ্এ অন্য=ওন্নো অন্যের=ওন্নের অন্যকে=ওন্নোকে ক্ষমা=খোমা''')}
# words one spelling did not cure: a new one each round
ALT={norm('বশে'):[norm(x) for x in 'বঅশে বশ-এ বহশে বশ্শে বশ্এ বঅশ্এ'.split()],norm('আসলে'):[norm(x) for x in 'আস্লে আসলে'.split()]}
def spoken(t,table=R0):
    t=norm(t).replace('"','')
    return re.sub('[\u0980-\u09ff]+',lambda m:table.get(m[0],m[0]),t)

def with_o(w,k):
    """The word with an "o" written on its k-th unwritten vowel (counted from 0), for a word whose "o" the voice dropped."""
    n=-1
    for i,c in enumerate(w[:-1]):
        if re.match('[ক-হ\u09dc\u09dd\u09df]',c) and not re.match('[\u09be-\u09cd]',w[i+1]):
            n+=1
            if n==k:return w[:i+1]+'ো'+w[i+1:]
    return w
import json,os
_R=lambda f:json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),f)))
_T=_R('texts.json');VOW={_T[v]:d for v,d in _R('vowels.json').items()}
VERB=set(norm('করে বলে চলে ধরে পড়ে মরে সরে বসে ভরে').split())
OPEN=set(norm('দক্ষ ধ্বংস বংশে বংশের মঙ্গল মন্দ').split())  # said closed in some verses until an open vowel was written
def vowels(t,rd=0):
    """The verse with its first vowels spelt by sense: দেখে "sees" as দ্যাখে, করে "having done" as কোরে."""
    ws=norm(t).split()
    for i,k in VOW.get(t,{}).items():
        i=int(i);w=ws[i]
        if k=='AE':
            if re.match('["\']*এ',w):w=re.sub('এ','অ্যা',w,count=1)
            elif re.match('["\']*[ক-হ]ে',w):w=re.sub('([ক-হ])ে',r'\1্যা',w,count=1)
            w=w.replace('ত্যামনি','ত্যামোনি').replace('অ্যামনিই','অ্যামোনিই')
        elif re.sub('[^\u0980-\u09ff]','',w) in VERB:
            if k=='O':w=re.sub('([ক-হ])',r'\1ো',w,count=1)
            elif rd%3:w=re.sub('([ক-হ])',r'\1'+'অ'*(rd%3),w,count=1)
        elif k=='OO' and rd%3 and re.sub('[^\u0980-\u09ff]','',w) in OPEN:w=re.sub('((?:[ক-হ]্)*[ক-হ])',r'\1'+'অ'*(rd%3),w,count=1)
        ws[i]=w
    return ' '.join(ws)
