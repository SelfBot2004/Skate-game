"""Reference checks for ramp math only, not tests of the Godot runtime."""
import math, unittest, pathlib, re
ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = (ROOT/'scripts/lab.gd').read_text()
def values(name):
    return [float(x) for x in re.search(r'const '+name+r' := \[([^]]+)\]', SRC).group(1).split(',')]
HEIGHTS, RUNS = values('HEIGHTS'), values('RUNS')
def profile(h,L,z):
    u = max(0,min(1,z/L)); return h*(1+math.cos(math.pi*u))/2
class RampReferenceTests(unittest.TestCase):
    def test_endpoints(self):
        for h,L in zip(HEIGHTS,RUNS):
            self.assertAlmostEqual(profile(h,L,0),h)
            self.assertAlmostEqual(profile(h,L,L),0)
    def test_smooth_endpoints(self):
        for h,L in zip(HEIGHTS,RUNS):
            e=1e-4
            self.assertLess(abs((profile(h,L,e)-h)/e),0.001)
            self.assertLess(abs(profile(h,L,L-e)/e),0.001)
    def test_monotonic(self):
        for h,L in zip(HEIGHTS,RUNS):
            samples=[profile(h,L,L*i/1000) for i in range(1001)]
            self.assertTrue(all(a>=b for a,b in zip(samples,samples[1:])))
    def test_max_slope_under_controller_limit(self):
        for h,L in zip(HEIGHTS,RUNS):
            self.assertLess(math.degrees(math.atan(h*math.pi/(2*L))),78)
    def test_energy_budget(self):
        for h in HEIGHTS:
            kicker=min(5,h*.25)
            self.assertGreater(h,kicker)
            self.assertLess(math.sqrt(3**2+2*9.81*h),75)
    def test_sampling_density(self):
        for L in RUNS:
            self.assertLessEqual(L/max(48,math.ceil(L/.75)),.75)
if __name__=='__main__':
    for h,L in zip(HEIGHTS,RUNS):
        print(f'{h:3.0f} m drop | {L:3.0f} m run | max slope {math.degrees(math.atan(h*math.pi/(2*L))):.1f} deg | ideal no-loss speed from rest {math.sqrt(2*9.81*h)*3.6:.1f} km/h',flush=True)
    unittest.main(verbosity=2)
