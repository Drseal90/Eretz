#pragma once
#include <array>
#include <cmath>
#include <algorithm>

// Local 3D incompressible flow under each breaker. Grid coordinates: x, z,
// depth (positive down). The pressure solve uses face velocities and closed
// normal boundaries. The two-way exchange with the basin occurs at the top.
namespace surf86 {
struct Flow {
    float u=0,v=0,w=0,air=0;
    Flow operator+(Flow b)const{return {u+b.u,v+b.v,w+b.w,air+b.air};}
    Flow operator*(float a)const{return {u*a,v*a,w*a,air*a};}
};
struct Volume {
    static constexpr int S=32,L=12,K=S*S,N=K*L;
    static constexpr float dx=.2f,dt=1.f/30.f;
    std::array<Flow,N> f{},next{};
    std::array<float,N> p{},tmp{},div{};
    std::array<unsigned char,N> wet{};
    std::array<float,K> foam{},transport{};
    int serial=-1;
    float peak=0,deep=0,curl=0,air=0;
    static Flow mix(Flow a,Flow b,float t){return a*(1-t)+b*t;}
    Flow back(float x,float z,float y)const{
        x=std::clamp(x,0.f,S-1.001f);z=std::clamp(z,0.f,S-1.001f);
        y=std::clamp(y,0.f,L-1.001f);
        int i=int(x)+S*int(z)+K*int(y);
        x-=int(x);z-=int(z);y-=int(y);
        auto plane=[&](int j){return mix(mix(f[j],f[j+1],x),mix(f[j+S],f[j+S+1],x),z);};
        return mix(plane(i),plane(i+K),y);
    }
    template<class Grid> void init(const Grid &b,float x,float z,int id){
        serial=id;foam.fill(0);transport.fill(0);f.fill({});next.fill({});p.fill(0);tmp.fill(0);wet.fill(0);
        for(int j=1;j<S-1;j++)for(int i=1;i<S-1;i++){
            int a=std::clamp(int((x+(i-15.5f)*dx)*Grid::R),0,Grid::N-1);
            int c=std::clamp(int((z+(j-15.5f)*dx)*Grid::R),0,Grid::N-1);
            float d=b.bed[a+Grid::N*c]*3.7f;
            for(int l=1;l<L-1;l++)wet[i+j*S+l*K]=d>(l-1)*dx;
        }
    }
    static float sq(float a){return a*a;}
    template<class Grid> void step(Grid &b,const float* a,float t){
        float X=a[1],Z=a[2],nx=a[3],nz=a[4],force=a[6];
        float front=2.38f*(t-1.32f);
        float fall=std::max(0.f,1.f-sq((t-1.32f)/.38f));
        for(int l=1;l<L-1;l++)for(int j=1;j<S-1;j++)for(int i=1;i<S-1;i++){
            int m=i+j*S+l*K;
            if(!wet[m])continue;
            Flow c=f[m];
            auto adv=back(i-c.u*dt/dx,j-c.v*dt/dx,l-c.w*dt/dx);
            // Turbulent diffusion increases across sharp velocity gradients.
            auto diff=f[m-1]+f[m+1]+f[m-S]+f[m+S]+f[m-K]+f[m+K];
            float nu=std::min(.032f,.006f+.008f*(std::abs(f[m+1].v-f[m-1].v)+std::abs(f[m+K].u-f[m-K].u)));
            Flow q=adv*(.989f-6*nu)+diff*nu;
            q.air=std::max(0.f,q.air*.976f+.061f*(f[m+K].air-c.air));
            float x=(i-15.5f)*dx,z=(j-15.5f)*dx,d=(l-1)*dx;
            float r=x*nx+z*nz-front,h=x*nz-z*nx;
            float along=std::max(0.f,1-sq(h/2.8f));
            float skin=std::max(0.f,1-d/1.9f);
            float drive=force*along*skin;
            float plunge=drive*fall*std::max(0.f,1-sq((r-.12f)/.64f));
            float orbit=drive*std::max(0.f,1-sq(r/1.36f));
            float shear=.32f*orbit*(.78f-d);
            q.u+=nx*shear;q.v+=nz*shear;
            q.w+=.53f*plunge+.27f*r*orbit;
            if(plunge>.001f){
                float eddy=std::sin(7*h+3.6f*d+5*t)*plunge*.16f;
                q.u+=nz*eddy;q.v-=nx*eddy;
                q.air=std::min(1.f,q.air+.34f*plunge);
            }
            if(l==1){
                int g=std::clamp(int((X+x)*Grid::R),0,Grid::N-1)+Grid::N*std::clamp(int((Z+z)*Grid::R),0,Grid::N-1);
                q.u+=.055f*b.u[g];q.v+=.055f*b.v[g];
            }
            if(!wet[m+1])q.u=0;if(!wet[m+S])q.v=0;if(!wet[m+K])q.w=0;
            next[m]=q;
        }
        for(int m=K;m<N-K;m++)if(wet[m]){
            auto c=next[m];
            div[m]=c.u-next[m-1].u+c.v-next[m-S].v+c.w-next[m-K].w;
        }
        auto *src=p.data(),*dst=tmp.data();
        for(int pass=0;pass<10;pass++){
            for(int m=K;m<N-K;m++)if(wet[m]){
                float sum=0;
                for(int k:{-1,1,-S,S,-K,K})sum+=wet[m+k]?src[m+k]:src[m];
                dst[m]=(sum-div[m])/6.f;
            }
            std::swap(src,dst);
        }
        peak=deep=curl=air=0;
        for(int m=K;m<N-K;m++)if(wet[m]){
            auto c=next[m];
            auto fix=[&](float v,int d){return wet[m+d]?std::clamp(v+p[m]-p[m+d],-3.f,3.f):0.f;};
            c.u=fix(c.u,1);c.v=fix(c.v,S);c.w=fix(c.w,K);f[m]=c;
            peak=std::max(peak,std::abs(c.w));
            air=std::max(air,c.air);
            if(m>=5*K)deep=std::max(deep,std::abs(c.w));
            curl=std::max(curl,std::abs(c.u-f[m-K].u-c.w+f[m-1].w)/dx);
        }
        // Advect floating foam separately. Plunging bubbles persist below the
        // interface and replenish the foam as they rise in the return flow.
        for(int j=1;j<S-1;j++)for(int i=1;i<S-1;i++){
            int m=i+j*S;
            if(!wet[m+K])continue;
            auto c=f[m+K];
            float x=std::clamp(i-c.u*dt/dx,.01f,S-1.01f);
            float z=std::clamp(j-c.v*dt/dx,.01f,S-1.01f);
            int l=int(x)+int(z)*S;
            x-=int(x); z-=int(z);
            float prev=(1-z)*((1-x)*foam[l]+x*foam[l+1])+z*((1-x)*foam[l+S]+x*foam[l+S+1]);
            float surf=.25f*c.air+.085f*f[m+2*K].air+.034f*f[m+3*K].air;
            transport[m]=std::min(1.f,prev*.964f+surf);
        }
        foam=transport;
    }
    template<class Grid> void run(Grid &b,float *a,float* out,int steps){
        for(int i=0;i<7;i++)if(!std::isfinite(a[i])||std::abs(a[i])>1000000.f)return;
        if(a[0]<=0){serial=-1;return;}
        if(serial!=int(a[0]))init(b,a[1],a[2],int(a[0]));
        for(int j=steps-1;j>=0;j--)step(b,a,a[5]-j*dt);
        for(int i=0;i<K;i++){
            Flow top=f[i+K];
            out[4*i]=top.u;out[4*i+1]=top.v;out[4*i+2]=top.w;
            out[4*i+3]=std::min(1.f,foam[i]+.39f*top.air+.22f*f[i+2*K].air);
        }
        a[7]=peak;a[8]=deep;a[9]=curl;a[10]=air;
    }
};
static Volume pool[8];
template<class Grid> void update(Grid &basin,float* data){
    int steps=std::isfinite(data[1])?int(std::clamp(data[1],0.f,12.f)):0;
    for(int j=0;j<8;j++)pool[j].run(basin,data+4+j*12,data+128+j*4096,steps);
}
}
