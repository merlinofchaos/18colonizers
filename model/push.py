"""Who gains by buying the FIRST harvester of each tier?  Exact best harvest, stylized networks. No prices move.

For each purchase: the buyer's income before/after, and what a rival holding a given set loses.
Networks, goods prices, harvester prices and copy counts are assumptions, printed below. Run: python3 model/push.py
"""
import itertools, functools

def best(machs, sites):
    """sites: tuple of (hexes, bonus). Bonus is per harvester visit. Hexes don't overlap between sites."""
    machs=tuple(sorted(machs,reverse=True))
    @functools.lru_cache(None)
    def go(mi, used):
        if mi==len(machs): return 0
        X,Y=machs[mi]; b=go(mi+1,used)
        av=[i for i in range(len(sites)) if used[i]<sites[i][0]]
        for k in range(1,min(X,len(av))+1):
            for pick in itertools.combinations(av,k):
                for ext in itertools.product(*[range(sites[i][0]-used[i]) for i in pick]):
                    if sum(ext)>Y: continue
                    u=list(used); v=0
                    for i,e in zip(pick,ext): u[i]+=1+e; v+=1+e+sites[i][1]
                    b=max(b,v+go(mi+1,tuple(u)))
        return b
    return go(0,tuple([0]*len(sites)))

M={"1":(1,0),"1+1":(1,1),"2":(2,0),"2+1":(2,1),"3+1":(3,1),"2+2":(2,2),"3+2":(3,2),"2+3":(2,3),"4+2":(4,2),"3+3":(3,3),"4+4":(4,4)}
TIER={"1":0,"1+1":1,"2":1,"2+1":2,"3+1":3,"2+2":3,"3+2":4,"2+3":4,"4+2":5,"3+3":5,"4+4":6}
PRICE=[80,150,250,330,550,650,800]
RUST={0:2,1:3,2:4,3:6}                 # tier -> tier whose first purchase rusts it
LIMIT=[4,4,4,3,2,2,2]
COUNT=[6,5,4,3,3,2,None]
V=lambda h,b=0:(h,b)
# (label, first machine bought, network, average sell price, cases)
STEPS=[
 ("first 2+1 (about OR 4-5)", ["2+1"], (V(2),V(3)), 28, [["1","1"],["1+1"],["1+1","1"],["1","1","1+1"],["1+1","1+1"],[]]),
 ("first 3+1 / 2+2 (about OR 7)", ["3+1","2+2"], (V(2,1),V(3,1),V(3,0)), 30, [["1+1","2"],["2+1"],["2+1","1+1"],["2+1","2+1"],["1+1","1+1"],[]]),
 ("first 3+2 / 2+3 (about OR 9-10)", ["3+2","2+3"], (V(2,1),V(3,1),V(3,1)), 30, [["2+1"],["2+1","2+1"],["3+1"],["2+1","3+1"],["3+1","3+1"],[]]),
 ("first 4+2 / 3+3 (about OR 11)", ["4+2","3+3"], (V(2,1),V(3,2),V(3,1),V(3,0)), 27, [["3+1"],["2+2","3+1"],["3+2"],["3+2","3+1"],["3+2","3+2"],[]]),
 ("first 4+4 (about OR 13)", ["4+4"], (V(2,1),V(3,2),V(3,2),V(3,1)), 24, [["3+1"],["3+1","3+1"],["3+2","3+1"],["3+2","4+2"],[]]),
]
def after(hold,tier): return [m for m in hold if RUST.get(TIER[m],99)>tier]
def keep(hold,tier,net):
    h=after(hold,tier); L=LIMIT[tier]
    if len(h)<=L: return h
    return list(max(itertools.combinations(h,L),key=lambda c:best([M[x] for x in c],net)))
def inc(hold,net,p): return best([M[m] for m in hold],net)*p

if __name__=="__main__":
    print("copies",COUNT,"prices",PRICE,"\n")
    for label,buys,net,p,cases in STEPS:
        tier=TIER[buys[0]]
        print(f"== {label}: ${PRICE[tier]}, hexes+bonus {net}, ${p}/good")
        print("   holding".ljust(22),"now".rjust(5),"if it buys".rjust(26),"payback".rjust(10),"if a rival buys".rjust(17))
        for c in cases:
            now=inc(c,net,p); r=inc(keep(c,tier,net),net,p)
            opts=[]
            for b in buys:
                kept=keep(c,tier,net)
                if len(kept)>=LIMIT[tier]:        # must have room: drop the weakest (assumes it may discard)
                    kept=list(max(itertools.combinations(kept,LIMIT[tier]-1),key=lambda x:best([M[m] for m in list(x)+[b]],net)))
                opts.append((inc(kept+[b],net,p),b))
            g,b=max(opts)
            gain_vs_rival=g-r
            pay=f"{PRICE[tier]/gain_vs_rival:.1f} ORs" if gain_vs_rival>0 else "never"
            print("   "+("+".join("["+x+"]" for x in c) or "nothing").ljust(19),f"{now:5}",f"{b}: {g} ({g-now:+})".rjust(26),pay.rjust(10),f"{r} ({r-now:+})".rjust(17), " <- must buy" if c and not after(c,tier) else "")
        print()
    print("payback = price / (income if it buys, minus income if a rival makes the purchase instead)")
