"""Selling a fresh good to a sibling company at an absurd price and paying it out. One player runs A and B.
Float B, let A sell B one good for B's whole treasury, pay it as A's dividend."""
def strip(parB, a, b, treasury, priceA=80, step=10, harvester=80):
    """a, b = the president's share of A and B. Returns what the president put into B, gets at once, and what the others lose."""
    put=b*10*parB; pay=treasury//10*int(a*10); double=treasury>=2*priceA
    return put,pay,(2 if double else 1 if treasury>=priceA else 0)*step*int(a*10),int((1-b)*10)*parB
print("B floats (10 x par in its treasury), pays $78 for a home and $80 for a harvester, and then buys one good from A for all it has left.\n")
print(f"{'par B':>6} {'A owned':>8} {'B owned':>8} {'put into B':>11} {'dividend back':>14} {'A shares rise':>14} {'others put into B':>18}")
for parB in (60,80,100):
    for a,b in ((.6,.6),(.6,.3),(.5,.2)):
        t=10*parB-78-80
        put,pay,up,oth=strip(parB,a,b,t)
        print(f"{parB:>6} {a:>8.0%} {b:>8.0%} {put:>11.0f} {pay:>14} {up:>14} {oth:>18}")
print("\nthe same with the price of a good in such a sale capped (A harvests 4 goods, B has $642, par 80, 60% of each):")
for cap in (60,100,150,None):
    t=642 if cap is None else min(642,4*cap)
    put,pay,up,oth=strip(80,.6,.6,t); print(f"  cap {cap or 'none':>5}: moves ${t}, president gets ${pay}, A moves {'twice' if t>=160 else 'once' if t>=80 else 'not at all'}")
