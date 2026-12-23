// Run in an empty working directory on Linux. From the project root:
// ffmpeg -i prototype/camera/actors.png -vf crop=182:172:90:12 /tmp/head.png
// g++ -O2 scientist-art/concepts/photo-17/bed.cpp -l:libcairo.so.2 -o /tmp/bed
// (cd /tmp && ./bed) && cp /tmp/bed.png /tmp/bed_x.json prototype/photo17/
// The source animation runs twice as fast as its 30 Hz slow-motion study.
#include<bits/stdc++.h>
using namespace std;
using P=void*;
extern "C"{
P cairo_image_surface_create(int,int,int),cairo_image_surface_create_from_png(const char*),cairo_create(P),cairo_pattern_create_radial(double,double,double,double,double,double);
unsigned char*cairo_image_surface_get_data(P);
void cairo_pattern_add_color_stop_rgba(P,double,double,double,double,double),cairo_set_source(P,P),cairo_pattern_destroy(P),cairo_save(P),cairo_restore(P),cairo_set_source_surface(P,P,double,double),cairo_paint_with_alpha(P,double),cairo_translate(P,double,double),cairo_rotate(P,double),cairo_scale(P,double,double),cairo_set_source_rgba(P,double,double,double,double),cairo_rectangle(P,double,double,double,double),cairo_clip(P),cairo_fill(P),cairo_move_to(P,double,double),cairo_line_to(P,double,double),cairo_surface_flush(P);
int cairo_surface_write_to_png(P,const char*);
}
P canvas=cairo_image_surface_create(0,3840,4032),c=cairo_create(canvas);
void save(){cairo_save(c);}void pop(){cairo_restore(c);}void mv(double x,double y){cairo_translate(c,x,y);}void scale(double z){cairo_scale(c,z,z);}
void paint(P p,double x=0,double y=0,double a=1){cairo_set_source_surface(c,p,x,y);cairo_paint_with_alpha(c,a);}
void col(int k,double a=1,double l=1){cairo_set_source_rgba(c,(k>>16)*l/255,((k>>8)&255)*l/255,(k&255)*l/255,a);}
void box(double x,double y,double w,double h,bool clip=false){cairo_rectangle(c,x,y,w,h);if(clip)cairo_clip(c);else cairo_fill(c);}
void path(initializer_list<double> p){int i=0;auto u=p.begin();while(u<p.end()){(i++?cairo_line_to:cairo_move_to)(c,u[0],u[1]);u+=2;}cairo_fill(c);}
double S(double a,double b,double t){double q=clamp((t-a)/(b-a),0.,1.);return q*q*(3-2*q);}
extern "C" void cairo_close_path(P),cairo_arc(P,double,double,double,double,double),cairo_clip_preserve(P),cairo_surface_mark_dirty(P);
using V=complex<double>;
double rad(double a){return a*M_PI/180;}
V unit(double a){return polar(1.,rad(a));}
void loc(V pos,double a=0){save();mv(pos.real(),pos.imag());cairo_rotate(c,rad(a));}
double ang(V v){return arg(v)*180/M_PI;}
int ink=0x090911,mid=0x30303f,hi=0x565765,lit=0x838690,deep=0x181924;
void brush(int color,initializer_list<double> pts,double alpha=1){
 col(color,alpha);
 auto q=pts.begin();V start(q[0],q[1]),a=start;cairo_move_to(c,a.real(),a.imag());q+=2;unsigned n=1152;
 while(q<=pts.end()){
 V b=q==pts.end()?start:V(q[0],q[1]);double d=abs(b-a);int count=d/2.2+1;
 for(int j=1;j<count;j++){double v=(n=n*16807u+127)/4294967296.-.5;V h=a+(b-a)*V(double(j)/count,1.25*v/d);cairo_line_to(c,h.real(),h.imag());}
 cairo_line_to(c,b.real(),b.imag());a=b;if(q==pts.end())break;q+=2;}cairo_fill(c);
}
void oval(double x,double y,double w,double h,double a){save();mv(x,y);cairo_scale(c,w,h);col(0x020309,a);cairo_arc(c,0,0,1,0,6.284);cairo_fill(c);pop();}
void seg(V a,V b,double width,int tone,int light,bool sleeve){
 loc(a,ang(b-a)-90);cairo_scale(c,width/16,abs(b-a)/85);
 brush(ink,{-10,-12,8,-14,16,-6,19,13,16,24,17,48,13,66,14,87,-12,89,-16,77,-14,69,-18,64,-16,38,-20,27,-17,4});
 brush(tone,{-12,-6,3,-12,12,-6,16,13,12,23,9,16,13,37,6,55,11,50,11,68,5,63,8,78,-7,83,-11,77,-13,60,-6,56,-12,56,-7,44,-15,49,-11,38,-15,26,-16,8});
 brush(light,{-14,0,1,-10,9,-6,13,6,4,-1,-6,5,-11,23,-10,11,-17,26});
 brush(light,{-12,29,-4,18,-9,37,1,26,-5,41,-14,46,-9,33});
 brush(ink,{14,18,4,27,8,24,-2,50,7,39,10,58,15,49});
 brush(ink,{-13,61,4,53,-5,60,5,59,-7,68});
 brush(light,{-13,70,-6,65,-8,76,0,69,-4,79,-10,81});
 if(sleeve){brush(ink,{-15,79,14,76,14,88,-13,89});brush(mid,{-12,81,5,80,-1,83,-11,86});}
 pop();}
