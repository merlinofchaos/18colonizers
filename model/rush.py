"""Rushing the first harvesters: what a second (or third, fourth) 1 bought in OR 1 is worth.
Part 1 geometry: how many goods a home can give. Part 2: can the 2+1 arrive in OR 1, and who can force it?
Part 3: the bots, with the number each company buys in OR 1 set by hand."""
import itertools, random
from collections import defaultdict, Counter
import game, market as mk
H,V,A=mk.island()
edge=Counter(len(h) for h in V.values())
print("corners by number of hexes:",dict(edge),"| coast corners touch 1 or 2 hexes")
print("goods a home gives per OR: one per hex it touches, whatever the number of harvesters, so at most 2\n")
tot=Counter(); pairs=Counter()
for s in range(4000):
    r=random.Random(s); g=[x for x,n in enumerate((3,4,5,4,3)) for _ in range(n)]; r.shuffle(g); G=dict(zip(H,g))
    two=[tuple(sorted(G[h] for h in V[v])) for v in V if len(V[v])==2]
    tot["two"]+=len(two); tot["bl"]+=sum(p==(0,1) for p in two); tot["none"]+= (0,1) not in two
print(f"2-hex coast corners a map: {tot['two']/4000:.1f}, giving brick+lumber (a road every turn): {tot['bl']/4000:.2f}; maps with none: {tot['none']/4000:.0%}\n")

print("can a 2+1 (which rusts the 1s) be bought in OR 1? 6 at $80, 4 at $150, then $250. Limit 4, village $79, $10 x par in the treasury")
def reach(n,par,solo):
    """solo: only the LAST company pushes; the others each buy the number of harvesters in `solo`. Otherwise all push."""
    best=None
    def buy(c,left,cash,h,mx):
        k=next(i for i,x in enumerate(left) if x>0)
        return k,(80,150,250)[k]
    left=[6,4,3]; hit=None
    for c in range(n):
        cash=10*par-79; h=0; want=4 if (solo is None or c==n-1) else solo
        while h<want:
            k=next((i for i,x in enumerate(left) if x>0),None);
            if k is None or k>2 or (80,150,250)[k]>cash: break
            left[k]-=1; cash-=(80,150,250)[k]; h+=1
            if k==2: return True
    return False
for n in (3,4):
    for solo,name in ((None,"everyone buys all they can"),(1,"others buy 1, last pushes"),(2,"others buy 2, last pushes"),(3,"others buy 3, last pushes")):
        print(f"   {n} companies, {name:28}", "  ".join(f"par ${p}: {'YES' if reach(n,p,solo) else 'no'}" for p in (60,70,80,90,100)))

print("\nbots, 4 companies at par $80. Income = goods harvested by that company at market prices, by OR 6 and by OR 10. 400 games")
TILES=(3,4,5,4,3)
base=dict(first_n=4,par=80,ors=20,g1=1,atk=.25,priv=True,push=100,counts=(6,4,3,2,3,2,99),reform=True,hold="build",lo=3,hi=7,tiles=TILES,rung0=(3,2,1,2,3),st0=(5,5,7,7,7),budget=[(20,20),(60,20),(150,25)])
def go(name,rush):
    d=defaultdict(float); firsts=defaultdict(list)
    for s in range(400):
        f,*_=game.run(s,track=d,rush=rush,**base)
        for k in (1,2,3): firsts[k].append(f.get(k,21))
    n=d["n"]
    print(f"{name:46} 2 at OR {sum(firsts[1])/n:3.1f}, 2+1 at {sum(firsts[2])/n:3.1f}, 3+1 at {sum(firsts[3])/n:3.1f} | by OR 6: "+" ".join(f"{d[('in',i,6)]/n:4.0f}" for i in range(4))+" | by OR 10: "+" ".join(f"{d[('in',i,10)]/n:4.0f}" for i in range(4))+" | goods OR2/3/4: "+" ".join(f"{sum(d[('goods',i,o)] for i in range(4))/n:.1f}" for o in (2,3,4)))
go("bots choose",None)
for r,name in (((1,1,1,1),"all buy 1"),((2,2,2,2),"all buy 2"),((2,1,1,1),"first buys 2, others 1"),((1,1,1,2),"last buys 2, others 1"),((1,2,2,2),"first buys 1, others 2"),((3,1,1,1),"first buys 3, others 1"),((4,1,1,1),"first buys 4, others 1"),((3,3,3,3),"all buy 3 (while they can)"),((4,4,4,4),"all buy 4 (while they can)")):
    go(name,dict(enumerate(r)))
