"""Three ways to soften the OR 1 hoard, for the last of 3 or 4 companies. Goods: brick lumber meat bread iron.
spite   = h of the others keep whatever 3 goods each hurts the last company most"""
import itertools, random
PAY=[13,20,26,33,40,46,52]; START=(3,2,1,2,3); STORE=3
STD=(0,0,1,1,1)
# eight recipes of three different goods, as even as they can be made: every good in 4, 5 or 6 of them
EIGHT=[(1,1,1,0,0),(0,1,1,1,0),(0,0,1,1,1),(1,0,0,1,1),(1,1,0,0,1),(1,0,1,0,1),(0,1,0,1,1),(0,1,1,0,1)]
def price(g): return PAY[START[g]]
def cost(st,need): return sum(price(g) if st[g]>0 else 60 for g in range(5) if need[g])
def home(st,need):
    for g in range(5):
        if need[g] and st[g]>0: st[g]-=1
def spite(stock,order,h):
    st=list(stock); last=order[-1]
    for n in order[:-1]: home(st,n)
    room=h*STORE; best=0
    need=[g for g in range(5) if last[g] and st[g]>0]
    for k in range(len(need)+1):
        for s in itertools.combinations(need,k):
            if sum(st[g] for g in s)<=room: best=max(best,sum(60-price(g) for g in s))
    return best
def row(name,stock,recipes):
    out=[]
    for n in (3,4):
        orders=list(itertools.permutations(recipes,n)) if len(recipes)>1 else [tuple(recipes*n)]
        for h in (1,2,3):
            if h<n:
                v=[spite(stock,o,h) for o in orders]; out.append(f"{sum(v)/len(v):4.0f}/{max(v):3.0f}")
    print(f"{name:42}"+"".join(f"{x:>11}" for x in out))
if __name__=="__main__":
    print("extra for the last company, average / worst over who starts and in what order\n")
    print(f"{'':42}{'3: 1 spite':>11}{'2 spite':>11}{'4: 1 spite':>11}{'2 spite':>11}{'3 spite':>11}")
    row("now: 5 of each",(5,)*5,[STD])
    for k in (6,7,8,9): row(f"{k} of the village goods, 5 of the others",(5,5,k,k,k),[STD])
    row("10 of each",(10,)*5,[STD])
    for k in (4,5,6): row(f"8 different recipes, {k} of each",(k,)*5,EIGHT)
    print("\nrecipe costs at opening prices:",sorted(sum(price(g) for g in range(5) if r[g]) for r in EIGHT),"standard:",sum(price(g) for g in range(5) if STD[g]))
    print("recipes using each good:",[sum(r[g] for r in EIGHT) for g in range(5)])
