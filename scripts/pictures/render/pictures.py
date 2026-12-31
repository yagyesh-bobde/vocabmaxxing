"""Every picture (PICS) and every term (TERMS)."""
import json
import numpy as np
import post as P
PICS, TERMS = {}, []


class Pic:
    def __init__(self, jobs, fx, note): self.j, self.fx, self.note = jobs, fx, note
    def jobs(self, small):
        r = []
        for j in self.j:
            j = dict(j); w, h = j.pop('size', (1440, 960)); j.setdefault('spp', 192)
            if small and not j.pop('keep', 0): w, h = w // 3, h // 3; j['spp'] = min(j['spp'], 48)
            j.pop('keep', 0); j['size'] = [w, h]; r.append(j)
        return r
    def signature(self): return json.dumps([self.j, self.note], sort_keys=True)
    def make(self, tracer, small):
        import render
        bufs = []
        for j in self.jobs(small):
            i = tracer.get(j); b = {'col': render.load(i)}
            if j.get('gbuf'): b.update({k: render.load(i, k) for k in ('nd', 'alb', 'pos')})
            bufs.append(b)
        return P.out8(self.fx(*bufs))


def pic(slug, *jobs, fx=None, note=''): PICS[slug] = Pic(jobs, fx or (lambda b: P.tone(b['col'])), note)
def term(names, after, before=''): TERMS.extend((n.strip(), after, before) for n in names.split(';') if n.strip())
def J(scene, opts=None, **k): return {'scene': scene, 'opts': opts or {}, **k}




def merge(a, b): return {**a, **{k: ({**a[k], **v} if isinstance(v, dict) and isinstance(a.get(k), dict) else v) for k, v in b.items()}}
def isl(opts=None, **k): return J('island', opts, **k)
def st(obj='ball', opts=None, **k): return J('studio', {'obj': obj, **(opts or {})}, **k)
def sd(name, opts=None, **k): return st('none', opts, sdf=name, **k)
def ld(f='hills', **o): u = o.pop('job', {}); return J('tile', {'f': f, **o}, **u)
tone = P.tone

# =====================================================  THE ISLAND: light, sky, camera
BASE = isl(gbuf=1, spp=256)
pic('island', BASE)
GREY = {'uBg': [.20, .21, .23, 1], 'uClouds': 0, 'uZen': [.30, .31, .33], 'uHor': [.30, .31, .33], 'uGnd': [.2, .2, .2]}
pic('no-sky', isl(u=GREY))
term('skybox; sky dome', 'island', 'no-sky')
term('ambient light', 'ambient-flat', 'ambient-0')
# classic game shading
CL = dict(classic=1, spp=64, gbuf=1)
CU = {'uAmb': .55, 'uSpec': 2, 'uKs': .5, 'uShine': 60}
def cl(u=None, opts=None, **k): return isl(opts, u={**CU, **(u or {})}, **{**CL, **k})
pic('unlit', cl({'uDiff': 0, 'uShadow': 0}))
pic('classic', cl()); pic('no-shadow', cl({'uShadow': 0}))
term('shading', 'no-shadow', 'unlit'); term('unlit view', 'unlit', 'no-shadow'); term('cast shadow', 'classic-low', 'sm-none')
CLAY = {k: {'c': [.62, .60, .57], 'surf': 0, 'rough': .9} for k in (0, 1, 2, 3, 4, 5, 6, 7, 8, 9)}; NOSEA = {'uSea': 0, 'uBg': [.20, .21, .23, 1]}
HEM = {**NOSEA, 'uSunCol': [0, 0, 0], 'uHemi': 0, 'uAmb': .75, 'uShadow': 0, 'uZen': [.22, .48, .95], 'uGnd': [.75, .30, .08]}; HC = dict(opts={'plainLand': 1, 'noCol': 1}, mats=CLAY)
pic('ambient-0', cl({'uAmb': 0})); pic('ambient-flat', cl({'uHemi': 0, 'uAmb': .38})); pic('hemi-off', cl(HEM, **HC)); pic('hemi-on', cl({**HEM, 'uHemi': 1}, **HC))
term('ambient light term', 'ambient-flat', 'ambient-0'); term('hemisphere light', 'hemi-on', 'hemi-off')
AOU = {'uShadow': 0, 'uDiff': 9, 'uSpec': 0, 'uAmb': 2.2, 'uHemi': 0, **NOSEA}
pic('ao-off', cl({**AOU, 'uAmb': .85}, {'plainLand': 1, 'noCol': 1}, mats=CLAY)); pic('ao-on', cl({**AOU, 'uAO': 1.6, 'uAmb': 1.3}, {'plainLand': 1, 'noCol': 1}, spp=384, mats=CLAY))
term('ambient occlusion; screen space ambient occlusion; horizon-based ambient occlusion', 'ao-on', 'ao-off')
LOWSUN = {'uSunDir': [.72, .60, -.22], 'uEye': [.9, 4.0, 8.6], 'uAt': [.05, .45, .1], 'uFov': 34}
pic('shadow-hard', isl(u={**LOWSUN, 'uSunSize': .0})); pic('shadow-soft', isl(u={**LOWSUN, 'uSunSize': .22}))
term('soft shadows; penumbra', 'shadow-soft', 'shadow-hard'); term('hard shadows', 'shadow-hard', 'shadow-soft')
SM = {'uShadow': 2, **LOWSUN}
pic('sm-none', cl({'uShadow': 0, **LOWSUN})); pic('sm-good', cl({**SM, 'uSmRes': .012, 'uSmBias': .035})); pic('sm-acne', cl({**SM, 'uSmRes': .06, 'uSmBias': .0}, spp=32)); pic('sm-pan', cl({**SM, 'uSmRes': .012, 'uSmBias': .9}))
pic('sm-coarse', cl({**SM, 'uSmRes': .12, 'uSmBias': .02})); pic('sm-pcf', cl({**SM, 'uSmRes': .035, 'uSmBias': .02, 'uSmPcf': 4}))
term('shadow mapping', 'sm-good', 'sm-none'); term('shadow acne', 'sm-acne', 'sm-good'); term('shadow bias', 'sm-good', 'sm-acne'); term('peter panning', 'sm-pan', 'sm-good')
term('percentage-closer filtering', 'sm-pcf', 'sm-coarse'); term('ray traced shadows', 'classic-low', 'sm-coarse'); pic('classic-low', cl(LOWSUN)); term('shadow map resolution', 'sm-good', 'sm-coarse')
pic('shadow-blob', cl({'uShadow': 0, **LOWSUN}, x={1: 1})); term('blob shadow', 'shadow-blob', 'sm-none')

