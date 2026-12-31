// The reference scenes. Each returns {mesh, mats, u, lights, x}. Options change one thing at a time.
const C={grass:[.30,.52,.16],grass2:[.38,.60,.20],sand:[.86,.72,.48],rock:[.42,.40,.40],wall:[.90,.82,.68],roof:[.72,.13,.06],wood:[.36,.20,.10],leaf:[.12,.36,.09],pine:[.07,.30,.17],ball:[.90,.17,.06],snow:[.93,.95,1],water:[.10,.42,.62]};
const SDFS={},SURFACE_PARTS=[];
let SURFACE='';
// material slots of the island
const MI={land:0,wall:1,roof:2,wood:3,leaf:4,pine:5,rock:6,ball:7,glass:8,door:9,sheet:10,extra:11};
function islandH(x,z){const a=Math.atan2(z,x),r=Math.hypot(x*.82,z)/(1+.07*Math.sin(a*3+1)+.05*Math.sin(a*5));return -1.3+1.72*(1-step(2.15,4.1,r))+.05*N.perlin(x*.8,z*.8,3)*(1-step(1.6,2.6,r))}
function island(o={}){
  const m=new Mesh(),d=o.detail??1,sm=o.smooth??true;
  const n=o.landN||Math.round(150*d),R=5.2,v=[],f=[];
  for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){const x=(i/n-.5)*2*R,z=(j/n-.5)*2*R;v.push([x,islandH(x,z),z])}
  for(let j=0;j<n;j++)for(let i=0;i<n;i++){const a=j*(n+1)+i;f.push([a,a+n+1,a+n+2,a+1])}
  const lc=p=>{const c=p.reduce((s,q)=>add(s,q),[0,0,0]).map(x=>x/p.length),w=N.perlin(c[0]*1.1,c[2]*1.1,5);return mixv(C.sand,mixv(C.grass,C.grass2,clamp(.5+w)),step(.2,.26,c[1]+.03*w))};
  if(!o.noLand)m.add({v,f},{mat:MI.land,col:o.noCol||!o.plainLand?undefined:lc,smooth:sm&&!o.flatLand,obj:1});
  if(o.empty)return finish();
  // house
  if(!o.noHouse){const H=rot(.38),at=p=>add(H(p),[-1.15,.36,-.35]),A={xf:at,obj:1};
    m.add(move(S.box(1.62,1.0,1.2),[0,.5,0]),{...A,mat:MI.wall});
    m.add(move(S.prism(1.62,.80,1.2),[0,1.0,0]),{...A,mat:MI.wall});
    const s=Math.atan2(.86,.98);for(const k of[-1,1])m.add(move(S.box(1.36,.09,1.6,.03,2),[k*.52,1.40,0],1,rot(0,0,-k*s)),{...A,mat:MI.roof,smooth:false});
    m.add(move(S.box(.24,.62,.24,.02,2),[.5,1.68,-.25]),{...A,mat:MI.wall});
    m.add(move(S.box(.40,.66,.08,.02,2),[-.32,.34,.63]),{...A,mat:MI.door});
    for(const[x,y,z,r]of[[.38,.58,.63,0],[0,1.28,.61,0],[.86,.58,.1,1.5708]]){m.add(move(S.box(.42,.40,.05),[x,y,z],r?1:(y>1?.7:1),rot(r)),{...A,mat:MI.wood});
      m.add(move(S.box(.32,.30,.07),[x,y,z],r?1:(y>1?.7:1),rot(r)),{...A,mat:MI.glass})}}
  // trees
  const ic=o.lod??4;
  const tree=(x,z,k,s)=>{const y=islandH(x,z);m.add(move(S.cyl(.11*k,1.1*k,o.lod!=null&&o.lod<2?5:14,.07*k),[x,y-.05,z]),{mat:MI.wood,smooth:sm,obj:1});
    for(const[a,b,c,r]of[[0,1.45,0,.62],[-.42,1.12,.1,.42],[.42,1.18,-.05,.45],[.05,1.15,.38,.4]])m.add(move(bump(S.ico(ic),ic>1?.10:0,1.7,s+a*9),[x+a*k,y+b*k,z+c*k],r*k),{mat:MI.leaf,smooth:sm,obj:1})};
  const pine=(x,z,k)=>{const y=islandH(x,z);m.add(move(S.cyl(.08*k,.5*k,10),[x,y-.05,z]),{mat:MI.wood,smooth:sm,obj:1});
    for(let i=0;i<3;i++)m.add(move(S.lathe([[0,0],[(.56-.13*i)*k,-.04],[0,(.85-.1*i)*k]],ic>1?(o.pineN||28):6),[x,y+(.35+.42*i)*k,z]),{mat:MI.pine,smooth:sm,crease:.3,obj:1})};
  if(!o.noTrees){tree(1.75,-.75,1.12,1);pine(-2.65,-.75,1.15);pine(-2.95,.25,.72);if(o.more)for(const[x,z,k]of o.more)pine(x,z,k)}
  // rocks
  for(const[x,z,k,s]of[[2.75,.75,.34,1],[3.05,.38,.22,2],[-2.35,1.65,.30,3],[.1,-1.9,.3,4]])m.add(move(bump(S.ico(ic>1?1:0),.35,1.3,s),[x,islandH(x,z)+k*.25,z],[k,k*.75,k]),{mat:MI.rock,obj:1});
  // the big ball
  if(!o.noBall)m.add(move(S.ico(o.ballN??5),[.95,islandH(.95,1.15)+.5,1.15],.52),{mat:MI.ball,smooth:sm,obj:1});
    if(o.add)ADD[o.add](m,o);
  return finish();
  function finish(){const w=o.white;
    const mats=[{c:[1,1,1],rough:.95,f0:.02,surf:o.plainLand?0:1},{c:C.wall,rough:.8},{c:C.roof,rough:.55},{c:C.wood,rough:.8},{c:C.leaf,rough:.75,f0:.03},{c:C.pine,rough:.75,f0:.03},{c:C.rock,rough:.85},{c:C.ball,rough:.22,f0:.05},{c:[.05,.09,.13],rough:.05,f0:.08},{c:[.13,.35,.42],rough:.5},{c:[.9,.9,.9]},{c:[.9,.7,.2]}];
    mats[31]={type:3};mats[30]={c:[.62,.55,.40],rough:1,f0:0};
    return{mesh:m,mats,u:{uEye:[.9,2.35,9.2],uAt:[.05,.78,0],uFov:33,uSunDir:[-.62,.62,.55],uSunCol:[4.6,3.8,2.7],uSunSize:.035,uZen:[.05,.20,.58],uHor:[.42,.63,.82],uGnd:[.18,.26,.3],uClouds:1,uSea:1,uWave:.035,uSeaAbs:1.3,uBounces:7}}}
}

