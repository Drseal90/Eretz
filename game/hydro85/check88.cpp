#include "ocean87.hpp"
#include <fstream>
#include <iostream>
#include <cassert>
static Ocean87 sea;
static Ocean87::Force f{};
static float bed[36864];
int main(int argc,char** argv){
    assert(argc==2);
    std::ifstream file(argv[1],std::ios::binary);
    assert(file.read((char*)bed,sizeof bed));
    sea.reset(bed);sea.stop();
    constexpr int S=Ocean87::S,N=Ocean87::N,M=Ocean87::META;
    float maximum=0,peak=0;
    double start=0;
    for(int n=0;n<2000;n++){
        bool storm=n>=100&&n<1400;
        f.time=.05f*n;f.x=storm?(n<710?-1:.6f):0;
        f.z=storm&&n>=710?.8f:0;
        f.amp=storm?1.95f:.016f;f.rain=storm;f.sun=storm?.18f:1;
        sea.advance(f);
        maximum=std::max(maximum,sea.out[M+9]);
        peak=std::max(peak,sea.out[M+12]);
        if(n%100!=99)continue;
        float tmin=100,tmax=-100,smin=100,smax=0,deposition=0;
        double strat=0;
        for(int i:sea.wet){
            auto q=sea.fluid[i];auto v=sea.v[i];
            assert(std::isfinite(q.heat+q.salt+q.sand+q.silt+v.x+v.y+v.z));
            assert(q.silt>=-1e-6f&&q.sand>=-1e-6f);
            assert((sea.inv[i+1]||!v.x)&&(sea.inv[i+N]||!v.z)&&(sea.inv[i+S]||!v.y));
            tmin=std::min(tmin,q.heat);tmax=std::max(tmax,q.heat);
            smin=std::min(smin,q.salt);smax=std::max(smax,q.salt);
        }
        for(int j:sea.water){
            strat+=sea.fluid[j+S].heat-sea.fluid[j+S*sea.layers[j]].heat;
            deposition+=std::max(0.f,sea.bedChange[j]);
        }
        for(int j:sea.strand){
            assert(sea.flood[j]>=0&&sea.flood[j]<1);
            if(sea.flood[j]>.002f){
                auto a=sea.sheet[j];assert(a.heat>0&&a.heat<45&&a.salt>=0&&a.salt<42);
            }
        }
        std::cout<<(n+1)/20<<"s T "<<tmin<<".."<<tmax<<" salinity "<<smin<<".."<<smax<<" deltaT "<<strat/sea.water.size()<<" humidity "<<sea.humidity<<" feedback "<<sea.feedback<<" flooded "<<sea.out[M+9]<<" erosion "<<sea.out[M+10]<<" rock "<<sea.out[M+13]<<" suspended "<<sea.out[M+11]<<" deposited "<<deposition<<" dissipation "<<sea.out[M+12]<<" maxH "<<sea.out[M+4]<<std::endl;
        assert(tmin>0&&tmax<45&&smin>=0&&smax<42);
        if(n==99)start=sea.out[M+9];
    }
    assert(maximum>start&&sea.out[M+9]<maximum&&peak>0&&sea.out[M+13]>0&&sea.out[M+11]>0);
    std::cout<<"PASS: storm, reversal and recession. Peak inundation "<<maximum<<" square cells.\n";
}
