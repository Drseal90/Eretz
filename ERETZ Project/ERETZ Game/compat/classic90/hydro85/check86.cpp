#include "basin.hpp"
#include "volume86.hpp"
#include <cassert>
#include <cstdio>
#include <chrono>
static Basin b;
int main(int argc,char** argv){
    FILE* dump=argc==2?fopen(argv[1],"wb"):nullptr;
    using namespace surf86;
    auto& v=pool[0];
    b.bed.fill(.72f);
    for(int i=0;i<Basin::count;i++) if(i%Basin::N>=Basin::N/2+6)b.bed[i]=0;
    v.init(b,48,48,1);
    float cfg[12]={1,48,48,.8f,.6f,0,1};
    float deep=0,foam=0,curl=0,dry=0,under=0;
    double before=0,after=0;
    auto t=std::chrono::steady_clock::now();
    for(int frame=0;frame<120;frame++){
        v.step(b,cfg,frame/30.f);
        if(dump) for(int slice:{9,15,21}) for(int y=1;y<=10;y++) for(int x=1;x<=30;x++){
            auto a=v.f[y*Volume::K+slice*32+x];
            for(float speed:{a.u,a.v,a.w})fputc(std::clamp(128+int(speed*42),0,255),dump);
            fputc(int(255*a.air),dump);
        }
        deep=std::max(deep,v.deep);foam=std::max(foam,v.air);curl=std::max(curl,v.curl);
        for(int i=Volume::K;i<Volume::N-Volume::K;i++){
            auto f=v.f[i];
            assert(std::isfinite(f.u+f.v+f.w+f.air));
            if(!v.wet[i])dry=std::max(dry,std::abs(f.w)+std::abs(f.u)+std::abs(f.v)+std::abs(f.air));
            if(i>=4*Volume::K)under=std::max(under,f.air);
            float residual=f.u-v.f[i-1].u+f.v-v.f[i-Volume::S].v+f.w-v.f[i-Volume::K].w;
            if(v.wet[i]){before+=v.div[i]*v.div[i];after+=residual*residual;}
        }
    }
    if(dump)fclose(dump);
    double ms=std::chrono::duration<double,std::milli>(std::chrono::steady_clock::now()-t).count()/120;
    printf("vertical %.4f curl %.4f foam %.4f air below %.4f dry %.4f divergence ratio %.4f ms/step %.3f\n",deep,curl,foam,under,dry,sqrt(after/before),ms);
    assert(deep>.05 && curl>.5 && foam>.1 && under>.001 && dry==0 && after<before);
    puts("VOLUME 86 VERIFIED");
}