# air
pic('fog', isl(u={'uFog': [.50, .60, .70, .30], 'uFogP': [0, 7.2, 0, 0]})); pic('fog-height', isl(u={'uFog': [.62, .69, .76, .42], 'uFogP': [2.4, .10, 0, 0]}))
term('fog; fog effect; atmospheric perspective', 'fog', 'island'); term('height fog', 'fog-height', 'island')
BACK = {'uSunDir': [.42, .46, -.62], 'uSunCol': [7, 5.2, 3.2], 'uZen': [.05, .10, .22], 'uHor': [.30, .32, .36], 'uClouds': 0}
# night
NIGHT = {'uSunDir': [.55, .7, .25], 'uSunCol': [.26, .38, .62], 'uZen': [.006, .014, .045], 'uHor': [.03, .06, .13], 'uGnd': [.01, .015, .03], 'uClouds': 0}
GLOW = {8: {'e': [9, 4.6, 1.3], 'misc': 1}}; WINL = [{'p': [-.47, .95, .34], 'r': .12, 'c': [1.5, .75, .2]}, {'p': [-.85, 1.64, .38], 'r': .10, 'c': [.9, .45, .12]}]
def night(opts=None, u=None, **k): return isl(opts, u={**NIGHT, **(u or {})}, **k)
pic('night', night({'add': 'lamp'})); pic('night-glow', night({'add': 'lamp'}, mats=GLOW, lights=WINL)); LAMP = [{'p': [-.05, 1.95, 1.35], 'r': .14, 'c': [5.5, 3.1, 1.2]}]
pic('night-lamp', night({'add': 'lamp'}, mats={11: {'c': [0, 0, 0], 'e': [14, 8.5, 3.5], 'misc': 1}}, lights=LAMP, spp=384))
SPOT = [{'p': [3.0, 4.4, 4.2], 'r': .05, 'c': [120, 105, 85], 'd': [-2.2, -3.6, -3.3], 'cos': .972}]
pic('night-spot', night({'add': 'lamp'}, lights=SPOT)); pic('night-cookie', night({'add': 'lamp'}, lights=[{'p': [-2.4, 5.0, 6.8], 'r': .01, 'c': [230, 190, 130], 'd': [2.7, -4.3, -6.4], 'cos': .93, 'cookie': 2}]))
pic('night-spot2', night({'add': 'lamp'}, lights=[{'p': [-2.4, 5.0, 6.8], 'r': .01, 'c': [150, 125, 85], 'd': [2.7, -4.3, -6.4], 'cos': .93}]))
term('emissive surface', 'night-glow', 'night'); term('point light', 'night-lamp', 'night'); term('spot light', 'night-spot', 'night'); term('light cookie; gobo', 'night-cookie', 'night-spot2')
pic('bloom', night({'add': 'lamp'}, mats=GLOW, lights=WINL), fx=lambda b: tone(P.bloom(b['col'], .30, .9))); term('bloom', 'bloom', 'night-glow')
pic('halation', night({'add': 'lamp'}, mats=GLOW, lights=WINL), fx=lambda b: tone(P.halation(b['col']))); term('halation', 'halation', 'night-glow')
pic('lens-dirt', night({'add': 'lamp'}, mats=GLOW, lights=WINL), fx=lambda b: tone(P.lensdirt(b['col']))); term('lens dirt', 'lens-dirt', 'bloom')
pic('anamorphic', night({'add': 'lamp'}, mats=GLOW, lights=WINL), fx=lambda b: tone(P.streak(b['col']))); term('anamorphic flare', 'anamorphic', 'night-glow')
pic('day-for-night', BASE, fx=lambda b: tone(P.sat(np.clip(b['col'] * np.array([.14, .24, .50]), 0, 1), .7))); term('day for night', 'day-for-night', 'island')
pic('golden', isl(u={'uSunDir': [-.86, .22, .42], 'uSunCol': [7.5, 3.6, 1.1], 'uZen': [.10, .14, .34], 'uHor': [.85, .48, .26]})); term('golden hour', 'golden', 'island')
pic('blue-hour', isl(u={'uSunCol': [0, 0, 0], 'uZen': [.03, .07, .24], 'uHor': [.26, .24, .40], 'uGnd': [.03, .05, .1], 'uClouds': 0}, mats={8: {'e': [3.2, 1.7, .5], 'misc': 1}}, lights=[{**l, 'c': [v * .5 for v in l['c']]} for l in WINL])); term('blue hour', 'blue-hour', 'island')
pic('overcast', isl(u={'uSunCol': [.0, .0, .0], 'uZen': [.62, .66, .70], 'uHor': [.55, .59, .62], 'uClouds': 0})); term('overcast lighting; diffuse light', 'overcast', 'island'); term('directional light', 'island', 'overcast')
# water
CALM = {'uWave': .003, 'uEye': [.9, 1.35, 9.2], 'uAt': [.05, .62, 0], 'uSeaAbs': 2.2}
pic('water-dull', isl(u=CALM, x={13: 1})); pic('water-mirror', isl(u=CALM)); term('planar reflection; ray traced reflections; reflectivity', 'water-mirror', 'water-dull')
pic('water-wavy', isl(u={**CALM, 'uWave': .10})); term('water shader', 'water-wavy', 'water-dull')

# glass ball on the island

# camera
def cam(**u): return isl(u=u)
pic('dof', isl(u={'uAperture': .22, 'uFocus': 8.0}, spp=320)); term('depth of field', 'dof', 'island'); term('deep depth of field; deep focus composition', 'island', 'dof')
pic('motion-blur', isl({'noBall': 1}, sdf='roll', u={'uVel': [1.3, 0, 0], 'uSB': [.55, .9, 1.15, .7]}, x={9: -.25}, spp=320)); pic('no-motion-blur', isl({'noBall': 1}, sdf='roll', u={'uSB': [.95, .9, 1.15, .7]}, x={9: .4})); term('motion blur', 'motion-blur', 'no-motion-blur')
pic('fov-wide', cam(uFov=62)); term('field of view; wide-angle lens', 'fov-wide', 'island'); pic('fov-tele', cam(uFov=15, uAt=[.2, 1.0, 0])); term('zoom in; telephoto lens', 'fov-tele', 'island')
pic('dolly-zoom', cam(uEye=[.92, 1.28, 4.1], uAt=[.45, 1.10, 0], uFov=74)); pic('dolly-before', cam(uEye=[1.0, 1.9, 13.2], uAt=[.62, .95, 0], uFov=21)); term('dolly zoom', 'dolly-zoom', 'dolly-before')
ORTH = {'uEye': [6.6, 6.2, 8.4], 'uAt': [.0, .35, .1]}
pic('persp', cam(**{**ORTH, 'uEye': [3.1, 3.1, 4.3], 'uFov': 64})); pic('ortho', cam(**ORTH, uOrtho=6.6)); term('orthographic projection', 'ortho', 'persp'); term('perspective projection', 'persp', 'ortho')
pic('isometric', cam(uEye=[8, 8.5, 8], uAt=[0, .3, 0], uOrtho=7.0)); term('isometric view; isometric 3D; isometric projection', 'isometric', 'island')
pic('top-down', cam(uEye=[0, 20, .01], uAt=[0, 0, 0], uOrtho=7.6)); term('top-down view; bird\'s eye view', 'top-down', 'island')
pic('side-view', cam(uEye=[0, 1.45, 12], uAt=[0, 1.45, 0], uOrtho=3.9)); term('side-scrolling view', 'side-view', 'island')
pic('low-angle', cam(uEye=[2.3, .62, 4.3], uAt=[-.1, 1.75, -.2], uFov=52)); term('low angle shot; low angle; worm\'s eye view', 'low-angle', 'island'); pic('high-angle', cam(uEye=[1.0, 7.6, 7.4], uAt=[0, .2, .1], uFov=35)); term('high angle shot', 'high-angle', 'island')
pic('dutch', cam(uRoll=18, uFov=30)); term('dutch angle', 'dutch', 'island'); pic('fisheye', cam(uFish=165, uEye=[.6, 1.7, 4.2], uAt=[.1, .9, 0])); term('fisheye effect; fisheye lens', 'fisheye', 'island')
pic('close-up', cam(uEye=[1.6, 1.2, 4.0], uAt=[.95, .95, 1.1], uFov=30)); term('close-up', 'close-up', 'island'); pic('wide-shot', cam(uFov=80, uEye=[1.5, 3.2, 14], uAt=[0, 1.2, 0])); term('wide shot; establishing shot; extreme wide shot', 'wide-shot', 'close-up')
# more things on the island
pic('forest', isl({'noHouse': 1, 'noBall': 1, 'noTrees': 1, 'add': 'forest'}, u={'uEye': [.9, 3.6, 9]})); pic('one-tree', isl({'noHouse': 1, 'noBall': 1, 'noTrees': 1, 'add': 'onepine'}, u={'uEye': [.9, 3.6, 9]})); term('GPU instancing; instancing', 'forest', 'one-tree')
FIRE = [{'p': [-.15, .85, 1.55], 'r': .16, 'c': [4.6, 1.9, .5]}]
FM = {11: {'c': [0, 0, 0], 'e': [16, 6.5, 1.3], 'misc': 1}, 12: {'c': [0, 0, 0], 'e': [12, 4.4, .8], 'misc': 1}}
pic('fire', night({'add': 'fire', 'noBall': 1}, mats=FM, lights=FIRE, spp=384), fx=lambda b: tone(P.bloom(b['col'], .12, 1.2))); pic('sparks', night({'add': 'fire', 'noBall': 1, 'sparks': 130}, mats=FM, lights=FIRE, spp=384), fx=lambda b: tone(P.bloom(b['col'], .12, 1.2)))
term('particle system; ember particles; sparks effect; particle', 'sparks', 'fire')
pic('smoke', isl({'add': 'smoke'}, mats={12: {'c': [.93, .93, .94], 'rough': 1, 'f0': 0}})); term('smoke puffs', 'smoke', 'island')
pic('boxes', cl({}, {'add': 'boxes'}, mats={12: {'type': 4, 'e': [.05, 1.6, .55]}})); term('bounding box', 'boxes', 'classic')
pic('snow', isl(x={2: 1}, mats={k: {'surf': 13} for k in (2, 4, 5, 6)})); term('snow accumulation shader', 'snow', 'island')
LIGHTS = {12: {'e': [9, 4.5, 1.2], 'type': 4}, 13: {'e': [8, 2.0, 1.0], 'type': 4}, 14: {'e': [2.0, 5, 7], 'type': 4}}
BK = {'uEye': [1.6, 1.45, 5.2], 'uAt': [.95, 1.35, 1.15], 'uFov': 34, 'uSunCol': [1.3, 1.4, 1.8]}
pic('bokeh-sharp', night({'add': 'stringlights'}, u=BK, mats=LIGHTS)); pic('bokeh', night({'add': 'stringlights'}, u={**BK, 'uAperture': .17, 'uFocus': 3.6}, mats=LIGHTS, spp=640)); term('bokeh', 'bokeh', 'bokeh-sharp')

