"""SUPERSEDED by market.py: prices and counts here were invented.

Rough economy model. Tests price, export and roster settings, not player skill.

Assumptions are deliberately simple and listed in design-plan.md (Model section).
Run: python3 model/economy.py
"""
import random, statistics as st

GOODS = 5
# placeholder recipes: (A,B,C,D,E)
COST = {"road": (1,0,0,0,1), "village": (2,1,1,0,0), "town": (0,1,1,1,1), "city": (0,0,1,2,2)}
LADDER = [5, 10, 15, 20, 25, 30, 40, 50]          # buy price; import = LADDER[-1]
SPREAD = 5                                        # sell price = buy - spread, minimum 5 (so no spread on the bottom rung)
STARTS = {4: [1,1,1,3,6,9], 5: [1,1,1,1,3,5,7,9]}  # companies by player count
# name, X, Y, price, count, phase, rusted_by (index into list)
IDEAS = [("1",1,0,80,5,0,2), ("1+1",1,1,120,4,0,3), ("2+0",2,0,180,4,1,4), ("2+1",2,1,250,4,1,5),
         ("3+1",3,1,350,3,2,None), ("4+1",4,1,500,3,2,None), ("4+2",4,2,650,99,2,None)]
HIGHER = [("1",1,0,80,5,0,2), ("1+1",1,1,120,4,0,3), ("2+1",2,1,180,4,1,4), ("2+3",2,3,250,4,1,5),
          ("3+3",3,3,350,3,2,None), ("4+3",4,3,500,3,2,None), ("4+5",4,5,650,99,2,None)]

class Co:
    def __init__(s, start): s.start=start; s.cash=400; s.sites=[]; s.mach=[]; s.goods=[0]*GOODS; s.step=0; s.dead=False; s.inj=0

def run(roster, bonus, export, start_stock, n, seed, ors=14, start_rung=3, lo=2, hi=6, mscale=1.0, gscale=1.0):
    R = random.Random(seed); stock=[start_stock]*GOODS; rung=[start_rung]*GOODS
    cos=[Co(s) for s in STARTS[n]]; left=[m[4] for m in roster]; avail=0; phase=0; rows=[]; aid=0; aidn=0
    sites_all=[]
    LAD=[x*gscale for x in LADDER]; roster=[(*m[:3],m[3]*mscale,*m[4:]) for m in roster]
    def price(g): return LAD[rung[g]]
    LIMIT=[3,2,2]
    for o in range(1, ors+1):
        for g in range(GOODS):
            stock[g]=max(0, stock[g]-export[phase])
            rung[g]+= 1 if stock[g]<lo else -1 if stock[g]>hi else 0
            rung[g]=min(len(LAD)-2, max(0, rung[g]))
        made=built=imp=0; revs=[]
        for c in cos:
            if c.dead or o<c.start: continue
            if (o-c.start)%2==0 and o>c.start and c.inj<5: c.cash+=160 if c.inj<2 else 80; c.inj+=2 if c.inj<2 else 1   # treasury shares sold each SR
            # build action
            k=len(c.sites)
            if k==0: kind="village"
            elif k<4: kind="village" if c.step%3==2 else "road"
            else:
                up=[x for x in c.sites if x[1]<min(2,phase)]
                kind=(("town","city")[up[0][1]] if up else None)
            if kind:
                need=COST[kind]; cost=0
                for g,q in enumerate(need):
                    short=max(0,q-c.goods[g]); own=min(short,stock[g]); cost+=own*price(g)+(short-own)*LAD[-1]
                if cost<=c.cash:
                    for g,q in enumerate(need):
                        use=min(q,c.goods[g]); c.goods[g]-=use; b=min(q-use,stock[g]); stock[g]-=b; imp+=q-use-b
                    c.cash-=cost; built+=sum(need)
                    if kind=="village":
                        s=[R.sample(range(GOODS),3),0]; c.sites.append(s); c.step = 0
                    elif kind=="road": c.step+=1
                    else: up[0][1]+=1
            # harvest
            out=[0]*GOODS
            used=set()   # (site, hex) pairs: a company uses each hex once per OR
            for mi in sorted(c.mach,reverse=True):
                X,Y=roster[mi][1],roster[mi][2]; best=sorted((s for s in c.sites if sum((id(s),i) in used for i in range(3))<3),key=lambda s:-s[1])[:X]; ex=Y
                free={id(s):[i for i in range(3) if (id(s),i) not in used] for s in best}
                for s in best:
                    f=free[id(s)]; e=min(len(f)-1,ex); ex-=e
                    for h in f[:1+e]: out[s[0][h]]+=1; used.add((id(s),h))
                    if bonus[s[1]]: out[s[0][f[0]]]+=bonus[s[1]]
            rev=0
            for g in range(GOODS):
                made+=out[g]; stock[g]+=out[g]; rev+=out[g]*max(5*gscale,price(g)-SPREAD*gscale)
            revs.append(rev)
            target=roster[min(avail,len(roster)-1)][3]
            if c.cash<target*.6: c.cash+=rev            # withhold to save for a machine
            # buy a machine: forced if none, or an extra / newer one if under the limit and affordable
            while True:
                while avail<len(roster)-1 and left[avail]==0: avail+=1
                m=roster[avail]
                if c.mach and (len(c.mach)>=LIMIT[phase] or c.cash<m[3]*1.4): break
                if c.cash<m[3]: aid+=m[3]-c.cash; aidn+=1; c.cash=0
                else: c.cash-=m[3]
                left[avail]-=1; c.mach.append(avail); phase=max(phase,m[5])
                for d in cos: d.mach=[x for x in d.mach if roster[x][6] is None or roster[x][6]>avail]
                for d in cos: d.mach=sorted(d.mach)[-LIMIT[phase]:]
        rows.append((o,phase,st.mean(LAD[r] for r in rung),sum(stock),made,built,imp,sum(revs)/max(1,len(revs))))
    return rows, aid, aidn

if __name__=="__main__":
    print("columns: price OR1/4/8/14 | stock14 | made 8/14 | imports1-4 | revenue per company 4/8/14 | avg phase OR4/8/14 | presidents' bailouts, avg size")
    for n in (4,):
      for rn,ro in (("ideas",IDEAS),("higher+",HIGHER)):
       for ms in (1.0,.6):
        for gs in (1,2):
          for en,e in (("0/1/2",(0,1,2)),("0/2/5",(0,2,5)),("0/3/8",(0,3,8))):
           for bn,b in (("0/1/2",(0,1,2)),("0/1/1",(0,1,1))):
            rs=[run(ro,b,e,4,n,i,mscale=ms,gscale=gs) for i in range(100)]
            f=lambda o,k: st.mean(r[0][o-1][k] for r in rs)
            print(f"{rn:7} mach x{ms} goods x{gs} exp {en} bon {bn} |",*[f"{f(o,2):.0f}" for o in(1,4,8,14)],"|",f"{f(14,3):.0f} | {f(8,4):.0f} {f(14,4):.0f} | {sum(f(o,6) for o in range(1,5)):.1f} |",*[f"{f(o,7):.0f}" for o in(4,8,14)],"|",*[f"{f(o,1):.1f}" for o in(4,8,14)],f"| {st.mean(r[2] for r in rs):.1f} {st.mean(r[1]/max(1,r[2]) for r in rs):.0f}")
