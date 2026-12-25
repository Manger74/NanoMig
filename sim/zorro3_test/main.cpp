#include "Vtb.h"
#include "Vtb___024root.h"
#include "Vtb_tb.h"
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <vector>
// boot.bin turbo cpu32 fast cpu cacr [late]
// late: start with the defaults of sysctrl.v, the config arrives without a reset
int main(int c,char**v){ std::ifstream i(v[1],std::ios::binary); std::vector<uint8_t> B{std::istreambuf_iterator<char>(i),{}};
 auto*t=new Vtb; auto&m=t->tb->chip__DOT__mem; srand(5); for(size_t k=0;k<(1u<<24);k++)m[k]=rand();
 m[0x7f00/2]=0; uint32_t cacr=atoi(v[6]); B[0x1004]=B[0x1005]=B[0x1006]=0;B[0x1007]=cacr;
 for(size_t k=0;k+1<B.size();k+=2){uint16_t w=B[k]<<8|B[k+1]; m[(0x780000+k)/2]=w;m[(0x7c0000+k)/2]=w;}
 bool late=c>7; t->turbo=atoi(v[2]);t->cpu32=late?0:atoi(v[3]);t->fast=late?0:atoi(v[4]);t->cpu=atoi(v[5]);t->reset=t->por=1;t->rst_n=0; long n=0,rel=0,run=0; auto W=[&](uint32_t a){return (uint32_t)m[a/2]<<16|m[a/2+1];};
 for(n=0;n<150000000;n++){ int p=n%3; if(n==30)t->rst_n=1; if(t->ready&&!rel)rel=n+900; if(rel&&n==rel)t->por=0; if(rel&&n==rel+900)t->reset=0;
  if(t->running&&!t->por&&!run)run=n;
  if(late&&run&&n==run+60000){t->cpu32=atoi(v[3]);t->fast=atoi(v[4]);}
  if(p==0)t->clk28=1; if(p==2)t->clk28=0; t->clk85=1;t->eval();t->clk85=0;t->eval(); if(m[0x7f00/2]==0x1234)break; }
 printf("args turbo=%s cpu32=%s fast=%s cpu=%s cacr=%d%s: %s clk28=%ld\n",v[2],v[3],v[4],v[5],cacr,late?" late":"",m[0x7f00/2]==0x1234?"done":"TIMEOUT",n/3);
 printf(" result=%08x (0=ok) stage=%x addr=%08x got=%08x exp=%08x boards=%x\n",W(0x7f04),W(0x7f08),W(0x7f0c),W(0x7f10),W(0x7f14),W(0x7f18));
 for(uint32_t b=0;b<W(0x7f18)&&b<6;b++){printf("  board: ");for(int k=0;k<8;k++)printf("%08x ",W(0x7000+b*32+k*4));puts("");}
 printf(" resets by the core: %d, reset released for %d clocks during power on\n",t->resets,t->edges);
 if(t->edges!=2){puts(" no reset edge during power on");return 1;}
 if(t->resets!=(late?1:0)){puts(" wrong number of resets");return 1;}
 return m[0x7f00/2]!=0x1234||W(0x7f04);}
