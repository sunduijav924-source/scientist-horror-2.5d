#include<bits/stdc++.h>
using namespace std;
using P=void*;
extern "C"{
P cairo_image_surface_create(int,int,int),cairo_image_surface_create_from_png(const char*),cairo_create(P),cairo_pattern_create_radial(double,double,double,double,double,double);
unsigned char*cairo_image_surface_get_data(P);
void cairo_pattern_add_color_stop_rgba(P,double,double,double,double,double),cairo_set_source(P,P),cairo_pattern_destroy(P),cairo_save(P),cairo_restore(P),cairo_set_source_surface(P,P,double,double),cairo_paint_with_alpha(P,double),cairo_translate(P,double,double),cairo_rotate(P,double),cairo_scale(P,double,double),cairo_set_source_rgba(P,double,double,double,double),cairo_rectangle(P,double,double,double,double),cairo_clip(P),cairo_fill(P),cairo_move_to(P,double,double),cairo_line_to(P,double,double),cairo_surface_flush(P);
int cairo_surface_write_to_png(P,const char*);
}
P canvas=cairo_image_surface_create(0,1440,960),c=cairo_create(canvas);
void save(){cairo_save(c);}void pop(){cairo_restore(c);}void mv(double x,double y){cairo_translate(c,x,y);}void scale(double z){cairo_scale(c,z,z);}
void paint(P p,double x=0,double y=0,double a=1){cairo_set_source_surface(c,p,x,y);cairo_paint_with_alpha(c,a);}
void col(int k,double a=1,double l=1){cairo_set_source_rgba(c,(k>>16)*l/255,((k>>8)&255)*l/255,(k&255)*l/255,a);}
void box(double x,double y,double w,double h,bool clip=false){cairo_rectangle(c,x,y,w,h);if(clip)cairo_clip(c);else cairo_fill(c);}
void path(initializer_list<double> p){int i=0;auto u=p.begin();while(u<p.end()){(i++?cairo_line_to:cairo_move_to)(c,u[0],u[1]);u+=2;}cairo_fill(c);}
double S(double a,double b,double t){double q=clamp((t-a)/(b-a),0.,1.);return q*q*(3-2*q);}
extern "C" void cairo_surface_mark_dirty(P),cairo_select_font_face(P,const char*,int,int),cairo_set_font_size(P,double),cairo_show_text(P,const char*),cairo_push_group(P),cairo_pop_group_to_source(P);
// Run from this folder: g++ -O3 lift-transition.cpp -l:libcairo.so.2 -o /tmp/lift
// /tmp/lift | ffmpeg -f rawvideo -pix_fmt bgra -s 1440x960 -r 30 -i - -c:v libx264 -crf 17 -pix_fmt yuv420p -movflags +faststart lift-transition-v1.mp4
P art;
extern "C" void cairo_arc(P,double,double,double,double,double);
void glow(double x,double y,double r,int k,double a){
 auto v=cairo_pattern_create_radial(x,y,0,x,y,r);
 for(double u:{0.,.4,1.}) cairo_pattern_add_color_stop_rgba(v,u,(k>>16)/255.,((k>>8)&255)/255.,(k&255)/255.,a*(1-u)*(1-u));
 cairo_set_source(c,v);cairo_paint_with_alpha(c,1);cairo_pattern_destroy(v);
}
void line(double x,double y,double X,double Y,double w,int ink){
 double dx=Y-y,dy=x-X,z=w/hypot(dx,dy)*.5;dx*=z;dy*=z;
 col(ink);path({x-dx,y-dy,x+dx,y+dy,X+dx,Y+dy,X-dx,Y-dy});
}
void clip(initializer_list<double> p){
 int i=0;for(auto u=p.begin();u<p.end();u+=2)(i++?cairo_line_to:cairo_move_to)(c,u[0],u[1]);cairo_clip(c);
}
void pivot(double x,double y,double a){mv(x,y);cairo_rotate(c,a);mv(-x,-y);}
void shade(double a){col(0x020306,clamp(a,0.,1.));box(-10,-10,1200,1500);}
void gate(double u){
 double x=329-138*u;
 for(int i=0;i<5;i++){
  double a=x+(329-x)*i/5,b=a+(329-x)/5;
  for(double y:{61.,198.}){
   line(a,y,b,y+137,4,0x23171b);line(b,y,a,y+137,3.6,0x4a2a2a);
   line(b-1,y+3,a-1,y+126,.55,0x86554a);
  }
  line(a,59,a,335,5,0x24181b);line(a+1,62,a+1,332,2,0x533130);
  for(double y:{65.,196.,330.}){col(0x160f14);box(a-1,y,2,3);}
 }
 col(0x181116);box(x-4,57,5,280);
}
void lift(double t){
 paint(art);
 gate(S(.28,1.64,t)+.015*sin((t-1.64)*34)*S(1.63,1.65,t)*(1-S(1.65,1.88,t)));
 glow(320,45,172,0xb44a29,.23+.04*sin(t*6));shade(.18*S(1.62,2.,t));
}
void raisePhone(double t){
 paint(art);
 // Clear the original hand against the dark lift wall.
 save();clip({674,207,729,208,783,245,810,293,832,337,826,362,676,362});
 col(0x0b0c12);box(660,200,190,170);
 line(695,201,695,362,9,0x261d21);line(696,206,695,350,1,0x463135);
 line(695,208,746,362,7,0x21191e);line(745,205,694,362,8,0x19161b);
 line(744,210,744,362,7,0x1d181f);
 pop();glow(738,238,124,0x49597c,.65);
 double q=S(.03,1.19,t);
 save();mv(-17*(1-q),57*(1-q)+.65*sin(t*6));pivot(800,357,-.23*(1-q));
 clip({688,238,692,232,722,230,734,237,757,275,765,276,775,286,797,327,828,361,739,361,716,325,721,315,708,298,716,284});
 paint(art);pop();
 shade(.42*(1-q));glow(782,212,158,0x8da9d2,.14*q);
}
void regret(double t){
 // Keep the subtitle still as the traveller bows his head.
 save();pivot(966,633,-.068*(1-S(.05,1.34,t)));
 paint(art);col(0x08090d);box(747,678,137,29);pop();
 double q=S(.05,1.54,t);
 glow(716,630,249,0x7091be,.22*(1-q));
 shade(.38*q);
 save();box(747,663,137,26,true);paint(art,0,-17,S(.35,.7,t)*(1-S(1.75,2.12,t)));pop();
}
void finger(double x,double y,double m,double n,double ex,double ey,double z,double flex,int ink){
 // Two links bend at the knuckle. The fingertip briefly breaks floor contact.
 double bx=m+9*flex,by=n-11*flex,tx=ex+26*flex,ty=ey-5*flex;
 col(0x09090d,.83);path({tx-5,ey+3,tx+36,ey+1,x+12,y+23,x+5,y+34});glow(tx,ey,23,0x08080a,.9);
 col(ink);path({x,y,bx,by,bx-z,by+9,tx-6,ty-7,tx-4,ty,tx+3,ty+2,tx+13,ty-3,bx+14,by+26,x+11,y+23});
 col(0x393439);path({tx-3,ty+1,tx+6,ty-5,bx+9,by+18,x+1,y+9,x+11,y+23,bx+14,by+26,tx+12,ty-2,tx+4,ty+2});
 col(0xb09078);path({x,y,bx,by,bx-z,by+9,tx-6,ty-7,tx-3,ty,tx,ty-13,bx-2,by+12,bx+6,by+6,x-6,y+6});
 line(bx+4,by+10,tx,ty-22,.8,0x79655b);line(bx,by+8,bx+11,by+4,.8,0x9b826e);line(tx+5,ty-7,tx+12,ty-24,.9,0x524449);col(0x625654);path({tx-4,ty-2,tx-3,ty-13,tx+1,ty-17,tx+5,ty-12,tx+2,ty-4});
 col(0x211e23);path({bx-7,by+13,bx+1,by+9,bx+7,by+11,bx,by+10});
}
void hand(double t){
 paint(art);
 save();clip({79,1359,84,1315,106,1274,165,1235,240,1243,206,1312,174,1387,123,1388,124,1359});
 mv(0,1388);cairo_scale(c,1,-.36);mv(0,-1388);paint(art);pop();
 col(0x08080c,.9);path({80,1357,120,1298,202,1253,235,1303,190,1370,135,1384,160,1350});
 col(0x655859);path({163,1240,231,1246,297,1243,275,1282,208,1287,168,1263});
 col(0x867775);path({163,1240,221,1246,267,1245,241,1251,247,1249,205,1257,174,1249});
 col(0x40373a);path({163,1251,218,1265,254,1259,207,1283,169,1266});
 double a=S(.2,.58,t)-.72*S(.6,.96,t)+.52*S(1.19,1.67,t);
 double b=S(.34,.72,t)-.73*S(.74,1.14,t)+.44*S(1.35,1.76,t);
 finger(172,1240,113,1279,89,1356,7,a,0x766765);
 finger(257,1261,177,1275,138,1380,8,b,0x766969);
 col(0x0e0e12);path({100,1358,134,1348,123,1379,87,1380,104,1376});glow(106,1362,100,0x100d10,.36);glow(85,1348,216,0xd99b5b,.16+.055*a);
}
void eye(double t){
 paint(art);
 double u=S(.18,.76,t)-.75*S(.8,.94,t)+.91*S(.97,1.55,t);
 // Lid travels down to the curved lower lash line behind the spectacle rim.
 u=clamp(u,0.,1.);double x=790+2*u,y=1269-21*u;save();cairo_push_group(c);
 col(0x413b40);path({760,1280,787,1252,821,1225,813,1245,x,y,777,1278,762,1286});
 col(0x29262e);path({762,1283,788,1255,813,1236,805,1249,x,y,777,1278});
 col(0x0d0d14);path({760,1286,773,1276,x-1,y-2,815,1237,808,1250,x+2,y+2,778,1279});
 cairo_pop_group_to_source(c);cairo_paint_with_alpha(c,1.-S(.48,1.,u));pop();
 glow(844,1255,68,0xffac57,.19+.23*S(1.,1.65,t));
 if(u>.66)glow(789,1260,3.2,0xffddae,1.7*(u-.66));
 shade(.28*(1-S(.1,1.4,t)));
}
int main(int argc,char**argv){
 art=cairo_image_surface_create_from_png("lift-transition-v1.png");
 double start[]={0,2.1,3.8,6.2,8.5,9.75,11.3,13.1,15};
 for(int i=0;i<450;i++){
  if(argc>1 && i%15)continue;
  double t=i/30.;int j=upper_bound(start,start+9,t)-start-1;
  double u=t-start[j],q=S(0,start[j+1]-start[j],u);
  double X=271.5+(j%2)*543,Y=181+(j/2)*362;
  double z[]={1.025+.073*q,1.04+.04*q,1.07+.115*q,1.128+.06*q,1.22-.18*q,1.04+.043*q,1.09+.07*q,1.12+.16*q};
  save();mv(720,480);scale(1440./543*z[j]);mv(-X,-Y);
  if(j==0)lift(u);
  if(j==1)raisePhone(u);
  if(j==2){
   save();pivot(308,632,.038*(1-q));mv(1.1*sin(4*u),1.3*cos(5*u));paint(art);pop();
   glow(265,522,188,0x5988bf,.1);shade(.32*S(1.9,2.4,u));
  }
  if(j==3)regret(u);
  if(j==4 || j==5){
   paint(art);double a=.72+.28*sin(t*9)-.53*exp(-pow((t-9.22)*24,2));
   double x=j==4?468:932,y=j==4?932:956;
   shade(.42*(1-a));glow(x,y,98,0xe1994d,.6*a);glow(x,y,16,0xffdf98,.6*a);
   if(j==5)for(int k=0;k<85;k++){
    col(0xe6c39c,.14+.11*cos(k+t*2));box(565+fmod(k*121.3+u*3,490.),765+fmod(k*64.3+u*6,272.),.75,.94);
   }
  }
  if(j==6)hand(u);
  if(j==7)eye(u);
  shade(1-S(0,.52,t)+S(7.91,8.43,t)-S(8.68,9.23,t));
  pop();
  cairo_surface_flush(canvas);auto d=cairo_image_surface_get_data(canvas);
  unsigned seed=56+i/2;
  for(int n=0;n<1440*960*4;n+=4){
   seed=seed*1664525+1013904223;
   int noise=(int)(seed>>29)-3;
   for(int k=0;k<3;k++)d[n+k]=clamp(d[n+k]+noise,0,255);
  }
  cairo_surface_mark_dirty(canvas);
  if(argc>1)cairo_surface_write_to_png(canvas,("/tmp/lt"+to_string(i/15)+".png").c_str());
  else fwrite(d,4,1440*960,stdout);
 }
}
