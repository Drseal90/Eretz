#pragma once
#include <algorithm>
#include <cmath>
#include <array>
#include <vector>

// Nonlinear shallow water on a staggered grid. eta is the surface anomaly,
// u and v are velocities on the east and south faces. Game units: cells, seconds.
struct Basin {
    static constexpr int R=6,N=96*R,count=N*N;
    static constexpr float dt=1.f/48,dx=1.f/R,k=dt/dx,g=2.55f;
    using Field=std::array<float,count>;
    Field bed{},eta{},drag{},u{},v{},un{},vn{},qx{},qz{},mx{},mz{},cx{},cz{};
    std::vector<std::pair<int,int>> runs;
    double credit=0;
    static float sq(float a){return a*a;}
    static float sample(const float* a,int x,int z){
        float fx=std::clamp((x+.5f)/R-.5f,0.f,94.999f),fz=std::clamp((z+.5f)/R-.5f,0.f,94.999f);
        int i=int(fz)*96+int(fx);fx-=int(fx);fz-=int(fz);
        return (1-fz)*((1-fx)*a[i]+fx*a[i+1])+fz*((1-fx)*a[i+96]+fx*a[i+97]);
    }
    void reset(const float* map){
        credit=0;runs.clear();
        for(Field* f:{&eta,&bed,&u,&v,&un,&vn,&qx,&qz,&mx,&mz,&cx,&cz})f->fill(0);
        for(int z=1;z<N-1;z++){
            int begin=-1;
            for(int x=1;x<N;x++){
                int i=z*N+x;
                float shore=sample(map,x,z);
                if(shore>.025f && x<N-1){
                    if(begin<0)begin=i;
                    float d=std::max(0.f,sample(map+9216,x,z));
                    float rock=std::clamp(sample(map+18432,x,z),0.f,1.f);
                    // Scaled effective depth of the surface layer in deep water.
                    bed[i]=.18f+.58f*d/(d+2.5f);
                    float outside=std::max(0.f,1-std::min({x,z,N-1-x,N-1-z})/(R*4.f));
                    float beach=std::max(0.f,1-shore/1.25f);
                    drag[i]=std::exp(-dt*(.19f+7*sq(outside)+sq(beach)*(2.65f-2.53f*rock)));
                }else if(begin>=0){runs.emplace_back(begin,i);begin=-1;}
            }
        }
        for(auto [a,b]:runs)for(int i=a;i<b;i++){
            mx[i]=bed[i+1]>0?drag[i]:0;
            mz[i]=bed[i+N]>0?drag[i]:0;
        }
    }
    // A moving submerged hull displaces water at its leading end and leaves
    // a drawdown astern. Normalize each footprint to preserve displaced volume.
    void displace(float x,float z,float ax,float az,float length,float beam,float volume){
        if(!(x>=0&&z>=0&&x<=96&&z<=96))return;
        int cx=int(x*R),cz=int(z*R),r=int(length*R)+2;
        int ids[625],n=0;float weights[625],sum=0;
        for(int j=std::max(1,cz-r);j<=std::min(N-2,cz+r);j++)
        for(int i=std::max(1,cx-r);i<=std::min(N-2,cx+r);i++){
            int p=j*N+i;
            if(!bed[p])continue;
            float X=(i+.5f)*dx-x,Z=(j+.5f)*dx-z;
            float d=sq((X*ax+Z*az)/length)+sq((X*az-Z*ax)/beam);
            if(d>=1)continue;
            ids[n]=p;weights[n]=sq(1-d);sum+=weights[n++];
        }
        if(sum<1.f)return;
        float scale=volume*R*R/sum;
        for(int j=0;j<n;j++)eta[ids[j]]+=scale*weights[j];
    }
    static float advect(const float* f,int i,float x,float z){
        return x*(x>0?f[i]-f[i-1]:f[i+1]-f[i])+z*(z>0?f[i]-f[i-N]:f[i+N]-f[i]);
    }
    void integrate(){
        for(auto [a,b]:runs)for(int i=a;i<b;i++){
            float X=u[i],Z=v[i];
            float vz=.25f*(Z+v[i+1]+v[i-N]+v[i-N+1]);
            float ux=.25f*(X+u[i-1]+u[i+N]+u[i+N-1]);
            // Advection by the slowly varying background current from the volume.
            float ax=cx[i],az=cz[i];
            float U=X-k*(g*(eta[i+1]-eta[i])+advect(u.data(),i,X+ax,vz+az));
            float V=Z-k*(g*(eta[i+N]-eta[i])+advect(v.data(),i,ux+ax,Z+az));
            U=un[i]=mx[i]*std::clamp(U,-.85f,.85f);
            V=vn[i]=mz[i]*std::clamp(V,-.85f,.85f);
            // Shared face fluxes. A dry neighbour has zero normal flux.
            float H=bed[i]+eta[i];
            qx[i]=U*.5f*(H+bed[i+1]+eta[i+1])+mx[i]*ax*eta[ax>0?i:i+1]+.021f*mx[i]*(eta[i]-eta[i+1]);
            qz[i]=V*.5f*(H+bed[i+N]+eta[i+N])+mz[i]*az*eta[az>0?i:i+N]+.021f*mz[i]*(eta[i]-eta[i+N]);
        }
        for(auto [a,b]:runs)for(int i=a;i<b;i++){
            float h=eta[i]-k*(qx[i]-qx[i-1]+qz[i]-qz[i-N]);
            eta[i]=drag[i]*std::clamp(h,-.135f,.155f);
            u[i]=un[i];v[i]=vn[i];
        }
    }
    void run(float* data){
        // Header: duration (negative resets), number of 6-float path segments.
        if(data[0]==-2.f){eta.fill(0);u.fill(0);v.fill(0);credit=0;}
        else if(data[0]<0){reset(data+2);}
        else if(std::isfinite(data[0])&&std::isfinite(data[1])){
            credit+=std::min(.5f,data[0]);
            int steps=int((credit+1e-7)*48);
            credit-=steps/48.;
            int sources=int(std::clamp(data[1],0.f,128.f));
            for(int j=0;j<steps;j++){
                for(int n=0;n<sources;n++){
                    auto p=data+2+n*6;
                    float X=p[2]-p[0],Z=p[3]-p[1],len=std::sqrt(sq(X)+sq(Z));
                    if(!(len>1e-6f && len<4.f && std::isfinite(p[5])))continue;
                    if(p[4]>1.5f){
                        if(!j){
                            displace(p[0],p[1],1,0,1.55f,1.55f,.16f);
                            displace(p[0],p[1],1,0,.95f,.95f,-.16f);
                        }
                        continue;
                    }
                    bool raft=p[4]>.5f;
                    float vol=(raft?.048f:.092f)*std::clamp(p[5],0.f,1.f);
                    for(int t=0;t<2;t++){
                        float f=(j+t)/float(steps);
                        displace(p[0]+X*f,p[1]+Z*f,X/len,Z/len,raft?.88f:1.46f,raft?.68f:.55f,vol*(t?1:-1));
                    }
                }
                integrate();
            }
        }
        std::copy(eta.begin(),eta.end(),data);
    }
};
