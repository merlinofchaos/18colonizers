"""Goods market only. Harvesters are handed out on a timetable, so NO harvester prices are involved.

Company SELLS to market at the rung price and BUYS at about 30% more (the market's margin).
Uses the 19-hex test island geometry. Recipes and timetable are placeholders. Run: python3 model/market.py
"""
import random, statistics as st
from collections import defaultdict
SELL = [10,15,20,25,30,35,40]
BUY  = [13,20,26,33,40,46,52]          # designer's numbers
IMPORT = 60
GOODS = ("brick","lumber","meat","bread","iron")
COST = {"road":(1,1,0,0,0),"village":(0,0,1,1,1),"town":(1,1,1,1,0),"city":(0,0,2,1,2)}
STARTS = [1,1,1,3,6,9]
PHASE = lambda o: 0 if o<=4 else 1 if o<=9 else 2
# export settings: per phase (budget in $, price ceiling) per good; quantity = budget // price
EXPORTS = {
 "none":        [(0,0)]*3,
 "fixed 0/2/5": "fixed",
 "budget small":[(20,15),(40,20),(80,25)],
 "budget mid":  [(20,15),(60,25),(160,30)],
 "budget big":  [(20,15),(100,25),(300,35)],
}
def island():
    H=[]
    for r,w in enumerate((3,4,5,4,3)):
        for i in range(w): H.append((2*i-(w-1),r))
    V=defaultdict(set); A=defaultdict(set); C=((0,-2),(1,-1),(1,1),(0,2),(-1,1),(-1,-1))
    for x,y in H:
        cs=[(x+a,3*y+b) for a,b in C]
        for i,c in enumerate(cs): V[c].add((x,y)); A[c].add(cs[(i+1)%6]); A[cs[(i+1)%6]].add(c)
    return H,V,A
TYPES=[(1,0),(1,1),(2,0),(2,1),(2,2),(3,1),(2,3),(3,2),(3,3),(4,2),(4,4)]
def machines(o,age):
    if age<1: return []
    if o<=2: return [(1,0)]*(1 if age<2 else 2)
    if o<=4: return [(1,0)]*(1 if age<2 else 2)+([(1,1)] if age>2 else [])
    if o<=6: return [(1,1),(2,1)]
    if o<=9: return [(2,1),(2,2)][:1 if age<3 else 2]
    if o<=11: return [(2,2),(3,2)]
    if o<=12: return [(3,2),(4,2)]
    return [(4,2),(4,2)]
def harvest(machs,sites,V,G,lvl,bonus,once=False):
    """Bonus is per harvester visit. Heuristic: best sites first, extras leave a hex for later harvesters if they can."""
    out=[0]*5; used=set(); got=set(); ms=sorted(machs,reverse=True)
    for k,(X,Y) in enumerate(ms):
        later=len(ms)-k-1
        cand=sorted((s for s in sites if V[s]-used),key=lambda s:(-lvl[s],-len(V[s]-used)))[:X]
        vis=[]
        for s in cand:
            f=sorted(V[s]-used)
            if not f: continue
            h=f[0]; used.add(h); out[G[h]]+=1; vis.append(s)
            if not(once and s in got): out[G[h]]+=bonus[lvl[s]]
            got.add(s)
        for keep in (later,0):
            for s in sorted(vis,key=lambda s:lvl[s]):
                while Y and len(V[s]-used)>keep:
                    h=sorted(V[s]-used)[0]; used.add(h); out[G[h]]+=1; Y-=1
    return out
