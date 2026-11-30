"""The opening corner: what the first company gains by buying out iron, bread and meat in OR 1, and what it costs
the others. Arithmetic on the real rules, 4 companies, 5 of each good at $20 (buy $26, import $60). Nobody else
produces these goods before OR 4 worth speaking of, which is generous to the corner; see the last lines."""
SELL=[10,15,20,25,30,35,40]; BUY=[13,20,26,33,40,46,52]; IMPORT=60; N=4
def opening(limit, stock=5, start=2, hoard=1, imp=lambda r: IMPORT, escalate=False):
    """hoard = how many of the first companies buy all they may. Returns per-company cost of the village, and what each hoarder holds."""
    s=[stock]*3; pay=[]; held=[]; spent=[]
    for c in range(N):
        cost=0
        for g in range(3):                       # its own village first
            r=min(6,start+(stock-s[g])//1) if escalate else start
            if s[g]>0: cost+=BUY[r]; s[g]-=1
            else: cost+=imp(start)
        extra=0; x=0
        if c<hoard:
            for g in range(3):
                room=(limit-1) if limit else 99
                while s[g]>0 and room>0:
                    r=min(6,start+(stock-s[g])) if escalate else start
                    x+=BUY[r]; s[g]-=1; extra+=1; room-=1
        pay.append(cost); held.append(extra); spent.append(x)
    return pay,held,spent,s
for name,kw in (("no corner",dict(limit=1)),("today: corner all three",dict(limit=0)),("today, 2nd company is the same player's: both corner",dict(limit=0,hoard=2)),
    ("limit 3 of a good per company per OR",dict(limit=3)),("limit 2",dict(limit=2)),("limit 2, one player has the first two companies",dict(limit=2,hoard=2)),("limit 2, 6 of each in stock",dict(limit=2,stock=6)),
    ("import is $10 over the current price",dict(limit=0,imp=lambda r:BUY[r]+10)),("price rises a step for every one bought",dict(limit=0,escalate=True))):
    pay,held,spent,s=opening(**kw)
    print(f"{name:55} village costs {pay}  hoard {sum(held)} goods for ${sum(spent)}  left in market {s}")
print()
pay,held,spent,s=opening(0); h=held[0]; avg=spent[0]/h
print(f"the corner: {h} goods at ${avg:.0f} each, ${spent[0]}")
for name,p in (("sold to the market at OR 2 ($25)",25),("OR 3 ($30)",30),("OR 4 ($35)",35),("OR 5 ($40)",40)): print(f"  {name:38} {'profit' if p>=avg else 'loss'} ${abs(h*(p-avg)):.0f}")
for d in (40,50,59): print(f"  nine sold to the other three companies in OR 1 at ${d}: profit ${9*(d-avg):.0f}, and 3 goods left over")
print("treasuries by par:",{p:10*p for p in (60,70,80,90,100)}," the others' extra cost $%d is %d%% to %d%% of a $600 to $800 treasury"%(pay[1]-pay[0],100*(pay[1]-pay[0])/600,100*(pay[1]-pay[0])/800))
for lim in (2,3):
    p,h2,sp,s=opening(lim); a=sp[0]/max(1,sum(h2)); print(f"limit {lim}: hoard {sum(h2)} goods, worst extra cost to a rival ${max(p)-min(p)}; profit at OR 4 ${sum(h2)*(35-a):.0f}")
# the ladder after a full corner, if rivals' first harvests do reach the market: 1 of each good a round from OR 3
rung=2; stock=0; path=[]
for o in range(1,8):
    if o>=3: stock+=1
    rung=min(6,rung+1) if stock<3 else max(0,rung-1) if stock>7 else rung
    path.append(SELL[rung])
print("price after each OR if rivals sell one of each good a round from OR 3:",path)
