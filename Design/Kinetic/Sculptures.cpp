// Render the Kinetic demo offline and send the RGB frames to stdout.
// Rounded edges, a directional shadow map and short-range occlusion give the
// orthographic meshes a matte enamel finish. No textures, 3D libraries or footage needed.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
using namespace std;

constexpr int W=432,H=576, SS=2, S=960;
constexpr float PI=3.1415926536f;
inline float sat(float a){return clamp(a,0.f,1.f);}
inline float sq(float a){return a*a;}
inline float wave(float a){return sin(PI*sat(a));}
inline float step(float a){a=sat(a);return a*a*(3-2*a);}
struct V {
    float x=0,y=0,z=0;
    V operator*(float s)const{return {x*s,y*s,z*s};}
    V operator*(V p)const{return {x*p.x,y*p.y,z*p.z};}
    V operator+(V p)const{return {x+p.x,y+p.y,z+p.z};}
    V operator-(V p)const{return {x-p.x,y-p.y,z-p.z};}
    V rx(float a)const{return {x,cos(a)*y-sin(a)*z,sin(a)*y+cos(a)*z};}
    V ry(float a)const{return {x*cos(a)+z*sin(a),y,-x*sin(a)+z*cos(a)};}
    V rz(float a)const{return {x*cos(a)-y*sin(a),x*sin(a)+y*cos(a),z};}
    float dot(V p)const{return x*p.x+y*p.y+z*p.z;}
    V cross(V p)const{return {y*p.z-z*p.y,z*p.x-x*p.z,x*p.y-y*p.x};}
    V norm()const{return *this*(1.f/sqrtf(max(dot(*this),1e-12f)));}
};
constexpr V X{1,0,0}, Y{0,1,0}, Z{0,0,1}, White{1,1,1};
const V light=V{-0.59f,0.86f,0.82f}.norm(), U=Y.cross(light).norm(),L=light.cross(U), halfV=(light+Z).norm();
struct Vtx {V p,n;};
struct Material {V rgb;float shine=.18, gloss=44;};
struct Triangle {Vtx a,b,c;Material m;};
struct Pixel {float z=-10;V n; Material m;};
struct Col {unsigned char r,g,b;};
using Image=array<Col,W*H>;
array<Image,4>bank;
int w=SS*W,h=SS*H;
float px=w*.417f;
vector<Triangle> tris;
vector<Pixel> surface(w*h);
vector<float> depth(S*S);
V shadowCoord(V p){return {float(S)*(.5f+.395f*p.dot(U)),float(S)*(.5f+.395f*p.dot(L)),p.dot(light)};}
V screen(V p){return {w*.5f+px*p.x,h*.465f-px*p.y,p.z};}
template<bool shadow>void raster(const Triangle&t){
    V a=shadow?shadowCoord(t.a.p):screen(t.a.p),b=shadow?shadowCoord(t.b.p):screen(t.b.p),c=shadow?shadowCoord(t.c.p):screen(t.c.p);
    V d=b-a,e=c-a;
    float det=d.x*e.y-d.y*e.x;
    if(abs(det)<.0001f)return;
    int width=shadow?S:w,height=shadow?S:h;
    int x0=max(0,int(ceilf(min({a.x,b.x,c.x})))),x1=min(width-1,int(floorf(max({a.x,b.x,c.x}))));
    int y0=max(0,int(ceilf(min({a.y,b.y,c.y})))),y1=min(height-1,int(floorf(max({a.y,b.y,c.y}))));
    float inv=1/det;
    for(int y=y0;y<=y1;++y)for(int x=x0;x<=x1;++x){
        float s=((x-a.x)*e.y-(y-a.y)*e.x)*inv,u=((y-a.y)*d.x-(x-a.x)*d.y)*inv,v=1-s-u;
        if(min({s,u,v})<-.0001f)continue;
        float z=a.z+s*d.z+u*e.z;
        int i=x+y*width;
        if constexpr(shadow){depth[i]=max(z,depth[i]);}
        else if(z>surface[i].z){surface[i]={z,(t.a.n*v+t.b.n*s+t.c.n*u).norm(),t.m};}
    }
}
template<typename Fn>void grid(int nx,int ny,Material material,Fn sample){
    vector<Vtx> prev(nx+1),cur(nx+1);
    for(int j=0;j<=ny;++j){
        for(int i=0;i<=nx;++i){
            cur[i]=sample(i,j);
            if(i&&j){
                tris.push_back({prev[i-1],cur[i-1],prev[i],material});
                tris.push_back({cur[i-1],cur[i],prev[i],material});
            }
        }
        swap(prev,cur);
    }
}
// Soft-edged extrusion along z, with either flat disc or general perimeter.
template<typename Fn,typename T>void bevel(int segments,Fn shape,float thick,float fillet,Material mat,T transform,bool cap=true){
    grid(segments,11,mat,[&](int i,int j) {
        auto [xy,out]=shape(i);
        float a=clamp(j-5,0,5)*PI*.1f-clamp(4-j,0,4)*PI*.125f;
        V p=xy-out*(fillet*(1-cos(a)))+Z*((j<5?-1:1)*(thick*.5f-fillet)+fillet*sin(a));
        V n=out*cos(a)+Z*sin(a);
        if(j==11){
            if(cap)p=Z*(thick*.5f);
            n=Z;
        }
        return transform(p,n);
    });
}
template<typename T>void block(float sx,float sy,float sz,float corner,float bevelRadius,Material m,T apply){
    bevel(4*17,[&](int i){
        int k=i/17%4,l=i%17;
        float a=(k+l/16.f)*PI*.5f;
        V n{cos(a),sin(a),0};
        return pair{V{(k==0||k==3?1:-1)*(sx*.5f-corner),(k<2?1:-1)*(sy*.5f-corner),0}+n*corner,n};
    },sz,bevelRadius,m,apply);
}
template<typename T>void cylinder(float radius,float thick,float edge,Material m,T apply){
    bevel(112,[&](int i){
        V n=X.rz(2*PI*i/112);return pair{n*radius,n};
    },thick,edge,m,apply);
}
void swatch(float t){
    float spread=4.89f-4.41f*step(t/.36f)+4.41f*step((t-.36f)/.55f)+.19f*wave((t-.87f)/.13f);
    V center{0,-.075,0};
    auto mount=[&](V p,V n)->Vtx{return {p.rx(-.215f)+center,n.rx(-.215f)};};
    const int leaves=21;
    for(int j=0;j<leaves;++j){
        float r=j/float(leaves-1);
        float a=(r-.5f)*spread-.16f+0.35f*wave(t);
        V root{0,0,(r-.5f)*.52f};
        auto card=[&](V p,V n){return mount((p+Y*.42f).rz(a)+root,n.rz(a));};
        block(.275f,1.036f,.025f,.045f,.006f,{{255,69+22*r,28+14*r},.16,60},card);
        block(.245f,.074f,.003f,.009f,.001f,{{255,133+10*r,65},.2,50},[&](V p,V n){return card(p+V{0,.445,.0125},n);});
    }
    auto hub=[&](V p,V n){return mount(p+Z*.295f,n);};
    cylinder(.103f,.061f,.014f,{{33,34,34},.3,44},hub);
    cylinder(.068f,.016f,.006f,{{198,195,176},.5,26},[&](V p,V n){return hub(p+Z*.033f,n);});
    block(.080f,.014f,.004f,.005f,.001f,{{58,55,51}},[&](V p,V n){return hub(p.rz(-.47f)+Z*.042f,n);});
}
void spring(float t){
    float envelope=wave(t);
    float length=1.48f-0.72f*wave(t/.35f)+.32f*wave((t-.35f)/.27f)-.18f*wave((t-.62f)/.21f)+.095f*wave((t-.83f)/.17f);
    float turns=5.5f;
    float span=2*PI*turns;
    float r=.461f+envelope*.04f;
    float pitch=length/span;
    auto tilt=[&](V p){return p.ry(.58f+.23f*envelope).rz(.70f+.28f*wave(t*1.5f));};
    grid(520,28,{{255,181,19},.38f,34},[&](int i,int j){
        float a=span*(i/520.f-.5f), b=2*PI*j/28;
        V radial=Y.rx(a), tangent=(X*pitch+Z.rx(a)*r).norm();
        V n=radial*cos(b)+tangent.cross(radial)*sin(b);
        return Vtx{tilt(radial*r+X*(pitch*a)+n*.065f),tilt(n)};
    });
    for(int k:{-1,1}){
        float a=span*.5f*k;
        grid(24,12,{{255,181,19},.36f,34},[&](int i,int j){
            V n=Y.rz(PI*j/12).ry(2*PI*i/24);
            return Vtx{tilt(Y.rx(a)*r+X*(pitch*a)+n*.065f),tilt(n)};
        });
    }
}
void stack(float t){
    for(int i=0;i<7;++i){
        float k=i/6.f,delay=.29f*k;
        float phase=sat((t-delay)/.70f);
        float a=.55f+.24f*k+PI*.5f*(step(phase*1.20f)+.034f*wave((phase-.77f)/.23f));
        float z=(k-.5f)*(.99f+wave(phase)*.24f);
        auto turn=[&](V v){return v.rz(a).rx(-1.066f);};
        auto plate=[&](V p,V n){return Vtx{turn(p+Z*z),turn(n)};};
        block(1.218f,1.218f,.105f,.145f,.025f,{{40+69*k,121+67*k,235+20*k},.205f,38},plate);
    }
}
void gear(float t){
    float spin=2*PI*step(t*1.27f)+.14f*wave((t-.788f)/.212f);
    auto turn=[&](V v){return v.rz(spin).ry(-.36f-.55f*wave(t)).rx(.22f+.13f*wave(t));};
    auto pivot=[&](V p,V n){return Vtx{turn(p),turn(n)};};
    Material green{{178,228,92},.16,38};
    // Bevel the inner ring and space the lugs around it.
    grid(192,19,green,[&](int i,int j){
        float a=PI*2*i/192;
        float r=.71f,b=0,z=.17f,out=0;
        if(j<8){b=(j/7.f-.5f)*PI;r=.68f+.03f*cos(b);z=copysign(.14f,b)+.03f*sin(b);out=cos(b);}
        else if(j>=10){b=PI*.5f+PI*(j-10)/9.f;r=.414f+.033f*cos(b);z=copysign(.137f,sin(b))+.033f*sin(b);out=cos(b);}
        else {r=(j==8?.675f:.418f); b=PI*.5f;}
        V v=X.rz(a);
        return pivot(v*r+Z*z,v*out+Z*sin(b));
    });
    for(int i=0;i<16;++i){
        float a=PI*2*i/16+.08f;
        block(.188,.283,.295,.038,.021,green,[&](V p,V n){return pivot((p+Y*.774f).rz(a),n.rz(a));});
    }
    cylinder(.038f,.004f,.002f,{{42,59,27}},[&](V p,V n){return pivot(p+V{.18,.515,.172},n);});
}
inline unsigned hash2(int a,int b){
    unsigned x=unsigned(a)*0x9E3779B9U+unsigned(b)*0x85EBCA77U;
    x^=x>>16; x*=0x7feb352d; x^=x>>15;return x;
}
V shade(int x,int y){
    auto &s=surface[y*w+x];
    V p{(x-.5f*w)/px,(.465f*h-y)/px,s.z};
    auto seed=hash2(x,y);
    float grain=(seed%65536)/65535.f-.5f;
    if(p.z<-9) {
        float dark=expf(-sq(p.y+.93f)*48-sq(p.x)*6);
        return V{24,26,28}*(1-.36f*dark)+White*grain*3;
    }
    V n=s.n;
    if(n.z<0)n=n*(-1);
    V sc=shadowCoord(p+n*.006f);
    float lit=0;
    for(int j=-1;j<=1;++j)for(int i=-1;i<=1;++i){
        int sx=clamp(int(roundf(sc.x)+2*i),0,S-1),sy=clamp(int(roundf(sc.y)+2*j),0,S-1);
        lit+=depth[sy*S+sx]<sc.z+.008f?1.f/9:0;
    }
    float ao=0;
    for(int j=0;j<12;++j){
        float a=(seed&255)*.022f+j*2.4f,r=(.018f+.014f*j);
        float dx=r*cos(a),dy=r*sin(a);
        int xx=clamp(int(x+dx*px),0,w-1),yy=clamp(int(y-dy*px),0,h-1);
        float dz=surface[yy*w+xx].z-p.z;
        if(dz>-.04f && dz<.52f)ao+=sat(n.dot(V{dx,dy,dz}.norm())-.05f)*(1-sat(dz*1.9f));
    }
    ao=clamp(1-ao*.088f,.43f,1.f);
    float ndl=sat(n.dot(light)),spec=powf(sat(n.dot(halfV)),s.m.gloss);
    float rim=sq(1-sat(n.z));
    float refl=powf(sat(n.dot(V{.81f,.26f,.52f}.norm())),18);
    float energy=.545f+.10f*n.y+.048f*n.z+.43f*ndl*(.25f+.75f*lit);
    V base=s.m.rgb*energy*ao;
    V shine=White*((spec*(.42f+.58f*lit)+rim*.38f+refl*.40f)*s.m.shine*230*ao);
    return base+shine+White*(grain*6);
}
void render(int which,float t){
    tris.clear();
    if(which==0)swatch(t);
    if(which==1)spring(t);
    if(which==2)stack(t);
    if(which==3)gear(t);
    fill(surface.begin(),surface.end(),Pixel{});
    fill(depth.begin(),depth.end(),-10.f);
    for(auto &tri:tris)raster<true>(tri);
    for(auto &tri:tris)raster<false>(tri);
    for(int y=0;y<H;y++)for(int x=0;x<W;x++){
        V c;
        for(int j=0;j<SS;j++)for(int i=0;i<SS;i++)c=c+shade(x*SS+i,y*SS+j);
        auto byte=[](float a){return (unsigned char)clamp(a/(SS*SS)+.5f,0.f,255.f);};
        bank[which][y*W+x]={byte(c.x),byte(c.y),byte(c.z)};
    }
}
int main(int argc,char **argv){
    int n=argc==1 ? 168 : 1;
    int start[4]={9,37,68,97},dur[4]={49,51,60,57};
    for(int frame=0;frame<n;++frame){
        for(int i=0;i<4;++i)if(!frame||(frame>=start[i]&&frame<=start[i]+dur[i]))
            render(i,n==1?atof(argv[1]):sat((frame-start[i])/float(dur[i])));
        for(int y=0;y<H;++y)for(auto &buf:bank)fwrite(&buf[y*W],sizeof(Col),W,stdout);
    }
}