const ADD={
  lamp(m){m.add(move(S.cyl(.035,1.5,10),[-.05,.35,1.35]),{mat:MI.wood,smooth:true});m.add(move(S.ico(3),[-.05,1.95,1.35],.13),{mat:MI.extra,smooth:true})},
  fire(m,o){const r=rng(5),c=[-.15,.42,1.55];for(let i=0;i<5;i++){const a=i/5*6.28;m.add(move(S.cyl(.055,.5,8),add(c,[Math.cos(a)*.2,0,Math.sin(a)*.2]),1,rot(-a,0,.9)),{mat:MI.wood,smooth:true})}
    m.add(move(S.lathe([[0,0],[.13,.1],[.1,.25],[0,.5]],16),c),{mat:MI.extra,smooth:true});
    if(o.sparks)for(let i=0;i<o.sparks;i++){const t=r(),a=r()*6.28,d=(.1+.95*r()*t),p=add(c,[Math.cos(a)*d+t*t*.5,.35+t*2.5,Math.sin(a)*d*.6]);m.add(move(S.ico(1),p,.038*(1-t*.65)),{mat:12})}},
  smoke(m){const r=rng(3);for(let i=0;i<26;i++){const t=i/26,h=rot(.38)([.5,0,-.25]);m.add(move(S.ico(3),add([-1.15,2.5,-.35],[h[0]+t*t*1.7+(r()-.5)*.25*t,t*1.5,h[2]+(r()-.5)*.3*t]),.15+.36*t),{mat:12,smooth:true})}},
  forest(m,o){const r=rng(11),done=[];for(let i=0;i<4000&&done.length<46;i++){const x=(r()-.5)*7,z=(r()-.5)*5.4,h=islandH(x,z);if(h<.3||done.some(q=>Math.hypot(q[0]-x,q[1]-z)<.62))continue;done.push([x,z])}
    for(const[x,z]of done){if(o.near!=null&&z<o.near)continue;if(o.frustum&&!(z<3.0&&Math.abs(x)<(3.4-z)*.52-.1))continue;const k=.75+.5*hash(x*99,z*99),y=islandH(x,z);m.add(move(S.cyl(.08*k,.5*k,10),[x,y-.05,z]),{mat:MI.wood,smooth:true,obj:1});for(let i=0;i<3;i++)m.add(move(S.lathe([[0,0],[(.56-.13*i)*k,-.04],[0,(.85-.1*i)*k]],24),[x,y+(.35+.42*i)*k,z]),{mat:MI.pine,smooth:true,crease:.3,obj:1})}},
  onepine(m){const[x,z,k]=[.1,.2,1.1],y=islandH(x,z);m.add(move(S.cyl(.08*k,.5*k,10),[x,y-.05,z]),{mat:MI.wood,smooth:true,obj:1});for(let i=0;i<3;i++)m.add(move(S.lathe([[0,0],[(.56-.13*i)*k,-.04],[0,(.85-.1*i)*k]],24),[x,y+(.35+.42*i)*k,z]),{mat:MI.pine,smooth:true,crease:.3,obj:1})},
  stringlights(m){for(let k=0;k<3;k++)for(let i=0;i<=11;i++){const t=i/11;m.add(move(S.ico(2),[-3.6+t*7.2,2.5+k*.55-1.0*4*t*(1-t)*.5,-2.2-k*.5],.045),{mat:12+(i+k)%3})}},
  boxes(m,o){const bar=(a,b)=>{const d=sub(b,a),l=len(d);const c=mul(add(a,b),.5);m.add(move(S.box(d[0]?l+.03:.03,d[1]?l+.03:.03,d[2]?l+.03:.03),c),{mat:12})};
    for(const[c,h]of[[[.95,.9,1.15],[.52,.52,.52]],[[1.75,1.45,-.75],[1.0,1.15,.95]],[[-1.0,1.25,-.35],[1.22,.95,1.05]],[[-2.65,1.3,-.75],[.66,.95,.66]]])for(let a=0;a<3;a++)for(const s of[-1,1])for(const t of[-1,1]){const p=[0,0,0],q=[0,0,0],b=(a+1)%3,e=(a+2)%3;p[a]=-h[a];q[a]=h[a];p[b]=q[b]=s*h[b];p[e]=q[e]=t*h[e];bar(add(c,p),add(c,q))}},
};
function voxels(o={}){const m=new Mesh(),s=o.cell||.16,R=4.6,nx=Math.ceil(2*R/s),ny=Math.ceil(4.2/s),g=new Map(),H=rot(-.38);
  const at=(x,y,z)=>{const h=islandH(x,z);
    const q=H(sub([x,y,z],[-1.15,.36,-.35]));if(Math.abs(q[0])<.85&&Math.abs(q[2])<.64&&q[1]>-.1&&q[1]<1.05){if(q[2]>.45){if(Math.abs(q[0]+.32)<.2&&q[1]<.66)return[.13,.35,.42];if(Math.abs(q[0]-.38)<.2&&Math.abs(q[1]-.6)<.2)return[.05,.09,.13]}return C.wall}
    if(Math.abs(q[2])<.8&&q[1]>1&&q[1]<1.85&&Math.abs(q[0])<1.05-(q[1]-1)*1.15)return C.roof;if(Math.abs(q[0]-.5)<.13&&Math.abs(q[2]+.25)<.13&&q[1]>1&&q[1]<2)return C.wall;
    for(const[a,b,c,r]of[[0,1.45,0,.62],[-.42,1.12,.1,.42],[.42,1.18,-.05,.45],[.05,1.15,.38,.4]])if(Math.hypot(x-1.75-a*1.12,y-.4-b*1.12,z+.75-c*1.12)<r*1.12)return C.leaf;
    if(Math.hypot(x-1.75,z+.75)<.12&&y<1.5&&y>h)return C.wood;
    for(const[a,c,k]of[[-2.65,-.75,1.15],[-2.95,.25,.72]]){const d=Math.hypot(x-a,z-c),u=(y-islandH(a,c))/k;for(let i=0;i<3;i++){const t=(u-.35-.42*i)/(.85-.1*i);if(t>0&&t<1&&d<(.56-.13*i)*k*(1-t))return C.pine}if(d<.1&&u<.5&&u>0)return C.wood}
    if(Math.hypot(x-.95,y-.88,z-1.15)<.52)return C.ball;
    for(const[a,c,k]of[[2.75,.75,.34],[-2.35,1.65,.30]])if(Math.hypot(x-a,(y-islandH(a,c)-k*.25)/.75,z-c)<k)return C.rock;
    if(y<h)return h>.24&&y>h-.25?mixv(C.grass,C.grass2,.5+.5*N.perlin(x*1.1,z*1.1,5)):C.sand;return null};
  const key=(i,j,k)=>i+nx*(k+nx*j);for(let j=0;j<ny;j++)for(let k=0;k<nx;k++)for(let i=0;i<nx;i++){const c=at(-R+(i+.5)*s,-1.3+(j+.5)*s,-R+(k+.5)*s);if(c)g.set(key(i,j,k),c)}
  const b=S.box(s*.97,s*.97,s*.97),D=[[0,0,-1],[0,0,1],[-1,0,0],[1,0,0],[0,1,0],[0,-1,0]];
  for(let j=0;j<ny;j++)for(let k=0;k<nx;k++)for(let i=0;i<nx;i++){const c=g.get(key(i,j,k));if(!c)continue;const p=[-R+(i+.5)*s,-1.3+(j+.5)*s,-R+(k+.5)*s],v=1+.10*(hash(i+j*77,k)-.5),f=b.f.filter((_,q)=>!g.has(key(i+D[q][0],j+D[q][1],k+D[q][2])));if(f.length)m.add({v:b.v.map(q=>add(q,p)),f},{mat:12,col:mul(c,v),obj:1})}
  const I=island({empty:1,noLand:1});I.mats[12]={c:[1,1,1],rough:.8};return{...I,mesh:m}}
function points(o={}){const I=island({}),m=new Mesh(),r=rng(2),T=I.mesh.t.filter(t=>t[3]!=0||t[0][0][1]>-.05),A=T.map(([p,,,mt])=>len(cross(sub(p[1],p[0]),sub(p[2],p[0])))*(mt==0?.8:1.5));let sum=0;const cum=A.map(a=>sum+=a),dot3=S.ico(0);dot3.v=dot3.v.map(p=>mul(p,.022));
  for(let i=0;i<(o.n||15000);i++){const q=(i+r())/(o.n||15000)*sum;let a=0,b=cum.length-1;while(a<b){const c=(a+b)>>1;cum[c]<q?a=c+1:b=c}const[p,,,mt]=T[a];let u=r(),v=r();if(u+v>1){u=1-u;v=1-v}const x=add(p[0],add(mul(sub(p[1],p[0]),u),mul(sub(p[2],p[0]),v)));
    const c=mt==0?(x[1]>.23?C.grass2:C.sand):I.mats[mt].c;m.add({v:dot3.v.map(k=>add(k,x)),f:dot3.f},{mat:12,col:mul(c,1)})}
  I.mats[12]={type:0,c:[1,1,1],rough:1,f0:0};return{...I,mesh:m,u:{...I.u,uSea:0,uBg:[.02,.03,.05,1]}}}

