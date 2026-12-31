// Vectors, noise, simple shapes and the triangle tree (BVH) for trace.glsl.
const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],mul=(a,k)=>[a[0]*k,a[1]*k,a[2]*k],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],
 cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],len=a=>Math.hypot(...a),norm=a=>{const l=len(a)||1;return[a[0]/l,a[1]/l,a[2]/l]},
 mixv=(a,b,t)=>a.map((x,i)=>x+(b[i]-x)*t),clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),step=(a,b,x)=>{const t=clamp((x-a)/(b-a));return t*t*(3-2*t)};
const rng=s=>()=>{s|=0;s=s+0x6D2B79F5|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
const hash=(x,y,s=0)=>{let h=Math.imul(x|0,374761393)^Math.imul(y|0,668265263)^Math.imul(s|0,1274126177);h=Math.imul(h^h>>>13,1274126177);h^=h>>>16;h=Math.imul(h,0x85ebca6b);return((h^h>>>13)>>>0)/4294967296};
const rot=(y,x=0,z=0)=>p=>{let[a,b,c]=p;let s=Math.sin(x),k=Math.cos(x);[b,c]=[b*k-c*s,b*s+c*k];s=Math.sin(z);k=Math.cos(z);[a,b]=[a*k-b*s,a*s+b*k];s=Math.sin(y);k=Math.cos(y);return[a*k+c*s,b,-a*s+c*k]};
// ----- noise, all roughly -1..1
const N={
  value(x,y,s=0){const i=Math.floor(x),j=Math.floor(y),f=x-i,g=y-j,u=f*f*(3-2*f),v=g*g*(3-2*g),h=(a,b)=>hash(a,b,s)*2-1;return(h(i,j)*(1-u)+h(i+1,j)*u)*(1-v)+(h(i,j+1)*(1-u)+h(i+1,j+1)*u)*v},
  perlin(x,y,s=0){const i=Math.floor(x),j=Math.floor(y),f=x-i,g=y-j,q=t=>t*t*t*(t*(t*6-15)+10),u=q(f),v=q(g),d=(a,b)=>{const t=hash(i+a,j+b,s)*6.28318;return Math.cos(t)*(f-a)+Math.sin(t)*(g-b)};return 1.5*((d(0,0)*(1-u)+d(1,0)*u)*(1-v)+(d(0,1)*(1-u)+d(1,1)*u)*v)},
  simplex(x,y,s=0){const F=.3660254,G=.21132487,k=(x+y)*F,i=Math.floor(x+k),j=Math.floor(y+k),t=(i+j)*G,a=x-i+t,b=y-j+t,o=a>b?[1,0]:[0,1];let r=0;for(const[p,q,X,Y]of[[0,0,a,b],[o[0],o[1],a-o[0]+G,b-o[1]+G],[1,1,a-1+2*G,b-1+2*G]]){const m=.5-X*X-Y*Y;if(m>0){const h=hash(i+p,j+q,s)*6.28318;r+=m*m*m*m*(Math.cos(h)*X+Math.sin(h)*Y)}}return r*99},
  worley(x,y,s=0,jit=1){const i=Math.floor(x),j=Math.floor(y);let a=9,b=9,id=0,cx=0,cy=0;for(let p=-1;p<2;p++)for(let q=-1;q<2;q++){const X=i+p+.5+(hash(i+p,j+q,s)-.5)*jit,Y=j+q+.5+(hash(i+p,j+q,s+7)-.5)*jit,d=Math.hypot(X-x,Y-y);if(d<a){b=a;a=d;id=hash(i+p,j+q,s+13);cx=X;cy=Y}else if(d<b)b=d}return{a,b,id,cx,cy}},
  fbm(x,y,{oct=6,lac=2,gain=.5,s=0,f=N.perlin,ridge=0,turb=0}={}){let a=1,r=0,k=1,w=1;for(let i=0;i<oct;i++){let n=f(x*k+i*17.3,y*k-i*9.1,s+i);if(turb)n=Math.abs(n)*2-.6;if(ridge){n=1-Math.abs(n)*1.6;n*=n*w;w=clamp(n*1.6);n=n*1.6-.8}r+=a*n;a*=gain;k*=lac}return r}};
// ----- triangle soup
class Mesh{
  constructor(){this.t=[]}
  tri(p,n,uv,mat,col=[1,1,1],hide=0,obj=0){const g=norm(cross(sub(p[1],p[0]),sub(p[2],p[0])));n=n||[g,g,g];uv=uv||[[0,0],[1,0],[0,1]];this.t.push([p,n,uv,mat,col,hide,obj])}
  // I = {v:[points], f:[[3, 4 or more indices]], uv:[per face corner]}
  add(I,{mat=0,col,smooth=false,xf=p=>p,obj=0,tri=false,crease=0}={}){
    const v=I.v.map(xf),n=v.map(()=>[0,0,0]),fn=I.f.map(f=>{let s=[0,0,0];for(let i=0;i<f.length;i++)s=add(s,cross(v[f[i]],v[f[(i+1)%f.length]]));return s});
    if(smooth)I.f.forEach((f,i)=>f.forEach(k=>n[k]=add(n[k],fn[i])));const nn=n.map(norm);
    let near;if(crease)near=(()=>{const m=v.map(()=>[]);I.f.forEach((f,i)=>f.forEach(k=>m[k].push(i)));return m})();
    I.f.forEach((f,i)=>{const c=typeof col=='function'?col(f.map(k=>v[k]),i):col,g=norm(fn[i]);
      const N=k=>!smooth?g:!crease?nn[f[k]]:norm(near[f[k]].reduce((s,j)=>dot(norm(fn[j]),g)>crease?add(s,fn[j]):s,[0,0,0]));
      const U=k=>I.uv?I.uv[i][k]:[[0,0],[1,0],[1,1],[0,1]][k%4];
      for(let k=1;k<f.length-1;k++){let h=0;if(!tri){if(k<f.length-2)h|=2;if(k>1)h|=4;}
        this.tri([v[f[0]],v[f[k]],v[f[k+1]]],[N(0),N(k),N(k+1)],[U(0),U(k),U(k+1)],mat,c,h,obj)}});return this}
  build(){const n=this.t.length,T=new Float32Array(n*32),B=[];if(!n)return{tri:T,bvh:new Float32Array(8),count:0};
    const lo=new Float32Array(n*3),hi=new Float32Array(n*3),ce=new Float32Array(n*3);
    this.t.forEach(([p],i)=>{for(let a=0;a<3;a++){const x=Math.min(p[0][a],p[1][a],p[2][a]),y=Math.max(p[0][a],p[1][a],p[2][a]);lo[i*3+a]=x;hi[i*3+a]=y;ce[i*3+a]=(x+y)/2}});
    const id=new Uint32Array(n).map((_,i)=>i),nodes=[{a:0,b:n}];
    const bound=(a,b)=>{const m=[1e9,1e9,1e9],M=[-1e9,-1e9,-1e9];for(let i=a;i<b;i++)for(let k=0;k<3;k++){const j=id[i]*3+k;if(lo[j]<m[k])m[k]=lo[j];if(hi[j]>M[k])M[k]=hi[j]}return[m,M]};
    for(let q=0;q<nodes.length;q++){const o=nodes[q];[o.m,o.M]=bound(o.a,o.b);const c=o.b-o.a;if(c<=3)continue;
      let best=1e30,ax=-1,cut=0;const K=12;
      for(let k=0;k<3;k++){let m=1e9,M=-1e9;for(let i=o.a;i<o.b;i++){const x=ce[id[i]*3+k];if(x<m)m=x;if(x>M)M=x}if(M-m<1e-7)continue;
        const bn=Array.from({length:K},()=>[0,1e9,1e9,1e9,-1e9,-1e9,-1e9]),s=K/(M-m)*.9999;
        for(let i=o.a;i<o.b;i++){const j=id[i]*3,b=bn[(ce[j+k]-m)*s|0];b[0]++;for(let e=0;e<3;e++){if(lo[j+e]<b[1+e])b[1+e]=lo[j+e];if(hi[j+e]>b[4+e])b[4+e]=hi[j+e]}}
        const area=b=>{const x=b[4]-b[1],y=b[5]-b[2],z=b[6]-b[3];return b[0]?x*y+y*z+z*x:0},join=(a,b)=>[a[0]+b[0],...[1,2,3].map(i=>Math.min(a[i],b[i])),...[4,5,6].map(i=>Math.max(a[i],b[i]))];
        const R=[];let r=bn[K-1];for(let i=K-1;i>0;i--){R[i]=r;r=join(r,bn[i-1])}let l=bn[0];
        for(let i=1;i<K;i++){const c=area(l)*l[0]+area(R[i])*R[i][0];if(l[0]&&R[i][0]&&c<best){best=c;ax=k;cut=m+i/s}l=join(l,bn[i])}}
      let mid;if(ax<0){if(c<=8)continue;mid=(o.a+o.b)>>1;ax=0}else{let i=o.a,j=o.b-1;while(i<=j){if(ce[id[i]*3+ax]<cut)i++;else{const t=id[i];id[i]=id[j];id[j--]=t}}mid=i;if(mid==o.a||mid==o.b)mid=(o.a+o.b)>>1}
      o.l=nodes.length;o.ax=ax;nodes.push({a:o.a,b:mid},{a:mid,b:o.b})}
    const bv=new Float32Array(nodes.length*8);nodes.forEach((o,i)=>bv.set([...o.m,o.l?o.l:o.a,...o.M,o.l?-(o.ax+1):o.b-o.a],i*8));
    for(let i=0;i<n;i++){const[p,nn,uv,mat,c,h,obj]=this.t[id[i]];T.set([...p[0],mat,...p[1],uv[0][0],...p[2],uv[0][1],...nn[0],uv[1][0],...nn[1],uv[1][1],...nn[2],0,...uv[2],obj,h,...c,0],i*32)}
    this.t=null;return{tri:T,bvh:bv,count:n}}}
// ----- shapes, each {v,f}
const S={
  box(w,h,d,r=0,seg=3){if(!r){const x=w/2,y=h/2,z=d/2;return{v:[[-x,-y,-z],[x,-y,-z],[x,y,-z],[-x,y,-z],[-x,-y,z],[x,-y,z],[x,y,z],[-x,y,z]],f:[[1,0,3,2],[4,5,6,7],[0,4,7,3],[5,1,2,6],[3,7,6,2],[0,1,5,4]]}}
    // rounded: a cube grid pushed onto a rounded box
    const n=seg*2+1,v=[],f=[],m=new Map(),q=[w/2,h/2,d/2],L=[];for(let i=0;i<=seg;i++)L.push([-1,-Math.cos(i/seg*Math.PI/2)]);for(let i=0;i<=seg;i++)L.push([1,Math.sin(i/seg*Math.PI/2)]);
    const at=(a,s,i,j)=>{const b=(a+1)%3,c=(a+2)%3,k=[0,0,0],o=[0,0,0];k[a]=s;o[a]=s;k[b]=L[i][0];k[c]=L[j][0];const ti=Math.tan((L[i][0]>0?i-seg-1:i-seg)/seg*Math.PI/4),tj=Math.tan((L[j][0]>0?j-seg-1:j-seg)/seg*Math.PI/4);o[b]=ti;o[c]=tj;const e=norm(o),p=[0,1,2].map(x=>k[x]*(q[x]-r)+e[x]*r),h=p.map(x=>x.toFixed(4)).join();if(!m.has(h)){m.set(h,v.length);v.push(p)}return m.get(h)};
    for(let a=0;a<3;a++)for(const s of[-1,1])for(let i=0;i<n;i++)for(let j=0;j<n;j++){const F=[at(a,s,i,j),at(a,s,i+1,j),at(a,s,i+1,j+1),at(a,s,i,j+1)];if(new Set(F).size<3)continue;f.push(s>0?F:F.reverse())}
    return{v,f}},
  ico(n=0){const t=(1+5**.5)/2;let v=[[-1,t,0],[1,t,0],[-1,-t,0],[1,-t,0],[0,-1,t],[0,1,t],[0,-1,-t],[0,1,-t],[t,0,-1],[t,0,1],[-t,0,-1],[-t,0,1]].map(norm),f=[[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]];
    for(;n--;){const m={},mid=(a,b)=>{const k=a<b?a+'_'+b:b+'_'+a;return m[k]??(m[k]=v.push(norm(add(v[a],v[b])))-1)};f=f.flatMap(([a,b,c])=>{const x=mid(a,b),y=mid(b,c),z=mid(c,a);return[[a,x,z],[b,y,x],[c,z,y],[x,y,z]]})}return{v,f}},
  uv(nu=32,nv=16){const v=[],f=[],uv=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){const a=i/nu*2*Math.PI,b=j/nv*Math.PI;v.push([Math.sin(b)*Math.cos(a),Math.cos(b),-Math.sin(b)*Math.sin(a)])}
    for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i,q=[a,a+nu+1,a+nu+2,a+1],t=[[i/nu,1-j/nv],[i/nu,1-(j+1)/nv],[(i+1)/nu,1-(j+1)/nv],[(i+1)/nu,1-j/nv]];
      if(j==0){f.push([q[0],q[1],q[2]]);uv.push([t[0],t[1],t[2]])}else if(j==nv-1){f.push([q[0],q[1],q[3]]);uv.push([t[0],t[1],t[3]])}else{f.push(q);uv.push(t)}}return{v,f,uv}},
  lathe(prof,n=32){const v=[],f=[],m=prof.length;for(let i=0;i<n;i++)for(const[r,y]of prof){const a=i/n*2*Math.PI;v.push([r*Math.cos(a),y,-r*Math.sin(a)])}
    for(let i=0;i<n;i++)for(let j=0;j<m-1;j++){const a=i*m+j,b=((i+1)%n)*m+j;const q=[a,b,b+1,a+1];if(prof[j][0]<1e-6)f.push([a,b+1,a+1]);else if(prof[j+1][0]<1e-6)f.push([a,b,b+1]);else f.push(q)}return{v,f}},
  cyl(r,h,n=24,r2=r){return S.lathe([[0,0],[r,0],[r2,h],[0,h]],n)},
  torus(R,r,n=48,m=20){const v=[],f=[];for(let i=0;i<n;i++)for(let j=0;j<m;j++){const a=i/n*6.283185,b=j/m*6.283185;v.push([(R+r*Math.cos(b))*Math.cos(a),r*Math.sin(b),-(R+r*Math.cos(b))*Math.sin(a)])}for(let i=0;i<n;i++)for(let j=0;j<m;j++){const p=(i+1)%n,q=(j+1)%m;f.push([i*m+j,p*m+j,p*m+q,i*m+q])}return{v,f}},
  prism(w,h,d){const x=w/2,z=d/2;return{v:[[-x,0,z],[x,0,z],[0,h,z],[-x,0,-z],[x,0,-z],[0,h,-z]],f:[[0,1,2],[4,3,5],[1,4,5,2],[3,0,2,5],[3,4,1,0]]}},
  plane(w,d,k=1){const x=w/2,z=d/2;return{v:[[-x,0,z],[x,0,z],[x,0,-z],[-x,0,-z]],f:[[0,1,2,3]],uv:[[[0,0],[k*w/d,0],[k*w/d,k],[0,k]]]}},
  extrude(pts,h){const n=pts.length;return{v:[...pts.map(p=>[p[0],0,p[1]]),...pts.map(p=>[p[0],h,p[1]])],f:[pts.map((_,i)=>n+i),pts.map((_,i)=>n-1-i),...pts.map((_,i)=>[i,(i+1)%n,n+(i+1)%n,n+i])]}}};
