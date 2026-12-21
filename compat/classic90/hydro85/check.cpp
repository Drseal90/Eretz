#include "basin.hpp"
#include <cstdio>
#include <cassert>
using namespace std;
static Basin sim;
static Basin::Field io;
constexpr int N=Basin::N;
float trial(int wall,int second){
    io.fill(0);
    for(int z=0;z<96;z++)for(int x=0;x<96;x++){
        int i=z*96+x;
        io[i]=wall?std::min(53.5f-x,6.f):6.f;
        io[i+9216]=5;
        io[i+18432]=wall==2?1.f:0.f;
    }
    sim.reset(io.data());
    for(int i=0;i<N*N;i++){
        float x=(i%N+.5f)/6,z=(i/N+.5f)/6;
        if(sim.bed[i]>0)sim.eta[i]=.045f*expf(-Basin::sq((x-48)/.55f)-Basin::sq((z-48)/1.45f));
        if(second && sim.bed[i]>0)sim.eta[i]+=second*.045f*expf(-Basin::sq((x-52)/.55f)-Basin::sq((z-48)/1.45f));
    }
    float peak=0,blocked=0;
    for(int j=0;j<(wall?520:100);j++){
        sim.integrate();
        if(wall?j>330:j>46)peak=max(peak,abs(sim.eta[288*N+300]));
        if(wall)blocked=max(blocked,abs(sim.eta[288*N+325]));
    }
    printf("wall %d second %d peak %.8f dry %.8f\n",wall,second,peak,blocked);
    assert(blocked==0.f);
    return peak;
}
int main(){
    float sand=trial(1,0),stone=trial(2,0);
    float single=trial(0,0),same=trial(0,1),opp=trial(0,-1);
    assert(stone>sand && sand>.00001f && same>1.5f*single && opp<.55f*single);
    puts("REFLECTION AND INTERFERENCE VERIFIED");
}
