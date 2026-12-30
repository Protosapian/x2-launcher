#include <math.h>
void tri(float*z,unsigned char*im,int W,int H,const float*v,const unsigned char*c,int n){
 for(int t=0;t<n;t++){const float*a=v+t*9,*b=a+3,*d=a+6;
  if(a[2]<=0||b[2]<=0||d[2]<=0)continue;
  float A=(b[0]-a[0])*(d[1]-a[1])-(b[1]-a[1])*(d[0]-a[0]);if(fabsf(A)<1e-6)continue;
  int x0=fmaxf(0,floorf(fminf(a[0],fminf(b[0],d[0])))),x1=fminf(W-1,ceilf(fmaxf(a[0],fmaxf(b[0],d[0])))),y0=fmaxf(0,floorf(fminf(a[1],fminf(b[1],d[1])))),y1=fminf(H-1,ceilf(fmaxf(a[1],fmaxf(b[1],d[1]))));
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f;
   float w1=((px-a[0])*(d[1]-a[1])-(py-a[1])*(d[0]-a[0]))/A,w2=((b[0]-a[0])*(py-a[1])-(b[1]-a[1])*(px-a[0]))/A,w0=1-w1-w2;
   if(w0<-1e-4||w1<-1e-4||w2<-1e-4)continue;
   float q=w0/a[2]+w1/b[2]+w2/d[2];int i=y*W+x;if(q>z[i]){z[i]=q;im[i*3]=c[t*3];im[i*3+1]=c[t*3+1];im[i*3+2]=c[t*3+2];}}}
}
