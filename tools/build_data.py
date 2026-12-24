"""Builds assets/quran/hafs.json and assets/adhkar/adhkar.json.

Quran: copied value-for-value from quran-text 0.1.0 (hafs.json); only unused keys dropped.
Adhkar: every Arabic string is an exact slice of the hadith text in
fawazahmed0/hadith-api (ara-bukhari / ara-muslim) located by start/end phrases,
or a whole ayah taken from the Quran data. Nothing is typed by hand.
Usage: python3 tools/build_data.py <hafs.json> <hadith-api-checkout>
"""
import json, re, sys, hashlib, os
hafs_path, hadith_dir = sys.argv[1], sys.argv[2]
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here)
q = json.load(open(hafs_path))
keep = ['format','format_version','generated','mushaf','counting','provenance','font','words','rasm_imlai',
        'surah_starts','ayah_starts','page_starts','juz_starts','surahs','marks','mark_types']
out = {k: q[k] for k in keep}
with open(f'{root}/assets/quran/hafs.json','w') as f: json.dump(out,f,ensure_ascii=False,separators=(',',':'))
print('quran bytes', os.path.getsize(f'{root}/assets/quran/hafs.json'))
sys.path.insert(0, here)
import hadith_slice as H
H.B = {b:{h['hadithnumber']:h for h in json.load(open(f'{hadith_dir}/editions/ara-{b}.json'))['hadiths']} for b in ('bukhari','muslim')}
marks={}
for w,t in q['marks']: marks.setdefault(w,[]).append(t)
def word(w):
    t=q['words'][w]
    for m in marks.get(w,[]):
        mt=q['mark_types'][m]
        t = mt['sign']+' '+t if mt['side']=='before' else t+mt['sign']
    return t
def ayah_text(s,a):
    sur=q['surahs'][s-1]; i=sur['first_ayah']+a-1
    assert a<=sur['ayah_count']
    st=q['ayah_starts']; end=st[i+1] if i+1<len(st) else len(q['words'])
    return ' '.join(word(w) for w in range(st[i],end))
BOOK={'bukhari':'صحيح البخاري','muslim':'صحيح مسلم'}
items=[]
def hadith(id,cat,book,num,start,end,title,count=None):
    items.append(dict(id=id,categories=cat,title_ar=title,arabic=H.cut(book,num,start,end),
      source=dict(kind='hadith',collection=book,collection_ar=BOOK[book],number=num,numbering='fawazahmed0/hadith-api ara-%s hadithnumber'%book),
      count=count,grading=None,gradingNote='unverified',reviewStatus='awaiting_scholar_review'))
hadith('istighfar',['morning','evening'],'bukhari',6306,'اللهم أنت ربي','لا يغفر الذنوب إلا أنت','سيد الاستغفار')
hadith('evening_mulk',['evening'],'muslim',6907,'أمسينا وأمسى الملك لله','لا شريك له','دعاء المساء')
hadith('wake',['waking'],'bukhari',6312,'الحمد لله الذي أحيانا','وإليه النشور','عند الاستيقاظ')
hadith('sleep',['sleeping'],'bukhari',6312,'باسمك أموت وأحيا','أموت وأحيا','عند النوم')
hadith('after_prayer_tawhid',['afterPrayer'],'bukhari',844,'لا إله إلا الله وحده','منك الجد','بعد الصلاة: التهليل')
hadith('after_prayer_salam',['afterPrayer'],'muslim',1334,'اللهم أنت السلام','ذا الجلال والإكرام','بعد السلام من الصلاة')
for id,(s,a),t in [('q_2_201',(2,201),'ربنا آتنا في الدنيا حسنة'),('q_2_286',(2,286),'خاتمة سورة البقرة'),('q_3_8',(3,8),'ربنا لا تزغ قلوبنا'),
  ('q_7_23',(7,23),'ربنا ظلمنا أنفسنا'),('q_14_40',(14,40),'رب اجعلني مقيم الصلاة'),('q_20_114',(20,114),'وقل رب زدني علما'),
  ('q_21_87',(21,87),'دعاء ذي النون'),('q_25_74',(25,74),'هب لنا من أزواجنا'),('q_59_10',(59,10),'ربنا اغفر لنا ولإخواننا')]:
    items.append(dict(id=id,categories=['quranic'],title_ar=t,arabic=ayah_text(s,a),
      source=dict(kind='quran',surah=s,ayah=a),count=None,grading=None,gradingNote='quran',reviewStatus='awaiting_scholar_review'))
json.dump(dict(version=1,note='Arabic strings are exact slices of the cited sources. Gradings are not asserted by ZAD.',
  emptyCategories=['enteringHome','leavingHome','daily'],items=items),open(f'{root}/assets/adhkar/adhkar.json','w'),ensure_ascii=False,indent=1)
for i in items: print(i['id'],'|',i['arabic'][:110])
print('quran sha256',hashlib.sha256(open(f'{root}/assets/quran/hafs.json','rb').read()).hexdigest())