// ===== the photo studio: a soft backdrop and one hero object. Slot 0 floor, 1 hero, 2 and up accents
const OBJ={
  none(){},
  ball(m,o){m.add(move(S.ico(o.n??6),[0,1,0]),{mat:1,smooth:!o.flat,tri:true,obj:1})},
  uvball(m,o){m.add(move(S.uv(o.nu||64,o.nv||32),[0,1,0],1,rot(o.ry||0)),{mat:1,smooth:true,obj:1})},
  crate(m,o){m.add(move(S.box(1.6,1.6,1.6,o.r||0,o.seg||8),[0,.8,0],1,rot(.6)),{mat:1,smooth:!!o.r&&!o.facet,obj:1})},
  cage(m,o){ // a blocky toy dog as a cage of quads
    const v=[],f=[],id=new Map(),V=p=>{const k=p.join();if(!id.has(k)){id.set(k,v.length);v.push(p)}return id.get(k)},cells=new Set(['-1,0,0','1,0,0','-1,1,0','0,1,0','1,1,0','1,2,0','2,2,0','-2,1,0']);
    for(const k of cells){const[a,b,c]=k.split(',').map(Number);for(const[d,q]of[[[1,0,0],[[1,0,1],[1,0,0],[1,1,0],[1,1,1]]],[[-1,0,0],[[0,0,0],[0,0,1],[0,1,1],[0,1,0]]],[[0,1,0],[[0,1,1],[1,1,1],[1,1,0],[0,1,0]]],[[0,-1,0],[[0,0,0],[1,0,0],[1,0,1],[0,0,1]]],[[0,0,1],[[0,0,1],[1,0,1],[1,1,1],[0,1,1]]],[[0,0,-1],[[1,0,0],[0,0,0],[0,1,0],[1,1,0]]]]){
      if(cells.has([a+d[0],b+d[1],c+d[2]].join()))continue;f.push(q.map(([x,y,z])=>V([a+x-.5,b+y,c+z-.5])))}}
    let I={v,f};const n=o.sub||0;for(let i=0;i<n;i++)I=catmull(I);if(o.lin)for(let i=0;i<o.lin;i++)I=linearSub(I);
    m.add(I,{mat:1,smooth:n>0&&!o.flat,obj:1,xf:p=>add(rot(-.45)(mul(p,.62)),[-.1,.02,0])})},
  star(m,o){const p=[];for(let i=0;i<10;i++){const a=-i/10*6.283+1.57,r=i%2?.52:1.15;p.push([Math.cos(a)*r,Math.sin(a)*r])}const I=S.extrude(p,o.h??.03);m.add({v:I.v,f:[...p.map((_,i)=>[10+i,10+(i+1)%10,20]),...I.f.slice(2)].map(q=>q)&&[...p.map((_,i)=>[10+i,10+(i+1)%10,20]),...I.f.slice(2)],...{v:[...I.v,[0,o.h??.03,0]]}},{mat:1,obj:1,xf:q=>rot(.25)(q)})},
  vase(m,o){const P=[[0,0],[.42,0],[.5,.08],[.72,.45],[.78,.8],[.66,1.15],[.36,1.5],[.3,1.75],[.44,1.98]],n=o.seg||64;if(o.profile){for(let i=0;i<P.length-1;i++){const a=P[i],b=P[i+1],d=[b[0]-a[0],b[1]-a[1]],l=Math.hypot(...d);m.add(move(S.cyl(.03,l,10),[a[0],a[1]+.02,0],1,rot(0,0,-Math.atan2(d[0],d[1]))),{mat:1,smooth:true});m.add(move(S.ico(2),[b[0],b[1]+.02,0],.045),{mat:1,smooth:true})}m.add(move(S.cyl(.012,2.3,8),[0,0,0]),{mat:2,smooth:true})}
    else{const q=[];for(let i=0;i<P.length-1;i++)for(let k=0;k<6;k++){const t=k/6,g=j=>P[clamp(j,0,P.length-1)],h=c=>{const[a,b,d,e]=[g(i-1)[c],g(i)[c],g(i+1)[c],g(i+2)[c]];return i==0?b+(d-b)*t:.5*(2*b+(d-a)*t+(2*a-5*b+4*d-e)*t*t+(3*b-a-3*d+e)*t*t*t)};q.push([Math.max(0,h(0)),h(1)])}q.push(P[8]);m.add(S.lathe(q,n),{mat:1,smooth:true,crease:.5,obj:1})}},
  column(m,o){let I=S.box(.8,2.2,.8);const v=[],f=[],n=44,k=5;for(let j=0;j<=n;j++)for(let s=0;s<4;s++)for(let i=0;i<k;i++){const t=i/k-.5,c=[[t,.5],[.5,-t],[-t,-.5],[-.5,t]][s];v.push([c[0]*.85,j/n*2.2,c[1]*.85])}const w=4*k;for(let j=0;j<n;j++)for(let i=0;i<w;i++)f.push([j*w+i,j*w+(i+1)%w,(j+1)*w+(i+1)%w,(j+1)*w+i]);f.push([...Array(w)].map((_,i)=>n*w+i));
    const D=p=>{let[x,y,z]=p;if(o.twist){const a=y/2.2*o.twist,c=Math.cos(a),s=Math.sin(a);[x,z]=[x*c-z*s,x*s+z*c]}if(o.taper){const k=1-o.taper*y/2.2;x*=k;z*=k}if(o.bend){const a=y/2.2*o.bend,R=2.2/o.bend;[x,y]=[R-(R-x)*Math.cos(a),(R-x)*Math.sin(a)];x-=.45}return rot(.45)([x,y,z])};
    m.add({v:v.map(D),f:f.map(q=>q.length>4?q:[q[0],q[1],q[2],q[3]])},{mat:1,smooth:true,crease:.7,obj:1})},
  arrows(m,o){OBJ.ball(m,{n:3,flat:0});for(const n of S.ico(2).v){if(n[1]<-.75)continue;const y=n,t=norm(cross(Math.abs(y[1])>.9?[1,0,0]:[0,1,0],y)),b=cross(t,y),X=p=>add(add(mul(t,p[0]),mul(y,p[1])),mul(b,p[2]));m.add(move(S.cyl(.013,.26,6),add([0,1,0],mul(n,1)),1,X),{mat:2,smooth:true});m.add(move(S.lathe([[0,0],[.04,0],[0,.11]],10),add([0,1,0],mul(n,1.26)),1,X),{mat:2,smooth:true})}},
  card(m,o){const P=S.plane(1,1),q=o.turn||0;for(const[x,z,k]of[[-1.35,-.6,1.7],[0,.1,2.1],[1.45,-.4,1.75]])m.add({...P,v:P.v.map(p=>add(rot(q)([p[0]*k,(p[2]*-1+.5)*k,0]),[x,0,z]))},{mat:1,obj:1})},
  lods(m,o){[[-1.35,1.1,o.a],[.25,-.5,o.b],[1.75,-2.4,o.c]].forEach(([x,z,n])=>{m.add(move(S.cyl(.13,.8,[4,6,9,12,16][n]),[x,0,z]),{mat:2,obj:1});m.add(move(S.ico(n),[x,1.35,z],.85),{mat:1,tri:true,smooth:false,obj:1})})},
  posts(m,o){m.add(move(S.ico(6),[0,1,0]),{mat:1,smooth:true});for(let i=0;i<21;i++)m.add(move(S.box(.2,5,.1,.03,2),[(i-10)*.4,2.5,-2.5]),{mat:4+i%5,smooth:true})},
  bars(m){for(let i=0;i<9;i++)m.add(move(S.box(.36,3.3,.12,.03,2),[(i-4)*.72,1.65,-1.9]),{mat:4+i%5,smooth:true})},
  row(m,o){const K=o.n||1;for(let i=0;i<K;i++){const p=o.ring?[Math.cos(i/K*6.283+1.57)*1.45,0,-.2+Math.sin(i/K*6.283+1.57)*1.45]:[(i-(o.n>1?3:3))*.62,0,0];m.add(move(S.lathe([[0,0],[.2,0],[.2,.06],[.09,.16],[.075,.5],[.13,.58],[.05,.64],[.16,.78],[.13,.95],[0,1.02]],40),p,o.ring?1:1),{mat:1,smooth:true,crease:.4})}},
  icoball(m,o){OBJ.ball(m,{n:2})},
  twoboxes(m){m.add(move(S.box(1.5,1.3,1),[-.4,.65,0],1),{mat:1});m.add(move(S.box(1.5,1.3,1),[.4,1.05,0]),{mat:1})},
  trio(m,o){m.add(move(S.ico(6),[-.0,.95,-.1],.95),{mat:1,smooth:true});m.add(move(S.box(.9,.9,.9,.05,3),[1.75,.45,-.5],1,rot(.5)),{mat:2,smooth:true});m.add(move(S.lathe([[0,0],[.5,0],[.5,.02],[0,1.15]],64),[-1.7,0,.1]),{mat:3,smooth:true,crease:.4})},
  wall(m){m.add({...S.plane(1,1),v:[[-3,-.2,1.6],[3,-.2,-1.6],[3,3.4,-1.6],[-3,3.4,1.6]],uv:[[[0,0],[2,0],[2,1.06],[0,1.06]]]},{mat:1})},
};
function studio(o={}){const m=new Mesh(),R=2.2,p=[[-6]],back=o.back??-3.6,L=[[9,0],[back+R,0]];for(let i=1;i<=16;i++){const a=i/16*Math.PI/2;L.push([back+R-R*Math.sin(a),R-R*Math.cos(a)])}L.push([back,14]);
  const v=[],f=[];for(const[z,y]of L)v.push([-16,y,z],[16,y,z]);for(let i=0;i<L.length-1;i++)f.push([2*i,2*i+1,2*i+3,2*i+2]);if(!o.noFloor)m.add({v,f},{mat:0,smooth:true});
  OBJ[o.obj||'ball'](m,o);
  const mats=[{c:o.floor||[.13,.20,.31],rough:.75,f0:.03},{c:C.ball,rough:.35},{c:[.95,.78,.52],rough:.4},{c:[.02,.02,.025],rough:.15,f0:.05}];
  for(let i=0;i<5;i++)mats[4+i]={c:[[.90,.17,.06],[.95,.62,.18],[.92,.88,.80],[.10,.45,.50],[.08,.14,.30]][i],rough:.5};
  const r={mesh:m,mats,u:{uEye:[0,1.75,6.4],uAt:[0,.98,0],uFov:27,uSunDir:[-.6,.75,.6],uSunCol:[2.5,2.25,1.95],uSunSize:.12,uEnv:1,uZen:[.20,.24,.32],uHor:[.5,.55,.62],uGnd:[.05,.06,.08],uSB:[0,1.1,0,1.9]}};
  if(o.img)r.img=IMG[o.img](o);if(o.cau)r.cau=causticMap(o.cau,o);return r}
