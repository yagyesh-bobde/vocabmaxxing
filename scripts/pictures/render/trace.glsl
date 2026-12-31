#version 300 es
// The path tracer. One fragment shader: triangles (BVH) + one optional distance-field object + a sea plane.
// trace.html puts #define lines and the distance field of the current picture in place of the //HOOK lines.
precision highp float; precision highp int; precision highp sampler2D;
//HOOK defines
#ifndef CAUSTIC
#define CAUSTIC 0
#endif
layout(location=0) out vec4 o0;
#ifdef GBUF
layout(location=1) out vec4 o1; layout(location=2) out vec4 o2;
#endif
uniform sampler2D tTri, tBvh, tImg, tCau;
uniform int uTris, uFrame, uSpp, uBounces;
uniform vec2 uRes;
uniform vec3 uEye, uAt, uEyeVel;
uniform float uFov, uOrtho, uAperture, uFocus, uRoll, uFish; uniform int uBlades;
uniform vec3 uSunDir, uSunCol; uniform float uSunSize;
uniform vec3 uZen, uHor, uGnd; uniform float uEnvK; uniform int uEnv, uClouds;
uniform vec4 uBg;                       // rgb, a=1: the camera sees this flat colour instead of the sky
uniform vec4 uMat[128];                 // 4 per material
uniform int uLights; uniform vec4 uL[24]; // 3 per light: pos+radius, colour+cookie, spot dir+cos (cos<-1: bulb)
uniform float uSea, uWave, uSeaAbs;
uniform vec4 uFog, uFogP;               // colour+density; height falloff, base, sun amount, anisotropy
uniform vec4 uSB; uniform vec3 uVel;    // distance field bounds, movement during the shutter
uniform float uX[16];                   // free numbers for the current picture
uniform int uWire; uniform vec4 uWireC; // 1 overlay, 2 only lines; colour + width in pixels
uniform int uDiff, uSpec, uShadow, uFlat; uniform float uAmb, uHemi, uAO, uShine, uKs, uRim, uSmRes, uSmBias, uSmPcf;
uniform int uCenter;                    // 1: no jitter inside the pixel
const float PI=3.14159265;
uint seed;
float rnd(){ seed=seed*747796405u+2891336453u; uint w=((seed>>((seed>>28u)+4u))^seed)*277803737u; return float((w>>22u)^w)*2.3283064e-10; }
vec2 rnd2(){ return vec2(rnd(),rnd()); }
float gTime=0., gCone=0.; bool gCam=true; vec3 gEye;

// ---------- small noise tools
float h13(vec3 p){ p=fract(p*.1031); p+=dot(p,p.zyx+31.32); return fract((p.x+p.y)*p.z); }
float vn(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(mix(h13(i),h13(i+vec3(1,0,0)),f.x),mix(h13(i+vec3(0,1,0)),h13(i+vec3(1,1,0)),f.x),f.y),
             mix(mix(h13(i+vec3(0,0,1)),h13(i+vec3(1,0,1)),f.x),mix(h13(i+vec3(0,1,1)),h13(i+vec3(1)),f.x),f.y),f.z); }
