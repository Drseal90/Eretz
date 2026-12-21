#pragma once
#include "basin.hpp"
#include <mutex>
#include <thread>
#include <condition_variable>
#include <chrono>

// Staggered velocities on east, south and lower faces; y increases down.
// Surface pressure is imposed in the ghost layer. Effective vertical
// scale is compressed to keep the full bathymetry on a uniform mesh.
struct Ocean87 {
    static constexpr int N=192,S=N*N,L=12,M=(L+2)*S;
    static constexpr float dt=.05f,h=.5f,k=dt/h;
    struct Vec {float x=0,z=0,y=0,c=0;
        Vec operator+(Vec b)const{return {x+b.x,z+b.z,y+b.y,c+b.c};}
        Vec operator*(float f)const{return {x*f,z*f,y*f,c*f};}
    };
    struct Force {float x,z,amp,time,rain=0,sun=.65f; std::array<Vec,S> wake;};
    using Grid=std::array<float,M>;
    Grid pressure{},temp{},rhs{},inv{};
    std::array<Vec,M> v{},adv{};
    std::array<float,S> height{},foam{},edge{},stone{},spring{};
    std::array<int,S> layers{};
    std::vector<int> water,wet;
    #include "environment88.inc"
    #include "coast89.inc"
    Force inbox{},input{};
    std::mutex lock;
    std::condition_variable cv;
    std::thread worker;
    bool closing=false;
    int pending=0,steps=0;
    float credit=0;
    void stop(){
        {std::lock_guard<std::mutex> l(lock);closing=true;}
        cv.notify_one();
        if(worker.joinable())worker.join();
    }
    ~Ocean87(){stop();}
    void reset(const float* map){
        stop(); closing=false;pending=steps=0;credit=0;
        wet.clear();water.clear();height.fill(0);foam.fill(0);layers.fill(0);
        v.fill({});adv.fill({});pressure.fill(0);temp.fill(0);inv.fill(0);
        published.fill(0);out.fill(0);
        for(int z=1;z<N-1;z++)for(int x=1;x<N-1;x++){
            int i=z*N+x;
            auto sample=[&](int a){return Basin::sample(map+9216*a,3*x+1,3*z+1);};
            if(sample(0)<=.025f)continue;
            float d=std::max(0.f,sample(1));
            layers[i]=std::min(L,2+int(12*d/(d+6)));
            edge[i]=std::max(0.f,1-std::min({x-1,z-1,N-2-x,N-2-z})/9.f);
            stone[i]=sample(2);
            float dx=x*h+.25f-69.5f,dz=z*h+.25f-5.5f;
            spring[i]=std::max(0.f,1-(dx*dx+dz*dz)*.5f);
            water.push_back(i);
            for(int j=1;j<=layers[i];j++)inv[i+j*S]=1;
        }
        for(int i=S;i<M-S;i++)if(inv[i]){
            wet.push_back(i);
            inv[i]=1.f/((inv[i-1]>0)+(inv[i+1]>0)+(inv[i-N]>0)+(inv[i+N]>0)+1+(inv[i+S]>0));
        }
        setup88(map);
        std::copy_n(map,A,baseShore.begin());std::copy_n(map+A,A,baseDepth.begin());
        draft.fill(0);shore89();published=out;
        start89();
    }
    void start89(){
        worker=std::thread([this]{
            std::unique_lock<std::mutex> l(lock);
            for(;;){
                cv.wait(l,[this]{return closing||pending;});
                if(closing)return;
                --pending;input=inbox;input.time-=pending*dt;
                l.unlock();
                auto start=std::chrono::steady_clock::now();
                advance(input);
                out[META+3]=std::chrono::duration<float,std::milli>(std::chrono::steady_clock::now()-start).count();
                l.lock();published=out;
            }
        });
    }
    void exchange(Basin &b,float *a){
        credit=std::min(.2f,credit+a[1]);
        std::lock_guard<std::mutex> l(lock);
        if(credit>=dt){
            inbox.x=a[2];inbox.z=a[3];inbox.amp=a[4];inbox.time=a[5];inbox.rain=a[6];inbox.sun=a[7];
            for(int i:water){
                int j=(3*(i/N)+1)*Basin::N+3*(i%N)+1;
                inbox.wake[i]={b.u[j],b.v[j],b.eta[j],0};
            }
            for(auto range:b.runs)for(int j=range.first;j<range.second;j++){
                int a=4*((j/Basin::N)/3*N+(j%Basin::N)/3);
                b.cx[j]=std::clamp(published[a],-.45f,.45f);
                b.cz[j]=std::clamp(published[a+1],-.45f,.45f);
            }
            while(credit>=dt&&pending<3){credit-=dt;++pending;}
            cv.notify_one();
        }
        std::copy(published.begin(),published.end(),a);
    }
    static Vec mix(Vec a,Vec b,float t){return a*(1-t)+b*t;}
    Vec plane(int i,float x,float z)const{
        return mix(mix(v[i],v[i+1],x),mix(v[i+N],v[i+N+1],x),z);
    }
    void advance(const Force &f){
        for(int i:water){
            float x=(i%N)*h,z=(i/N)*h;
            float swell=.045f*f.amp*(std::sin(.76f*x+.39f*z+1.45f*f.time)
                         +.46f*std::sin(.26f*x-.51f*z+.98f*f.time));
            float tide=.037f*std::sin(.12271846f*f.time);
            height[i]+=.0018f*spring[i]+.135f*edge[i]*(swell+tide-height[i]);
            pressure[i]=temp[i]=Basin::g*height[i];
            adv[i].y=.989f*v[i].y;
        }
        for(int i:wet){
            int j=i%S,d=i/S;
            Vec a=v[i];
            float x=-.5f*k*(a.x+v[i-1].x),z=-.5f*k*(a.z+v[i-N].z),y=-.5f*k*(a.y+v[i-S].y);
            int b=i-(x<0)-N*(z<0)-S*(y<0);
            x+=x<0;z+=z<0;y+=y<0;
            Vec q=mix(plane(b,x,z),plane(b+S,x,z),y);
            // Eddy diffusion grows with local shear; bottom friction and sponge.
            Vec nb=v[i-1]+v[i+1]+v[i-N]+v[i+N]+v[i-S]+v[i+S];
            float mu=.009f+.034f*std::min(1.f,std::abs(v[i+N].x-v[i-N].x)+std::abs(v[i+1].z-v[i-1].z)+std::abs(v[i+S].x-v[i-S].x));
            q=q*(1-6*mu)+nb*mu;
            float drag=.998f-.033f*edge[j]-(inv[i+S]?0:.026f);
            if(d==1){
                Vec w=f.wake[j];
                float gust=.012f+.004f*std::sin((j%N)*.27f+(j/N)*.35f-1.7f*f.time);
                gust*=(.42f+.036f*layers[j])*(1+feedback-.08f*humidity);
                q.x+=gust*f.x+.077f*w.x;q.z+=gust*f.z+.077f*w.z;
                q.y+=.06f*w.y;
            }
            // Entrained air is transported by the same 3D flow and rises.
            q.c=.967f*q.c+.014f*v[i+S].c;
            q.y+=buoyancy88(i)-.009f*q.c;
            adv[i]={inv[i+1]?q.x*drag:0,inv[i+N]?q.z*drag:0,inv[i+S]?q.y*drag:0,q.c};
        }
        for(int i:wet)rhs[i]=(adv[i-1].x-adv[i].x+adv[i-N].z-adv[i].z+adv[i-S].y-adv[i].y)/k;
        auto relax=[&](const Grid &p,Grid &r){
            for(int i:wet)r[i]=.25f*p[i]+.75f*inv[i]*(rhs[i]+p[i-1]+p[i+1]+p[i-N]+p[i+N]+p[i-S]+p[i+S]);
        };
        for(int n=0;n<6;++n){relax(pressure,temp);relax(temp,pressure);}
        auto limit=[](float u){return std::clamp(u,-1.6f,1.6f);};
        for(int i:wet){
            auto face=[&](float u,int n){return inv[i+n]?limit(u+k*(pressure[i]-pressure[i+n])):0.f;};
            v[i]={face(adv[i].x,1),face(adv[i].z,N),face(adv[i].y,S),adv[i].c};
        }
        float peak=0,deep=0;
        for(int j:water){
            int i=j+S,b=j+S*std::max(2,(layers[j]*3)/4);
            v[j].y=limit(adv[j].y+k*(pressure[j]-pressure[i]));
            height[j]=std::clamp(.996f*height[j]-dt*v[j].y,-.38f,.38f);
            float spin=v[i+1].z-v[i-1].z-v[i+N].x+v[i-N].x;
            float crush=std::abs(v[j].y)+.43f*std::abs(spin)+.6f*std::abs(f.wake[j].y);
            foam[j]=std::min(1.f,.949f*foam[j]+.31f*std::max(0.f,crush-.055f)*(1+stone[j]));
            v[i].c=std::max(v[i].c,foam[j]);
            int a=j*4;
            out[a]=v[i].x;out[a+1]=v[i].z;out[a+2]=height[j];out[a+3]=foam[j];
            a+=4*S;
            out[a]=v[b].x;out[a+1]=v[b].z;out[a+2]=v[b].y;out[a+3]=v[b].c;
            peak=std::max(peak,std::abs(height[j]));deep=std::max(deep,std::abs(v[b].y));
        }
        weather88(f);advance89();
        for(int j:water){out[4*j+2]=height[j];out[4*j+3]=foam[j];}
        out[META]=++steps;out[META+1]=water.size();out[META+2]=wet.size();
        out[META+4]=peak;out[META+5]=deep;
    }
};