// ----- textures made here
const IMG={
  checker(o){const w=o.w||64,n=o.n||8,d=new Float32Array(w*w*4);for(let y=0;y<w;y++)for(let x=0;x<w;x++){const k=(Math.floor(x/w*n)+Math.floor(y/w*n))&1;d.set(k?[.92,.88,.8,1]:[.10,.20,.34,1],(y*w+x)*4)}return{w,h:w,data:d,mips:!o.noMip}},
  face(o){const w=o.w||16,d=new Float32Array(w*w*4);for(let y=0;y<w;y++)for(let x=0;x<w;x++){const u=(x+.5)/w*2-1,v=(y+.5)/w*2-1,b=Math.max(Math.abs(u),Math.abs(v))>.87;let c=b?[.30,.13,.04]:mixv([.72,.42,.16],[.60,.33,.11],hash(x,y,3));if(!b&&(Math.abs(Math.abs(u*.9-v*.9))<.16||Math.abs(u+v)<.16))c=[.42,.2,.07];d.set([...c,1],(y*w+x)*4)}return{w,h:w,data:d,mips:true}},
  atlas(o){return IMG.checker(o)}};
// follow rays of sunlight through a glass ball or waves and count where they land
function causticMap(kind,o){const w=512,d=new Float32Array(w*w),W=o.cauW||8,l=norm(o.cauSun||[-.6,.75,.6]),D=mul(l,-1),r=rng(1),K=4e6;
  const refr=(d,n,e)=>{const c=-dot(n,d),s=e*e*(1-c*c);return s>1?null:norm(add(mul(d,e),mul(n,e*c-Math.sqrt(1-s))))};
  if(kind=='ball'){const t=norm(cross(l,[0,1,0])),b=cross(t,l),c=[0,1,0],A=Math.PI/K/((W/w)**2);
    for(let i=0;i<K;i++){const q=Math.sqrt(r()),a=r()*6.2831853,x=q*Math.cos(a),y=q*Math.sin(a),n=add(add(mul(t,x),mul(b,y)),mul(l,Math.sqrt(1-q*q))),j=norm(add(D,mul([r()-.5,r()-.5,r()-.5],.05)));let e=refr(j,n,1/1.5);if(!e)continue;const p=add(c,n),h=-2*dot(n,e),p2=add(p,mul(e,h)),n2=mul(sub(c,p2),1),g=refr(e,norm(n2),1.5);if(!g||g[1]>=0)continue;const s=-p2[1]/g[1],X=p2[0]+g[0]*s,Z=p2[2]+g[2]*s,u=Math.floor((X/W+.5)*w),v=Math.floor((Z/W+.5)*w);if(u<0||v<0||u>=w||v>=w)continue;d[v*w+u]+=A*.9}}
  else{const A=W*W/K/((W/w)**2),hh=(x,z)=>.11*N.fbm(x*1.1,z*1.1,{oct:3,gain:.35,s:4});for(let i=0;i<K;i++){const x=(r()-.5)*W,z=(r()-.5)*W,e=.02,n=norm([-(hh(x+e,z)-hh(x-e,z))/(2*e),1,-(hh(x,z+e)-hh(x,z-e))/(2*e)]),g=refr(D,n,1/1.33),s=o.depth||1.6,u=Math.floor(((x+(g[0]/-g[1])*s)/W+.5)*w),v=Math.floor(((z+(g[2]/-g[1])*s)/W+.5)*w);d[(v+w)%w*w+(u+w)%w]+=A}for(let i=0;i<w*w;i++)d[i]=Math.min(d[i],8)}
  return{w,data:d}}

// ===== a square tile of ground made from a height rule
const F=(s,o)=>N.fbm;
const LAND={
  flat:()=>0,
  hills:(x,z,o)=>{const h=N.fbm(x*.42+3.1,z*.42+1.7,{oct:o.oct??7,s:o.seed??4,gain:o.gain??.5,lac:o.lac??2});const k=.42+.68*(1-step(-2.4,3.2,x*.55+z*.8));return -.03+k*(1.12*h+.9*Math.max(0,h)**2)-.05*(x*.6+z*.8)},
  perlin:(x,z,o)=>.75*N.perlin(x*(o.fr||.8)+.3,z*(o.fr||.8)+.6,o.seed??2),
  simplex:(x,z,o)=>.62*N.simplex(x*.68+.3,z*.68,o.seed??3),
  value:(x,z,o)=>.62*N.value(x*1.1,z*1.1,o.seed??2),
  white:(x,z,o)=>.55*(hash(Math.floor(x*9),Math.floor(z*9),1)*2-1),
  worley:(x,z)=>1.0*(.62-N.worley(x*.85+.2,z*.85,3).a)*1.1,
  voronoi:(x,z)=>{const w=N.worley(x*.8+.2,z*.8,3);return .12+.0*w.id-(w.b-w.a<.06?.01:0)},
  ridged:(x,z,o)=>.2+.95*N.fbm(x*.38+7,z*.38+2,{ridge:1,oct:7,s:5}),
  turb:(x,z)=>.05+.95*N.fbm(x*.45,z*.45+3,{turb:1,oct:6,s:2}),
  warp:(x,z,o)=>{const k=o.k??1.5,a=N.fbm(x*.36,z*.36,{oct:3,s:21,gain:.4}),b=N.fbm(x*.36+5,z*.36+2,{oct:3,s:33,gain:.4});return N.fbm(x*.55+k*a+3,z*.55+k*b,{oct:3,s:4,gain:.4})},
  terrace:(x,z,o)=>{const h=LAND.hills(x,z,{oct:4}),s=.32,k=h/s,i=Math.floor(k),f=k-i;return(i+step(.75,1,f))*s},
  mount:(x,z,o)=>{const r=Math.hypot(x,z);return -.35+2.3*Math.exp(-r*r*.22)+.34*N.fbm(x*.7+2,z*.7,{oct:o.oct??6,s:3})*(1.2-.0*r)},
  mesa:(x,z)=>{const n=N.fbm(x*.9,z*.9,{oct:4,s:3})*.35,a=1-step(.95,1.35,Math.hypot((x+1)*.8,z+.6)+n),b=1-step(.5,.8,Math.hypot(x-1.6,(z-.9)*.9)+n*.7);return -.05+.06*N.fbm(x,z,{oct:4})+1.35*Math.max(a,b*.75)},
  canyon:(x,z)=>{const c=x-.9*Math.sin(z*.75)-.3*N.perlin(z*.9,1,2),d=Math.abs(c),n=.12*N.fbm(x*1.5,z*1.5,{oct:4,s:6});let h=step(.30,.50,d+n)*.55+step(.8,1.0,d+n)*.45+step(1.35,1.6,d+n)*.35;return -.55+h+.05*N.fbm(x,z,{oct:4})},
  valley:(x,z)=>{const d=Math.abs(x-.5*Math.sin(z*.6));return -.5+1.75*step(.2,2.6,d)+.42*N.fbm(x*.8,z*.8,{oct:6,s:9})*step(.4,1.6,d)},
  volcano:(x,z)=>{const r=Math.hypot(x,z),a=Math.atan2(z,x),g=.07*N.perlin(a*4,r*.7,4)*step(.4,1.4,r);const c=2.35*Math.exp(-Math.max(0,r-.38)*1.05)-.35;return (r<.42?c-1.0*(1-step(.12,.42,r)):c)+g+.05*N.fbm(x*1.5,z*1.5,{oct:4})},
  shield:(x,z)=>{const r=Math.hypot(x,z);return -.35+.95*(1-step(0,3.6,r))-.22*(1-step(.15,.32,r))+.05*N.fbm(x*1.2,z*1.2,{oct:5})},
  caldera:(x,z)=>{const r=Math.hypot(x,z)+.18*N.fbm(x*.8,z*.8,{oct:3,s:2});return -.35+1.5*Math.exp(-(((r-1.65)/.62)**2))+(r<1.65?-.15:0)*(1-step(.7,1.65,r))+.10*N.fbm(x*1.5,z*1.5,{oct:5})},
  atoll:(x,z)=>{const r=Math.hypot(x,z*1.1)+.22*N.fbm(x*.7,z*.7,{oct:3,s:5});const a=Math.atan2(z,x),gap=1-step(.12,.30,Math.abs(a-1.1));return -.62+.62*Math.exp(-(((r-1.8)/.34)**2))*(1-gap)+.02*N.fbm(x*2,z*2)},
  isles:(x,z)=>-.62+1.35*Math.max(0,N.perlin(x*.75+.4,z*.75+2.2,12)+.12)+.10*N.fbm(x*1.5,z*1.5,{oct:5}),
  plateau:(x,z)=>{const d=x*.5+z*.85+.5*N.fbm(x*.7,z*.7,{oct:4,s:4});return -.1+1.15*(1-step(-.05,.35,d))+.06*N.fbm(x*1.3,z*1.3,{oct:4})},
  dune:(x,z)=>{const a=x*.9+z*.35+.6*N.perlin(x*.4,z*.4,3),f=a-Math.floor(a);return .55*(f<.72?step(0,.72,f):1-step(.72,1,f))+.2*N.perlin(x*.3,z*.3,8)},
};
function erode(H,n,drops){const r=rng(7);for(let q=0;q<drops;q++){let x=r()*(n-2)+.5,y=r()*(n-2)+.5,dx=0,dy=0,v=1,w=1,s=0;
  for(let i=0;i<60;i++){const X=x|0,Y=y|0,u=x-X,t=y-Y,k=Y*(n+1)+X,a=H[k],b=H[k+1],c=H[k+n+1],d=H[k+n+2],gx=(b-a)*(1-t)+(d-c)*t,gy=(c-a)*(1-u)+(d-b)*u,h=a*(1-u)*(1-t)+b*u*(1-t)+c*(1-u)*t+d*u*t;
    dx=dx*.08-gx*.92;dy=dy*.08-gy*.92;const l=Math.hypot(dx,dy);if(l<1e-9)break;dx/=l;dy/=l;const nx=x+dx,ny=y+dy;if(nx<1||ny<1||nx>=n-1||ny>=n-1)break;
    const A=nx|0,B=ny|0,p=nx-A,o=ny-B,K=B*(n+1)+A,h2=H[K]*(1-p)*(1-o)+H[K+1]*p*(1-o)+H[K+n+1]*(1-p)*o+H[K+n+2]*p*o,dh=h2-h,cap=Math.max(-dh,.0004)*v*w*9;
    if(s>cap||dh>0){const e=dh>0?Math.min(dh,s):(s-cap)*.25;s-=e;H[k]+=e*(1-u)*(1-t);H[k+1]+=e*u*(1-t);H[k+n+1]+=e*(1-u)*t;H[k+n+2]+=e*u*t}
    else{const e=Math.min((cap-s)*.35,-dh);s+=e;for(let j=-2;j<=2;j++)for(let g=-2;g<=2;g++){const q=k+j*(n+1)+g,m=Math.max(0,2.3-Math.hypot(j,g))/16.5;if(q>=0&&q<H.length)H[q]-=e*m}}
    v=Math.sqrt(Math.max(.01,v*v-dh*3));w*=.985;x=nx;y=ny}}}