def run(export, seed, lo=2, hi=6, stock0=4, rung0=2, bonus=(0,1,2), bonus_once=False, hoard=None, ors=14, solo=None):
    R=random.Random(seed); H,V,A=island(); goods=[g for g in range(5) for _ in range(4)][:19]; R.shuffle(goods); G=dict(zip(H,goods))
    stock=[stock0]*5; rung=[rung0]*5; lvl={}; slots=defaultdict(list); cos=[dict(s=s,m=[],step=0,g=[0]*5,held=[0]*5,made=0.0,naive=0.0) for s in STARTS]
    coast=[v for v in V if len(V[v])==2]; rows=[]; hg=None
    for o in range(1,ors+1):
        p=PHASE(o); exp=0
        for g in range(5):
            if EXPORTS[export]=="fixed": q=(0,2,5)[p]
            else:
                b,c=EXPORTS[export][p]; q=b//SELL[rung[g]] if SELL[rung[g]]<=c else 0
            q=min(q,stock[g]); stock[g]-=q; exp+=q
            rung[g]=max(0,min(6,rung[g]+(1 if stock[g]<lo else -1 if stock[g]>hi else 0)))
        made=use=imp=0; inc=[]
        for ci,c in enumerate(cos):
            if o<c["s"]: continue
            age=o-c["s"]+1; kind=None; site=None
            open_=[v for v in lvl if len(slots[v])<lvl[v]+1 and c["s"] not in slots[v] and id(c) not in slots[v]]
            free=[v for v in V if v not in lvl and not any(a in lvl for a in A[v])]
            up=[v for v in c["m"] if lvl[v]<p]
            if not c["m"]:
                f=[v for v in free if v in coast] or free; kind,site=("village",R.choice(f)) if f else (None,None)
            elif len(c["m"])<4 and c["step"]>=2: 
                f=sorted(free,key=lambda v:(-len(V[v]),R.random()))
                if f: kind,site="village",f[0]
                elif open_: site=R.choice(open_); slots[site].append(id(c)); c["m"].append(site); c["step"]=0; kind=None
            elif up and (len(c["m"])>=4 or R.random()<.4): site=up[0]; kind=("town","city")[lvl[site]]
            elif len(c["m"])<4: kind="road"
            if kind:
                for g,q in enumerate(COST[kind]):
                    u=min(q,c["g"][g]); c["g"][g]-=u; b=min(q-u,stock[g]); stock[g]-=b; imp+=q-u-b; use+=q
                if kind=="village": lvl[site]=0; slots[site].append(id(c)); c["m"].append(site); c["step"]=0
                elif kind=="road": c["step"]+=1
                else: lvl[site]+=1
            out=harvest(machines(o,age),c["m"],V,G,lvl,bonus,bonus_once)
            if solo is not None:
                for T in TYPES: solo[(T,o)].append(sum(q*SELL[rung[g]] for g,q in enumerate(harvest([T],c["m"],V,G,lvl,bonus))))
            made+=sum(out)
            # hoarder: company 0 holds one good from OR h to h+2, sells all at h+3
            for g in range(5):
                q=out[g]
                if hoard and ci==0 and g==hoard[1] and hoard[0]<=o<hoard[0]+3: c["held"][g]+=q; q=0
                elif hoard and ci==0 and g==hoard[1] and o==hoard[0]+3: q+=c["held"][g]; c["held"][g]=0
                stock[g]+=q; c["made"]+=q*SELL[rung[g]]
            inc.append(sum(out[g]*SELL[rung[g]] for g in range(5)))
        rows.append((st.mean(SELL[r] for r in rung),sum(1 for r in rung if r==0),sum(stock),made,use,imp,exp,st.mean(inc),max(SELL[r] for r in rung)-min(SELL[r] for r in rung)))
    return rows, cos[0]["made"], len(lvl)
if __name__=="__main__":
    N=300
    print("avg sell price OR1 4 7 10 14 | goods at $10 floor (of 5) OR10 14 | stock 14 | made/used OR4,9,14 | imports OR1-4 | income per company OR4 9 14 | price gap between goods OR9")
    for en in EXPORTS:
      for lo,hi in ((2,6),(3,12)):
        rs=[run(en,i,lo,hi)[0] for i in range(N)]; f=lambda o,k: st.mean(r[o-1][k] for r in rs)
        print(f"{en:13} thr {lo}/{hi:2} |",*[f"{f(o,0):.0f}" for o in(1,4,7,10,14)],"|",f"{f(10,1):.1f} {f(14,1):.1f} | {f(14,2):.0f} |",*[f"{f(o,3):.0f}/{f(o,4):.0f}" for o in(4,9,14)],f"| {sum(f(o,5) for o in range(1,5)):.0f} |",*[f"{f(o,7):.0f}" for o in(4,9,14)],f"| {f(9,8):.0f}")
    print("\nbonus once per site instead of per harvester (budget mid, 3/12):")
    rs=[run("budget mid",i,3,12,bonus_once=True)[0] for i in range(N)]; print(" made OR9/14", *[f"{st.mean(r[o-1][3] for r in rs):.0f}" for o in(9,14)])
    solo=defaultdict(list)
    for i in range(N): run("budget mid",i,3,12,solo=solo)
    print("\nincome from owning ONE harvester, per OR, averaged over the six companies that have started")
    print("type    "+"".join(f"OR{o:>3} " for o in (2,3,4,5,6,7,8,9,10,12,14)))
    for T in TYPES: print(f"{T[0]}+{T[1]}     "+"".join(f"{st.mean(solo[(T,o)]):5.0f} " for o in (2,3,4,5,6,7,8,9,10,12,14)))
    print("\nbuy at BUY, sell later: steps up needed for a profit, by starting rung")
    for i in range(7):
      print(f"  buy ${BUY[i]} (sell {SELL[i]}):", next((f"{j-i} step(s)" for j in range(i,7) if SELL[j]>BUY[i]),"never"))
