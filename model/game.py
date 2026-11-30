"""Cash model: companies float from player money, pay for building, and choose when to buy harvesters.

Bots. Simplified: players are one shared pool of cash; a new company floats in a stock round when the pool can pay
for 60 percent at par; one build action per OR; harvesters bought when income gain * expected ORs of use > price.
No attack purchases (nobody buys only to rust rivals), no blocking, no rival roads, no price manipulation,
no share price movement. One shared pool covers forced buys; if it cannot, the company closes and its slots reopen. Run: python3 model/game.py
"""
import random, statistics as st
from collections import defaultdict
import market as mk
SELL, BUY, IMPORT, COST = mk.SELL, mk.BUY, mk.IMPORT, mk.COST
TIERS = [[(1,0)], [(1,1),(2,0)], [(2,1)], [(3,1),(2,2)], [(3,2),(2,3)], [(4,2),(3,3)], [(4,4)]]
PRICE = [80,150,250,330,550,650,800]
RUSTS = {2:[0], 3:[1], 4:[2], 6:[3]}          # first purchase of tier k rusts these tiers
LIMIT = [4,4,4,3,2,2,2]
BUDGET = [(20,15),(60,25),(220,35)]
SITE_FEE = (40,60,100)

def run(seed, cap="full", counts=(6,5,4,3,3,2,99), par=80, maxco=8, newcos=True, pool0=2400, ors=16, first_n=3, priv=False, push=0, g1=1, atk=0.0, noclose=False, reform=False, knows_end=True, diag=None, reach=20, hold="none", track=None, tiles=(4,4,4,4,3), lo=3, hi=12, st0=(4,4,4,4,4), budget=None, leave=0, rung0=(2,2,2,2,2), storage=(3,5,7)):
    R=random.Random(seed); H,V,A=mk.island(); gl=[g for g in range(5) for _ in range(tiles[g])]; R.shuffle(gl); G=dict(zip(H,gl))
    stock=list(st0); BUD=budget or BUDGET; rung=list(rung0); lvl={}; slots=defaultdict(list); cos=[]; pool=pool0; left=list(counts); tier=0; top=0
    first={}; forced=0; PV=[[f,i,None] for f,i in ((20,5),(40,10),(70,15),(110,20),(160,25))] if priv else []; pool-=sum(x[0] for x in PV); aid=0.0; dead=0; tr=defaultdict(float); path=[[] for _ in range(5)]; floats=[]
    phase=lambda: 0 if top<g1 else 1 if top<4 else 2
    coast=[v for v in V if len(V[v])==2]
    def val(c,ms):                                    # income of a fleet at current prices
        o=mk.harvest(ms,c["m"],V,G,lvl,(0,1,2)); return sum(o[g]*SELL[rung[g]] for g in range(5))
    def rust(c_all,k):
        for d in c_all:
            d["h"]=[m for m in d["h"] if m[0] not in RUSTS.get(k,[])]
            L=LIMIT[max(top,0)]
            while len(d["h"])>L: d["h"].remove(min(d["h"],key=lambda m:PRICE[m[0]]))
    def stockround(o):
        nonlocal pool
        while len(cos)+(0 if reform else dead)<maxco and (newcos or len(cos)<first_n) and pool>=6*par+(0 if len(cos)<first_n else 100):
            pool-=6*par; cos.append(dict(cash=(10 if cap=="full" else 6)*par,m=[],h=[],step=0,sold=6,par=par,start=o,g=[0]*5)); floats.append(o)
            if len(cos)>=first_n and o==1: break
        for c in cos:
            while c["sold"]<10 and pool>=c["par"]+300:
                pool-=c["par"]; c["sold"]+=1
                if cap!="full": c["cash"]+=c["par"]
    o=0; nsr=0; gstart=None; sets=[1,2,3]
    while o<ors:
        stockround(o+1)
        for _ in range(sets[phase()]):
            if o>=ors: break
            o+=1
            p=phase()
            for x in PV:                                  # private income until the first permanent
                if top<4:
                    if x[2] is None: pool+=x[1]
                    elif x[2] in cos: x[2]['cash']+=x[1]
            for g in range(5):
                if o==1: break                       # exports and prices come at the END of an OR: nothing before the first
                b,c_=BUD[p]; q=min(max(0,stock[g]-leave), b//SELL[rung[g]] if SELL[rung[g]]<=c_ else 0); stock[g]-=q; tr[('exp',p,g)]+=q; old_=rung[g]
                rung[g]=max(0,min(6,rung[g]+(1 if stock[g]<lo else -1 if stock[g]>hi else 0)))
            for g in range(5):
                tr[('top',g)]+=SELL[rung[g]]>=35; tr[('floor',g)]+=SELL[rung[g]]<=10; tr[('obs',g)]+=1; path[g].append(SELL[rung[g]])
            for g in range(5): tr[('price',o,g)]+=SELL[rung[g]]; tr[('stock',o,g)]+=stock[g]
            for c in list(cos):
                if c not in cos: continue
                def wish(c):                                          # best harvester worth buying now
                    k=next((k for k in range(7) if left[k]>0),6);
                    cur=val(c,[m[1] for m in c["h"]]) if c["m"] else 0
                    if not c["m"]: return None
                    horizon=max(1,min((ors-o) if knows_end else 99, 4 if k<=1 else 5 if k<=3 else 8))
                    best=None; attack=0
                    if atk and k>top and RUSTS.get(k):           # value of the first purchase to a rival-hurting president
                        loss=sum(val(d,[m[1] for m in d['h']])-val(d,[m[1] for m in d['h'] if m[0] not in RUSTS[k]]) for d in cos if d is not c and d['m'])
                        attack=atk*loss*horizon
                    for shape in TIERS[k]:
                        hs=[m for m in c["h"] if m[0] not in RUSTS.get(k,[])]
                        while len(hs)>=LIMIT[max(top,k)]: hs.remove(min(hs,key=lambda m:PRICE[m[0]]))
                        gain=val(c,[m[1] for m in hs]+[shape])-cur
                        worth=gain*horizon-PRICE[k]+(push if k==g1 and top<g1 and priv else 0)+attack
                        if best is None or worth>best[0]: best=(worth,k,shape)
                    return best
                def upcoming(c):                                     # goods wanted for the next two build actions
                    if not c["m"]: seq=["village","road"]
                    elif len(c["m"])<4: seq=[["road","road"],["road","village"],["village","road"]][min(2,c["step"])]
                    else:
                        u=[v for v in c["m"] if lvl[v]<phase()]; seq=[("town","city")[lvl[v]] for v in u[:2]]
                    n=[0]*5
                    for k in seq:
                        for g,q in enumerate(COST[k]): n[g]+=q
                    return n
                def sell_to_treasury(c,keep,minprice):
                    for g in range(5):
                        q=max(0,c["g"][g]-keep[g])
                        if q and SELL[rung[g]]>=minprice: c["g"][g]-=q; stock[g]+=q; c["cash"]+=q*SELL[rung[g]]; tr["treasury"]+=q*SELL[rung[g]]
                if hold=="ideal":                              # designer's company: sell one for the dividend, use or sell the rest next OR
                    w0=wish(c); want=bool(w0 and (w0[0]>0 or not c["h"]) and len(c["h"])<LIMIT[max(top,w0[1])])
                    if want or c["cash"]<200: sell_to_treasury(c,upcoming(c),0)
                    else: sell_to_treasury(c,upcoming(c),25)
                if hold=="full":
                    w0=wish(c); want=bool(w0 and (w0[0]>0 or not c["h"]) and len(c["h"])<LIMIT[max(top,w0[1])])
                    value=sum(max(0,c["g"][g]-upcoming(c)[g])*SELL[rung[g]] for g in range(5))
                    if want and c["cash"]<PRICE[w0[1]]<=c["cash"]+value: sell_to_treasury(c,upcoming(c),0)
                    else: sell_to_treasury(c,upcoming(c),30)
                # ---- build (one action)
                free=[v for v in V if v not in lvl and not any(a in lvl for a in A[v])]
                up=[v for v in c["m"] if lvl[v]<phase()]
                openv=[v for v in lvl if len(slots[v])<lvl[v]+1 and v not in c["m"] and len(V[v])==3]
                kind=None; site=None
                if not c["m"]:
                    f=[v for v in free if v in coast] or free
                    if phase()>=1 and openv: site=max(openv,key=lambda v:len(V[v])+lvl[v]); kind="slot"
                    elif f: site=R.choice(f); kind="village"
                elif len(c["m"])<4 and c["step"]>=2:
                    f=sorted(free,key=lambda v:(-len(V[v]),R.random()))
                    if f: kind,site="village",f[0]
                    elif openv: kind,site="slot",openv[0]
                elif len(c["m"])<4 and phase()>=1 and openv and c["step"]>=1: kind,site="slot",max(openv,key=lambda v:lvl[v])
                elif up and (len(c["m"])>=4 or R.random()<.4): kind=("town","city")[lvl[up[0]]]; site=up[0]
                elif len(c["m"])<4: kind="road"
                if kind=="slot":
                    fee=SITE_FEE[lvl[site]]
                    if c["cash"]>=fee: c["cash"]-=fee; slots[site].append(id(c)); c["m"].append(site); c["step"]=0
                elif kind:
                    cost=0; plan=[]
                    for g,q in enumerate(COST[kind]):
                        u=min(q,c["g"][g]); b=min(q-u,stock[g]); cost+=b*BUY[rung[g]]+(q-u-b)*IMPORT; plan.append((u,b))
                    tr['imports']+=sum(q-u-b for q,(u,b) in zip(COST[kind],plan)) if cost<=c['cash'] else 0
                    for g,(u,b) in enumerate(plan):
                        if cost<=c['cash']: tr[('imp',g)]+=COST[kind][g]-u-b; tr[('use',g)]+=COST[kind][g]
                    if cost<=c["cash"]:
                        tr['spent']+=cost
                        c["cash"]-=cost
                        for g,(u,b) in enumerate(plan): c["g"][g]-=u; stock[g]-=b
                        if kind=="village": lvl[site]=0; slots[site].append(id(c)); c["m"].append(site); c["step"]=0
                        elif kind=="road": c["step"]+=1
                        else: lvl[site]+=1
                # ---- harvest and dividend
                out=mk.harvest([m[1] for m in c["h"]],c["m"],V,G,lvl,(0,1,2)) if c["m"] else [0]*5
                sold=list(out)
                if hold!="none" and sum(out):
                    need=upcoming(c)
                    for g in range(5):
                        k_=min(sold[g],max(0,need[g]-c["g"][g]))
                        if hold=="ideal": k_=sold[g]
                        elif hold=="full" and SELL[rung[g]]<=15: k_=sold[g] if c["g"][g]<6 else k_   # cheap: wait for a better price
                        sold[g]-=k_; c["g"][g]+=k_
                    if not sum(sold):                                  # always sell one, so there is some payout
                        g=max((g for g in range(5) if out[g]),key=lambda g:SELL[rung[g]]); sold[g]+=1; c["g"][g]-=1
                rev=sum(sold[g]*SELL[rung[g]] for g in range(5))
                for g in range(5): stock[g]+=sold[g]
                tr['rev']+=rev; tr["kept"]+=sum(out)-sum(sold); tr["made"]+=sum(out)
                w=wish(c)
                target=PRICE[w[1]] if (w and (w[0]>0 or not c["h"])) else 0
                if rev and target and c["cash"]<target<=c["cash"]+2*rev: c["cash"]+=rev     # withhold to reach it soon
                elif rev:
                    d=rev//10; pool+=d*c["sold"];
                    if cap!="full": c["cash"]+=d*(10-c["sold"])      # partial cap: unsold treasury shares pay the company
                if g1<=top<4:                                  # companies may buy privates at twice face
                    for x in PV:
                        if x[2] is None and c['cash']>=2*x[0]+200: c['cash']-=2*x[0]; pool+=2*x[0]; x[2]=c; break
                # ---- buy
                for _b in range(4):
                    w=wish(c)
                    if w is None: break
                    worth,k,shape=w
                    need=not c["h"]
                    if not need and (worth<=0 or len(c["h"])>=LIMIT[max(top,k)]): break
                    if c["cash"]<PRICE[k] and need and hold!="none": sell_to_treasury(c,[0]*5,0)   # emergency sale of goods
                    if c["cash"]<PRICE[k]:
                        if not need: break
                        gap=PRICE[k]-c["cash"]; forced+=1
                        if gap>pool and not noclose:
                            dead+=1; cos.remove(c)
                            for v in c["m"]: slots[v].remove(id(c))
                            break
                        pool-=min(gap,max(0,pool)); aid+=gap; c["cash"]=0
                    else: c["cash"]-=PRICE[k]
                    left[k]-=1
                    if k not in first: first[k]=o
                    top=max(top,k); c["h"].append((k,shape)); rust(cos,k)
                cap=storage[phase()]
                while sum(c["g"])>cap:
                    g=max(range(5),key=lambda x:c["g"][x]); c["g"][g]-=1; stock[g]+=1
    if track is not None:
        for g in range(5):
            tr[('turns',g)]+=sum(1 for a,b,c in zip(path[g],path[g][1:],path[g][2:]) if (b-a)*(c-b)<0); tr[('ups',g)]+=sum(b>a for a,b in zip(path[g],path[g][1:])); tr[('downs',g)]+=sum(b<a for a,b in zip(path[g],path[g][1:]))
        track.setdefault('path',[]).append(path[4])
        for k_,v_ in tr.items(): track[k_]+=v_
        track['n']+=1; track['alive']+=len(cos); track['cash']+=sum(c['cash'] for c in cos); track['pool']+=pool
    if diag is not None:
        for c in cos: diag['+'.join(sorted(str(m[0]) for m in c['h'])) or 'none']+=1; diag['_cash']+=c['cash']; diag['_n']+=1
        diag['_left'].append(tuple(left[:6]))
    return first, len(cos), floats, forced, aid, dead, [len(c["h"]) for c in cos]

def report(label, **kw):
    rs=[run(i,**kw) for i in range(120)]
    s=[]
    for k in range(7):
        xs=[r[0][k] for r in rs if k in r[0]]
        s.append(f"{st.mean(xs):4.1f}({len(xs)/len(rs):3.0%})" if xs else "  --     ")
    g=[r[0].get(4,kw.get("ors",20)+1)-r[0][1] for r in rs if 1 in r[0]]
    print(f"{label:38}", " ".join(s), f"| green lasts {st.mean(g):4.1f} ORs | floated {st.mean(len(r[2]) for r in rs):.1f} closed {st.mean(r[5] for r in rs):.1f} | forced {st.mean(r[3] for r in rs):.1f}, players paid ${st.mean(r[4] for r in rs):.0f}")
if __name__=="__main__":
    names="brick lumber meat bread iron".split(); TILES=(3,4,5,4,3)
    B15=[(20,15),(60,20),(150,25)]; B20=[(20,20),(60,20),(150,25)]; B20b=[(40,20),(60,20),(150,25)]; B25=[(25,25),(60,25),(150,25)]
    base=dict(first_n=4,par=80,ors=20,g1=1,atk=.25,priv=True,push=100,counts=(6,4,3,2,3,2,99),reform=True,hold="build",lo=3,hi=7,tiles=TILES,st0=(5,)*5)
    flat=(2,2,2,2,2); low=(2,2,1,1,2); rare=(3,2,1,2,3); rare2=(3,2,1,1,3); all15=(1,)*5; steep=(4,2,1,2,4)
    cases=[("now: all $20, yellow to $15",flat,B15),("all $20, yellow exports 1 at $20",flat,B20),("all $20, yellow exports 2 at $20",flat,B20b),("all $15, yellow to $15",all15,B15),
      ("meat and bread $15",low,B15),("by rarity: iron brick 25, meat 15",rare,B15),("by rarity, yellow exports 1 at $20",rare,B20),("by rarity, yellow exports 1 at $25",rare,B25),("rarity, bread 15 too",rare2,B15),("steep: iron brick 30, meat 15",steep,B15)]
    print("goods: "+" ".join(names)+f", tiles {TILES}. 120 games a line\n")
    for label,r0,B in cases:
        d=defaultdict(float); report(label,track=d,**{**base,"rung0":r0,"budget":B}); n=d["n"]
        v=sum(BUY[r0[g]] for g in (2,3,4)); rd=sum(BUY[r0[g]] for g in (0,1))
        print(f"     opening village ${v}, road ${rd} | yellow exports a game: "+" ".join(f"{d[('exp',0,g)]/n:.1f}" for g in range(5))+" | imported: "+" ".join(f"{d[('imp',g)]/n:.1f}" for g in range(5))+f" | green {sum(d[('exp',1,g)] for g in range(5))/n:.0f}, brown {sum(d[('exp',2,g)] for g in range(5))/n:.0f}")
        print("     price during OR1/2/3/5/8/14: "+" | ".join(" ".join(f"{d[('price',o,g)]/n:2.0f}" for g in range(5)) for o in(1,2,3,5,8,14))+"   at $35+: "+" ".join(f"{d[('top',g)]/d[('obs',g)]:3.0%}" for g in range(5)))
    print("\nhow long yellow lasts: first 2 bought at OR (average above, column 2/1+1); ORs of exports it allows are one fewer")