function thermal(H,n,it,tal){for(;it--;)for(let y=1;y<n;y++)for(let x=1;x<n;x++){const k=y*(n+1)+x;for(const d of[1,-1,n+1,-n-1]){const e=H[k]-H[k+d];if(e>tal){H[k]-=(e-tal)*.25;H[k+d]+=(e-tal)*.25}}}}
function diamond(n,seed){const H=new Float32Array((n+1)**2),r=rng(seed),g=(x,y)=>x<0||y<0||x>n||y>n?null:H[y*(n+1)+x],av=a=>{a=a.filter(x=>x!==null);return a.reduce((s,x)=>s+x,0)/a.length};for(const[x,y]of[[0,0],[n,0],[0,n],[n,n]])H[y*(n+1)+x]=r()-.5;
  for(let s=n,a=1.0;s>1;s/=2,a*=.52){const h=s/2;for(let y=h;y<n;y+=s)for(let x=h;x<n;x+=s)H[y*(n+1)+x]=av([g(x-h,y-h),g(x+h,y-h),g(x-h,y+h),g(x+h,y+h)])+(r()-.5)*a*1.6;for(let y=0;y<=n;y+=h)for(let x=(y/h)%2?0:h;x<=n;x+=s)H[y*(n+1)+x]=av([g(x-h,y),g(x+h,y),g(x,y-h),g(x,y+h)])+(r()-.5)*a*1.2}return H}
function tile(o={}){const m=new Mesh(),W=6,n=o.n||256,fn=LAND[o.f||'hills'];let H=new Float32Array((n+1)**2),off=o.off||0;
  if(o.f=='diamond')H=diamond(n,o.seed||9);else for(let j=0;j<=n;j++)for(let i=0;i<=n;i++)H[j*(n+1)+i]=fn((i/n-.5)*W+off,(j/n-.5)*W+off,o);
  if(o.erode){const k=n/W;H=H.map(h=>h*k/20);const h0=H;H=H.slice();erode(H,n,o.erode);
    const m=Math.round(Math.sqrt(H.length));H=H.map((h,i)=>{const x=i%m,y=i/m|0,e=Math.min(1,Math.max(0,Math.min(x,y,m-1-x,m-1-y)-3)/(m*.05));return (h0[i]+(h-h0[i])*e)*20/k})}  // the cut sides of the block stay clean
  if(o.thermal)thermal(H,n,o.thermal,W/n*.62);
  if(o.scale!=null)H=H.map(h=>h*o.scale);
  const gray=o.flatten?H.slice():null;if(o.flatten)H=H.map(()=>0);
  const h=(i,j)=>H[clamp(j,0,n)*(n+1)+clamp(i,0,n)],P=(i,j)=>[(i/n-.5)*W,h(i,j),(j/n-.5)*W],base=o.base??-1.25,v=[],f=[];
  for(let j=0;j<=n;j++)for(let i=0;i<=n;i++)v.push(P(i,j));for(let j=0;j<n;j++)for(let i=0;i<n;i++){const a=j*(n+1)+i;f.push([a,a+n+1,a+n+2,a+1])}
  let lo=1e9,hi=-1e9;for(const x of gray||H){lo=Math.min(lo,x);hi=Math.max(hi,x)}
  let col;if(o.col=='gray')col=(p,i)=>{const k=(i/n|0)*(n+1)+i%n,q=((gray||H)[k]-lo)/(hi-lo);return Array(3).fill(.02+.93*q**1.7)};
  if(o.col=='ink')col=(p,i)=>{const k=(i/n|0)*(n+1)+i%n,q=clamp(((gray||H)[k]-lo)/(hi-lo)*1.25-.12)*4,P=[[.03,.06,.14],[.05,.28,.38],[.88,.80,.62],[.90,.35,.12],[.40,.07,.06]],j=Math.min(3,q|0);return mixv(P[j],P[j+1],step(0,1,q-j))};
  if(o.col=='cell')col=p=>{const c=mul(add(p[0],p[2]),.5),w=N.worley((c[0]+off)*.8+.2,(c[2]+off)*.8,3);if(w.b-w.a<.06)return[.03,.05,.08];const t=w.id*6|0;return[[.92,.35,.18],[.96,.68,.25],[.20,.55,.50],[.13,.32,.50],[.85,.82,.72],[.55,.75,.45]][t]};
  if(o.col=='biome')col=p=>{const c=mul(add(p[0],p[2]),.5),q=.35*N.fbm(c[0]*1.3,c[2]*1.3,{oct:4,s:8}),a=N.fbm(c[0]*.28+q+3,c[2]*.28,{oct:2,s:41}),b=N.fbm(c[0]*.28,c[2]*.28+q+7,{oct:2,s:52});return a>.12?(b>0?[.88,.70,.38]:[.70,.38,.18]):a>-.25?(b>.05?[.12,.38,.13]:[.42,.62,.22]):[.90,.94,.98]};
  m.add({v,f},{mat:0,smooth:!o.flat,col,obj:1});
  // cut sides
  const side=(a,b)=>{const q=[a[0],base,a[2]],r=[b[0],base,b[2]];m.add({v:[q,r,b,a],f:[[0,1,2,3]]},{mat:1})};
  for(let i=0;i<n;i++){side(P(i,n),P(i+1,n));side(P(n,n-i),P(n,n-i-1));side(P(n-i,0),P(n-i-1,0));side(P(0,i),P(0,i+1))}
  if(o.water!=null)m.add(move(S.box(W-.004,o.water-base-.01,W-.004),[0,(o.water+base)/2,0]),{mat:2});
  if(o.trees){const r=rng(o.tseed||3),pts=[];const g=(x,z)=>h(Math.round((x/W+.5)*n),Math.round((z/W+.5)*n));for(let i=0;i<20000&&pts.length<o.trees;i++){const x=(r()-.5)*(W-.4),z=(r()-.5)*(W-.4),y=g(x,z);if(!o.anywhere&&(y<(o.water??-9)+.12||y>.75||Math.abs(g(x+.1,z)-y)>.1||Math.abs(g(x,z+.1)-y)>.1))continue;if(o.gap&&pts.some(q=>Math.hypot(q[0]-x,q[2]-z)<o.gap))continue;pts.push([x,y,z])}
    for(const p of pts){const k=(o.tk||.34)*(o.anywhere?1:.8+.5*hash(p[0]*999,p[2]*999));for(let i=0;i<3;i++)m.add(move(S.lathe([[0,0],[(.52-.12*i)*k,-.03],[0,(.85-.1*i)*k]],12),[p[0],p[1]+(.15+.42*i)*k,p[2]]),{mat:3,smooth:true,crease:.3})}}
  if(o.dots){const r=rng(3),pts=[];if(o.dots=='grid')for(let i=0;i<14;i++)for(let j=0;j<14;j++)pts.push([(i+.5)/14*W-3,(j+.5)/14*W-3]);else if(o.dots=='jitter')for(let i=0;i<14;i++)for(let j=0;j<14;j++)pts.push([(i+r())/14*W-3,(j+r())/14*W-3]);else for(let t=0;pts.length<196&&t<40000;t++){const p=[(r()-.5)*W*.97,(r()-.5)*W*.97];if(o.dots=='poisson'){let best,bd=-1;for(let k=0;k<24;k++){const c=[(r()-.5)*W*.97,(r()-.5)*W*.97];let d=1e9;for(const q of pts)d=Math.min(d,Math.hypot(q[0]-c[0],q[1]-c[1]));if(d>bd){bd=d;best=c}}pts.push(best)}else pts.push(p)}
    for(const[x,z]of pts)m.add(move(S.ico(3),[x,.12,z],.125),{mat:4,smooth:true})}
  if(o.quad){const L=(x,z,s)=>{const d=Math.hypot(x+s/2-o.quad[0],z+s/2-o.quad[1]);if(s>.19&&d<s*1.5){for(const[a,b]of[[0,0],[.5,0],[0,.5],[.5,.5]])L(x+a*s,z+b*s,s/2);return}
      m.add({v:[[x,.012,z+s],[x+s,.012,z+s],[x+s,.012,z],[x,.012,z]],f:[[0,1,2,3]]},{mat:5,obj:3,col:mixv([.95,.45,.2],[.25,.6,.7],clamp(Math.log2(s/.19)/4))})};L(-3,-3,6);m.add(move(S.ico(4),[o.quad[0],.2,o.quad[1]],.2),{mat:4,smooth:true})}
  m.add(move(S.plane(80,80),[0,base-.02,0]),{mat:6});
  const mats=[{c:o.col?[1,1,1]:o.land||[1,1,1],rough:.9,f0:.02,surf:o.surf||(o.col||o.land?0:2)},{c:[.30,.22,.17],rough:.9},{c:[.05,.30,.48],rough:.08,f0:.04},{c:[.07,.30,.14],rough:.8},{c:C.ball,rough:.35},{c:[1,1,1],rough:.8},{c:[.20,.27,.38],rough:.9,f0:0}];
  return{mesh:m,mats,x:{0:o.red?2:o.oneTex?1:0},u:{uEye:[6.2,6.6,9.6],uAt:[0,-.25,0],uFov:33,uSunDir:o.sun||[-.8,.55,.42],uSunCol:[4.2,3.6,2.8],uSunSize:.03,uZen:[.30,.42,.62],uHor:[.5,.55,.62],uGnd:[.2,.2,.2],uEnvK:.9}}}

