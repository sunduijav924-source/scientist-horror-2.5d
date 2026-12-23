// Offline 14-second seamless menu study. Input files are the three straight-alpha
// RGBA layers exported by render.sh. Camera, buildings and menu remain locked.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <vector>
using namespace std;
constexpr int W=1860,H=846,FPS=30,N=14*FPS;
constexpr float tau=6.28318530718f;
struct Pixel{uint8_t r,g,b,a;};
using Image=vector<Pixel>;
Image readLayer(const char* name,int w,int h){
 Image a(w*h); FILE* f=fopen(name,"rb");
 if(!f || fread(a.data(),4,a.size(),f)!=a.size()) exit(2);
 fclose(f);return a;
}
float sat(float a){return clamp(a,0.f,1.f);}
float ramp(float a,float b,float x){float t=sat((x-a)/(b-a));return t*t*(3-2*t);}
float sq(float v){return v*v;}
float oval(float x,float y){return expf(-sq(x)-sq(y));}
float gridHash(int x,int y){
 uint32_t n=x*374761393u+y*668265263u+153;
 n=(n^(n>>13))*1274126177u;
 return float(n^(n>>16))/4294967296.f;
}
float mix(float a,float b,float t){return a+t*(b-a);}
float noise(float x,float y){
 int i=floorf(x),j=floorf(y);
 float a=ramp(0,1,x-i),b=ramp(0,1,y-j);
 return mix(mix(gridHash(i,j),gridHash(i+1,j),a),mix(gridHash(i,j+1),gridHash(i+1,j+1),a),b);
}
float cloud(float x,float y){
 float v=0;
 for(float a:{.53f,.26f,.13f,.062f,.03f}){
  v+=a*noise(x,y);x=x*2.07f+14.3f;y=y*2.13f-5.4f;
 }
 return v;
}
// Cross two moving banks far from their reset points. Each travels only east.
float bank(float x,float y,float t,float speed){
 float curl=cloud(x*.7f-t*speed*.45f,y*.58f);
 return cloud(x-speed*t,y+1.65f*curl);
}
float drift(float x,float y,float t,float speed){
 float w=.5f-.5f*cosf(t*tau),b=t<.5f?t+.5f:t-.5f;
 return mix(bank(x+12,y,b,speed),bank(x,y,t,speed),w);
}
float dip(float t,float begin,float end,float fade){
 return ramp(begin-fade,begin,t)*(1-ramp(end,end+fade,t));
}
struct Masks{float fog,low,bulb,glass,water;};
int main(int argc,char**){
 const bool drawMenu=argc==1;
 auto bg=readLayer("bg",1859,H),logo=readLayer("logo",716,126),menu=readLayer("menu",480,265);
 Image out(W*H);
 vector<Masks> mask(W*H);
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){
  auto c=bg[y*1859+min(x,1858)];
  float keep=ramp(9,33,c.g);
  auto &m=mask[y*W+x];
  m.fog=keep*oval((x-600)/526.f,(y-216+.13f*(x-510))/101.f)
        *(1-ramp(239,343,y))*ramp(140,340,x);
  m.low=ramp(8,25,c.r)*oval((x-583)/482.f,(y-647)/67.f);
  m.bulb=oval((x-439)/115.f,(y-407)/98.f);
  m.glass=oval((x-439)/14.f,(y-382)/16.f);
  m.water=ramp(607,687,y)*oval((x-485)/113.f,(y-706)/87.f);
 }
 for(int frame=0;frame<N;frame++){
  float t=float(frame)/N,s=t*14,a=t*tau;
  float lamp=.88f+.062f*sinf(3*a)+.038f*sinf(7*a)
   -.84f*dip(s,2.32,2.55,.088)-.44f*dip(s,2.78,2.84,.055)
   -.77f*dip(s,9.12,9.56,.14)-.25f*dip(s,9.85,10.04,.08);
  lamp=sat(lamp);
  float slip=8*dip(s,4.43,4.50,.045)-3*dip(s,4.55,4.60,.05)
            -6*dip(s,9.25,9.33,.06)+2*dip(s,9.38,9.44,.04);
  constexpr int S=4, X=W/S+2,Y=H/S+2;
  static float mist[Y][X];
  #pragma omp parallel for
  for(int j=0;j<Y;j++)for(int i=0;i<X;i++){
   float x=i*S,y=j*S;
   float v=y<400?drift(x/194,(y+x*.13f)/38,t,1.46):drift(x/208,y/31,t,2.34);
   mist[j][i]=ramp(.28,.78,v);
  }
  #pragma omp parallel for
  for(int y=0;y<H;y++){
   int j=y/S;
   float sy=(y%S)/float(S);
   float shift=slip*((y>=259&&y<268)?1.f:((y>=286&&y<289)?-.87f:((y>=225&&y<232)?.71f:.16f)));
   for(int x=0;x<W;x++){
    auto c=bg[y*1859+min(x,1858)];
    auto m=mask[y*W+x];
    float r=c.r,g=c.g,b=c.b;
    if(m.fog+m.low>.001f){
     int i=x/S;float u=(x%S)/float(S);
     float f=mix(mix(mist[j][i],mist[j][i+1],u),mix(mist[j+1][i],mist[j+1][i+1],u),sy);
     float h=f*f*(m.fog*.32f+m.low*.125f);
     r=mix(r,145,h);g=mix(g,143,h);b=mix(b,152,h);
    }
    if(m.bulb+m.water>.001f){
     float ripple=1;
     if(m.water>.01f){
      ripple+=.17f*sinf(11*a+.72f*y+.025f*x)+.08f*sinf(7*a+.15f*y-.061f*x);
     }
     float light=sat(m.bulb*1.65f+m.water*1.73f);
     float change=light*(lamp*ripple-1);
     r+=change*max(0.f,r-g-3)+3*lamp*m.bulb;
     g+=change*(.81f*m.glass*g+.19f*max(0.f,g-18));
     b+=change*(.85f*m.glass*b+.11f*max(0.f,b-15));
    }
    auto over=[&](Pixel p,float weight){
     float alpha=weight*p.a/255.f;
     r=mix(r,p.r,alpha);g=mix(g,p.g,alpha);b=mix(b,p.b,alpha);
    };
    if(y>=201 && y<327 && x>=839 && x<1579){
     int orig=x-851,side=orig<382?1:-1;
     auto title=[&](int dx){int col=orig-dx;return col>=0&&col<716?logo[(y-201)*716+col]:Pixel{};};
     if(slip!=0)over(title(roundf(-side*slip)),.22f);
     over(title(roundf(side*shift)),1);
    }
    if(drawMenu&&x>=970&&x<1450&&y>=354&&y<619)over(menu[(y-354)*480+x-970],1);
    out[y*W+x]={(uint8_t)clamp(r+.5f,0.f,255.f),(uint8_t)clamp(g+.5f,0.f,255.f),(uint8_t)clamp(b+.5f,0.f,255.f),255};
   }
  }
  fwrite(out.data(),4,out.size(),stdout);
 }
}