void boot(V p,double angle,bool near){
 loc({p.real(),min(p.imag(),451.-max(17.,38*sin(rad(angle))+15*cos(rad(angle))))},angle);
 brush(ink,{-15,-11,10,-12,17,0,36,5,40,11,38,17,14,17,8,14,5,18,-16,18,-17,4});
 brush(near?0x24232e:deep,{-12,-9,9,-10,10,-3,7,-1,18,0,15,4,32,6,37,10,22,11,8,8,-12,10,-8,5,-14,7});
 brush(mid,{15,4,27,4,38,9,30,7,26,9});
 brush(ink,{-6,3,12,-6,2,3,15,0,6,8});pop();}
void hand(V p,double a,bool near){
 loc(p,a);int skin=near?0x958981:0x514d52;
 brush(ink,{-6,-9,10,-9,23,-5,37,4,37,8,3,9,-6,6});
 brush(skin,{-4,-7,7,-7,19,-4,30,2,33,6,21,3,14,5,3,5,-3,3});
 for(int j=0;j<4;j++){loc({double(11+j*3),double(j-3)},3*j);
 brush(ink,{0,0,8,0,15,6,14,8,5,3,0,4});brush(skin,{0,0,6,0,14,6,12,6,5,2,0,2});pop();}
 brush(near?0xb4a79b:0x716765,{-3,-7,5,-8,17,-4,6,-5,1,-3});pop();}
void arm(V s,V wrist,double rot,bool near,double down){
 V d=wrist-s;double bend=sqrt(max(0.,64*64.-norm(d)/4));V elbow=s+d*.5+d/abs(d)*V(0,bend);
 double slide=S(378,425,s.imag());
 V flat={max(s.real()-52.,wrist.real()-70.),433.};
 elbow=elbow*(1-slide)+flat*slide;
 if(elbow.imag()>434)elbow={elbow.real(),434};
 seg(s,elbow,17,near?mid:deep,near?hi:mid,false);
 hand(wrist,rot,near);seg(elbow,wrist,14,near?0x373746:deep,near?hi:mid,true);}