// ===== a small room, for bounced light
function room(o={}){const m=new Mesh(),A=(v,mat)=>m.add({v,f:[[0,1,2,3]]},{mat,obj:1}),x=2.4,y=2.9,z=2.2;
  A([[-x,0,z],[x,0,z],[x,0,-z],[-x,0,-z]],0);A([[-x,0,-z],[x,0,-z],[x,y,-z],[-x,y,-z]],1);A([[-x,y,-z],[x,y,-z],[x,y,z],[-x,y,z]],1);A([[x,0,-z],[x,0,z],[x,y,z],[x,y,-z]],3);
  if(o.window){const a=-1.0,b=.9,c=1.05,d=2.35;A([[-x,0,z],[-x,0,-z],[-x,c,-z],[-x,c,z]],2);A([[-x,d,z],[-x,d,-z],[-x,y,-z],[-x,y,z]],2);A([[-x,c,z],[-x,c,b],[-x,d,b],[-x,d,z]],2);A([[-x,c,a],[-x,c,-z],[-x,d,-z],[-x,d,a]],2);m.add(move(S.box(.08,d-c,.08),[-x,(c+d)/2,(a+b)/2]),{mat:1});m.add(move(S.box(.08,.08,b-a),[-x,(c+d)/2,(a+b)/2]),{mat:1})}
  else A([[-x,0,z],[-x,0,-z],[-x,y,-z],[-x,y,z]],2);if(o.front)A([[x,0,z],[-x,0,z],[-x,y,z],[x,y,z]],1);
  if(o.lamp!==0)m.add(move(S.box(1.3,.05,1.0),[0,y-.02,0]),{mat:4});
  if(!o.noObj){m.add(move(S.ico(5),[.95,.72,.55],.72),{mat:5,smooth:true});m.add(move(S.box(1.05,1.8,1.05,.03,2),[-.85,.9,-.55],1,rot(.32)),{mat:6})}
  const mats=[{c:[.82,.80,.76],rough:.8},{c:[.82,.80,.76],rough:.9},{c:[.80,.10,.05],rough:.9},{c:[.06,.38,.42],rough:.9},{c:[0,0,0],e:[7,6,4.8],misc:1},{c:[.9,.88,.84],rough:.4},{c:[.9,.88,.84],rough:.8}];
  return{mesh:m,mats,lights:[{p:[0,y-.35,0],r:.3,c:[6.2,5.4,4.4]}],u:{uEye:[0,1.5,8.2],uAt:[0,1.42,0],uFov:27,uSunCol:[0,0,0],uZen:[0,0,0],uHor:[0,0,0],uGnd:[0,0,0],uBg:[.012,.014,.02,1],uBounces:8}}}

// ===== a long floor, for textures seen at a slant
function plain(o={}){const m=new Mesh();m.add({...S.plane(1,1),v:[[-60,0,8],[60,0,8],[60,0,-112],[-60,0,-112]],uv:[[[0,0],[60,0],[60,60],[0,60]]]},{mat:0});
  for(let i=0;i<5;i++)for(const s of[-1,1])m.add(move(S.box(.7,3.4,.7),[s*3.1,1.7,1-i*5.2]),{mat:1,smooth:false});
  return{mesh:m,img:IMG[o.img||'checker'](o),mats:[{c:[1,1,1],rough:.9,f0:0,surf:3},{c:C.ball,rough:.6},{}],u:{uEye:[0,1.7,8],uAt:[0,1.25,0],uFov:42,uSunDir:[-.5,.6,.4],uSunCol:[3.6,3.1,2.4],uZen:[.06,.22,.6],uHor:[.45,.65,.82],uClouds:0}}}
const SCENES={island,voxels,points,studio,tile,room,plain};

