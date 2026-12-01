"""The first companies hoard village goods so the last must import. Storage 3, 5 of each in stock, prices by rarity.
Every company builds its home (iron, bread, meat) first; hoarders then keep up to 3 goods. Import $60."""
import itertools
SELL=[10,15,20,25,30,35,40]; PAY=[13,20,26,33,40,46,52]
START={"iron":3,"bread":2,"meat":1}; G=list(START)
def last_pays(stock,companies,hoarders,store=3):
    """the worst the hoarders can do to the last company, and the goods each kind they took"""
    best=(0,None)
    room=hoarders*store
    for take in itertools.product(range(stock+1),repeat=3):
        if sum(take)>room: continue
        left=[stock-(companies-1)-t for t in take]
        if min(left)<0: continue
        extra=sum(60-PAY[START[g]] for g,l in zip(G,left) if l<=0)
        if extra>best[0] or (extra==best[0] and best[1] and sum(take)<sum(best[1])): best=(extra,take)
    return best
if __name__=="__main__":
    print("extra the LAST company pays for its village ($79), at worst, by how many of the others hoard\n")
    print("opening stock   companies   1 hoards   2 hoard   3 hoard")
    for stock in (5,6,7):
        for n in (3,4):
            cells=[f"${last_pays(stock,n,h)[0]}" if h<n else "" for h in (1,2,3)]
            print(f"{stock:^13} {n:^11} "+"  ".join(f"{c:>8}" for c in cells))
    print("\nwhat 1 hoarder takes against the last of 4:",dict(zip(G,last_pays(5,4,1)[1])),"; 2 hoarders:",dict(zip(G,last_pays(5,4,2)[1])))
    print("\nis it good for the hoarder? A set of iron, bread and meat kept from OR 1, costing $%d:"%sum(PAY[START[g]] for g in G))
    cost=sum(PAY[START[g]] for g in G)
    for o in range(1,6):
        r={g:min(6,START[g]+o) for g in G}     # an empty market climbs one step at the end of each OR
        sale=sum(SELL[r[g]] for g in G); buy=sum(PAY[r[g]] for g in G)
        print(f"   OR {o+1}: sells for ${sale} ({sale-cost:+}), or saves ${min(buy,180)-cost:+} if it builds its second village with them")
    print("\nthe last company: a treasury of", {p:10*p for p in (60,65,70,80)}, "less a village at $180 and a harvester at $80 leaves", {p:10*p-260 for p in (60,65,70,80)}, "instead of", {p:10*p-159 for p in (60,65,70,80)})
    print("what operating one place earlier is worth to it: $101. What a par $10 higher costs its president at 60%: $60, and its treasury gets $100 more")
    print("\nif all of the first three keep a set of their own for their second village (nobody means any harm): the market has",[5-3-min(2,3) for _ in G],"left of each for the fourth")