const move=(I,p,k=1,r=x=>x)=>({...I,v:I.v.map(q=>add(r(Array.isArray(k)?[q[0]*k[0],q[1]*k[1],q[2]*k[2]]:mul(q,k)),p))});
const bump=(I,amp,fr,s=0)=>({...I,v:I.v.map(p=>{const n=norm(p);return add(p,mul(n,amp*(N.perlin(p[0]*fr+p[1]*fr*.7,p[2]*fr-p[1]*fr*.8,s))))})});
// one round of Catmull-Clark: the real subdivision surface rule
function catmull({v,f}){const fp=f.map(q=>mul(q.reduce((s,i)=>add(s,v[i]),[0,0,0]),1/q.length)),E={},vf=v.map(()=>[]),ve=v.map(()=>[]);
  f.forEach((q,i)=>q.forEach((a,k)=>{const b=q[(k+1)%q.length],key=a<b?a+'_'+b:b+'_'+a;(E[key]??=(ve[a].push(key),ve[b].push(key),{a,b,f:[]})).f.push(i);vf[a].push(i)}));
  const out=v.map((p,i)=>{const n=vf[i].length,F=mul(vf[i].reduce((s,k)=>add(s,fp[k]),[0,0,0]),1/n),R=mul(ve[i].reduce((s,k)=>add(s,mul(add(v[E[k].a],v[E[k].b]),.5)),[0,0,0]),1/ve[i].length);return mul(add(add(F,mul(R,2)),mul(p,n-3)),1/n)});
  const fo=out.length;out.push(...fp);for(const k in E){const e=E[k];e.i=out.length;out.push(mul([v[e.a],v[e.b],...e.f.map(i=>fp[i])].reduce(add),1/(2+e.f.length)))}
  const g=[];f.forEach((q,i)=>q.forEach((a,k)=>{const n=q.length,b=q[(k+1)%n],z=q[(k+n-1)%n],K=(a,b)=>E[a<b?a+'_'+b:b+'_'+a].i;g.push([a,K(a,b),fo+i,K(z,a)])}));return{v:out,f:g}}
const linearSub=({v,f})=>{v=[...v];const m={},mid=(a,b)=>{const k=a<b?a+'_'+b:b+'_'+a;return m[k]??(m[k]=v.push(mul(add(v[a],v[b]),.5))-1)};return{v,f:f.flatMap(q=>{if(q.length==3){const[a,b,c]=q,x=mid(a,b),y=mid(b,c),z=mid(c,a);return[[a,x,z],[b,y,x],[c,z,y],[x,y,z]]}const c=v.push(mul(q.reduce((s,i)=>add(s,v[i]),[0,0,0]),1/q.length))-1;return q.map((a,k)=>[a,mid(a,q[(k+1)%4]),c,mid(q[(k+3)%4],a)])})}};