float fbm(vec3 p){ float a=.5,s=0.; for(int i=0;i<5;i++){ s+=a*vn(p); p=p*2.03+17.; a*=.5; } return s; }
mat3 basis(vec3 n){ float s=n.z>=0.?1.:-1., a=-1./(s+n.z), b=n.x*n.y*a; return mat3(vec3(1.+s*n.x*n.x*a,s*b,-s*n.x),vec3(b,s+n.y*n.y*a,-n.y),n); }
vec3 cosDir(vec3 n){ vec2 u=rnd2(); float r=sqrt(u.x),a=2.*PI*u.y; return normalize(basis(n)*vec3(r*cos(a),r*sin(a),sqrt(max(0.,1.-u.x)))); }
vec3 ballDir(){ vec2 u=rnd2(); float z=1.-2.*u.x,r=sqrt(max(0.,1.-z*z)); return vec3(r*cos(6.2831853*u.y),r*sin(6.2831853*u.y),z); }
float smin(float a,float b,float k){ float h=max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float smax(float a,float b,float k){ return -smin(-a,-b,k); }
float box(vec3 p,vec3 b,float r){ vec3 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r; }
float capsule(vec3 p,vec3 a,vec3 b,float r){ vec3 pa=p-a,ba=b-a; return length(pa-ba*clamp(dot(pa,ba)/dot(ba,ba),0.,1.))-r; }

// ---------- geometry
struct Hit{ float t; vec3 p,n,g; vec2 uv; int mat; vec3 col; int tri; vec3 b; float obj; };
vec4 TX(int tri,int k){ int i=tri*8+k; return texelFetch(tTri,ivec2(i&4095,i>>12),0); }
bool cut(int id,vec2 uv);               // alpha test: true = nothing here
float edgePx(int tri,vec3 b,vec3 rd,float t){ // distance to the nearest drawn edge, in pixels
  vec3 a=TX(tri,0).xyz,e=TX(tri,1).xyz,c=TX(tri,2).xyz; float A=length(cross(e-a,c-a)); int hide=int(TX(tri,6).w);
  vec3 d=b*A/vec3(length(c-e),length(a-c),length(e-a));
  if((hide&1)!=0) d.x=1e9; if((hide&2)!=0) d.y=1e9; if((hide&4)!=0) d.z=1e9;
  float px=uOrtho>0.?uOrtho/uRes.y:t*2.*tan(uFov*.5)/uRes.y;
  return min(d.x,min(d.y,d.z))/px*(1440./uRes.x); }
bool bvh(vec3 ro,vec3 rd,inout float tm,out int tri,out vec3 bar,bool any){
  tri=-1; if(uTris==0) return false;
  vec3 inv=1./rd; int st[40]; int sp=0,n=0;
  for(int it=0;it<3000;it++){
    vec4 A=texelFetch(tBvh,ivec2((n*2)&4095,(n*2)>>12),0),B=texelFetch(tBvh,ivec2((n*2+1)&4095,(n*2+1)>>12),0);
    vec3 t0=(A.xyz-ro)*inv,t1=(B.xyz-ro)*inv,a=min(t0,t1),b=max(t0,t1);
    float ne=max(max(a.x,a.y),max(a.z,0.)),fa=min(min(b.x,b.y),min(b.z,tm));
    bool pop=true;
    if(ne<=fa){
      int first=int(A.w),cnt=int(B.w);
      if(cnt>0){ for(int k=first;k<first+cnt;k++){
          vec4 q=TX(k,0); vec3 v0=q.xyz,e1=TX(k,1).xyz-v0,e2=TX(k,2).xyz-v0,h=cross(rd,e2); float d=dot(e1,h);
          if(abs(d)<1e-12) continue; float f=1./d; vec3 s=ro-v0; float u=f*dot(s,h); if(u<0.||u>1.) continue;
          vec3 c=cross(s,e1); float v=f*dot(rd,c); if(v<0.||u+v>1.) continue; float t=f*dot(e2,c);
          if(t<=1e-5||t>=tm) continue; int m=int(q.w);
          int ty=int(uMat[m*4].w);
          if(any&&ty>=3&&ty<=5) continue;             // water, guide lines and ghosts throw no shadow
          vec3 bb=vec3(1.-u-v,u,v);
          #ifdef CULL
          if(!any&&(CULL>0?d>0.:d<0.)&&TX(k,6).z>.5) continue;
          #endif
          int al=int(uMat[m*4+3].z);
          if(al>0){ vec2 uv=vec2(TX(k,1).w,TX(k,2).w)*bb.x+vec2(TX(k,3).w,TX(k,4).w)*u+TX(k,6).xy*v; if(cut(al,uv)) continue; }
          if(uWire==2&&TX(k,6).z>.5){ float tt=any?length(ro+rd*t-uEye):t; if(edgePx(k,bb,rd,tt)>uWireC.a) continue; }
          tm=t; tri=k; bar=bb; if(any) return true; } }
      else { // near child first
        int l=first,r=first+1; int ax=-cnt-1; if(rd[ax]<0.){ int x=l; l=r; r=x; }
        st[sp++]=r; n=l; pop=false; } }
    if(pop){ if(sp==0) break; n=st[--sp]; } }
  return tri>=0; }
//HOOK sdf
#ifdef SDF
float field(vec3 p){ return sdf(p-uVel*gTime); }
vec3 fieldN(vec3 p){ vec2 e=vec2(.0006,-.0006); return normalize(e.xyy*field(p+e.xyy)+e.yyx*field(p+e.yyx)+e.yxy*field(p+e.yxy)+e.xxx*field(p+e.xxx)); }
bool march(vec3 ro,vec3 rd,inout float tm){
  vec3 o=ro-uSB.xyz; float R=uSB.w+length(uVel),b=dot(o,rd),c=dot(o,o)-R*R,d=b*b-c; if(d<0.) return false; d=sqrt(d);
  float t=max(-b-d,0.),e=min(-b+d,tm); float s=field(ro+rd*t)<0.?-1.:1.;
  for(int i=0;i<220&&t<e;i++){ float f=field(ro+rd*t)*s; if(f<.0004){ if(t<tm){tm=t;return true;} return false; } t+=f*STEP; }
  return false; }
#endif
float seaH(vec2 p){ return (vn(vec3(p*1.3,1.))+.5*vn(vec3(p.yx*2.9,5.))+.25*vn(vec3(p*6.1,9.)))*uWave; }
bool trace(vec3 ro,vec3 rd,out Hit h){
  float tm=1e4; int tri; vec3 b; h.tri=-1; h.obj=0.; h.col=vec3(1); h.uv=vec2(0);
  bool ok=bvh(ro,rd,tm,tri,b,false);
  if(ok){ vec4 a0=TX(tri,0),a1=TX(tri,1),a2=TX(tri,2),n0=TX(tri,3),n1=TX(tri,4),n2=TX(tri,5),x=TX(tri,6);
    h.g=normalize(cross(a1.xyz-a0.xyz,a2.xyz-a0.xyz)); h.n=normalize(n0.xyz*b.x+n1.xyz*b.y+n2.xyz*b.z);
    if(uFlat==1&&x.z>.5) h.n=h.g;
    h.uv=vec2(a1.w,a2.w)*b.x+vec2(n0.w,n1.w)*b.y+x.xy*b.z; h.mat=int(a0.w); h.col=TX(tri,7).xyz; h.tri=tri; h.b=b; h.obj=x.z; }
  #ifdef SDF
  if(march(ro,rd,tm)){ ok=true; vec3 p=ro+rd*tm; h.n=h.g=fieldN(p); h.mat=sdfMat(p-uVel*gTime); h.tri=-2; h.col=vec3(1); h.obj=2.; h.uv=vec2(0); }
  #endif
  if(uSea>0.&&abs(rd.y)>1e-6){ float t=-ro.y/rd.y; if(t>1e-4&&t<tm){ ok=true; tm=t; vec3 p=ro+rd*t; float e=.02;
      float k=1./(1.+t*t*.004); h.g=vec3(0,1,0); h.n=normalize(vec3(-(seaH(p.xz+vec2(e,0))-seaH(p.xz-vec2(e,0)))/(2.*e)*k,1.,-(seaH(p.xz+vec2(0,e))-seaH(p.xz-vec2(0,e)))/(2.*e)*k));
      h.mat=31; h.tri=-3; h.col=vec3(1); h.obj=0.; } }
  if(uSea>0.&&rd.y<0.){ float t=(-1.28-ro.y)/rd.y; if(t>1e-4&&t<tm){ ok=true; tm=t; h.g=h.n=vec3(0,1,0); h.mat=30; h.tri=-4; h.col=vec3(1); h.obj=0.; } } // sea floor
  h.t=tm; h.p=ro+rd*tm; return ok; }
bool blocked(vec3 ro,vec3 rd,float d){ int t; vec3 b; float tm=d; if(bvh(ro,rd,tm,t,b,true)) return true;
  #ifdef SDF
  tm=d; if(march(ro,rd,tm)) return true;
  #endif
  return false; }

// ---------- sky
bool gSoft=false; // true: light arriving at a matte surface, so softboxes can be a smooth glow (no grain)
vec3 env(vec3 d){
  vec3 c;
  if(uEnv==1){ // photo studio: dark room with softboxes
    c=mix(uGnd,uZen,smoothstep(-.4,.9,d.y)); if(gSoft) return (c+uHor*(.9*pow(max(dot(d,normalize(vec3(-.75,.6,.3))),0.),3.)+.5*max(d.y,0.)))*uEnvK;
    vec3 q=d/max(abs(d.x),1e-4); if(d.x<0.) c+=uHor*9.*smoothstep(.75,.7,abs(q.y-.75))*smoothstep(.8,.75,abs(q.z-.35));
    if(d.x>0.) c+=uHor*3.*smoothstep(1.1,1.05,abs(q.y-.6))*smoothstep(.22,.18,abs(q.z+.1));
    q=d/max(abs(d.y),1e-4); if(d.y>0.) c+=uHor*4.*smoothstep(.55,.5,abs(q.x))*smoothstep(.35,.3,abs(q.z));
    return c*uEnvK; }
  c=d.y>0.?mix(uHor,uZen,pow(clamp(d.y,0.,1.),.55)):mix(uHor,uGnd,min(1.,-d.y*3.));
  if(uClouds>0&&d.y>.0){ vec2 q=d.xz/(d.y+.22); float f=fbm(vec3(q*1.5,4.)),g=fbm(vec3(q*1.5+uSunDir.xz*.12,4.)); float m=smoothstep(.5,.68,f)*smoothstep(.0,.12,d.y);
    c=mix(c,mix(vec3(1.35,1.3,1.25),vec3(.72,.78,.9),smoothstep(.45,.75,g)),m*.93); }
  return c*uEnvK; }
vec3 sunDisc(vec3 d){ float s=max(uSunSize,.02); return dot(d,uSunDir)>cos(s)?uSunCol/(PI*s*s)*.8:vec3(0); }
vec3 background(vec3 d){ if(uBg.a>.5) return uBg.rgb; return env(d); }

// ---------- materials
struct Mat{ vec3 alb; int type; float rough,metal,f0,coat; vec3 emi; float ior,absb,misc; };
vec4 img(vec2 uv,float lod){ return textureLod(tImg,uv,lod); }
//HOOK surface
#ifndef SURFACE
bool cut(int id,vec2 uv){ return false; }
void surface(int id,inout Hit h,inout Mat m,vec3 rd){}
#endif
Mat material(inout Hit h,vec3 rd){
  vec4 a=uMat[h.mat*4],b=uMat[h.mat*4+1],c=uMat[h.mat*4+2],d=uMat[h.mat*4+3]; Mat m;
  m.alb=a.rgb*h.col; m.type=int(a.w); m.rough=b.x; m.metal=b.y; m.f0=b.z; m.coat=b.w; m.emi=c.rgb*h.col; m.ior=d.x; m.absb=d.y; m.misc=d.w;
  if(h.mat==31) m.type=3;
  if(dot(h.g,rd)>0.&&m.type!=1&&m.type!=3){ h.g=-h.g; h.n=-h.n; }
  if(int(c.w)>0) surface(int(c.w),h,m,rd);
  if(uWire==1&&h.tri>=0&&h.obj>.5&&gCam){ float e=edgePx(h.tri,h.b,rd,h.t); float k=smoothstep(uWireC.a+.7,uWireC.a-.7,e); m.alb=mix(m.alb,vec3(0),k); m.emi=mix(m.emi,uWireC.rgb,k); m.metal*=1.-k; m.f0*=1.-k; if(k>.5)m.type=0; }
  return m; }
float D(float nh,float a){ float a2=a*a,d=nh*nh*(a2-1.)+1.; return a2/(PI*d*d); }
float G1(float n,float a){ return 2.*n/(n+sqrt(a*a+(1.-a*a)*n*n)); }
vec3 fres(float c,vec3 f){ return f+(1.-f)*pow(clamp(1.-c,0.,1.),5.); }
float fresD(float ci,float eta){ float s=(1.-ci*ci)/(eta*eta); if(s>=1.) return 1.; float ct=sqrt(1.-s),a=(ci-eta*ct)/(ci+eta*ct),b=(eta*ci-ct)/(eta*ci+ct); return .5*(a*a+b*b); }
vec3 bsdf(Mat m,vec3 n,vec3 v,vec3 l){ // times cos
  float nl=dot(n,l),nv=max(dot(n,v),.02); if(nl<=0.) return vec3(0); vec3 h=normalize(v+l); float a=max(m.rough*m.rough,.004),nh=max(dot(n,h),0.),vh=max(dot(v,h),0.);
  vec3 F0=mix(vec3(m.f0),m.alb,m.metal),F=fres(vh,F0); vec3 s=F*D(nh,a)*G1(nl,a)*G1(nv,a)/(4.*nv);
  #ifdef ANISO
  if(m.metal>.5){ vec3 t=normalize(cross(ANISO,n)+1e-5),bt=cross(n,t); float ay=min(a*3.2,1.),ax=a*.12+.004; float x=dot(h,t)/ax,y=dot(h,bt)/ay,q=x*x+y*y+nh*nh; s=F/(PI*ax*ay*q*q)*G1(nl,a)*G1(nv,a)/(4.*nv); }
  #endif
  vec3 d=m.alb*(1.-m.metal)*(1.-fres(nv,vec3(m.f0)))/PI*nl;
  vec3 r=d+s; if(m.coat>0.){ float fc=fres(vh,vec3(.05)).x*m.coat; r=r*(1.-fc)+fc*D(nh,.006)*G1(nl,.01)*G1(nv,.01)/(4.*nv); }
  return r; }

// ---------- lights
vec3 cookie(int id,vec3 d,vec3 ax){ if(id==0) return vec3(1); mat3 b=basis(ax); vec2 q=vec2(dot(d,b[0]),dot(d,b[1]))/dot(d,ax);
  if(id==1){ q*=4.2; vec2 a=abs(q); float w=smoothstep(.06,.09,min(a.x,a.y))*smoothstep(1.02,.98,max(a.x,a.y)); return vec3(w); }   // window
  float f=vn(vec3(q*24.,3.)); return vec3(smoothstep(.42,.55,f)); }
vec3 sunVis(vec3 p,vec3 n);
vec3 direct(Mat m,vec3 p,vec3 n,vec3 g,vec3 v,bool diffuseOnly){
  vec3 L=vec3(0),o=p+g*.0015*max(1.,length(p-gEye)*.15);
  if(uSunCol.r+uSunCol.g+uSunCol.b>0.){ vec2 u=rnd2(); float r=sqrt(u.x)*uSunSize; vec3 l=normalize(basis(uSunDir)*vec3(r*cos(6.2832*u.y),r*sin(6.2832*u.y),1.));
    vec3 f=diffuseOnly?m.alb/PI*max(dot(n,l),0.):bsdf(m,n,v,l); if(max(f.x,max(f.y,f.z))>0.&&dot(g,l)>0.) { vec3 vis=uShadow==2?sunVis(p,g):vec3(uShadow==0||!blocked(o,l,1e4)?1.:0.); L+=f*uSunCol*vis; } }
  if(uLights>0){ int i=min(int(rnd()*float(uLights)),uLights-1); vec4 a=uL[i*3],b=uL[i*3+1],c=uL[i*3+2]; vec3 q=a.xyz+ballDir()*a.w,w=q-p; float d=length(w); w/=d;
    float s=c.w<-1.?1.:smoothstep(c.w,mix(c.w,1.,.25),dot(-w,c.xyz)); vec3 k=b.rgb*s; if(b.w>0.) k*=cookie(int(b.w),-w,c.xyz);
    vec3 f=diffuseOnly?m.alb/PI*max(dot(n,w),0.):bsdf(m,n,v,w);
    if(max(k.x,max(k.y,k.z))>0.&&max(f.x,max(f.y,f.z))>0.&&dot(g,w)>0.&&!blocked(o,w,d-.002)) L+=f*k*float(uLights)/(uX[15]>0.?1.:d*d); }
  return L; }
// real shadow map lookup: snap to the map's texel, see what the light sees there, compare depth
vec3 sunVis(vec3 p,vec3 g){ mat3 b=basis(uSunDir); float s=0.; int n=int(uSmPcf); float cell=uSmRes; float ca=max(dot(g,uSunDir),.08),bias=uSmBias<=0.?0.:uSmBias+cell*(1.+float(n))*min(sqrt(1.-ca*ca)/ca,6.);
  if(uX[14]>0.) cell=uSmRes*(length(p-gEye)<uX[14]?1.:length(p-gEye)<uX[14]*1.6?3.:7.);
  vec2 q=vec2(dot(p,b[0]),dot(p,b[1])); float z=dot(p,b[2]);
  for(int i=-n;i<=n;i++) for(int j=-n;j<=n;j++){ vec2 c=(floor(q/cell+vec2(i,j))+.5)*cell; vec3 o=b[0]*c.x+b[1]*c.y+b[2]*40.; float tm=80.; int t; vec3 bb;
    float hit=80.; if(bvh(o,-b[2],tm,t,bb,true)){ tm=80.; bvh(o,-b[2],tm,t,bb,false); hit=tm; }
    #ifdef SDF
    march(o,-b[2],hit);
    #endif
    s+=(40.-hit>z+bias)?0.:1.; }
  return vec3(s/float((2*n+1)*(2*n+1))); }

// ---------- light in fog or dust, one scatter
float hf0(vec3 ro,vec3 rd,float x){ float k=uFogP.x,b=uFogP.y; if(k<=0.) return uFog.a*max(x-b,0.); float s=uFog.a*exp(-(ro.y-b)*k); return abs(rd.y*k)>1e-4?s*(1.-exp(clamp(-rd.y*k*x,-60.,60.)))/(rd.y*k):s*x; }
vec3 fogSeg(vec3 ro,vec3 rd,float t,inout vec3 T){
  if(uFogP.z<=0.){ float D=hf0(ro,rd,min(t,400.)); vec3 r=T*uFog.rgb*(1.-exp(-min(D,50.))); T*=exp(-min(D,50.)); return r; } // even glow: exact answer
  float far=min(t,60.); float dens=uFog.a,hf=uFogP.x,b=uFogP.y;
  if(hf<=0.&&b>0.){ if(rd.z<0.){ float e=max(0.,(b-ro.z)/rd.z); if(e>=far) return vec3(0); ro+=rd*e; far-=e; } else { if(ro.z>=b) return vec3(0); far=min(far,(b-ro.z)/max(rd.z,1e-5)); } } // dust only behind z=b
  #define TAU(x) (hf>0.?dens*exp(-(ro.y-b)*hf)*(abs(rd.y*hf)>1e-4?(1.-exp(-rd.y*hf*(x)))/(rd.y*hf):(x)):dens*(x))
  float u=rnd()*far; vec3 p=ro+rd*u; float s=hf>0.?dens*exp(-(p.y-b)*hf):dens; vec3 L=vec3(0);
  float tr=exp(-min(TAU(u),50.)); vec3 in_=uFog.rgb;
  if(uFogP.z>0.){ float g=uFogP.w,c=dot(rd,uSunDir),ph=(1.-g*g)/(4.*PI*pow(1.+g*g-2.*g*c,1.5)); if(!blocked(p,uSunDir,1e4)) in_+=uSunCol*ph*uFogP.z; }
  if(uLights>0&&uFogP.z>0.) for(int i=0;i<uLights;i++){ vec4 a=uL[i*3],bb=uL[i*3+1],c=uL[i*3+2]; vec3 w=a.xyz-p; float d=length(w); w/=d; float k=c.w<-1.?1.:smoothstep(c.w,mix(c.w,1.,.25),dot(-w,c.xyz)); vec3 ck=bb.w>0.?cookie(int(bb.w),-w,c.xyz):vec3(1); if(k>0.&&!blocked(p,w,d-.02)) in_+=bb.rgb*ck*k/(d*d)*uFogP.z*.08; }
  L=T*in_*s*tr*far; T*=exp(-min(TAU(far),50.)); return L; }

vec3 radiance(vec3 ro,vec3 rd){
  vec3 L=vec3(0),T=vec3(1); bool spec=true,soft=false; vec3 ab=vec3(0); gCam=true; int glass=0;
  for(int b=0;b<uBounces;b++){
    Hit h; bool ok=trace(ro,rd,h);
    if(b==0&&uFog.a>0.) L+=fogSeg(ro,rd,ok?h.t:1e4,T);
    if(!ok){ gSoft=!gCam&&!spec&&soft; vec3 e=gCam?background(rd):env(rd); if(spec) e+=sunDisc(rd); L+=T*(b>0?min(e,vec3(gCam?60.:6.)):e); break; }
    T*=exp(-ab*h.t);
    Mat m=material(h,rd); vec3 v=-rd;
    if(b==0||spec||m.misc<.5) L+=T*m.emi;
    if(m.type==4) break;                                    // unlit
    if(m.type==5){ ro=h.p+rd*.001; T*=m.alb; b=b; continue; } // ghost, see-through
    if(m.type==6){ L+=T*m.alb*.35*0.; if(rnd()>m.absb){ ro=h.p+rd*.001; continue; } m.type=0; } // alpha blending
    if(m.type==1||m.type==3){
      bool in_=dot(h.g,rd)<0.; vec3 n=dot(h.n,rd)<0.?h.n:-h.n; float ior=m.type==3?1.33:m.ior;
      if(m.rough>.0) { n=normalize(n+ballDir()*m.rough*m.rough); if(dot(n,rd)>0.) n=reflect(n,rd); }
      if(m.type==3&&in_&&b==0){ vec3 l=uSunDir,hh=normalize(l+v); if(uSunCol.r>0.){ float a=.012,s=D(max(dot(n,hh),0.),a)/(4.*max(dot(n,v),.1))*fresD(max(dot(v,hh),0.),1.33); if(s>.001&&!blocked(h.p+h.g*.002,l,1e4)) L+=T*uSunCol*min(s,40.); } }
      #ifdef DISPERSE
      if(glass==0&&m.type==1){ float w=rnd(); ior+=(w-.5)*DISPERSE; T*=3.*max(vec3(0),vec3(1.-abs(w*2.-.0)*1.5,1.-abs(w*2.-1.)*1.5,1.-abs(w*2.-2.)*1.5))*vec3(1.0,.5,1.0)*1.5; } glass++;
      #endif
      float eta=in_?ior:1./ior,c=-dot(n,rd),F=fresD(c,eta);
      if(m.type==3&&uX[13]>0.) F=0.;                        // picture asks for water without reflections
      if(rnd()<F){ rd=reflect(rd,n); if(dot(rd,h.g)*(in_?1.:-1.)<0.) rd=reflect(rd,in_?h.g:-h.g); ro=h.p+(in_?h.g:-h.g)*.001; }
      else { vec3 r=refract(rd,n,1./eta); if(dot(r,r)<.1) r=reflect(rd,n); rd=normalize(r); ro=h.p+(in_?-h.g:h.g)*.001;
        ab=in_?(m.type==3?(1.-vec3(.12,.72,.82))*uSeaAbs:(1.-m.alb)*m.absb):vec3(0); }
      gCam=gCam&&m.type==1&&uX[12]>0.; spec=true; continue; }
    if(m.type==2){ // light wanders inside, then leaves somewhere else
      float F=fresD(max(dot(h.n,v),0.),1.4); if(rnd()<F){ L+=T*0.; rd=reflect(rd,h.n); ro=h.p+h.g*.002; spec=false; gCam=false; Mat c=m; continue; }
      { Mat c=m; c.alb=vec3(0); L+=T*direct(c,h.p,h.n,h.g,v,false); }
      vec3 p=h.p-h.g*.003,d=cosDir(-h.g); float st=m.absb; bool out_=false;
      for(int k=0;k<90;k++){ float s=-log(max(rnd(),1e-6))/st; float tm=s; Hit q;
        #ifdef SDF
        bool e=march(p,d,tm);
        #else
        int tr; vec3 bb; bool e=bvh(p,d,tm,tr,bb,false);
        #endif
        if(e){ p+=d*tm;
          #ifdef SDF
          h.n=h.g=fieldN(p);
          #else
          h.g=normalize(cross(TX(tr,1).xyz-TX(tr,0).xyz,TX(tr,2).xyz-TX(tr,0).xyz)); h.n=h.g;
          #endif
          out_=true; break; }
        p+=d*s; T*=m.alb; d=ballDir(); }
      if(!out_) break; m.alb=vec3(1); h.p=p; L+=T*direct(m,p,h.n,h.g,v,true); rd=cosDir(h.n); ro=p+h.g*.002; spec=false; soft=true; gCam=false; continue; }
    vec3 dl=direct(m,h.p,h.n,h.g,v,false);
    #if CAUSTIC
    dl+=m.alb/PI*uSunCol*texture(tCau,h.p.xz/uX[11]+.5).r*step(.5,h.g.y);
    #endif
    L+=T*(b>0?min(dl,vec3(10)):dl);
    // next direction
    vec3 F0=mix(vec3(m.f0),m.alb,m.metal); float nv=max(dot(h.n,v),.02);
    if(m.coat>0.&&rnd()<fres(nv,vec3(.05)).x*m.coat){ rd=reflect(rd,h.n); ro=h.p+h.g*.002; spec=true; gCam=false; continue; }
    vec3 Fr=fres(nv,F0); float ps=m.metal>.99?1.:clamp(max(Fr.x,max(Fr.y,Fr.z)),.0,.95); if(m.f0<=0.&&m.metal<=0.) ps=0.;
    if(rnd()<ps){ float a=max(m.rough*m.rough,.0005); vec2 u=rnd2(); mat3 B=basis(h.n); vec3 V=v*B; vec3 hh;
      #ifdef ANISO
      vec3 t=normalize(cross(ANISO,h.n)+1e-5); B=mat3(t,cross(h.n,t),h.n); V=v*B; vec2 al=m.metal>.5?vec2(a*.12+.004,min(a*3.2,1.)):vec2(a);
      #else
      vec2 al=vec2(a);
      #endif
      vec3 vh=normalize(vec3(al*V.xy,V.z)); float l2=dot(vh.xy,vh.xy); vec3 t1=l2>0.?vec3(-vh.y,vh.x,0)/sqrt(l2):vec3(1,0,0),t2=cross(vh,t1);
      float r=sqrt(u.x),ph=6.2831853*u.y,x=r*cos(ph),y=r*sin(ph),s=.5*(1.+vh.z); y=mix(sqrt(max(0.,1.-x*x)),y,s);
      vec3 nh=x*t1+y*t2+sqrt(max(0.,1.-x*x-y*y))*vh; hh=normalize(vec3(al*nh.xy,max(0.,nh.z))); vec3 H=B*hh;
      rd=reflect(rd,H); if(dot(rd,h.g)<=0.) break; T*=fres(max(dot(v,H),0.),F0)*G1(max(dot(h.n,rd),.01),a)/ps; spec=m.rough<.12; soft=m.rough>.45; }
    else { T*=m.alb*(1.-m.metal)*(1.-fres(nv,vec3(m.f0)))/(1.-ps); rd=cosDir(h.n); if(dot(rd,h.g)<=0.) break; spec=false; soft=true; 
      if(uX[10]>0.) break; }                                // picture asks for direct light only
    ro=h.p+h.g*.0015*max(1.,h.t*.15); gCam=false; glass=0;
    float q=max(T.x,max(T.y,T.z)); if(b>3){ if(rnd()>q) break; T/=q; }
  }
  return L; }

// ---------- the classic formulas games used before path tracing: ambient + diffuse + specular
vec3 lit(vec3 alb,vec3 n,vec3 p,vec3 v,float vis,bool ground){ int uD=ground&&uX[7]>0.?1:uDiff,uS=ground?0:uSpec;
  vec3 l=uSunDir; float nl=dot(n,l),d=max(nl,0.); vec3 key=uSunCol/PI;
  vec3 amb=mix(vec3(1),mix(uGnd*1.6,uZen*1.5,n.y*.5+.5),uHemi)*uAmb;
  if(uD==0) return alb;
  if(uD==2) d=pow(nl*.5+.5,2.);
  if(uD==3) d=max(0.,(nl+.5)/1.5);
  if(uD==4){ d*=vis; vis=1.; d=d>.55?1.:d>.12?.55:.18; }
  if(uD==5){ float s=.8,nv=max(dot(n,v),0.),A=1.-.5*s/(s+.33),B=.45*s/(s+.09); vec3 a=normalize(l-n*nl),b=normalize(v-n*nv); float ti=acos(clamp(nl,-1.,1.)),tr=acos(nv); d*=A+B*max(0.,dot(a,b))*sin(max(ti,tr))*tan(min(ti,tr)); }
  if(uD==6){ float k=nl*.5+.5; vec3 cool=vec3(.05,.12,.5)+.25*alb,warm=vec3(.62,.42,.05)+.5*alb; vec3 r=reflect(-l,n); return mix(cool,warm,k)+pow(max(dot(r,v),0.),40.)*.8; }
  if(uD==8){ return amb*alb+key*vis*alb*(1.-smoothstep(.0,.95,1.-pow(d,.35))); }
  if(uD==9) d=0.;
  vec3 c=alb*(amb+key*d*vis);
  if(uS==1&&nl>0.) c+=key*vis*uKs*pow(max(dot(reflect(-l,n),v),0.),uShine);
  if(uS==2&&nl>0.) c+=key*vis*uKs*pow(max(dot(n,normalize(l+v)),0.),uShine);
  if(uS==3) c+=key*uKs*step(.5,pow(max(dot(n,normalize(l+v)),0.),uShine)*vis);
  c+=uRim*pow(1.-max(dot(n,v),0.),3.)*vec3(1.,.95,.85)*smoothstep(-.4,.5,n.y);
  return c; }
vec3 classic(vec3 ro,vec3 rd){
  Hit h; gCam=true; vec3 T=vec3(1),ab=vec3(0);
  for(int i=0;i<4;i++){ if(!trace(ro,rd,h)) return T*(i==0?background(rd):env(rd)); Mat m=material(h,rd); if(m.type!=3) {
    if(m.type==4||(m.type==0&&uDiff==0)) return T*exp(-ab*h.t)*(m.alb*step(.5,float(m.type==0?1:0))+m.emi);
    vec3 v=-rd; float vis=uShadow==0?1.:uShadow==2?sunVis(h.p,h.g).x:blocked(h.p+h.g*.004,uSunDir,1e4)?0.:1.;
    if(dot(h.g,uSunDir)<=0.) vis=0.; if(h.mat!=0&&(uDiff==2||uDiff==3||uDiff==6)) vis=1.; if(i>0&&uX[13]>0.) vis=1.;   // no shadows on the sea bed when the water is drawn flat
    vec3 c;
    #ifdef GOURAUD
    if(h.tri>=0&&h.obj>.5){ c=vec3(0); for(int k=0;k<3;k++){ vec3 p=TX(h.tri,k).xyz,n=normalize(TX(h.tri,3+k).xyz); c+=h.b[k]*lit(m.alb,n,p,normalize(gEye-p),1.,h.mat==0); } return c+m.emi; }
    #endif
    c=lit(m.alb,h.n,h.p,v,vis,h.mat==0||h.mat==30);
    if(uAO>0.){ c*=blocked(h.p+h.g*.004,cosDir(h.n),uAO)?.0:1.; }
    return T*exp(-ab*h.t)*(c+m.emi); }
    float F=fresD(max(dot(h.n,-rd),0.),1.33); if(uX[13]>0.) F=0.; vec3 l=uSunDir;
    if(rnd()<F){ rd=reflect(rd,h.n); rd.y=abs(rd.y); ro=h.p+h.g*.002; } else { rd=refract(rd,h.n,1./1.33); ro=h.p-h.g*.002; ab=(1.-vec3(.12,.72,.82))*uSeaAbs; } }
  return vec3(0); }

void camera(vec2 px,out vec3 ro,out vec3 rd){
  vec3 eye=uEye+uEyeVel*(gTime-.5); vec3 f=normalize(uAt-uEye),r=normalize(cross(f,abs(f.y)>.999?vec3(0,0,-1):vec3(0,1,0))),u=cross(r,f);
  float c=cos(uRoll),s=sin(uRoll); vec3 r2=r*c+u*s; u=u*c-r*s; r=r2;
  vec2 q=(px*2.-uRes)/uRes.y; gEye=uEye;
  if(uOrtho>0.){ ro=eye+(r*q.x+u*q.y)*uOrtho*.5-f*20.; rd=f; return; }
  if(uFish>0.){ float a=length(q)*uFish*.5; rd=normalize(f*cos(a)+(r*q.x+u*q.y)/max(length(q),1e-5)*sin(a)); ro=eye; return; }
  float k=tan(uFov*.5); rd=normalize(f+(r*q.x+u*q.y)*k); ro=eye;
  if(uAperture>0.){ vec3 fp=ro+rd*uFocus/dot(rd,f); vec2 a=rnd2(); float R=sqrt(a.x),t=6.2831853*a.y;
    if(uBlades>0){ float w=6.2831853/float(uBlades); R*=cos(w*.5)/cos(mod(t,w)-w*.5); }
    ro+=(r*cos(t)+u*sin(t))*R*uAperture; rd=normalize(fp-ro); } }
void main(){
  ivec2 ip=ivec2(gl_FragCoord.xy); vec2 px=vec2(ip);
  #ifdef GBUF
  vec3 ro,rd; seed=1u; camera(px+.5,ro,rd); Hit h; gCam=true; bool ok=trace(ro,rd,h); if(!ok){ o0=vec4(0,0,0,1e4); o1=vec4(0); o2=vec4(ro+rd*1e4,-1); return; }
  Mat m=material(h,rd); vec3 F=normalize(uAt-uEye); o0=vec4(h.n,dot(h.p-uEye,F)); o1=vec4(m.type==1||m.type==3?vec3(.1,.35,.5):m.alb,1); o2=vec4(h.p,h.tri==-3?31:h.mat); return;
  #else
  vec3 sum=vec3(0);
  for(int s=0;s<uSpp;s++){
    seed=uint(ip.x)*1973u+uint(ip.y)*9277u+uint(uFrame*uSpp+s)*26699u+1u; rnd(); seed^=uint(ip.y)*7919u<<8; rnd();
    vec2 j=rnd2(); gTime=rnd(); vec3 ro,rd; camera(px+(uCenter==1?vec2(.5):vec2(.5)+(j-.5)*1.3),ro,rd);
    #ifdef CLASSIC
    vec3 c=classic(ro,rd);
    #else
    vec3 c=radiance(ro,rd);
    #endif
    if(any(isnan(c))||any(isinf(c))) c=vec3(0); sum+=min(c,vec3(80)); }
  o0=vec4(sum,float(uSpp));
  #endif
}
