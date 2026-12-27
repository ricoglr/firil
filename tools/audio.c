// FIRIL ses üreticisi: bütün müzik ve efektler burada bestelenir/sentezlenir (özgün).
// cc -O2 -o audio tools/audio.c -lm && ./audio <çıktı klasörü>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define SR 32000
typedef struct { int n; float *l, *r; } Buf;
static unsigned rs = 1; static float rnd(void){ rs = rs*1664525u+1013904223u; return (float)(rs>>8)/8388608.f-1.f; }
static Buf mk(double sec){ Buf b; b.n=(int)(sec*SR); b.l=calloc(b.n,4); b.r=calloc(b.n,4); return b; }
static void put(Buf*b,int i,float v,float pan){ i%=b->n; if(i<0)i+=b->n; b->l[i]+=v*(1-pan)*.7f; b->r[i]+=v*(1+pan)*.7f; }
static double hz(double m){ return 440.0*pow(2,(m-69)/12); }
static void wr(const char*dir,const char*nm,Buf b,float peak){
  char p[512]; snprintf(p,512,"%s/%s.wav",dir,nm); float m=1e-6; for(int i=0;i<b.n;i++){ if(fabsf(b.l[i])>m)m=fabsf(b.l[i]); if(fabsf(b.r[i])>m)m=fabsf(b.r[i]); }
  float g=peak/m; FILE*f=fopen(p,"wb"); int ds=b.n*4,x; short s; fwrite("RIFF",1,4,f); x=36+ds; fwrite(&x,4,1,f); fwrite("WAVEfmt ",1,8,f); x=16; fwrite(&x,4,1,f); s=1; fwrite(&s,2,1,f); s=2; fwrite(&s,2,1,f); x=SR; fwrite(&x,4,1,f); x=SR*4; fwrite(&x,4,1,f); s=4; fwrite(&s,2,1,f); s=16; fwrite(&s,2,1,f); fwrite("data",1,4,f); fwrite(&ds,4,1,f);
  for(int i=0;i<b.n;i++){ s=(short)(tanhf(b.l[i]*g)*32000); fwrite(&s,2,1,f); s=(short)(tanhf(b.r[i]*g)*32000); fwrite(&s,2,1,f);} fclose(f); free(b.l); free(b.r); }
