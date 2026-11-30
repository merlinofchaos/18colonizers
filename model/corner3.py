"""Storage limits against cornering, alone and combined. The attacker tries every sensible plan each OR (what to buy,
what to keep) and the worst result for its rivals is reported, with what that plan costs it."""
import itertools
SELL=[10,15,20,25,30,35,40]; BUY=[13,20,26,33,40,46,52]
NEED={1:(0,0,1,1,1),2:(1,1,0,0,0)}      # brick lumber meat bread iron
def run(store,to,limit,buildonly,plans,n=4,stock=5):
    """plans: {company: {or: keep-tuple}}. store None = no limit. to = 'market' or 'gone'. A plan's keep is what it ends its
    turn with beyond what it builds; with to='gone' it may also buy out and destroy the rest ('burn')."""
    st=[stock]*5; rung=[2]*5; held=[[0]*5 for _ in range(n)]; net=[0]*n; bill=[[0,0] for _ in range(n)]
    for o in (1,2):
        for c in range(n):
            got=[0]*5
            for g in range(5):
                for _ in range(NEED[o][g]):
                    if held[c][g]: held[c][g]-=1; continue
                    if st[g] and (limit is None or got[g]<limit): p=BUY[rung[g]]; st[g]-=1; got[g]+=1
                    else: p=60
                    net[c]-=p; bill[c][o-1]+=p
            plan=plans.get(c,{}).get(o)
            if plan:
                keep,burn=plan
                for g in range(5):                          # sell what it no longer wants, buy what it does
                    while held[c][g]>keep[g]: held[c][g]-=1; st[g]+=1; net[c]+=SELL[rung[g]]
                    while held[c][g]<keep[g] and st[g] and not buildonly and (limit is None or got[g]<limit):
                        if store is not None and sum(held[c])>=store: break
                        held[c][g]+=1; st[g]-=1; got[g]+=1; net[c]-=BUY[rung[g]]
                    if burn[g] and not buildonly and store is not None and to=='gone':
                        while st[g] and (limit is None or got[g]<limit): st[g]-=1; got[g]+=1; net[c]-=BUY[rung[g]]
        for g in range(5):
            if st[g]<3: rung[g]=min(6,rung[g]+1)
            elif st[g]>7: rung[g]=max(0,rung[g]-1)
    value=[sum(held[c][g]*SELL[min(6,rung[g]+2)] for g in range(5)) for c in range(n)]
    return bill,net,value,held
KEEP=[k for k in itertools.product(range(5),repeat=5) if sum(k)<=12]
def attack(store,to,limit,buildonly,who):
    base=run(store,to,limit,buildonly,{})
    top=store if store is not None else 12
    k1=[k for k in itertools.product((0,),(0,),range(5),range(5),range(5)) if sum(k)<=top]
    k2=[k for k in itertools.product(range(5),range(5),(0,),(0,),(0,)) if sum(k)<=top]
    b1=[(0,0,0,0,0)]+([(0,0,1,1,1),(0,0,0,0,1)] if to=='gone' else []); b2=[(0,0,0,0,0)]+([(1,1,0,0,0)] if to=='gone' else [])
    best=None; best1=None
    rivals=[c for c in range(4) if c not in who]
    P1=[(k,b) for k in k1 for b in b1]; P2=[(k,b) for k in k2 for b in b2]
    # the two ORs need different goods, so each is optimised alone; two companies use the two strongest plans each
    def score(plans):
        r=run(store,to,limit,buildonly,plans)
        h=[sum(r[0][c][i]-base[0][c][i] for c in rivals)/len(rivals) for i in (0,1)]
        cost=sum(base[1][c]-r[1][c]-r[2][c]+base[2][c] for c in who)
        return h,cost
    res=[]
    for o,P in ((1,P1),(2,P2)):
        cand=[]
        if len(who)==1: cand=[{who[0]:{o:p}} for p in P]
        else:
            small=[p for p in P if sum(p[0])>=min(top,3)-1 or any(p[1])][:120]
            cand=[{who[0]:{o:p},who[1]:{o:q}} for p in small for q in small]
        s=[(score(pl)) for pl in cand]
        res.append(max(s,key=lambda x:(round(x[0][o-1],3),-x[1])))
    return res
rows=[("today",None,'market',None,False),("storage 3, discards to the market",3,'market',None,False),("storage 3, discards leave the game",3,'gone',None,False),
 ("storage 3 + buy at most 2 of a good",3,'market',2,False),("storage 5, to the market",5,'market',None,False),("storage 2, to the market",2,'market',None,False),
 ("buy only for this build",None,'market',None,True),("buy only for this build + storage 3",3,'market',None,True)]
print("worst extra cost per rival, and what that plan costs the attacker after reselling its hoard two ORs later (negative = it profits)\n")
print(f"{'rule':40} {'one company: OR1':>18} {'OR2':>14} {'two companies: OR1':>20} {'OR2':>14}")
for name,*a in rows:
    one=attack(*a,[0]); two=attack(*a,[0,1])
    cell=lambda r,i: f"{r[i][0][i]:.0f} (cost {r[i][1]:.0f})"
    print(f"{name:40} {cell(one,0):>18} {cell(one,1):>14} {cell(two,0):>20} {cell(two,1):>14}")
print("\na corner by harvesting: a company that harvests H of one good an OR, sells one, and keeps the rest; goods held after 2, 4 and 6 ORs")
for H in (2,3,4):
    for name,cap in (("no limit",(99,)*6),("3 / 5 / 7 (yellow OR1-2, green 3-4, brown 5-6)",(3,3,5,5,7,7))):
        h=0; out=[]
        for o in range(6): h=min(cap[o],h+H-1); out.append(h)
        print(f"  H={H} {name:48} {out[1]:3} {out[3]:3} {out[5]:3}")
print("\nhow a yellow limit of 3 treats an honest builder, goods needed: road 2, village 3, town 4, city 5")
for phase,cap,top in (("yellow",3,"1+1 makes 2"),("green",5,"3+1 on towns makes 7"),("brown",7,"4+2 on cities makes 14")): print(f"  {phase}: keeps up to {cap}; its best harvester: {top}")
