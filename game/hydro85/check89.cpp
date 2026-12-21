#include "ocean87.hpp"
#include <cassert>
#include <fstream>
#include <iostream>
static Ocean87 sea;
static Basin basin;
static Ocean87::Force f{};
static float bed[36864],save[Ocean87::SAVE];
int main(int argc,char** argv){
    assert(argc==2);
    std::ifstream file(argv[1],std::ios::binary);
    assert(file.read((char*)bed,sizeof bed));
    sea.reset(bed);sea.stop();
    constexpr int A=Ocean87::A,K=Ocean87::MAP,L=Ocean87::META;
    int peak=0,loss=0,permanent=0;
    for(int i=0;i<2000;i++){
        f.x=i<1300?-1:0;
        f.amp=i<1300?1.95f:.012f;
        f.rain=i<1300;f.time=i*.05f;
        sea.advance(f);
        if(i==1299){
            auto before=sea.out[K+10];
            sea.state89(basin,save,false);
            sea.reset(bed);
            sea.state89(basin,save,true);
            sea.stop();
            assert(sea.out[K+10]==before);
            for(int j=0;j<Ocean87::PACK;j++)assert(sea.out[j]==save[j]);
            std::cout<<"restored at step "<<sea.steps<<"\n";
        }
        if(i%100!=99)continue;
        int eroded=0,wet=0,open=0;
        for(int j=0;j<A;j++){
            assert(std::isfinite(sea.out[K+j])&&sea.out[K+A+j]>=0);
            wet+=sea.out[K+3*A+j]>0;
            eroded+=sea.out[K+3*A+j]==2;
            open+=sea.out[K+4*A+j]>0;
        }
        peak=std::max(peak,wet);loss=std::max(loss,eroded);permanent=eroded;
        std::cout<<(i+1)/20<<"s wet "<<wet<<" submerged banks "<<eroded<<" navigable depth and clearance "<<open<<" peak erosion mass "<<sea.out[L+10]<<std::endl;
    }
    assert(loss>0&&peak>sea.out[L+15]&&permanent>0);
    std::cout<<"COAST PHYSICS 89 VERIFIED\n";
}
