"""Reproducible synthetic tap study. Requires Python 3 and NumPy. No player telemetry."""
import numpy as np

def dice(seed):
    rng=np.random.default_rng(seed)
    n=400000
    # Portrait widths, height/width ratios, margins and board positions in logical pixels.
    w=rng.choice([320,360,375,390,402,412,432,480],n)
    h=w*rng.choice([1.68,1.80,1.94,2.08],n)
    side=np.minimum(w-2*np.minimum(rng.choice([4,8,8,16,36],n),(w-260)/2),h-235)
    u=np.minimum(1,side/416)
    seat=rng.integers(4,size=n)
    top=seat<2
    margin=rng.choice([0.,.5,.5,1.],n)
    room=98+(h-side-235)*margin
    clearance=np.where(top, room, h-side-room-60)
    half=np.clip(62*u+13,44,70)/2
    gap=np.maximum(5*u,half-31*u)
    cap=clearance-gap-31*u
    # Fold four seats into a coordinate system with positive y away from the board.
    # Mix face taps, broad thumb landings, near-edge approaches and taps on the pin.
    aim=rng.choice(4,n,p=[.47,.25,.20,.08])
    x=np.array([20.5,14,17,-32.5])[aim]*u+rng.normal(0,np.array([10,17,19,12])[aim])
    y=np.array([1,19,33,3])[aim]*u+rng.normal(0,np.array([11,17,16,13])[aim])
    # Control touches at nearby empty space, toward the hint arrow and in the board.
    group=rng.integers(3,size=n)
    nx=np.where(group==1,57.5*u+rng.uniform(3,54,n),rng.uniform(-56,56,n)*u)
    ny=np.where(group==0,31*u+rng.uniform(23,99,n),
                np.where(group==1,rng.normal(0,22,n),-31*u-gap-rng.uniform(.1,55,n)))
    def measure(dx,dy):
        halfwidth=np.minimum(63.5,74.5*u)+np.minimum(dx,np.maximum(0,74.5*u-63.5))
        outside=np.minimum(half+dy,cap)
        def hit(a,b):return (abs(a)<=halfwidth)&(b>=-half)&(b<=outside)
        return hit(x,y).mean(), hit(nx,ny).mean()
    options=[]
    for dx in (0,4,6,8,10,12,14,16):
        for dy in range(0,49,4):
            yes,no=measure(dx,dy)
            options.append((yes-.5*no,dx,dy,yes,no))
    print('dice',seed,'400k intended + 400k controls. score, extra side, outward, hit, false',sorted(options,reverse=True)[:3])
    print('by reach',[(i,*(round(v*100,2) for v in measure(0,i))) for i in range(0,49,4)])
    print('old iOS reference',((abs(x)<=np.minimum(63.5,74.5*u))&(abs(y)<=half)).mean())
    print('old tray only',((abs(x)<=57.5*u)&(abs(y)<=31*u)).mean())

def tokens(seed):
    rng=np.random.default_rng(seed)
    # Horizontal, vertical, shared pairs, triple, four, two pairs, corner, diagonal.
    groups=[[(0,0),(0,1)],[(0,0),(1,0)],[(-.20,0),(.20,0)],
            [(-.32,0),(0,0),(.32,0)],[(-.45,0),(-.15,0),(.15,0),(.45,0)],
            [(-.20,0),(.20,0),(-.20,1),(.20,1)],[(0,0),(1,0),(1,1),(1,2)],[(0,0),(1,1)]]
    results=[]
    for j,positions in enumerate(groups):
        n=25000
        pts=np.array(positions)
        intended=rng.integers(len(pts),size=n)
        target=pts[intended].copy().astype(float)
        target[:,1]-=rng.choice([.69,.52,.05],n,p=[.63,.23,.14])
        target+=rng.normal(size=(n,2))*rng.choice([.075,.15,.25],(n,1))
        dx,dy=(target[:,None,:]-pts).transpose(2,0,1)
        old=(abs(dx)<.60)&(dy> -1.35)&(dy<.16)
        legacy=len(pts)-1-np.argmax(old[:,::-1],axis=1)
        base=(old.any(1)&(legacy==intended)).mean()
        rates=[]
        for bias in (0,.04,.08,.12,.16,.24,.36):
            score=dx*dx+np.minimum((dy+.66)**2,(dy+.04)**2+bias)
            rates.append(((score.argmin(1)==intended)&(score.min(1)<.8**2)).mean())
        results.append([base]+rates)
    print('tokens',seed,'200k aims. legacy box, then foot penalties 0 .. .36',np.round(np.mean(results,0),4))
    print('pair',np.round(results[2],4),'vertical',np.round(results[0],4))

for seed in (290,291):
    dice(seed)
    tokens(seed)
