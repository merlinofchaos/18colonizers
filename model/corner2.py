"""Candidate fixes for cornering, each put through the same attacks. Deterministic, no bots: the attacker simply buys
all it may (keeping $80 for a harvester), the others only build. Recipes, prices, thresholds and order are the real ones.
Goods: 0 brick 1 lumber 2 meat 3 bread 4 iron."""
SELL=[10,15,20,25,30,35,40]; BUY=[13,20,26,33,40,46,52]
VILLAGE=(0,0,1,1,1); ROAD=(1,1,0,0,0)
class Rule:
    def __init__(s,name,limit=None,buildonly=False,restock=0,imp=None,step=False,cap=None,kit=False,stock=5,carry=0,spread=None,reverse=False,lo=3,hi=7,homefee=False,rest_reserve=False,extra=None):
        s.__dict__.update(locals())
def play(R,hoarders,n=4,late=False,ors=2):
    st=[R.stock]*5; rung=[2]*5; cash=[1000]+[800]*(n-1); held=[[0]*5 for _ in range(n)]; spent=[0]*n; bill=[0]*n; first_bill=[0]*n; lateb=None
    def price(g): return BUY[rung[g]]
    def imp(g): return price(g)+R.imp if R.imp is not None else 60
    for o in range(1,ors+1):
        order=list(range(n))
        if R.reverse and o==1: order=order[::-1]
        for c in order:
            bought=[0]*5
            up=[0]*5                                    # rungs climbed this OR by purchases
            def unit(g): return BUY[min(6,rung[g])]
            need=VILLAGE if o==1 else ROAD
            if not (o==1 and (R.kit or R.homefee)):
                for g in range(5):
                    for _ in range(need[g]):
                        if held[c][g]>0: held[c][g]-=1; continue
                        if st[g]>0 and (R.limit is None or bought[g]<R.limit):
                            p=unit(g); st[g]-=1; bought[g]+=1
                            if R.step: rung[g]=min(6,rung[g]+1)
                        else: p=imp(g)
                        cash[c]-=p; bill[c]+=p
                        if o==1: first_bill[c]+=p
            elif R.homefee: cash[c]-=80; bill[c]+=80; first_bill[c]+=80
            if c in hoarders and R.buildonly and R.extra:   # build plus a few more goods of any kind
                n_=0
                for g in (4,3,2,0,1) if o==1 else (0,1,4,3,2):
                    if st[g]>0 and n_<R.extra and cash[c]>=unit(g)+(80 if o==1 else 0):
                        p=unit(g); st[g]-=1; n_+=1; held[c][g]+=1; cash[c]-=p; spent[c]+=p
            if c in hoarders and not R.buildonly:
                for g in (4,3,2,0,1) if o==1 else (0,1,4,3,2):
                    while st[g]>0 and (R.limit is None or bought[g]<R.limit) and (R.cap is None or sum(held[c])<R.cap):
                        p=unit(g)
                        if cash[c]-p<(80 if o==1 else 0): break
                        st[g]-=1; bought[g]+=1; held[c][g]+=1; cash[c]-=p; spent[c]+=p
                        if R.step: rung[g]=min(6,rung[g]+1)
            for g in range(5): st[g]=max(st[g],R.restock)
        for g in range(5):
            if st[g]<R.lo: rung[g]=min(6,rung[g]+1)
            elif st[g]>R.hi: rung[g]=max(0,rung[g]-1)
    # a company starting in the next OR: what its village costs
    lateb=0 if R.kit else 80 if R.homefee else sum(price(g) if st[g]>0 else imp(g) for g in (2,3,4))
    H=sum(map(sum,held)); S=sum(spent)
    later=[min(6,r+2) for r in rung]
    sale=sum(held[c][g]*SELL[later[g]] for c in range(n) for g in range(5))-R.carry*H*2
    return dict(bill=bill,first=first_bill,H=H,S=S,late=lateb,profit=sale-S,st=st,imp=imp)
RULES=[Rule("today"),
 Rule("limit 2 a good a turn, 5 in stock",limit=2),Rule("limit 2, 6 in stock",limit=2,stock=6),Rule("limit 1 beyond your build",limit=2,stock=6) if False else Rule("limit 3, 6 in stock",limit=3,stock=6),
 Rule("buy only what you build with now",buildonly=True),Rule("...and 6 in stock",buildonly=True,stock=6),
 Rule("build, plus 1 other good",buildonly=True,extra=1),Rule("build, plus 1 of each of 2 goods",buildonly=True,extra=2),
 Rule("limit 2, 8 in stock",limit=2,stock=8,lo=5,hi=11),
 Rule("market refilled to 1 after each turn",restock=1),Rule("market refilled to 2 after each turn",restock=2),
 Rule("import at price + $10",imp=10),Rule("price climbs with each purchase",step=True),Rule("...and import at price + $10",step=True,imp=10),
 Rule("hold at most 6 goods",cap=6),Rule("$5 a good held at the end of each OR",carry=5),
 Rule("8 of each in stock",stock=8,lo=5,hi=11),Rule("free goods for the home village",kit=True),Rule("home village costs a flat $80",homefee=True),Rule("OR 1 in reverse order",reverse=True)]
print("rival = extra each other company pays, in OR1 (village) and OR2 (road). two = the same when one player has the first two companies.")
print("late = village for a company starting in OR 3 (no corner / corner). hoard = goods held after OR2. profit = from holding two more ORs and selling to the market. squeeze = most it could charge rivals above cost, OR1+2\n")
print(f"{'rule':42} {'rival OR1':>9} {'OR2':>5} {'two OR1':>8} {'OR2':>5} {'late':>10} {'hoard':>6} {'cost':>6} {'profit':>7} {'squeeze':>8}")
for R in RULES:
    base=play(R,[]); a=play(R,[0]); b=play(R,[0,1])
    f=lambda x,k,who: round(sum(x['first'][i] if k==1 else x['bill'][i]-x['first'][i] for i in who)/len(who)-sum(base['first'][i] if k==1 else base['bill'][i]-base['first'][i] for i in who)/len(who))
    r=[1,2,3]; t=[2,3]
    if R.reverse: pass
    squeeze=sum(max(0,(a['bill'][i]-base['bill'][i])) for i in r)
    print(f"{R.name:42} {f(a,1,r):>9} {f(a,2,r):>5} {f(b,1,t):>8} {f(b,2,t):>5} {str(base['late'])+'/'+str(a['late']):>10} {a['H']:>6} {a['S']:>6} {a['profit']:>7} {squeeze:>8}")
