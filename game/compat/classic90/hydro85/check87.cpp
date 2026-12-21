#include "ocean87.hpp"
#include <cassert>
#include <fstream>
#include <iostream>
static Ocean87 sea;
static Ocean87::Force f{};
static float bed[36864];
int main(int argc,char** argv){
    assert(argc==2);
    std::ifstream file(argv[1],std::ios::binary);
    assert(file.read((char*)bed,27648*sizeof(float)));
    sea.reset(bed);
    sea.stop();
    constexpr int N=Ocean87::N,S=N*N;
    std::cout<<"Water columns "<<sea.water.size()<<" wet voxels "<<sea.wet.size()<<"\n";
    assert(sea.wet.size()>sea.water.size()*2);
    for(int n=0;n<2400;n++){
        f.time=.05f*n;
        f.x=n<100?0:n<700?-1:.35f;
        f.z=n<700?0:.88f;
        f.amp=n<100?.015f:1.93f;
        sea.advance(f);
        if(n%100!=99)continue;
        double e=0,spin=0,mean=0;
        float peak=0;
        int regions=0;
        for(int i:sea.wet){
            auto v=sea.v[i];
            assert(std::isfinite(v.x+v.z+v.y+v.c));
            assert((sea.inv[i+1]||!v.x)&&(sea.inv[i+N]||!v.z)&&(sea.inv[i+S]||!v.y));
            peak=std::max({peak,std::abs(v.x),std::abs(v.y),std::abs(v.z)});
            e+=v.x*v.x+v.z*v.z+v.y*v.y;
            if(i>=3*S){
                spin+=std::abs(sea.v[i+1].z-sea.v[i-1].z-sea.v[i+N].x+sea.v[i-N].x);
                if(std::abs(v.y)>.0001f)regions|=1<<((i%N)/48+4*((i%S)/N/48));
            }
        }
        for(int j:sea.water)mean+=sea.height[j];
        std::cout<<(n+1)/20<<"s RMS "<<std::sqrt(e/sea.wet.size())<<" max V "<<peak<<" mean H "<<mean/sea.water.size()<<" max H "<<sea.out[Ocean87::META+4]<<" deep W "<<sea.out[Ocean87::META+5]<<" deep curl L1 "<<spin<<" regions "<<__builtin_popcount(regions)<<std::endl;
        assert(peak<1.6f&&sea.out[Ocean87::META+4]<.38f);
        if(n>200)assert(spin>1&&__builtin_popcount(regions)>4);
    }
    std::cout<<"PASS 2400 steps, wind reversal, no flux through solid faces\n";
}