// --- çalgılar ---
static void kalimba(Buf*b,double t,double m,double d,float v,float pan){ double f=hz(m); int n=(int)((d*.6+1.1)*SR),s=(int)(t*SR); for(int i=0;i<n;i++){ double x=(double)i/SR; float e=expf(-x*4.2f)*(1-expf(-x*900)); float y=sin(6.28318*f*x)+.35f*sin(6.28318*f*2.01*x)*expf(-x*7)+.22f*sin(6.28318*f*5.4*x)*expf(-x*22); put(b,s+i,y*e*v,pan);} }
static void pluck(Buf*b,double t,double m,double d,float v,float pan,float br){ double f=hz(m); int L=(int)(SR/f); if(L<2)return; float*k=malloc(L*4); float lp=0; for(int i=0;i<L;i++){ lp+= (rnd()-lp)*br; k[i]=lp; } int n=(int)((d+.7)*SR),s=(int)(t*SR); float g=powf(.5f,1.f/(SR/f)); int j=0; float prev=0; for(int i=0;i<n;i++){ float o=k[j]; float nv=(o*.62f+prev*.38f)*.9965f; prev=o; k[j]=nv; j=(j+1)%L; float e=i>d*SR? expf(-(i-d*SR)/(float)SR*9):1; put(b,s+i,o*v*e*1.8f,pan);} (void)g; free(k); }
static void flute(Buf*b,double t,double m,double d,float v,float pan){ double f=hz(m),ph=0; int n=(int)((d+.12)*SR),s=(int)(t*SR); float nz=0; for(int i=0;i<n;i++){ double x=(double)i/SR; float e=(1-expf(-x*28))*(x>d*.92?expf(-(x-d*.92)*26):1); double vb=1+.006*sin(6.28318*5.2*x)*(x>.18?1:x/.18); double gl=1-.03*exp(-x*30); ph+=6.28318*f*vb*gl/SR; nz+=(rnd()-nz)*.25f; float y=sin(ph)+.28f*sin(2*ph)+.12f*sin(3*ph)+nz*.10f; put(b,s+i,y*e*v,pan);} }
static void bass(Buf*b,double t,double m,double d,float v){ double f=hz(m),ph=0; int n=(int)((d+.08)*SR),s=(int)(t*SR); for(int i=0;i<n;i++){ double x=(double)i/SR; float e=(1-expf(-x*300))*expf(-x*2.2f)*(x>d?expf(-(x-d)*50):1); ph+=6.28318*f/SR; float y=tanhf(1.9f*(sin(ph)+.4f*sin(2*ph)+.15f*sin(3*ph))); put(b,s+i,y*e*v,0);} }
static void pad(Buf*b,double t,double m,double d,float v){ double f=hz(m); int n=(int)((d+.9)*SR),s=(int)(t*SR); double p[3]={0,1,2}; float lp=0,lq=0; for(int i=0;i<n;i++){ double x=(double)i/SR; float e=fminf(1,x/.5f)*(x>d?expf(-(x-d)*4.5f):1); float y=0; for(int k=0;k<3;k++){ p[k]+=f*(1+(k-1)*.0045)/SR; y+=(float)(p[k]-floor(p[k]))*2-1; } lp+=(y-lp)*.07f; lq+=(lp-lq)*.1f; put(b,s+i,lq*e*v*.5f,.35f*sinf(x*1.3f+m)); } }
static void drum(Buf*b,double t,int k,float v){ int s=(int)(t*SR); int n=SR/3; float hp=0,q=0; for(int i=0;i<n;i++){ float x=(float)i/SR,y=0,w=rnd(); switch(k){ case 0: y=sinf(6.283f*(58*x+(1-expf(-x*34))*3.1f))*expf(-x*11)+w*.12f*expf(-x*160); break; case 1: hp=w-q; q+=(w-q)*.4f; y=(sinf(6.283f*(330*x+(1-expf(-x*60))*1.6f))*.6f*expf(-x*38)+hp*.6f*expf(-x*46)); break; case 2: hp=w-q; q+=(w-q)*.75f; y=hp*.5f*expf(-x*70); break; case 3: hp=w-q; q+=(w-q)*.5f; y=hp*expf(-x*26)*.8f*(1+.7f*sinf(x*600)); break; } put(b,s+i,y*v,k==2?.35f:k==1?-.2f:0);} }
static void reverb(Buf*b,float wet){ int c[4]={1187,1423,1601,1867}; float*o[2]={calloc(b->n,4),calloc(b->n,4)}; for(int ch=0;ch<2;ch++){ float*in=ch?b->r:b->l; for(int k=0;k<4;k++){ int L=c[k]+ch*29; float*d=calloc(L,4); int j=0; float lp=0; for(int pass=0;pass<2;pass++) for(int i=0;i<b->n;i++){ float v=d[j]; lp+=(v-lp)*.55f; d[j]=in[i]+lp*.79f; j=(j+1)%L; if(pass) o[ch][i]+=v*.25f; } free(d);} for(int k=0;k<2;k++){ int L=k?113:347; float*d=calloc(L,4); int j=0; for(int i=0;i<b->n;i++){ float v=d[j],x=o[ch][i]; float y=v-.6f*x; d[j]=x+.6f*y; o[ch][i]=y; j=(j+1)%L;} free(d);} } for(int i=0;i<b->n;i++){ b->l[i]+=o[0][i]*wet; b->r[i]+=o[1][i]*wet; } free(o[0]); free(o[1]); }
// --- besteler: derece:süre(sekizlik), 0 sus; ' oktav yukarı, , oktav aşağı ---
static int deg(const int*sc,int d){ d--; int o=0; while(d<0){d+=7;o-=12;} while(d>6){d-=7;o+=12;} return sc[d]+o; }
typedef struct { const char*id; double bpm; int unit; int root; const int*sc; int bars; const int*ch; const char*mel; const char*ctr; int style; } Song;
static const int MAJ[7]={0,2,4,5,7,9,11},DOR[7]={0,2,3,5,7,9,10},HIC[7]={0,1,4,5,7,8,10},LYD[7]={0,2,4,6,7,9,11};
static const int c_sabah[16]={1,5,6,4,1,5,4,5, 6,3,4,1,2,4,5,5};
static const int c_selale[16]={1,1,7,4,1,1,7,5, 3,7,4,1,3,7,5,5};
static const int c_batim[16]={1,1,2,1,4,1,2,1, 4,4,1,1,7,2,1,1};
static const int c_gece[16]={1,6,7,5,1,6,7,7, 4,1,6,7,4,1,5,5};
static const int c_menu[8]={1,6,4,5,1,3,4,5};
static const int c_boss[8]={1,1,2,1,1,4,2,1};
static Song songs[]={
 {"sabah",116,8,62,MAJ,16,c_sabah,
  "5:1 6:1 8:2 5:2 3:2 5:1 6:1 5:1 3:1 2:4 1:1 2:1 3:2 6:2 5:2 4:1 3:1 4:1 6:1 5:4 5:1 6:1 8:2 9:2 10:2 9:1 8:1 9:1 6:1 5:4 6:1 5:1 4:2 3:2 2:2 5:3 3:1 2:4 "
  "10:2 9:1 8:1 9:2 6:2 7:2 5:1 7:1 8:4 6:1 8:1 9:2 8:2 6:2 5:2 3:1 5:1 5:4 4:1 5:1 6:2 8:2 9:2 6:2 4:1 6:1 8:2 9:2 7:1 8:1 9:2 10:2 9:2 7:2 5:2 7:4",
  "12:1 10:1 8:1 10:1",0},
 {"selale",264,7,57,DOR,16,c_selale,
  "5:2 8:2 7:1 5:2 4:2 5:2 3:3 4:2 3:1 1:1 2:3 1:4 0:3 5:2 8:2 9:1 10:2 9:2 8:2 7:3 8:1 7:1 5:2 4:1 5:2 5:4 0:3 "
  "10:2 9:2 8:3 9:2 7:2 5:3 6:2 8:2 9:1 8:2 8:4 5:3 10:2 12:2 10:3 9:1 10:1 9:2 7:3 5:2 7:2 8:1 9:2 9:4 0:3",
  "8:1 10:1 12:1 10:1 8:1 9:1 10:1",1},
 {"gunbatimi",104,8,62,HIC,16,c_batim,
  "5:3 6:1 5:2 4:2 3:2 4:1 3:1 2:2 1:2 2:1 3:1 4:2 3:2 2:2 1:6 0:2 4:2 5:1 6:1 8:2 6:2 5:3 4:1 3:4 2:1 3:1 4:1 5:1 4:2 2:2 1:6 0:2 "
  "8:3 9:1 8:2 6:2 8:2 6:1 5:1 4:4 5:3 6:1 5:2 3:2 5:6 0:2 7:2 8:1 7:1 6:2 5:2 6:1 5:1 4:1 3:1 2:4 1:2 3:2 5:2 3:2 1:6 0:2",
  "8:1 9:1 8:1 5:1",2},
 {"gece",142,8,64,DOR,16,c_gece,
  "1:1 3:1 5:2 8:3 7:1 8:2 6:2 5:4 7:1 8:1 9:2 7:2 5:2 7:3 5:1 5:4 1:1 3:1 5:2 8:2 10:2 9:1 8:1 6:2 8:4 9:2 10:1 9:1 7:2 5:2 7:2 9:2 7:4 "
  "11:3 10:1 8:2 6:2 10:3 8:1 5:4 8:2 10:2 13:2 10:2 11:1 10:1 9:2 7:4 11:2 13:2 11:2 8:2 10:2 12:2 10:4 9:1 10:1 9:1 7:1 5:4 7:2 9:2 12:4",
  "8:1 5:1 10:1 5:1",3},
 {"menu",92,6,62,LYD,8,c_menu,
  "5:1 6:1 8:4 5:2 3:4 6:2 5:1 6:1 4:2 2:4 0:2 5:1 6:1 8:2 9:2 10:4 7:2 8:2 6:2 4:2 5:4 0:2",
  "8:1 12:1 10:1",4},
 {"boss",330,9,62,HIC,8,c_boss,
  "1:2 3:2 4:2 5:3 6:2 5:2 4:2 3:3 4:1 3:1 2:2 4:2 2:3 1:4 0:2 1:3 5:2 8:2 6:2 5:3 6:1 8:1 9:2 8:2 6:3 5:2 4:2 3:2 2:3 1:2 2:2 1:5",
  "8:1 9:1 8:1 6:1 5:1 6:1 5:1 4:1 3:1",5},
};
static void song(const char*dir,Song*s){
  double e=60.0/s->bpm/(s->bpm>200?1:2); double bar=e*s->unit, T=bar*s->bars; int st=s->style;
  Buf A=mk(T),B=mk(T),C=mk(T); double t=0; const char*p=s->mel; int d,n;
  while(sscanf(p," %d:%d%n",&d,&n,&(int){0})>=2){ int used=0; sscanf(p," %d:%d%n",&d,&n,&used); p+=used; double L=n*e; if(d>0){ double m=s->root+deg(s->sc,d);
      if(st==0||st==4){ kalimba(&A,t,m+12,L,.26f,-.15f); if(st==0&&t>=T/2) flute(&A,t,m+12,L*.95,.075f,.2f); }
      else if(st==1){ flute(&A,t,m+12,L*.95,.10f,-.1f); kalimba(&A,t,m+12,L,.10f,.3f); }
      else if(st==2){ pluck(&A,t,m,L,.34f,-.15f,.6f); if(t>=T/2) flute(&A,t,m+12,L*.95,.075f,.25f); }
      else if(st==3){ kalimba(&A,t,m+12,L,.17f,-.2f); pluck(&A,t,m+12,L,.13f,.2f,.8f); }
      else { pluck(&A,t,m,L,.3f,-.1f,.9f); pluck(&A,t,m-12,L,.24f,.1f,.7f); } } t+=L; if(!*p)break; }
  if(fabs(t-T)>.01) fprintf(stderr,"UYARI %s: ezgi %.2f sekizlik, dongu %.2f\n",s->id,t/e,T/e);
  for(int b=0;b<s->bars;b++){ double t0=b*bar; int c=s->ch[b]; int tri[3]={deg(s->sc,c),deg(s->sc,c+2),deg(s->sc,c+4)}; int r=s->root;
    for(int k=0;k<3;k++) pad(&A,t0,r-12+tri[k]+(tri[k]<3?12:0),bar,st==5?.10f:.15f);
    int lo=tri[0]>6?-24:-12-(st==3?0:0); double bn=r-12+tri[0]+(lo==-24?-12:0);
    if(st==4){ bass(&A,t0,bn,bar*.7,.22f); }
    int grp7[3]={0,2,4},grp9[4]={0,2,4,6};
    if(st==0||st==2){ bass(&A,t0,bn,e*2.5,.34f); bass(&A,t0+e*3,bn,e*.9,.22f); bass(&A,t0+e*4,bn+(st==2?0:7),e*2,.28f); bass(&A,t0+e*6,bn,e*1.7,.26f); }
    if(st==1) for(int k=0;k<3;k++) bass(&A,t0+grp7[k]*e,k==1?bn+7:bn,e*1.7,.33f);
    if(st==3) for(int k=0;k<8;k++) bass(&A,t0+k*e,(k%4==3)?bn+12:bn,e*.7,.27f);
    if(st==5) for(int k=0;k<4;k++) bass(&A,t0+grp9[k]*e,k==3?bn+7:bn,e*1.6,.42f);
    // B: ritim
    if(st==0){ int kd[]={0,3,4}; for(int k=0;k<3;k++)drum(&B,t0+kd[k]*e,0,.55f); drum(&B,t0+2*e,1,.4f); drum(&B,t0+6*e,1,.42f); if(b%2)drum(&B,t0+7*e,1,.22f); for(int k=0;k<16;k++)drum(&B,t0+k*e/2,2,k%4==2?.3f:.15f); for(int k=0;k<8;k++)if(k%2)pluck(&B,t0+k*e,r+tri[k/2%3]+12,e*.6,.13f,.4f,.5f); }
    if(st==1){ drum(&B,t0,0,.55f); drum(&B,t0+2*e,1,.36f); drum(&B,t0+4*e,0,.42f); drum(&B,t0+5*e,1,.24f); drum(&B,t0+6*e,1,.4f); for(int k=0;k<7;k++){ drum(&B,t0+k*e,2,k==0||k==2||k==4?.3f:.17f); pluck(&B,t0+k*e,r+tri[k%3]+(k>3?12:0),e*.7,.13f,-.35f,.5f);} }
    if(st==2){ drum(&B,t0,0,.6f); drum(&B,t0+e,1,.26f); drum(&B,t0+3*e,1,.34f); drum(&B,t0+4*e,0,.5f); drum(&B,t0+6*e,1,.42f); if(b%4==3)for(int k=0;k<4;k++)drum(&B,t0+(7+k*.25)*e,1,.16f+.05f*k); for(int k=0;k<16;k++)drum(&B,t0+k*e/2,2,k%4==0?.24f:.12f); }
    if(st==3){ for(int k=0;k<4;k++)drum(&B,t0+k*2*e,0,.6f); drum(&B,t0+2*e,3,.3f); drum(&B,t0+6*e,3,.3f); for(int k=0;k<16;k++)drum(&B,t0+k*e/2,2,k%4==2?.34f:.14f); }
    if(st==5){ drum(&B,t0,0,.75f); drum(&B,t0+2*e,1,.45f); drum(&B,t0+4*e,0,.6f); drum(&B,t0+6*e,1,.5f); drum(&B,t0+7*e,1,.3f); drum(&B,t0+8*e,1,.42f); for(int k=0;k<9;k++)drum(&B,t0+k*e,2,.22f); }
    if(st==4) for(int k=0;k<6;k++) kalimba(&B,t0+k*e,r+tri[(k*2)%3]+(k%2?12:0),e,.10f,k%2?.4f:-.4f);
    // C: hız katmanı — akış yükselince açılır
    const char*q=s->ctr; int seq[12],sn=0,used; while(sscanf(q," %d:%d%n",&d,&n,&used)==2){ seq[sn++]=d; q+=used; }
    int sub=(st==1||st==5)?s->unit:s->unit*2; double se=bar/sub; for(int k=0;k<sub;k++){ int dg=seq[k%sn]+c-1; while(dg>13)dg-=7; kalimba(&C,t0+k*se,r+deg(s->sc,dg)+(st==5?0:12),se,.13f*(k%4==0?1.3f:1),k%2?.5f:-.5f); }
    if(st!=4){ for(int k=0;k<sub/2;k++){ drum(&C,t0+k*se*2,0,.3f); } drum(&C,t0+bar*.5,3,.3f); if(b%2==0) flute(&C,t0,r+tri[2]+12,bar*1.8,.06f,-.3f); }
  }
  reverb(&A,.34f); reverb(&B,.12f); reverb(&C,.3f); char nm[64];
  snprintf(nm,64,"m_%s_a",s->id); wr(dir,nm,A,.72f); snprintf(nm,64,"m_%s_b",s->id); wr(dir,nm,B,.62f); snprintf(nm,64,"m_%s_c",s->id); wr(dir,nm,C,.5f);
}
// --- efektler ---
static void sweep(Buf*b,double t,double f0,double f1,double d,float v,float shape){ double ph=0; int n=(int)(d*SR),s=(int)(t*SR); for(int i=0;i<n;i++){ double u=(double)i/n; double f=f0*pow(f1/f0,u); ph+=6.28318*f/SR; float e=fminf(1,u*30)*powf(1-u,1.6f); if(s+i<b->n) put(b,s+i,(sin(ph)+shape*sin(2*ph)+shape*.6f*sin(3*ph))*e*v,0);} }
static void noise(Buf*b,double t,double c0,double c1,double d,float v,float atk){ int n=(int)(d*SR),s=(int)(t*SR); float l=0,h=0; for(int i=0;i<n;i++){ float u=(float)i/n; float c=c0*powf(c1/c0,u); float k=1-expf(-6.283f*c/SR); l+=(rnd()-l)*k; h+=(l-h)*k*.35f; float e=fminf(1,u/atk)*powf(1-u,1.5f); if(s+i<b->n) put(b,s+i,(l-h)*e*v,.3f*sinf(u*6)); } }
#define FX(name,sec,pk,...) { Buf b=mk(sec); __VA_ARGS__ wr(dir,"s_" name,b,pk); }
int main(int c,char**v){ const char*dir=c>1?v[1]:"."; int only=c>2?atoi(v[2]):-1;
  int ns=sizeof songs/sizeof*songs; if(only>=0){ if(only<ns) song(dir,&songs[only]); return 0; }
  FX("jump",.28,.5, sweep(&b,0,290,620,.17,.6f,.18f); noise(&b,0,900,3000,.12,.25f,.05f);)
  FX("double",.36,.5, sweep(&b,0,430,980,.2,.5f,.15f); for(int k=0;k<4;k++)noise(&b,k*.055,1200,2600,.06,.5f,.2f);)
  FX("land",.2,.45, sweep(&b,0,150,60,.12,.8f,.2f); noise(&b,0,700,200,.12,.5f,.03f);)
  FX("roll",.3,.4, sweep(&b,0,240,420,.22,.3f,.3f); noise(&b,0,500,1800,.25,.7f,.3f);)
  FX("dash",.55,.6, noise(&b,0,400,5200,.5,1.1f,.12f); sweep(&b,0,220,900,.24,.35f,.4f);)
  FX("walljump",.26,.5, noise(&b,0,2400,500,.08,.8f,.02f); sweep(&b,.02,340,760,.17,.6f,.2f);)
  FX("pollen",.32,.42, kalimba(&b,0,88,.02,.5f,0); kalimba(&b,.045,93,.02,.4f,0);)
  FX("bell",1.9,.6, int q[]={74,78,81,86,90}; for(int k=0;k<5;k++){kalimba(&b,k*.09,q[k],.5,.4f,k*.2f-.4f);} flute(&b,.45,86,.8,.1f,0); )
  FX("spring",.5,.55, sweep(&b,0,170,820,.3,.6f,.5f); sweep(&b,.05,340,1240,.22,.25f,.2f);)
  FX("hurt",.42,.6, sweep(&b,0,520,140,.3,.6f,.9f); noise(&b,0,1800,300,.2,.6f,.02f);)
  FX("foe",.36,.58, sweep(&b,0,680,210,.13,.7f,.3f); noise(&b,0,2600,500,.13,.8f,.02f); kalimba(&b,.05,81,.02,.4f,0);)
  FX("break",.7,.66, for(int k=0;k<6;k++)noise(&b,k*.05,2200-k*220,260,.22,.9f,.02f); sweep(&b,0,130,48,.25,.9f,.4f);)
  FX("check",1.3,.55, int q[]={69,74,78,81}; for(int k=0;k<4;k++)kalimba(&b,k*.085,q[k],.3,.4f,0); noise(&b,0,600,2600,.6,.3f,.3f);)
  FX("shrine",2.4,.62, int q[]={62,69,74,78,81,86,90}; for(int k=0;k<7;k++){kalimba(&b,k*.11,q[k],.6,.35f,0);} pad(&b,.1,62,1.4,.5f); pad(&b,.1,69,1.4,.4f); flute(&b,.8,86,1,.14f,0);)
  FX("win",3.6,.62, int q[]={74,76,81,78,81,83,86}; double w[]={0,.15,.3,.6,.75,.9,1.2}; for(int k=0;k<7;k++){kalimba(&b,w[k],q[k],.5,.4f,0); flute(&b,w[k],q[k],k==6?1.2:.16,.12f,.2f);} pad(&b,0,62,1.1,.4f); pad(&b,1.2,62,1.4,.5f); pad(&b,1.2,66,1.4,.4f); pad(&b,1.2,69,1.4,.4f); drum(&b,0,0,.5f); drum(&b,.6,0,.5f); drum(&b,1.2,0,.7f); drum(&b,1.2,3,.3f);)
  FX("door",.9,.5, sweep(&b,0,240,960,.6,.3f,.1f); sweep(&b,.08,360,1440,.6,.2f,.1f); noise(&b,0,400,3000,.7,.4f,.5f);)
  FX("switch",.3,.5, kalimba(&b,0,69,.02,.5f,0); kalimba(&b,.08,76,.02,.5f,0);)
  FX("chime",1.5,.5, kalimba(&b,0,74,.6,.5f,0); flute(&b,0,74,.4,.08f,0);)
  FX("gate",.8,.55, for(int k=0;k<5;k++)noise(&b,k*.09,500,180,.12,.8f,.1f); sweep(&b,0,70,130,.6,.6f,.6f);)
  FX("splash",.6,.5, noise(&b,0,3000,500,.45,1,.03f); sweep(&b,.02,300,110,.16,.5f,.1f); sweep(&b,.16,420,800,.09,.2f,0);)
  FX("skim",.3,.45, noise(&b,0,4200,1500,.16,.9f,.03f); sweep(&b,0,520,1050,.1,.4f,.05f);)
  FX("swim",.32,.36, noise(&b,0,900,1700,.25,.7f,.3f); sweep(&b,.05,240,520,.12,.3f,0);)
  FX("stream",1.4,.6, noise(&b,0,500,4600,1.2,.9f,.3f); int q[]={74,78,81,86,90,93}; for(int k=0;k<6;k++)kalimba(&b,k*.06,q[k],.2,.18f,k*.2f-.5f);)
  FX("heal",.7,.45, kalimba(&b,0,78,.2,.4f,0); kalimba(&b,.09,81,.2,.4f,0); kalimba(&b,.18,86,.3,.4f,0);)
  FX("spit",.25,.4, sweep(&b,0,260,620,.09,.7f,.4f); noise(&b,0,1400,500,.08,.6f,.05f);)
  FX("clang",.4,.5, sweep(&b,0,240,200,.25,.6f,.9f); sweep(&b,0,610,560,.2,.3f,.5f); noise(&b,0,2500,600,.08,.6f,.02f);)
  FX("roar",1.5,.75, for(int k=0;k<3;k++)sweep(&b,k*.02,92+k*7,46,1.3,.5f,.9f); noise(&b,0,300,130,1.3,1.8f,.15f);)
  FX("crash",.9,.75, sweep(&b,0,110,34,.5,1,.6f); noise(&b,0,1400,120,.7,1.3f,.01f);)
  FX("dead",1.2,.5, int q[]={74,70,67,62}; for(int k=0;k<4;k++)kalimba(&b,k*.16,q[k],.4,.4f,0);)
  FX("ui",.16,.35, kalimba(&b,0,81,.01,.4f,0);)
  FX("skid",.25,.25, noise(&b,0,2600,1400,.22,.8f,.1f);)
  { Buf b=mk(8); float l=0,h=0; for(int i=0;i<b.n*2;i++){ float u=(float)(i%b.n)/b.n; float cu=.018f+.014f*sinf(6.283f*u*2)+.008f*sinf(6.283f*u*5); l+=(rnd()-l)*cu; h+=(l-h)*.004f; if(i>=b.n)put(&b,i,(l-h)*(1+.5f*sinf(6.283f*u*3)),.4f*sinf(6.283f*u)); } int f=SR/4; for(int i=0;i<f;i++){ float k=(float)i/f; b.l[b.n-f+i]=b.l[b.n-f+i]*(1-k)+b.l[0]*k; b.r[b.n-f+i]=b.r[b.n-f+i]*(1-k)+b.r[0]*k; } wr(dir,"a_wind",b,.3f); }
  { Buf b=mk(6); float l=0,h=0; for(int i=0;i<b.n*2;i++){ l+=(rnd()-l)*.32f; h+=(l-h)*.05f; if(i>=b.n)put(&b,i,(l-h),.2f*sinf(6.283f*(i%b.n)/b.n)); } wr(dir,"a_water",b,.3f); }
  for(int k=0;k<ns;k++) song(dir,&songs[k]);
  return 0; }