void coat(V h,double a,double hem,double low){
 loc(h,a);
 brush(ink,{-39,14,-37,-31,-43,-78,-37,-105,-20,-119,4,-116,24,-109,36,-77,28,-53,32,-23,37,6,24,24,-21,29});
 brush(mid,{-35,15,-34,-35,-39,-85,-31,-103,-18,-115,6,-111,24,-91,19,-62,21,-48,13,-58,17,-12,10,-25,11,8,-2,-3,-13,21});
 brush(hi,{-40,-88,-31,-106,-13,-114,6,-108,-21,-92,-34,-61,-33,-76,-36,-57,-39,-65});
 brush(lit,{-39,-83,-35,-103,-24,-111,-16,-110,-30,-102,-36,-81},.62);
 brush(hi,{-34,-57,-30,-75,-26,-45,-10,-83,-21,-37,-11,-48,-20,-15,-33,4,-31,-32,-34,-22});
 brush(ink,{-33,-4,-15,-34,-19,-21,1,-65,-3,-40,5,-46,12,-37,-10,3,-24,13,-19,-8});
 brush(deep,{-20,-100,-10,-113,19,-101,11,-80,25,-55,-1,-76,2,-91});
 brush(ink,{-28,-103,-31,-119,7,-119,27,-97,9,-103,16,-84});
 brush(hi,{-30,-120,-23,-122,-2,-118,9,-113,-16,-116});
 pop();
 loc(h,hem);
 brush(ink,{-36,-20,20,-14,31,14,27,78,8,68,3,85,-9,81,-16,87,-48,83,-41,59,-45,56,-39,15});
 brush(mid,{-34,-26,-17,-35,4,-8,17,8,7,16,9,34,-3,54,-3,70,-19,80,-42,78,-34,58,-36,51,-31,18});
 brush(hi,{-34,-16,-19,-30,-29,15,-24,10,-36,55,-41,64,-35,34});
 brush(ink,{-29,65,-12,16,2,-4,-10,27,9,11,-3,43,-9,40,-17,68,-16,49});
 brush(deep,{-35,75,-18,70,-27,76,-15,77,-8,57,-2,78,-19,83});
 pop();}
// t, pelvis, lean/hem, near ankle & knee, far ankle & knee, near and far wrist, head
using Row=array<double,22>;
vector<Row>K={
{0,690,266,1,4,677,434,689,351,0,711,434,718,351,0,694,288,83,725,287,84,1},
{.48,690,266,2,5,677,434,689,351,0,711,434,718,351,0,694,289,83,725,287,84,-5},
{.72,676,282,18,6,677,434,712,359,0,711,434,733,353,0,720,310,76,755,287,49,7},
{.97,655,323,37,14,630,420,706,382,25,711,434,733,344,0,713,360,68,773,301,29,6},
{1.25,644,349,34,20,563,406,650,428,79,711,434,726,336,0,697,399,57,767,320,19,1},
{1.38,645,353,37,26,559,409,646,433,83,711,434,724,337,0,702,414,46,776,326,21,6},
{1.63,656,352,54,38,559,409,646,433,83,711,434,732,360,0,724,442,0,793,372,32,18},
{1.85,661,352,64,52,559,409,646,433,83,662,417,736,394,41,724,442,0,800,431,16,22},
{2.05,652,356,70,62,559,409,646,433,83,607,409,695,431,80,724,442,0,798,442,0,12},
{2.27,627,372,72,69,533,411,612,431,72,580,409,667,432,82,724,442,0,798,442,0,11},
{2.56,592,402,81,77,440,421,519,431,50,484,413,568,431,68,724,442,0,798,442,0,17},
{2.84,566,425,87,87,396,425,480,434,43,413,424,499,434,43,724,442,0,770,442,0,13},
{3.02,563,425,88,88,393,425,479,434,43,401,425,484,434,43,724,442,0,735,438,2,8},
{3.25,535,424,89,88,364,425,449,434,43,384,421,467,433,49,724,442,0,656,442,0,10},
{3.55,478,424,89,89,312,424,396,432,47,308,426,393,433,40,704,442,0,656,442,0,13},
{3.77,470,425,89,89,311,422,393,433,49,300,425,385,434,43,624,437,0,656,442,0,15},
{3.97,462,425,90,90,307,420,389,432,52,293,425,376,434,43,583,442,0,656,442,0,11},
{4.32,403,425,90,90,235,425,318,434,43,240,424,324,433,43,583,442,0,627,442,0,12},
{4.55,390,425,90,90,221,425,305,434,43,220,425,305,434,43,568,442,0,563,440,0,9},
{4.85,389,425,90,90,220,425,304,434,43,219,425,304,434,43,535,442,0,547,442,0,14},
{5.65,389,425,90,90,220,425,304,434,43,219,425,304,434,43,535,442,0,547,442,0,9},
{6.3,389,425,90,90,220,425,304,434,43,219,425,304,434,43,535,442,0,547,442,0,12}};
Row row(double t){int j=1;while(j+1<K.size()&&K[j][0]<t)j++;Row a=K[j-1],b=K[j],p=K[max(0,j-2)],q=K[min(j+1,int(K.size()-1))],r;
 double dt=b[0]-a[0],u=clamp((t-a[0])/dt,0.,1.);
 for(int i=0;i<22;i++){double v=b[i]-a[i],m=(a[i]-p[i])*v>0?(b[i]-p[i])/(b[0]-p[0]):0,n=(q[i]-b[i])*v>0?(q[i]-a[i])/(q[0]-a[0]):0;r[i]=a[i]+v*u*u*(3-2*u)+dt*u*(1-u)*(m*(1-u)-n*u);}return r;}