// ===== what surfaces look like, by number
SURFACE=`
float cobble(vec3 p){ vec3 i=floor(p*2.6),f=p*2.6-i; float a=9.,b=9.; for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)for(int z=-1;z<2;z++){ vec3 g=vec3(x,y,z),o=vec3(h13(i+g),h13(i+g+31.7),h13(i+g+71.3)); float d=length(g+o-f); if(d<a){b=a;a=d;}else b=min(b,d); } return smoothstep(0.,.38,b-a); }
float bricks(vec2 u,out float id){ u*=vec2(3.,6.); float r=floor(u.y); u.x+=mod(r,2.)*.5; vec2 c=floor(u),f=abs(u-c-.5); id=h13(vec3(c,3.)); vec2 e=(.5-f)/vec2(3.,6.)*6.; float d=min(e.x,e.y); return smoothstep(.10,.24,d); }
bool treeShape(vec2 q){ return (abs(q.x-.5)<.045&&q.y<.45)||length((q-vec2(.5,.68))*vec2(1.,1.))<.27||length(q-vec2(.3,.52))<.18||length(q-vec2(.7,.54))<.19; }
bool cut(int id,vec2 uv){
  if(id==1) return !treeShape(uv);
  if(id==2){ vec2 q=fract(uv*vec2(14.,7.))-.5; return length(q)<.33; }
  if(id==3){ float n=fbm(vec3(uv*vec2(9.,5.),2.)); return n<uX[0]; }
  if(id==4){ vec2 g=floor(gl_FragCoord.xy/uRes.x*240.); int i=int(mod(g.x,4.))+4*int(mod(g.y,4.)); int B[16]=int[16](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5); return (float(B[i])+.5)/16.>uX[0]; }
  return false; }
void bumpN(inout Hit h,float k){ vec3 p=h.p; vec2 e=vec2(.004,0); float c=cobble(p); vec3 g=vec3(cobble(p+e.xyy),cobble(p+e.yxy),cobble(p+e.yyx))-c; g/=e.x; h.n=normalize(h.n-k*(g-dot(g,h.n)*h.n)); }
vec3 terrainCol(vec3 p,vec3 n){ float w=fbm(p*vec3(2.2,.5,2.2))-.5; float y=p.y+w*.22; vec3 c=mix(vec3(.80,.66,.42),mix(vec3(.24,.44,.12),vec3(.36,.56,.18),smoothstep(-.3,.3,w)),smoothstep(-.28,-.14,y)); if(uX[0]>.5&&uX[0]<1.5) return vec3(.32,.52,.16); if(uX[0]>1.5){ float b=vn(vec3(1.,p.y*9.+w,2.)); return mix(vec3(.72,.36,.17),vec3(.86,.58,.32),smoothstep(.3,.7,b))*(n.y>.8?1.12:.95); }
  c=mix(c,vec3(.36,.32,.30)*(1.+w*.7),smoothstep(.84,.70,n.y)*smoothstep(-.15,.1,y)); c=mix(c,vec3(.37,.33,.31),smoothstep(.75,1.0,y)); return mix(c,vec3(.93,.95,1.),smoothstep(1.0,1.2,y)*smoothstep(.45,.65,n.y)); }
void surface(int id,inout Hit h,inout Mat m,vec3 rd){
  if(id==1){ float w=fbm(vec3(h.p.xz*1.2,2.))-.5; vec3 g=mix(vec3(.26,.47,.12),vec3(.40,.60,.20),smoothstep(-.2,.2,w)); m.alb*=mix(vec3(.84,.69,.44),g,smoothstep(.17,.23,h.p.y+w*.12));
    if(uX[1]>0.){ float s=1.; vec2 c[4]=vec2[4](vec2(.95,1.15),vec2(1.75,-.75),vec2(-2.65,-.75),vec2(-1.15,-.35)); float r[4]=float[4](.55,.95,.7,1.25); for(int i=0;i<4;i++) s*=1.-.62*smoothstep(1.,.55,length(h.p.xz-c[i])/r[i]); m.alb*=s; }
    if(uX[5]>0.){ float ok=step(.30,h.p.y); vec2 q=h.p.xz-vec2(-1.15,-.35); q=mat2(.9287,-.3709,.3709,.9287)*q; ok*=step(0.,max(abs(q.x)-1.08,abs(q.y)-.9)); ok*=step(.70,length(h.p.xz-vec2(.95,1.15)))*step(.35,length(h.p.xz-vec2(1.75,-.75)))*step(.62,length(h.p.xz-vec2(-2.65,-.75)))*step(.5,length(h.p.xz-vec2(-2.95,.25))); m.alb=mix(m.alb,vec3(.06,.38,.95),ok*.85); }
    if(uX[6]>0.){ float d=(3.4-h.p.z)*.52-abs(h.p.x); m.alb=mix(m.alb*.55,vec3(.98,.80,.30),step(0.,d)*.6); }
    if(uX[2]>0.){ float s=smoothstep(.6,.8,h.n.y); m.alb=mix(m.alb,vec3(.93,.95,1.),s); } }
  else if(id==2){ m.alb*=terrainCol(h.p,h.n);
    if(uX[1]>0.){ float d=min(length(h.p.xz-vec2(.2,1.)),length(h.p.xz-vec2(-1.2,.1))*.9); m.alb*=mix(.035,1.,smoothstep(1.55,1.35,d)); } }
  else if(id==20){ vec2 q=h.p.xz*1.35; vec2 r=vec2(1.,1.7320508),a=mod(q,r)-r*.5,b=mod(q-r*.5,r)-r*.5; vec2 g=dot(a,a)<dot(b,b)?a:b; vec2 c=q-g; g=abs(g); float e=.5-max(dot(g,vec2(.5,.8660254)),g.x); float k=h13(vec3(floor(c*2.+.5),1.)); if(uX[2]>1.5){ vec2 s=fract(h.p.xz)-.5; e=.5-max(abs(s.x),abs(s.y)); k=h13(vec3(floor(h.p.xz),4.)); }
    m.alb=mix(vec3(.05,.10,.06),k<.6?mix(vec3(.30,.50,.15),vec3(.40,.60,.22),k):k<.8?vec3(.80,.66,.40):vec3(.16,.36,.14),smoothstep(.02,.045,e)); }
  else if(id==21){ float c=cobble(h.p*.9); bumpN(h,.05); }
  else if(id==3){ float t=h.t,px=2.*tan(uFov*.5)/uRes.y*t/2.*float(textureSize(tImg,0).x),c=max(abs(rd.y),.002); int md=int(uX[0]); vec2 uv=h.uv; vec4 k;
    if(md==0) k=texelFetch(tImg,ivec2(fract(uv)*vec2(textureSize(tImg,0))),0); else if(md==1) k=textureLod(tImg,uv,0.); else if(md==2) k=textureLod(tImg,uv,max(0.,log2(px/c))); else if(md==4) k=textureLod(tImg,uv,floor(max(0.,log2(px/c))+.5));
    else { k=vec4(0); vec2 d=normalize(rd.xz)*vec2(1,-1)*px/c/float(textureSize(tImg,0).x); for(int i=0;i<16;i++) k+=textureLod(tImg,uv+d*((float(i)+.5)/16.-.5),max(0.,log2(max(px,px/c/16.))))/16.; }
    m.alb*=k.rgb; if(uX[1]>0.){ float l=max(0.,log2(px/c)); vec3 z[5]=vec3[5](vec3(1,.45,.3),vec3(1,.8,.3),vec3(.4,.8,.4),vec3(.3,.6,1),vec3(.7,.4,.9)); m.alb*=z[int(min(l,4.))]; } }
  else if(id==4){ // bricks on any shape: one flat projection, or three blended
    vec3 p=h.p*.62,w=pow(abs(h.g),vec3(8.)); w/=w.x+w.y+w.z; float i; vec3 c=vec3(0); if(uX[0]<.5) w=vec3(0,1,0); vec2 q[3]=vec2[3](p.zy,p.xz,p.xy); for(int k=0;k<3;k++){ float b=bricks(q[k],i); c+=w[k]*mix(vec3(.75,.70,.62),mix(vec3(.62,.20,.10),vec3(.78,.32,.16),i),b); } m.alb=c; m.rough=.8; }
  else if(id==5){ float c=cobble(h.p); if(uX[0]>0.) bumpN(h,uX[0]); if(uX[2]<.5) m.alb=mix(m.alb*.35,m.alb,c); }
  else if(id==6){ // bricks on a wall: 0 colour only, 1 with normals, 2 parallax
    vec2 uv=h.uv; float i,b; int md=int(uX[0]); vec3 T=normalize(vec3(6.,0.,-3.2)),B=vec3(0,1,0),n=normalize(cross(T,B)); if(dot(n,rd)>0.) n=-n; float sh=1.;
    if(md==2){ vec3 v=vec3(dot(rd,T)/6.8*2.,dot(rd,B)/3.6*1.06,dot(rd,n)); float d=0.; vec2 s=v.xy/abs(v.z)*.16; for(int k=0;k<60;k++){ if(1.-bricks(uv+s*d,i)<d) break; d+=1./60.; } uv+=s*d;
      vec3 l=vec3(dot(uSunDir,T)/6.8*2.,dot(uSunDir,B)/3.6*1.06,dot(uSunDir,n)); vec2 r=l.xy/max(l.z,.1)*.16; for(int k=1;k<24;k++){ float e=d-float(k)/24.; if(e<0.) break; if(1.-bricks(uv+r*(d-e),i)<e-.03){ sh=.35; break; } } }
    b=bricks(uv,i); m.alb=mix(vec3(.62,.58,.52)*.8,mix(vec3(.60,.19,.10),vec3(.80,.36,.18),i),b)*sh; m.rough=.75;
    if(md>0){ float j,e=.004; float gx=bricks(uv+vec2(e,0),j)-b,gy=bricks(uv+vec2(0,e),j)-b; h.n=normalize(n-(T*gx/3.4+B*gy/3.4)/e*.10); } }
  else if(id==7){ float f=pow(1.-abs(dot(h.n,rd)),2.); float l=step(.5,fract(h.p.y*16.)); m.emi=vec3(.10,.75,1.)*(f*2.4+.10+.35*l*(.4+f)); m.alb=vec3(.86,.95,1.); m.type=5; if(h.n.y>9.) m.type=0; }
  else if(id==8){ float f=abs(dot(h.n,rd)); m.alb=.5+.5*cos(6.2831*(vec3(0.,.33,.67)+1.25*sqrt(1.-(1.-f*f)*.55)*2.)); m.metal=1.; }
  else if(id==9){ float n=fbm(h.p*2.4+3.); float r=smoothstep(.47,.56,n+.12*vn(h.p*14.)); m.alb=mix(m.alb,mix(vec3(.30,.09,.03),vec3(.55,.22,.07),vn(h.p*11.)),r); m.rough=mix(m.rough,.95,r); m.metal=mix(m.metal,0.,r); }
  else if(id==10){ float a=m.alb.r; vec3 p=h.p*uX[3]; float v=0.; int k=int(uX[4]); if(k==0){ float r=length(p.xz)*7.+fbm(p*1.6)*5.; v=fract(r); v=smoothstep(0.,.8,v)*smoothstep(1.,.86,v); m.alb=mix(vec3(.62,.34,.14),vec3(.30,.13,.05),v); } else { v=fbm(p*1.4+fbm(p*2.)*2.); float s=pow(1.-abs(sin((p.x+p.y*.6)*2.5+v*7.)),5.); m.alb=mix(vec3(.90,.89,.87),vec3(.22,.24,.30),s*.9); } }
  else if(id==11){ float f=pow(1.-abs(dot(h.n,rd)),3.); m.alb=vec3(0); m.emi=vec3(f*1.1); m.type=4; }
  else if(id==12){ float f=pow(1.-abs(dot(h.n,rd)),2.5); vec2 q=vec2(atan(h.g.z,h.g.x)*3.5,h.g.y*6.); q.x+=mod(floor(q.y),2.)*.5; vec2 g=abs(fract(q)-.5); float e=smoothstep(.40,.48,max(g.x,g.y)); m.emi=vec3(.15,.55,1.)*(f*2.2+e*.5+.03); m.alb=vec3(1); m.type=5; }
  else if(id==13){ float s=smoothstep(.15,.45,h.n.y+.35*(fbm(h.p*3.)-.5)); m.alb=mix(m.alb,vec3(.93,.95,1.),s); m.rough=mix(m.rough,.9,s); }
  else if(id==14){ float z=dot(h.p-uEye,normalize(uAt-uEye)); float q=uX[0]>0.?1./z*(1.+h.p.x*.00002):0.; bool ia=abs(h.p.x+.4)<.7501&&h.p.y<1.301,ib=abs(h.p.x-.4)<.7501&&h.p.y>.399; vec3 A=vec3(.95,.32,.12),B=vec3(.08,.40,.52); bool b=ib; if(ia&&ib&&uX[0]>0.&&h.g.z>.5){ float r=(1./z)*uX[0]+1.6*vn(h.p*3.7)+.5*vn(h.p*17.); b=fract(r)<.5+.32*(h.p.x+h.p.y-.85); } m.alb=b?B:A; }
  else if(id==15){ float n=fbm(h.p*2.2+1.); float e=n-uX[0]; if(e<0.){ m.type=5; m.alb=vec3(1); m.emi=vec3(0); } else { m.emi=vec3(3.4,1.1,.15)*smoothstep(.05,.0,e)*2.; } }
  else if(id==16){ m.alb=h.uv.y<.42&&abs(h.uv.x-.5)<.05?vec3(.36,.20,.10):treeShape(h.uv)?mix(vec3(.10,.30,.10),vec3(.24,.50,.16),smoothstep(.3,.9,h.uv.y+.3*(.5-h.uv.x))):vec3(.75,.75,.78); m.rough=1.; m.f0=0.; }
  else if(id==17){ vec4 k=textureLod(tImg,h.uv,0.); if(uX[0]<.5) k=texelFetch(tImg,ivec2(fract(h.uv)*vec2(textureSize(tImg,0))),0); m.alb=k.rgb; }
  else if(id==18){ float t=max(dot(h.n,normalize(vec3(-.4,.8,.5))),0.); vec2 q=vec2(atan(h.g.x,h.g.z)/6.2832+.5,h.g.y*.5+.5); vec2 c=fract(q*vec2(12.,6.)); float k=mod(floor(q.x*12.)+floor(q.y*6.),2.); m.alb=k>.5?vec3(.92,.88,.80):vec3(.10,.20,.34); }
  else if(id==19){ float w=smoothstep(.36,.42,fbm(h.p*1.1+5.)); m.alb*=mix(1.,.45,w); m.rough=mix(m.rough,.04,w); m.f0=mix(m.f0,.06,w); }
}`;
// ===== distance fields. sdfMat says which slot each part uses
const oneMat='int sdfMat(vec3 p){ return 1; }\n';
SDFS.bear=`float body(vec3 p){ p.x=abs(p.x); float d=length(p-vec3(0,1.52,0))-.58; d=smin(d,length((p-vec3(0,.68,-.02))/vec3(1.,1.08,.92))*.95-.56,.14); d=smin(d,length((p-vec3(.43,1.98,-.02))*vec3(1,1,1.5))/1.25-.17,.08);
 d=smin(d,capsule(p,vec3(.45,.98,.08),vec3(.68,.62,.32),.15),.08); return smin(d,capsule(p,vec3(.28,.2,.1),vec3(.34,.19,.5),.19),.08); }
float light(vec3 p){ p.x=abs(p.x); return min(length((p-vec3(0,1.40,.47))/vec3(1.15,.85,1.))*.85-.17,min(length((p-vec3(.43,1.98,.115))*vec3(1,1,1.6))/1.35-.085,length((p-vec3(0,.66,.42))/vec3(1.,1.2,.45))*.45-.155)); }
float dark(vec3 p){ p.x=abs(p.x); return min(length(p-vec3(.23,1.62,.51))-.062,length((p-vec3(0,1.49,.655))/vec3(1.3,1.,1.))-.06); }
float sdf(vec3 p){ return min(body(p),min(light(p),dark(p))); }
int sdfMat(vec3 p){ float a=body(p),b=light(p),c=dark(p); return c<a&&c<b?3:b<a?2:1; }`;
SDFS.halfbear=SDFS.bear.replace('float sdf(vec3 p){ return min(body(p),min(light(p),dark(p))); }','float sdf(vec3 p){ return max(min(body(p),min(light(p),dark(p))),p.x); }');
SDFS.cobble=`float cobble(vec3 p); float sdf(vec3 p){ p.y-=1.; float l=length(p); if(l>1.15) return l-1.1; return (l-.95-.10*cobble(p+vec3(0,1,0)))*.45; }\n`+oneMat;
SDFS.waves=`float sdf(vec3 p){ p.y-=1.; float l=length(p); vec3 n=p/max(l,1e-3); return (l-.9-uX[0]*(vn(n*2.6+2.)-.35))*.7; }\n`+oneMat;
SDFS.meta=`float sdf(vec3 p){ float k=uX[0],d=length(p-vec3(-.72,.95,0))-.56; d=smin(d,length(p-vec3(.42,1.02,.1))-.62,k); d=smin(d,length(p-vec3(.02,1.78,-.1))-.36,k); return smin(d,length(p-vec3(1.18,.58,.25))-.33,k); }\n`+oneMat;
SDFS.bool=`float sdf(vec3 p){ p.y-=.81; p.xz=mat2(.8,-.6,.6,.8)*p.xz; float b=box(p,vec3(.8),.03),s=length(p-vec3(.0,.0,.0))-1.03; if(uX[0]<.5) return min(b,length(p-vec3(.62,.62,.62))-.62); if(uX[0]<1.5) return max(b,-(length(p-vec3(.62,.62,.62))-.62)); if(uX[0]<2.5) return max(b,s);
 return max(max(b,s),-min(min(length(p.xy),length(p.yz)),length(p.xz))+.48); }
int sdfMat(vec3 p){ p.y-=.81; p.xz=mat2(.8,-.6,.6,.8)*p.xz; float b=box(p,vec3(.8),.03),s=uX[0]<1.5?abs(length(p-vec3(.62))-.62):abs(length(p)-1.03); if(uX[0]>2.5&&abs(b)>.002&&s>.002) return 3; return abs(b)<s?1:2; }`;
SDFS.menger=`float sdf(vec3 p){ p.y-=.91; p.xz=mat2(.8,-.6,.6,.8)*p.xz; float d=box(p,vec3(.9),.0),s=1.; vec3 q=p/.9; for(int m=0;m<int(uX[0]);m++){ vec3 a=mod(q*s,2.)-1.; s*=3.; vec3 r=abs(1.-3.*abs(a)); float c=(min(max(r.x,r.y),min(max(r.y,r.z),max(r.z,r.x)))-1.)/s*.9; d=max(d,c); } return d; }\n`+oneMat;
SDFS.round=`float sdf(vec3 p){ p.y-=.85; p.xz=mat2(.8,-.6,.6,.8)*p.xz; return box(p,vec3(.8),uX[0]); }\n`+oneMat;
SDFS.roll=`float sdf(vec3 p){ return length(p-vec3(.55+uX[9],.90,1.15))-.52; }\nint sdfMat(vec3 p){ return 7; }`;
SDFS.smile=`float sdf(vec3 p){ return length(p-vec3(0,1,0))-1.; }\n`+oneMat;
