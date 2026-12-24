import json,re
def norm_idx(s):
    out=[];idx=[]
    for i,c in enumerate(s):
        if re.match(r'[ؐ-ًؚ-ٰٟۖ-ۭـ‏‎]',c): continue
        c={'أ':'ا','إ':'ا','آ':'ا','ى':'ي','ٱ':'ا'}.get(c,c)
        out.append(c);idx.append(i)
    return ''.join(out),idx
def nq(q): return norm_idx(q)[0]
B={}  # filled by the caller
def cut(book,num,start,end):
    t=B[book][num]['text'];n,ix=norm_idx(t)
    a=n.find(nq(start));assert a>=0,('start',book,num,start)
    b=n.find(nq(end),a);assert b>=0,('end',book,num,end)
    b2=b+len(nq(end))-1
    return t[ix[a]:ix[b2]+1]