extern "C" void cairo_set_operator(P,int);
int main(){
 P face=cairo_image_surface_create_from_png("head.png");
 ofstream roots("bed_x.json");roots<<"[";
 for(int i=0;i<93;i++){
 double t=i/15.;Row r=row(t);auto at=[&](int k){return V(r[k],r[k+1]);};
 V h=at(1);double a=r[3],low=S(2.1,2.9,t),under=S(3.35,4.8,t),breath=sin(5*t)*1.45;
 V s=h+unit(a-90)*103.+V(0,breath);
 // Keep hips in world space while each transparent cell follows them.
 int x=round(510+(r[1]-389)*.85);
 roots<<(i?",":"")<<x;
 save();mv(i%8*480,i/8*336);box(0,0,480,336,true);
 mv(240-x,333-742);
 save();mv(x,742);scale(.85);mv(-r[1],-452);
 oval(h.real(),451,114+low*105,8,.51);
 for(int k:{5,10,15,18}) oval(r[k],451,44,5,.62*S(376,436,r[k+1]));
 save();box(0,0,1024,452,true);
 auto leg=[&](int n,bool near){V foot=at(n),k=at(n+2);boot(foot,r[n+4],near);seg(foot,k,15,near?deep:ink,near?mid:deep,false);seg(h,k,20,near?deep:ink,near?mid:deep,false);};
 leg(10,false);arm(s+V(9,-2),at(18),r[20],false,low);leg(5,true);
 coat(h,a,r[4],low);
 V hc=s+V(9+30*sin(rad(a)), -44+29*pow(sin(rad(a)),3)+under*2);
 loc(s,ang(hc-s)-90);
 brush(ink,{-24,-9,23,-5,19,23,15,45,-11,45,-20,22});
 brush(0x363138,{-13,14,7,16,8,34,-11,39});
 brush(ink,{-20,-8,22,-6,21,19,6,11,9,21,-17,20});pop();
 loc(hc,r[21]);scale(.765);mv(-102,-49);
 cairo_move_to(c,52,0);cairo_line_to(c,150,0);cairo_line_to(c,150,79);cairo_line_to(c,109,78);cairo_line_to(c,102,87);cairo_line_to(c,60,72);cairo_clip(c);paint(face);pop();
 arm(s+V(-6,3),at(15),r[17],true,low);pop();

 pop();
 // Matte out the foreground rail, feet and casters in the holding room.
 if(t>2.28){
   double fade=S(2.44,2.64,t);
   cairo_set_operator(c,9); // DEST_OUT
   col(0,fade);box(194,554,520,111);
   for(int post:{667,699}) {
     box(post,657,14,76);
     cairo_arc(c,post+7,729,14,0,6.29);cairo_fill(c);
   }
   cairo_set_operator(c,5); // ATOP
   col(0x060814,.31*S(2.28,2.8,t));box(204,665,510,74);
 }
 pop();
 }
 roots<<"]\n";
 return cairo_surface_write_to_png(canvas,"bed.png");
}
