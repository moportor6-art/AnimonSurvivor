// Rasteriza triángulos (x, y, z) en una rejilla cenital: altura máxima y si la superficie más alta es agua.
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
int main(int argc, char** argv){
  // args: tris.bin flags.bin n x0 z0 cel W H out_h.bin out_w.bin
  FILE* f=fopen(argv[1],"rb"); int n=atoi(argv[3]); float* T=malloc(sizeof(float)*9*n); fread(T,4,9*n,f); fclose(f);
  unsigned char* F=malloc(n); f=fopen(argv[2],"rb"); fread(F,1,n,f); fclose(f);
  float x0=atof(argv[4]), z0=atof(argv[5]), cel=atof(argv[6]); int W=atoi(argv[7]), H=atoi(argv[8]);
  float* Hh=malloc(sizeof(float)*W*H); unsigned char* Wt=calloc(W*H,1);
  for(int i=0;i<W*H;i++) Hh[i]=-1e9f;
  for(int t=0;t<n;t++){
    float* p=T+9*t; float ax=p[0],ay=p[1],az=p[2],bx=p[3],by=p[4],bz=p[5],cx=p[6],cy=p[7],cz=p[8];
    float mnx=fminf(ax,fminf(bx,cx)),mxx=fmaxf(ax,fmaxf(bx,cx)),mnz=fminf(az,fminf(bz,cz)),mxz=fmaxf(az,fmaxf(bz,cz));
    int i0=(int)floorf((mnx-x0)/cel), i1=(int)floorf((mxx-x0)/cel), j0=(int)floorf((mnz-z0)/cel), j1=(int)floorf((mxz-z0)/cel);
    if(i1<0||j1<0||i0>=W||j0>=H) continue;
    if(i0<0)i0=0; if(j0<0)j0=0; if(i1>=W)i1=W-1; if(j1>=H)j1=H-1;
    float d=(bz-cz)*(ax-cx)+(cx-bx)*(az-cz); if(fabsf(d)<1e-9f) continue;
    for(int j=j0;j<=j1;j++) for(int i=i0;i<=i1;i++){
      float px=x0+(i+0.5f)*cel, pz=z0+(j+0.5f)*cel;
      float l1=((bz-cz)*(px-cx)+(cx-bx)*(pz-cz))/d, l2=((cz-az)*(px-cx)+(ax-cx)*(pz-cz))/d, l3=1-l1-l2;
      if(l1<-1e-4f||l2<-1e-4f||l3<-1e-4f) continue;
      float y=l1*ay+l2*by+l3*cy; int k=j*W+i;
      if(y>Hh[k]){ Hh[k]=y; Wt[k]=F[t]; }
    }
  }
  f=fopen(argv[9],"wb"); fwrite(Hh,4,W*H,f); fclose(f); f=fopen(argv[10],"wb"); fwrite(Wt,1,W*H,f); fclose(f);
  return 0;
}