# drawn looks
TOON = {'uDiff': 4, 'uSpec': 3, 'uAmb': .30, 'uShine': 40}
def cels(b): return tone(b['col'] * 1.0)
pic('toon', cl(TOON, x={13: 1, 7: 1}), fx=lambda b: P.ink(cels(b), b, 5)); pic('toon-noline', cl(TOON, x={13: 1, 7: 1}), fx=cels); term('cel shading', 'toon', 'classic'); term('toon ramp', 'toon-noline', 'classic')
pic('outline', cl(), fx=lambda b: P.ink(tone(b['col']), b, 6)); term('toon outline; outline shader; inverted hull outline; Sobel outline', 'outline', 'classic')
pic('gooch', cl({'uDiff': 6, 'uShadow': 0}), fx=lambda b: P.ink(P.srgb(b['col'] * .9), b, 4)); term('Gooch shading', 'gooch', 'classic')
G = cl({'uAmb': .42})
pic('hatching', G, fx=lambda b: P.hatch(tone(b['col'], .4), b, False)); pic('cross-hatching', G, fx=lambda b: P.hatch(tone(b['col'], .4), b)); pic('stippling', G, fx=lambda b: P.stipple(tone(b['col'], .4), b)); pic('halftone', G, fx=lambda b: P.halftone(tone(b['col'], .2)))
term('hatching', 'hatching', 'classic'); term('cross-hatching', 'cross-hatching', 'classic'); term('stippling', 'stippling', 'classic'); term('halftone', 'halftone', 'classic')
pic('wireframe', J('island', {'landN': 34, 'lod': 1, 'ballN': 2, 'pineN': 10}, classic=1, spp=64, u={**CU, 'uWire': 2, 'uWireC': [1, 1, 1, 1.6], 'uSea': 0, 'uBg': [.015, .02, .035, 1], 'uDiff': 0}, mats={k: {'c': [0, 0, 0], 'e': e, 'type': 4, 'surf': 0} for k, e in {0: [.12, .42, .16], 1: [.8, .72, .6], 2: [.9, .2, .1], 3: [.4, .25, .15], 4: [.2, .7, .2], 5: [.1, .55, .35], 6: [.5, .5, .55], 7: [1, .35, .15], 8: [.2, .4, .6], 9: [.15, .5, .6]}.items()})); term('wireframe render; wireframe view; mesh', 'wireframe', 'island')
pic('clay', isl({'plainLand': 1, 'noCol': 1}, mats=CLAY, u={'uSea': 0, 'uBg': [.33, .32, .31, 1], 'uClouds': 0, 'uZen': [.5, .5, .5], 'uHor': [.5, .5, .5], 'uGnd': [.3, .3, .3], 'uSunCol': [3.2, 3.1, 3]})); term('clay render', 'clay', 'island')
LOW = {'landN': 14, 'lod': 0, 'ballN': 1, 'smooth': False, 'pineN': 6}
pic('low-poly', J('island', LOW, u={'uWave': .02})); term('low poly', 'low-poly', 'island'); term('high poly', 'island', 'low-poly')
pic('voxels', J('voxels')); term('voxel; voxel art; voxel rendering; voxel world; voxelization', 'voxels', 'island')
pic('points', J('points', {'n': 26000}, classic=1, u={'uDiff': 0}, spp=48)); term('point cloud; point cloud rendering; point-based rendering', 'points', 'island')
# buffers
alb = lambda b: P.srgb(b['alb'][..., :3])
pic('buf-depth', BASE, fx=P.depthview); pic('buf-normal', BASE, fx=P.normalview); pic('buf-albedo', BASE, fx=alb); pic('gbuffer', BASE, fx=lambda b: P.strips([alb(b), P.normalview(b), P.depthview(b)]))
term('z-buffer; depth texture; depth map', 'buf-depth', 'island'); term('normal view', 'buf-normal', 'island'); term('albedo', 'buf-albedo', 'island'); term('G-buffer', 'gbuffer', 'island'); term('deferred shading', 'island', 'gbuffer')
# noise and samples
pic('spp-4', isl(spp=3, per=3)); term('denoising; samples per pixel; temporal accumulation; progressive rendering', 'island', 'spp-4'); term('render noise', 'spp-4', 'island')
# pixels
LOWRES = dict(size=(216, 144), keep=1)
ZOOM = {'uEye': [.9, 2.35, 9.2], 'uAt': [-1.05, 1.55, 0], 'uFov': 17}
pic('aliased', cl({**ZOOM, 'uCenter': 1}, x={13: 1}, spp=1, per=1, **LOWRES), fx=lambda b: tone(b['col'])); pic('antialiased', cl(ZOOM, x={13: 1}, **{'spp': 64, **LOWRES}), fx=lambda b: tone(b['col'])); PICS['aliased'].note = PICS['antialiased'].note = 'nearest'
term('aliasing; stair-stepping', 'aliased', 'antialiased'); term('anti-aliasing; supersampling; multisample anti-aliasing', 'antialiased', 'aliased')
pic('low-res', isl(size=(180, 120), keep=1)); PICS['low-res'].note = 'smooth'; term('temporal upscaling', 'island', 'low-res')
GH = [isl({'noBall': 1}, sdf='roll', u={'uSB': [.55 - .42 * i, .9, 1.15, .7]}, x={9: -.42 * i}, spp=128) for i in range(5)]
pic('ghosting', *GH, fx=lambda *b: tone(P.ghost([i['col'] for i in b]))); pic('no-ghosting', GH[0]); term('ghosting', 'ghosting', 'no-ghosting')
pic('tearing', BASE, isl(u={'uEye': [1.75, 2.35, 9.1], 'uAt': [.90, .78, 0]}), fx=lambda a, b: P.tear(tone(a['col']), tone(b['col']))); term('screen tearing', 'tearing', 'island'); term('vertical sync', 'island', 'tearing')
# lens and film
def post(slug, names, fn, before='island', job=BASE): pic(slug, job, fx=lambda b: fn(b['col'])); term(names, slug, before)
S_ = lambda f: (lambda c: f(tone(c)))
post('vignette', 'vignette', S_(P.vignette)); post('chromatic-aberration', 'chromatic aberration', S_(P.aberr)); post('film-grain', 'film grain', S_(P.grain)); post('barrel', 'lens distortion; barrel distortion', S_(lambda s: P.distort(s, .38)))
post('pincushion', 'pincushion distortion', S_(lambda s: P.distort(s, -.22))); post('tilt-shift', 'tilt-shift look', lambda c: P.sat(tone(P.tiltshift(c)), 1.15)); post('sun-flare', 'lens flare', lambda c: tone(P.flare(c * .85, -1.12, .74, 1.9)))
post('crt', 'CRT filter', S_(P.crt)); post('scanlines', 'scanline effect', S_(P.scan)); post('overexposed', 'overexposure; clipped highlights', lambda c: P.srgb(np.clip(c * 1.9, 0, 1))); post('underexposed', 'underexposure', lambda c: tone(c, -2.2))
term('exposure', 'island', 'underexposed'); term('auto exposure; eye adaptation', 'island', 'overexposed'); post('no-tonemap', '', lambda c: P.srgb(np.clip(c * 1.55, 0, 1))); term('tone mapping; ACES; high dynamic range', 'island', 'no-tonemap')
W_, B_ = np.array([1.28, 1.0, .66]), np.array([.72, .97, 1.35])
post('graded', 'color grading; lookup table', S_(lambda s: P.split(P.scurve(P.sat(s, .92), .55)))); post('contrast', 'contrast', S_(lambda s: P.scurve(P.scurve(s, .8), .5)), 'flat-contrast'); pic('flat-contrast', BASE, fx=lambda b: P.sat(tone(b['col']), .8) * .5 + .28)
post('desaturated', 'desaturation', S_(lambda s: P.sat(s, .30))); post('vibrance', 'vibrance', S_(lambda s: P.vibrance(P.sat(s, .5), 2.2)), 'muted'); pic('muted', BASE, fx=lambda b: P.sat(tone(b['col']), .5))
post('hue-shift', 'hue shift', S_(lambda s: P.hue(s, 1.9))); post('white-warm', 'colour cast', lambda c: tone(c * W_)); term('white balance', 'island', 'white-warm'); post('cool', 'color temperature', lambda c: tone(c * B_), 'white-warm')
post('levels', 'levels adjustment; curves adjustment', S_(lambda s: P.levels(s * .5 + .28, .30, .80, .95)), 'flat-contrast'); post('inverted', 'color inversion', S_(lambda s: 1 - s)); post('grayscale', 'grayscale conversion', S_(lambda s: np.repeat(P.lum(s), 3, -1)))
post('sepia', 'sepia tone', S_(lambda s: np.clip(P.lum(s) * np.array([1.10, .90, .66]) + np.array([.04, .015, 0]), 0, 1))); post('bleach', 'bleach bypass', S_(lambda s: P.scurve(P.sat(s, .35), 1.0))); post('split-tone', 'split toning', S_(P.split))
post('duotone', 'gradient map; duotone photo; duotone treatment', S_(lambda s: P.gmap(s, [(.10, .04, .28), (.75, .15, .42), (1, .62, .32), (1, .95, .75)]))); post('crushed', 'crushed look', S_(lambda s: P.levels(s, .34, 1.0, .9))); post('lifted', 'lifted blacks', S_(lambda s: s * .72 + .24))
post('orange-teal', 'teal and orange', S_(P.tealorange))
post('gaussian-blur', 'Gaussian blur; Kawase blur', S_(lambda s: P.gauss(s, 17))); post('radial-blur', 'radial blur', S_(P.spinblur)); post('zoom-blur', 'zoom blur', S_(P.zoomblur)); post('directional-blur', 'directional blur', S_(lambda s: P.lineblur(s, .22, .05)))
post('frosted', 'frosted glass effect', S_(lambda s: P.frosted(s, -.95, .95, -.55, .55))); post('sharpened', 'unsharp mask; contrast adaptive sharpening', S_(lambda s: P.unsharp(P.gauss(s, 4.5), 7, 1.3)), 'soft'); pic('soft', BASE, fx=lambda b: P.gauss(tone(b['col']), 4.5))
post('oversharp', 'sharpening halo', S_(lambda s: P.unsharp(s, 9, 2.6))); post('kuwahara', 'Kuwahara filter; painterly style', S_(lambda s: P.sat(P.kuwahara(P.kuwahara(s, 26), 18), 1.15))); post('posterized', 'posterization', S_(lambda s: P.poster(P.gauss(s, 3), 4)))
post('pixelated', 'pixelation', S_(lambda s: P.up(P.cells(s, 20), s))); post('ascii', 'ASCII shader', S_(P.ascii_art)); post('dithered', 'ordered dithering', S_(lambda s: P.dither(s, 4, True)), 'banded'); pic('banded', BASE, fx=lambda b: P.dither(tone(b['col']), 4, False)); pic('banding', BASE, fx=lambda b: P.bands(tone(b['col']), 6)); term('color banding', 'banding', 'island')
post('one-bit', '1-bit style', S_(lambda s: P.dither(np.repeat(P.levels(P.lum(s), .22, .92, 1.25), 3, -1), 1, True, 6)))
term('median filter', 'median', 'speckled')
def speck(s): r = np.random.default_rng(2); h, w = 320, 480; m = np.asarray(Image_(r.random((h, w)), s)); s = s.copy(); s[m < .035] = .02; s[m > .965] = .98; return s
def Image_(a, s): return a[np.arange(s.shape[0]) * a.shape[0] // s.shape[0]][:, np.arange(s.shape[1]) * a.shape[1] // s.shape[1]]
pic('speckled', BASE, fx=lambda b: speck(tone(b['col']))); pic('median', BASE, fx=lambda b: P.median(speck(tone(b['col'])), 15))
pic('fireflies', BASE, fx=lambda b: tone(flies(b['col']))); term('fireflies', 'fireflies', 'island')
def flies(c): r = np.random.default_rng(5); m = Image_(r.random((320, 480)), c); c = c.copy(); c[m > .9965] = [30, 28, 24]; return c

# =====================================================  THE STUDIO: materials and shapes
def cs(u=None, obj='ball', opts=None, **k): k.setdefault('x', {7: 1}); return st(obj, opts, classic=1, spp=64, u={'uDiff': 1, 'uSpec': 0, 'uShadow': 1, 'uAmb': .22, 'uSunCol': [4.6, 4.2, 3.7], 'uSunSize': 0, **(u or {})}, **k)
pic('s-unlit', cs({'uDiff': 0, 'uShadow': 0}, mats={0: {'c': [.10, .15, .23]}})); pic('s-lambert', cs()); pic('s-phong', cs({'uSpec': 1, 'uKs': .9, 'uShine': 28})); pic('s-blinn', cs({'uSpec': 2, 'uKs': .9, 'uShine': 28}))
term('Lambertian reflectance; diffuse reflection', 's-lambert', 's-unlit'); term('Phong reflection model', 's-phong', 's-lambert'); term('Blinn-Phong', 's-blinn', 's-lambert'); term('specular highlight', 's-phong', 's-lambert')
LB = {'n': 2}
pic('s-flat', cs({'uFlat': 1, 'uSpec': 2, 'uKs': .8, 'uShine': 24}, opts=LB)); pic('s-smooth', cs({'uSpec': 2, 'uKs': .8, 'uShine': 24}, opts=LB)); pic('s-gouraud', cs({'uSpec': 2, 'uKs': 1.2, 'uShine': 24}, opts=LB, defs=['GOURAUD'])); pic('s-phongshade', cs({'uSpec': 2, 'uKs': 1.2, 'uShine': 24}, opts=LB))
term('flat shading', 's-flat', 's-smooth'); term('smooth shading', 's-smooth', 's-flat'); term('Gouraud shading; per-vertex lighting', 's-gouraud', 's-phongshade'); term('Phong shading; per-pixel lighting', 's-phongshade', 's-gouraud')
SIDE = {'uSunDir': [-.95, .45, .12], 'uAmb': .05}
pic('s-side', cs(SIDE)); pic('s-half', cs({**SIDE, 'uDiff': 2})); pic('s-wrap', cs({**SIDE, 'uDiff': 3})); term('half-Lambert', 's-half', 's-side'); term('wrap lighting', 's-wrap', 's-side')
FRONT = {'uSunDir': [-.15, .3, .95], 'uAmb': .10}
pic('mat-base', st()); term('physically based rendering; PBR look; Cook-Torrance model', 'mat-pbr', 's-blinn'); pic('mat-pbr', st(mats={1: {'rough': .3}}))
def m1(slug, names, before='mat-base', obj='ball', opts=None, **mat): x = mat.pop('x', {}); k = mat.pop('k', {}); pic(slug, st(obj, opts, mats={1: mat}, x=x, **k)); names and term(names, slug, before)
m1('rough-1', 'matte finish', rough=1, f0=.02); m1('rough-0', '', 'rough-1', rough=.05); m1('metal-1', 'metallic map', 'mat-base', metal=1, rough=.22, c=[.95, .55, .25]); m1('chrome', 'mirror reflection; specular reflection; environment mapping; reflection probe', 'brushed', metal=1, rough=.0, c=[.95, .95, .95])
m1('brushed', 'glossy reflection', 'chrome', metal=1, rough=.38, c=[.95, .95, .95]); term('roughness', 'brushed', 'chrome')

m1('aniso', 'anisotropic shading', 'brushed', metal=1, rough=.34, c=[.95, .95, .95], k={'defs': ['ANISO vec3(0.,1.,0.)']}); m1('coat', 'clearcoat', 'coat-off', rough=.6, coat=1, c=[.55, .03, .03]); m1('coat-off', '', rough=.6, c=[.55, .03, .03])
m1('fresnel-view', 'Fresnel effect; Schlick approximation', 'fresnel-off', surf=11); m1('fresnel-off', '', type=4, e=[.05, .05, .05], c=[0, 0, 0])
m1('iridescent', 'iridescence; iridescent material; thin-film interference', 'chrome', metal=1, rough=.12, surf=8); m1('glass', 'refraction; index of refraction; IOR value', 'glass-1', 'posts', type=1, c=[.95, .98, 1], ior=1.5, rough=0, abs=.35)
CHK = {'uBg': [0, 0, 0, 0]}
m1('glass-1', '', 'glass', 'posts', type=6, c=[.62, .80, .95], abs=.30, rough=.02); m1('glass-rough', 'frosted glass', 'glass', 'posts', type=1, c=[.95, .98, 1], ior=1.45, rough=.45, abs=.35); m1('glass-solid', '', 'glass', 'posts'); term('transparency; refractive transparency; transmission', 'glass', 'glass-solid'); m1('glass-tint', 'tinted glass', 'glass', 'posts', type=1, c=[.95, .45, .12], ior=1.5, rough=0, abs=1.3)
pic('bump-flat', st(mats={1: {'surf': 5}}, x={0: 0, 2: 1})); pic('bump-on', st(mats={1: {'surf': 5}}, x={0: .10, 2: 1})); pic('displaced', sd('cobble', mats={1: {'surf': 5}}, x={0: 0, 2: 1}))
term('normal map; bump map', 'bump-on', 'bump-flat'); term('displacement map; displace modifier', 'displaced', 'bump-on')
pic('waves-0', sd('waves', x={0: 0}, mats={1: {'c': [.10, .42, .55]}})); pic('waves-1', sd('waves', x={0: .60}, mats={1: {'c': [.10, .42, .55]}})); term('vertex displacement', 'waves-1', 'waves-0')
WALL = {'uSunDir': [.35, .80, .75], 'uSunCol': [4.6, 4.2, 3.6], 'uSunSize': .02, 'uAt': [0, 1.35, 0], 'uEye': [-1.6, 1.5, 6.2]}
for k in range(3): pic(f'wall-{k}', st('wall', mats={1: {'surf': 6}}, x={0: k}, u=WALL))
term('parallax mapping; parallax occlusion mapping', 'wall-2', 'wall-1')
pic('tri-off', st('trio', mats={k: {'surf': 4} for k in (1, 2, 3)}, x={0: 0}, u={'uEye': [2.6, 2.9, 6.0]})); pic('tri-on', st('trio', mats={k: {'surf': 4} for k in (1, 2, 3)}, x={0: 1}, u={'uEye': [2.6, 2.9, 6.0]})); term('triplanar mapping', 'tri-on', 'tri-off')
pic('tex-on', st(mats={1: {'surf': 10, 'c': [1, 1, 1], 'rough': .4}}, x={3: 1.0, 4: 0})); term('procedural texture', 'tex-on', 'mat-base')
pic('uv-check', st('uvball', mats={1: {'surf': 18, 'c': [1, 1, 1]}})); term('UV mapping; UV checker', 'uv-check', 'mat-base')
m1('rust', 'surface imperfections; weathering', 'metal-clean', surf=9, metal=1, rough=.25, c=[.70, .72, .75]); m1('metal-clean', '', metal=1, rough=.25, c=[.70, .72, .75]); m1('wet', 'wetness effect', 'dry', surf=19, rough=.85, c=[.45, .33, .24]); m1('dry', '', rough=.85, c=[.45, .33, .24])
m1('dissolve', 'dissolve shader', 'mat-base', surf=15, x={0: .50, 12: 1}); DK = {'uSunCol': [.5, .5, .55], 'uEnvK': .22}
pic('holo-off', sd('bear')); pic('hologram', sd('bear', mats={1: {'surf': 7}, 2: {'surf': 7}, 3: {'surf': 7}}, u={**DK}, x={12: 1}), fx=lambda b: tone(P.bloom(b['col'], .16, .5))); term('hologram shader; hologram effect; holographic look', 'hologram', 'holo-off')
pic('emissive-off', st(u=DK)); pic('emissive', st(u=DK, mats={1: {'c': [0, 0, 0], 'e': [5.5, 1.6, .4]}}), fx=lambda b: tone(P.bloom(b['col'], .10, 1.0))); term('mesh light', 'emissive', 'emissive-off')
pic('alpha-off', st('card', mats={1: {'surf': 16}}, u={'uSunDir': [-.3, .6, .8]})); pic('alpha-on', st('card', mats={1: {'surf': 16, 'cut': 1}}, u={'uSunDir': [-.3, .6, .8]})); term('alpha testing; alpha channel', 'alpha-on', 'alpha-off')
pic('card-side', st('card', {'turn': 1.15}, mats={1: {'surf': 16, 'cut': 1}}, u={'uSunDir': [-.3, .6, .8]})); term('billboard', 'alpha-on', 'card-side')
pic('screen-door', st(mats={1: {'cut': 4}}, x={0: .5})); term('screen-door transparency', 'screen-door', 'mat-base'); pic('alpha-blend', st(mats={1: {'type': 6, 'abs': .45}})); term('alpha blending; opacity', 'alpha-blend', 'mat-base')
CAU = {'uSunDir': [-.62, .62, .1], 'uSunCol': [4.5, 4.1, 3.5], 'uEye': [0, 3.0, 6.0], 'uAt': [.35, .72, 0], 'uSunSize': .02}
CO = {'cau': 'ball', 'cauSun': [-.62, .62, .1], 'cauW': 8, 'back': -6, 'floor': [.42, .40, .38]}; CG = {1: {'type': 1, 'c': [.95, .98, 1], 'ior': 1.5, 'rough': 0, 'abs': .3}}
pic('caustics-off', st('ball', CO, u=CAU, mats=CG, noCaustic=1)); pic('caustics', st('ball', CO, u=CAU, mats=CG, x={11: 8})); term('caustics; photon mapping', 'caustics', 'caustics-off')
# z-fighting
ZF = {'uEye': [1.6, 1.9, 5.6], 'uAt': [0, .85, 0], 'uFov': 29}
pic('zfight-off', st('twoboxes', mats={1: {'surf': 14, 'c': [1, 1, 1]}}, u=ZF)); pic('zfight', st('twoboxes', mats={1: {'surf': 14, 'c': [1, 1, 1]}}, u=ZF, x={0: 420})); term('z-fighting', 'zfight', 'zfight-off')
# lights on the bear
B0 = {'uEnvK': .05, 'uSunCol': [0, 0, 0]}
KEY, FILL, BACKL = {'p': [-3.0, 3.6, 3.6], 'r': .5, 'c': [36, 32, 27]}, {'p': [3.8, 2.0, 3.6], 'r': 1.1, 'c': [8, 9.5, 12.5]}, {'p': [2.0, 3.8, -3.0], 'r': .3, 'c': [150, 138, 118], 'd': [-2.0, -2.6, 3.0], 'cos': .90}
RIMS = [{'p': [2.3, 2.6, -2.6], 'r': .25, 'c': [150, 138, 118], 'd': [-2.3, -1.4, 2.6], 'cos': .90}, {'p': [-2.3, 2.6, -2.6], 'r': .25, 'c': [150, 138, 118], 'd': [2.3, -1.4, 2.6], 'cos': .90}]
def bear(*l, **u): return sd('bear', {'back': -9}, lights=list(l), u={**B0, **u}, spp=256)
pic('light-none', bear({'p': [0, 5, 2], 'r': 1., 'c': [6, 6, 6.5]})); pic('light-key', bear(KEY)); pic('light-keyfill', bear(KEY, FILL)); pic('light-back', bear(BACKL)); pic('light-three', bear(KEY, FILL, BACKL)); pic('light-rim', bear(KEY, *RIMS)); pic('light-silhouette', st('none', {'noFloor': 1}, sdf='bear', u={'uEnvK': .02, 'uSunCol': [0, 0, 0], 'uBg': [.95, .62, .32, 1]}))
term('key light', 'light-key', 'light-none'); term('fill light', 'light-keyfill', 'light-key'); term('back light; backlighting', 'light-back', 'light-none'); term('three-point lighting', 'light-three', 'light-key'); term('rim lighting; rim light', 'light-rim', 'light-key'); term('silhouette', 'light-silhouette', 'holo-off')
pic('light-low', bear({'p': [-4.4, 2.4, .9], 'r': .15, 'c': [46, 42, 36]}, uEnvK=.01)); term('low-key lighting; chiaroscuro', 'light-low', 'light-high'); pic('light-high', st('none', {'floor': [.80, .80, .79]}, sdf='bear', u={'uEnvK': 2.4, 'uSunCol': [1.2, 1.15, 1.1], 'uSunSize': .35, 'uSunDir': [-.3, .7, .8]})); term('high-key lighting', 'light-high', 'light-low')
pic('light-under', bear({'p': [0, .25, 3.0], 'r': .1, 'c': [22, 19, 15]})); pic('light-small', bear({'p': [-2.6, 3.4, 2.4], 'r': .02, 'c': [34, 31, 27]}, uEnvK=.12)); pic('light-area', bear({'p': [-2.6, 3.4, 2.4], 'r': 1.5, 'c': [34, 31, 27]}, uEnvK=.12)); term('area light; softbox', 'light-area', 'light-small'); term('hard light', 'light-small', 'light-area')
# modelling
WR = {'uWire': 1, 'uWireC': [.03, .05, .09, 1.3]}; WW = {'uWire': 1, 'uWireC': [1, 1, 1, 1.4]}
DOG = {'uEye': [-1.0, 2.0, 6.4], 'uAt': [0, .92, 0], 'uFov': 27}
for k in (0, 1, 3): pic(f'sub-{k}', st('cage', {'sub': k}, u={**DOG, **WR}))
term('subdivision surface; subdivision modeling', 'sub-3', 'sub-0')
CR = {'uEye': [0, 2.2, 6.0], 'uAt': [0, .82, 0]}
def crate(slug, **o): pic(slug, st('crate', o, u=CR, mats={1: {'rough': .3}}))
crate('box-sharp'); crate('box-round', r=.22, seg=10); crate('box-chamfer', r=.26, seg=1, facet=1); term('bevel; fillet', 'box-round', 'box-sharp'); term('chamfer', 'box-chamfer', 'box-sharp'); term('sharp edge', 'box-sharp', 'box-round')
SV = {'uEye': [0, 3.4, 5.4], 'uAt': [0, .45, 0]}
pic('extrude-0', st('star', {'h': .03}, u=SV)); pic('extrude-1', st('star', {'h': .95}, u=SV)); term('extrude', 'extrude-1', 'extrude-0')
VM = {1: {'c': [.10, .42, .50], 'rough': .25}, 2: {'c': [.8, .8, .8]}}
pic('lathe-0', st('vase', {'profile': 1}, mats={**VM, 1: {'c': [.95, .55, .2]}})); pic('lathe-1', st('vase', mats={**VM, 1: {'c': [.95, .55, .2], 'rough': .25}})); term('surface of revolution; revolve', 'lathe-1', 'lathe-0')
for s, o in {'col-0': {}, 'col-twist': {'twist': 2.6}, 'col-bend': {'bend': 1.35}}.items(): pic(s, st('column', o, u={**WR, 'uAt': [0, 1.05, 0], 'uEye': [0, 1.9, 7]}))
term('twist deformer', 'col-twist', 'col-0'); term('mesh deformer', 'col-bend', 'col-0')
BV = {'uEye': [.9, 2.5, 6.0], 'uAt': [0, .98, 0]}; BM = {1: {'c': [.90, .17, .06], 'rough': .35}, 2: {'c': [.10, .42, .50], 'rough': .35}, 3: {'c': [.95, .68, .25], 'rough': .35, 'f0': .04}}
for i, s in enumerate(('bool-union', 'bool-sub', 'bool-int', 'bool-csg')): pic(s, sd('bool', x={0: i}, u=BV, mats=BM))
term('boolean modeling; boolean modifier', 'bool-sub', 'bool-union'); term('constructive solid geometry', 'bool-csg', 'bool-union'); term('boolean intersection', 'bool-int', 'bool-union')
pic('meta-0', sd('meta', x={0: .001})); pic('meta-1', sd('meta', x={0: .62})); term('metaballs; implicit surface; smooth minimum', 'meta-1', 'meta-0')
for i in (0, 3): pic(f'menger-{i}', sd('menger', x={0: i}, u=BV, step=.7))
term('fractal', 'menger-3', 'menger-0')
pic('normals', st('arrows', mats={2: {'c': [.1, .75, .85], 'rough': .5}})); term('surface normal; vertex normal; normal vector', 'normals', 'mat-base')
LV = {'uEye': [2.3, 2.2, 6.2], 'uAt': [.15, .95, -.6], 'uFov': 32, **WW}; LM = {1: {'c': [.12, .36, .09], 'rough': .8}, 2: {'c': [.36, .20, .10]}}
pic('lod-full', st('lods', {'a': 3, 'b': 3, 'c': 3, 'back': -8}, u=LV, mats=LM)); pic('lod', st('lods', {'a': 3, 'b': 1, 'c': 0, 'back': -8}, u=LV, mats=LM)); term('level of detail', 'lod', 'lod-full')
MV = {**WR}
pic('dense', st('ball', {'n': 4}, u={'uWire': 1, 'uWireC': [1, 1, 1, .7], 'uFlat': 1})); pic('reduced', st('ball', {'n': 1}, u={**WW, 'uFlat': 1})); term('mesh simplification; decimate modifier', 'reduced', 'dense'); term('triangle count; polygon budget', 'dense', 'reduced')
NN = {'w': 16, 'img': 'face'}
pic('tex-nearest', st('crate', NN, mats={1: {'surf': 17, 'c': [1, 1, 1]}}, x={0: 0}, u=CR)); pic('tex-bilinear', st('crate', NN, mats={1: {'surf': 17, 'c': [1, 1, 1]}}, x={0: 1}, u=CR)); term('nearest-neighbor filtering', 'tex-nearest', 'tex-bilinear'); term('bilinear filtering; texture filtering', 'tex-bilinear', 'tex-nearest')

# =====================================================  THE LONG FLOOR: textures far away
PL = dict(size=(480, 320), keep=1, spp=1, per=1); PU = {'uCenter': 1, 'uSunSize': 0}
def floor(slug, mode, extra=None, **k): pic(slug, J('plain', classic=1, x={0: mode, **(extra or {})}, u={**PU, 'uAmb': .6, 'uSpec': 0}, **{**PL, **k})); PICS[slug].note = 'nearest'
floor('floor-raw', 1); floor('floor-mip', 2); floor('floor-aniso', 3)
term('mipmap; trilinear filtering', 'floor-mip', 'floor-raw'); term('moiré pattern', 'floor-raw', 'floor-aniso'); term('anisotropic filtering', 'floor-aniso', 'floor-mip')

# =====================================================  THE TILE OF GROUND: noise and landscapes
WT = {'water': -.34}
pic('ground-flat', ld('flat', **WT)); pic('ground-noise', ld(water=-.34, trees=170, gap=.16)); term('procedural noise; noise function; procedural generation', 'ground-noise', 'ground-flat'); pic('ground-bare', ld(**WT)); term('terrain mesh', 'ground-bare', 'ground-flat')
PLN = {'land': [.62, .50, .36]}
pic('n-flat', ld('flat', **PLN))
for s, n in {'perlin': 'Perlin noise', 'simplex': 'simplex noise', 'value': 'value noise', 'worley': 'Worley noise', 'white': 'white noise', 'ridged': 'ridged noise', 'turb': 'turbulence noise', 'dune': 'dunes'}.items(): pic('n-' + s, ld(s, **PLN)); s != 'dune' and term(n, 'n-' + s, {'ridged': 'n-fractal', 'turb': 'n-perlin', 'perlin': 'n-white'}.get(s, 'n-flat'))
pic('n-voronoi', ld('voronoi', col='cell', n=440)); term('Voronoi diagram', 'n-voronoi', 'n-flat')
pic('n-oct1', ld(oct=1, **PLN)); pic('n-fractal', ld(oct=7, **PLN)); term('fractal noise; noise octave', 'n-fractal', 'n-oct1')
pic('n-gain-lo', ld(gain=.32, **PLN)); pic('n-gain-hi', ld(gain=.66, **PLN)); term('noise persistence', 'n-gain-hi', 'n-gain-lo'); pic('n-lac-lo', ld(lac=1.4, oct=3, **PLN)); pic('n-lac-hi', ld(lac=4.2, oct=3, **PLN)); term('lacunarity', 'n-lac-hi', 'n-lac-lo')
pic('n-warp0', ld('warp', k=0, col='ink', flatten=1, n=440)); pic('n-warp', ld('warp', k=2.6, col='ink', flatten=1, n=440)); term('domain warping', 'n-warp', 'n-warp0')
pic('seed-b', ld(water=-.34, trees=170, gap=.16, seed=23)); term('random seed; pseudorandom number generator', 'seed-b', 'ground-noise')
pic('hm-gray', ld(col='gray', flatten=1)); pic('hm-raised', ld(col='gray')); term('heightmap; height map', 'hm-raised', 'hm-gray')
pic('mount-0', ld('mount', oct=4)); pic('mount-e', ld('mount', oct=4, erode=110000)); pic('mount-t', ld('mount', oct=4, thermal=260)); term('hydraulic erosion', 'mount-e', 'mount-0'); term('thermal erosion', 'mount-t', 'mount-0')
pic('terrace', ld('terrace', water=-.34)); pic('terrace-0', ld(oct=4, water=-.34)); term('terracing', 'terrace', 'terrace-0'); pic('diamond', ld('diamond', water=-.34)); term('diamond-square algorithm', 'diamond', 'ground-flat')
pic('splat-0', ld(oneTex=1)); pic('splat-1', ld()); term('terrain splatting', 'splat-1', 'splat-0'); pic('biomes', ld(col='biome')); term('biome map; biome', 'biomes', 'splat-0'); term('foliage scattering', 'ground-noise', 'ground-bare')
pic('wire-lo', ld(n=22, flat=1, job={'u': WW}, **PLN)); pic('wire-hi', ld(n=88, flat=1, job={'u': WW}, **PLN)); term('mesh density', 'wire-hi', 'wire-lo')
TOP = {'uEye': [0, 12, 4.2], 'uAt': [0, 0, .15], 'uFov': 33}
for d in ('random', 'poisson', 'grid', 'jitter'): pic('dots-' + d, ld('flat', land=[.80, .74, .62], n=8, dots=d, job={'u': TOP}))
term('Poisson disk sampling; blue noise', 'dots-poisson', 'dots-random'); term('stratified sampling; jittering', 'dots-jitter', 'dots-random')
pic('quad-0', ld('flat', n=8, land=[.80, .74, .62], quad=[9, 9], job={'u': {**TOP, **WR}})); pic('quad-1', ld('flat', n=8, land=[.8, .74, .62], quad=[.9, .7], job={'u': {**TOP, **WR}})); term('quadtree; CDLOD terrain', 'quad-1', 'quad-0')

# =====================================================  THE ROOM: light that bounces
DO = {'uBounces': 2}
pic('room', J('room', spp=512)); pic('room-direct', J('room', x={10: 1}, u={'uBounces': 2}, spp=128)); term('global illumination; indirect lighting; radiosity; path tracing; bounce light', 'room', 'room-direct'); term('direct lighting', 'room-direct', 'room')
WHITE = {k: {'c': [.80, .78, .74]} for k in (2, 3)}
pic('room-white', J('room', mats=WHITE, spp=512)); term('color bleeding', 'room', 'room-white')
SUN = {'uSunDir': [-.82, .55, .14], 'uSunCol': [26, 21, 14], 'uSunSize': .01, 'uZen': [.5, .7, 1.], 'uHor': [.5, .7, 1.], 'uGnd': [.2, .2, .2]}
WIN = {'window': 1, 'lamp': 0}
pic('shaft-0', J('room', WIN, u=SUN, lights=[], spp=512)); pic('shaft-1', J('room', WIN, u={**SUN, 'uFog': [.0, .0, .0, .075], 'uFogP': [0, 1.3, 2.2, .1]}, lights=[], spp=640)); term('volumetric light; god rays; volumetric lighting', 'shaft-1', 'shaft-0')
OUT = {'uEye': [5.2, 5.2, 8.6], 'uAt': [0, 1.2, 0], 'uFov': 34, 'uZen': [.35, .4, .5], 'uHor': [.35, .4, .5], 'uGnd': [.2, .2, .2], 'uSunCol': [2.5, 2.3, 2], 'uSunDir': [.3, .9, .55]}
INNER = [{'p': [0, 2.5, .4], 'r': .3, 'c': [6.2, 5.6, 4.8]}]   # a lamp inside the closed box
pic('cull-off', J('room', {'lamp': 0, 'front': 1}, u=OUT, lights=INNER)); pic('cull-on', J('room', {'lamp': 0, 'front': 1}, u=OUT, lights=INNER, defs=['CULL 0'])); term('backface culling', 'cull-on', 'cull-off')

# =====================================================  MORE FROM THE WORD LISTS
pic('mirror-half', sd('halfbear')); term('mirror modifier; symmetry sculpting', 'holo-off', 'mirror-half')
RW = {'uEye': [0, 1.9, 6.6], 'uAt': [0, .55, 0]}
pic('row-1', st('row', {'n': 1}, u=RW)); pic('row-7', st('row', {'n': 7}, u=RW)); term('array modifier; linear pattern', 'row-7', 'row-1')
RG = {'uEye': [0, 3.6, 6.2], 'uAt': [0, .35, -.1]}
pic('ring-1', st('row', {'n': 1, 'ring': 1}, u=RG)); pic('ring-9', st('row', {'n': 9, 'ring': 1}, u=RG)); term('circular pattern', 'ring-9', 'ring-1')
pic('uv-wire', st('uvball', {'nu': 24, 'nv': 12, 'ry': .3}, u={**WW, 'uEye': [0, 3.0, 6.0]})); pic('ico-wire', st('ball', {'n': 2}, u={**WW, 'uEye': [0, 3.0, 6.0]})); term('icosphere', 'ico-wire', 'uv-wire'); term('UV sphere', 'uv-wire', 'ico-wire')
m1('perforated', 'perforated surface; opacity map', 'metal-clean', 'uvball', cut=2, metal=1, rough=.25, c=[.70, .72, .75]); m1('satin', 'satin finish', 'rough-0', rough=.5)
term('polished chrome; mirror polish', 'chrome', 'brushed'); term('brushed metal', 'aniso', 'chrome'); term('car paint; lacquer', 'coat', 'coat-off'); term('UV stretching; planar projection', 'tri-off', 'tri-on'); term('box mapping', 'tri-on', 'tri-off'); term('oxidation', 'rust', 'metal-clean'); term('conductor material', 'metal-1', 'mat-base'); term('gloss finish', 'rough-0', 'rough-1')
TOPL, SPLIT_, FRONTL = {'p': [0, 5.2, .3], 'r': .2, 'c': [48, 44, 38]}, {'p': [-4.5, 1.7, .3], 'r': .15, 'c': [46, 42, 36]}, {'p': [0, 1.9, 5.6], 'r': .5, 'c': [52, 48, 42]}
pic('light-top', bear(TOPL)); term('top lighting', 'light-top', 'light-key'); pic('light-split', bear(SPLIT_, uEnvK=.01)); term('split lighting; side lighting', 'light-split', 'light-front'); pic('light-front', bear(FRONTL)); term('front light; flat lighting', 'light-front', 'light-split')
pic('light-butterfly', bear({'p': [0, 4.3, 3.6], 'r': .12, 'c': [54, 49, 42]})); term('butterfly lighting', 'light-butterfly', 'light-front'); pic('light-gel', bear({'p': [-3.4, 2.4, 2.4], 'r': .3, 'c': [40, 4, 16]}, {'p': [3.4, 2.4, 2.4], 'r': .3, 'c': [3, 14, 44]})); pic('light-nogel', bear({'p': [-3.4, 2.4, 2.4], 'r': .3, 'c': [19, 18, 17]}, {'p': [3.4, 2.4, 2.4], 'r': .3, 'c': [19, 18, 17]})); term('colour gel', 'light-gel', 'light-nogel')
pic('light-bg', bear(KEY, {'p': [0, .5, -4.5], 'r': .2, 'c': [70, 62, 52], 'd': [0, .35, -1], 'cos': .45})); term('background light', 'light-bg', 'light-key'); pic('light-hair', bear(KEY, {'p': [.4, 4.6, -1.9], 'r': .15, 'c': [110, 100, 86], 'd': [-.1, -1.0, .72], 'cos': .95})); term('hair light', 'light-hair', 'light-key')
term('contre-jour', 'light-back', 'light-front'); term('diffused light; octabox', 'light-area', 'light-small'); term('under lighting', 'light-under', 'light-key'); term('low-key photography', 'light-low', 'light-high'); term('high-key photography', 'light-high', 'light-low'); term('silhouette photography', 'light-silhouette', 'holo-off')
term('practical light; motivated lighting', 'night-lamp', 'night'); term('dappled light', 'night-cookie', 'night-spot2'); term('window light', 'shaft-0', 'room-dark'); pic('room-dark', J('room', {'lamp': 0}, u={**SUN, 'uSunCol': [0, 0, 0]}, lights=[{'p': [0, 1.6, 5.5], 'r': .8, 'c': [1.6, 1.8, 2.2]}], spp=256)); term('haze light; crepuscular rays', 'shaft-1', 'shaft-0')
pic('starburst', night({'add': 'lamp'}, mats={11: {'c': [0, 0, 0], 'e': [14, 8.5, 3.5], 'misc': 1}}, lights=LAMP, spp=384), fx=lambda b: tone(P.star(b['col'], 6.0))); term('starburst effect; star filter', 'starburst', 'night-lamp')
pic('bokeh-hex', night({'add': 'stringlights'}, u={**BK, 'uAperture': .17, 'uFocus': 3.6, 'uBlades': 6}, mats=LIGHTS, spp=640)); term('shaped bokeh', 'bokeh-hex', 'bokeh')
pic('panning', isl({'noBall': 1}, sdf='roll', u={'uVel': [.75, 0, 0], 'uEyeVel': [.75, 0, 0], 'uSB': [.95, .9, 1.15, .7]}, x={9: .025}, spp=320)); term('panning shot', 'panning', 'no-motion-blur')
post('shake', 'camera shake blur', S_(lambda s: P.lineblur(s, .085, .06))); term('zoom burst', 'zoom-blur', 'island'); post('solarised', 'solarisation', S_(P.solarize)); post('clarity', 'clarity slider', S_(lambda s: P.unsharp(s, 45, .75))); term('dehaze', 'island', 'fog'); term('mist; haze', 'fog', 'island')
pic('dof-far', isl(u={'uAperture': .30, 'uFocus': 11.0}, spp=320)); term('rack focus; focus pull', 'dof', 'dof-far'); term('missed focus; soft image', 'soft', 'island'); term('sharpening', 'sharpened', 'soft')
pic('pan-r', cam(uAt=[2.6, .78, .4])); term('camera pan', 'pan-r', 'island'); pic('tilt-up', cam(uAt=[.05, 2.6, 0])); term('camera tilt; tilt shot', 'tilt-up', 'island'); pic('truck', cam(uEye=[3.4, 2.35, 9.0], uAt=[2.55, .78, 0])); term('truck shot', 'truck', 'island'); pic('push-in', cam(uEye=[.62, 1.62, 5.4], uAt=[.2, .95, 0])); term('push in; dolly shot', 'push-in', 'island'); term('pull out', 'island', 'push-in')
pic('crane', cam(uEye=[.9, 6.2, 8.2], uAt=[.05, .5, 0])); term('crane shot', 'crane', 'island'); pic('arc', cam(uEye=[-7.4, 2.35, 5.4], uAt=[.05, .78, 0], uFov=36)); term('arc shot', 'arc', 'island'); term('crash zoom', 'fov-tele', 'island'); term('overhead shot', 'top-down', 'island'); term('aerial shot', 'high-angle', 'island'); term('ground level shot', 'low-angle', 'island'); term('eye level shot', 'island', 'high-angle'); term('lens compression', 'dolly-before', 'dolly-zoom'); term('perspective distortion', 'dolly-zoom', 'dolly-before')
# landforms on the tile
for s, n, o in (('mesa', 'mesa', {'red': 1}), ('canyon', 'canyon', {'red': 1}), ('valley', 'valley', {}), ('volcano', 'stratovolcano', {}), ('shield', 'shield volcano', {}), ('caldera', 'caldera', {}), ('plateau', 'plateau; escarpment', {})): pic('land-' + s, ld(s, **o)); term(n, 'land-' + s, 'land-red' if o else 'splat-flat')
pic('land-red', ld('flat', red=1)); pic('splat-flat', ld('flat')); WA = {'water': -.18}
pic('atoll', ld('atoll', **WA)); pic('isles', ld('isles', **WA)); pic('sea-only', ld('flat', scale=0, base=-1.25, **{'water': .02})); term('atoll; lagoon', 'atoll', 'sea-only'); term('archipelago', 'isles', 'sea-only'); pic('dunes', ld('dune', land=[.86, .68, .40])); pic('sand-flat', ld('flat', land=[.86, .68, .40])); term('dune; erg', 'dunes', 'sand-flat')
pic('hexes', ld('flat', surf=20)); pic('squares', ld('flat', surf=20, job={'x': {2: 2}})); term('hex grid', 'hexes', 'squares'); term('square grid', 'squares', 'hexes')
pic('navmesh', cl(LOWSUN, x={5: 1})); term('navmesh', 'navmesh', 'classic-low')
FO = {'noHouse': 1, 'noBall': 1, 'noTrees': 1, 'add': 'forest'}; FV = {'uEye': [0, 9.5, 6.5], 'uAt': [0, .2, .1], 'uFov': 34}
pic('frustum-off', isl(FO, u=FV, x={6: 1})); pic('frustum-on', isl({**FO, 'frustum': 1}, u=FV, x={6: 1})); term('frustum culling', 'frustum-on', 'frustum-off')
pic('draw-near', isl({**FO, 'near': .7}, u={'uEye': [.9, 3.6, 9]})); term('draw distance', 'forest', 'draw-near')

# =====================================================  SAME PICTURES, MORE NAMES
term('poly count', 'dense', 'reduced'); term('UV map', 'uv-check', 'mat-base'); term('IOR', 'glass', 'glass-1'); term('glossy', 'rough-0', 'rough-1'); term('specular', 's-phong', 's-lambert')
term('greyscale', 'grayscale', 'island'); term('duotone', 'duotone', 'island'); term('levels', 'levels', 'flat-contrast'); term('overexposed', 'overexposed', 'island'); term('underexposed', 'underexposed', 'island')
term('top light', 'light-top', 'light-key'); term('gel', 'light-gel', 'light-nogel'); term('non-photorealistic rendering', 'toon', 'classic'); term('blur', 'gaussian-blur', 'island'); term('background blur', 'frosted', 'island')
