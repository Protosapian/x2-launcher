import re, os, sys
src = open(os.path.expanduser('~/city/tools/snd.py')).read().split("save('pistol'")[0]; exec(src)
def sq(d, n, lo, hi):
    y = np.zeros(int(d*SR))
    for i in range(n): a = rng.exponential(d*.22); k = int(a*SR); q = rng.uniform(.02, .07); f = rng.uniform(lo, hi); t = T(q); x = np.sin(2*np.pi*np.cumsum(f*(1+rng.uniform(-.5, .9)*t/q))/SR)*np.sin(np.pi*t/q)**2*rng.uniform(.2, 1)+bp(rng.normal(size=len(t)), lo, hi*2)*np.sin(np.pi*t/q)*.5; y[k:k+len(x)] += x[:max(0, len(y)-k)] if k < len(y) else 0
    return y*np.exp(-T(d)/(d*.4))
crk = lambda d: mix(d, *[(bp(wn(.03), 900, 6000)*ex(.03, .004), rng.uniform(0, .07), rng.uniform(.5, 1.2)) for _ in range(9)])
save('splat', mix(.7, (bp(wn(.3), 90, 900)*ex(.3, .05), 0, 1.6), (sq(.6, 30, 250, 1400), .01, .8), (bp(wn(.4), 1500, 6000)*ex(.4, .06), 0, .25)))
save('gib', np.tanh(1.5*mix(1.1, (bp(wn(.5), 50, 600)*ex(.5, .07), 0, 2.4), (crk(.3), 0, 1.6), (sq(1.0, 60, 200, 1600), .02, 1.1))))
save('squish', mix(.35, (sq(.3, 14, 300, 1300), 0, 1), (bp(wn(.1), 120, 700)*ex(.1, .02), 0, .8)), .7); save('snap', mix(.3, (crk(.25), 0, 1.4), (bp(wn(.15), 100, 600)*ex(.15, .03), 0, 1)))
save('fall', mix(.35, (bp(wn(.3), 50, 320)*ex(.3, .045), 0, 1.6), (bp(wn(.2), 700, 2600)*ex(.2, .03), .01, .2)), .8)
