"""Checks the closed-form enthalpies of calcdGHT (cases 1-3) against the Gibbs-Helmholtz
derivative -t^2 d(dGf0/t)/dt of the same species model, both in 50-digit arithmetic (mpmath).
Columns: species, pH, I, T, closed form, derivative (step 1e-8 K); then the central-difference
truncation error at h = 0.01 K. Species data: a hand-built species, acetate, ADP and CO2 total
(Alberty2006). usage: python3 closed_forms_check.py src/analysis/thermo/reactantContribution/calcdGHT.m
(feature 20261208-133922-blocker-batch-a, research R1)."""
import re, sys
from mpmath import mp, mpf, exp, log, sqrt
mp.dps=50
src=open(sys.argv[1],newline='').read().replace('\r','').split('\n')
def grab(start,end):  # 1-based inclusive lines
    s=' '.join(l.strip() for l in src[start-1:end])
    s=s.replace('...',' ')
    s=s.split('=',1)[1].rstrip().rstrip(';')
    s=s.replace('.^','**').replace('.*','*').replace('./','/').replace('^','**')
    return s
f1=grab(232,232); f2=grab(244,249); f3=grab(285,310)
R=mpf('8.31451')/1000; T=mpf('298.15'); p=mpf('9.20483');q=mpf(10)**3;r=mpf('1.284668');s=mpf(10)**5;u=mpf('4.95199');v=mpf(10)**8
def gc(t): return (mpf('9.20483')*t)/10**3-(mpf('1.284668')*t**2)/10**5+(mpf('4.95199')*t**3)/10**8
def dG(G,H,z,n,pH,I,t):
    g=[G[i]*t/T+H[i]*(1-t/T)-n[i]*R*t*log(mpf(10)**-pH)-gc(t)*(z[i]**2-n[i])*sqrt(I)/(1+mpf('1.6')*sqrt(I)) for i in range(len(G))]
    return -R*t*log(sum(exp(-x/(R*t)) for x in g))
def gh(G,H,z,n,pH,I,t,h=mpf('1e-8')):
    return -t**2*(dG(G,H,z,n,pH,I,t+h)/(t+h)-dG(G,H,z,n,pH,I,t-h)/(t-h))/(2*h)
def ev(f,G,H,z,n,pH,I,t):
    env=dict(R=R,T=T,p=p,q=q,r=r,s=s,u=u,v=v,exp=exp,pHr=mpf(pH),is_=mpf(I),t=mpf(t))
    names='ABCD','abcd','efgh'
    for k,(GG,HH,zz,nn) in enumerate(zip(G,H,z,n)):
        for nm,val in zip(names[k],(GG,HH,zz,nn)): env[nm]=mpf(val)
    return eval(f.replace('is','is_').replace('exp(','exp('),env)
cases=[([-100],[-50],[-1],[3]),([-396.45,-369.31],[-485.76,-486.01],[0,-1],[4,3]),
       ([-1906.13,-1947.10,-1971.98],[-2626.54,-2620.94,-2638.54],[-3,-2,-1],[12,13,14]),
       ([-527.81,-586.77,-623.11],[-677.14,-691.99,-699.63],[-2,-1,0],[0,1,2])]
for G,H,z,n in cases:
  for pH,I,t in [(7,0.25,310.15),(4.76,0.1,298.15),(6.3,0.25,280)]:
    G2=[mpf(x) for x in G];H2=[mpf(x) for x in H]
    f=[f1,f2,f3][len(G)-1]
    print(len(G),pH,I,t, mp.nstr(ev(f,G,H,z,n,pH,I,t),15), mp.nstr(gh(G2,H2,z,n,mpf(pH),mpf(I),mpf(t)),15))
print('truncation h=0.01')
for G,H,z,n in cases:
  for pH,I,t in [(7,0.25,310.15),(6.3,0.25,280),(7,0,298.15)]:
    G2=[mpf(x) for x in G];H2=[mpf(x) for x in H]
    print(len(G), mp.nstr(gh(G2,H2,z,n,mpf(pH),mpf(I),mpf(t),mpf('0.01'))-gh(G2,H2,z,n,mpf(pH),mpf(I),mpf(t)),5))
t=mpf('298.15'); print('RT2dadT', t**2*(-r/s+2*u*t/v))
