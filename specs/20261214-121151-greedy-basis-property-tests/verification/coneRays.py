# Enumerate extreme rays of the left cone {w >= 0 : w' N = 0}: a support s gives an extreme ray iff
# the restriction N(s,:)' has nullity 1 and its null vector is strictly positive on s.
import itertools, numpy as np
from fractions import Fraction
def extreme_rays(N):
    m = N.shape[0]; rays = []
    for size in range(1, m + 1):
        for s in itertools.combinations(range(m), size):
            A = N[list(s), :].T          # columns = species in support
            if size - np.linalg.matrix_rank(A) != 1: continue
            _, _, vt = np.linalg.svd(A); v = vt[-1]
            if np.all(v > 1e-12) or np.all(v < -1e-12):
                v = np.abs(v); v = v / v.min()
                w = np.zeros(m); w[list(s)] = v
                if not any(set(s) > set(np.nonzero(r)[0]) for r in rays):
                    rays.append(np.round(w, 9))
    return rays
N2 = np.array([[-1,1,0,0],[0,-1,1,0],[1,0,-1,0],[-1,0,1,0],[1,0,0,-1],[0,0,-1,1]], float)
S4 = np.array([[1],[-1],[0]], float)
for name, N in [('N2 (F2; species Xe Xp Xc Yc Ye Yp)', N2), ('S4 (F4)', S4)]:
    r = extreme_rays(N)
    print(f'{name}: rank {np.linalg.matrix_rank(N)}, nullity {N.shape[0]-np.linalg.matrix_rank(N)}, {len(r)} extreme rays')
    for w in r: print('   ', [int(x) if x == int(x) else x for x in w])
