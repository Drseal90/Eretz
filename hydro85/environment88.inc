// Included inside Ocean87. All arrays except the output snapshot belong to the solver thread.
static constexpr int META=16*S;
struct Matter {
    float heat,salt,sand,silt;
    Matter operator+(Matter a)const{return {heat+a.heat,salt+a.salt,sand+a.sand,silt+a.silt};}
    Matter operator-(Matter a)const{return {heat-a.heat,salt-a.salt,sand-a.sand,silt-a.silt};}
    Matter operator*(float a)const{return {heat*a,salt*a,sand*a,silt*a};}
};
std::array<Matter,M> fluid{},increment{};
using Plane=std::array<float,S>;
Plane beach{},elev{},bedChange{},depth{},flood{},delta{},energy{},breaking{},crest{},runup{},coastRock{};
std::vector<int> strand;
std::array<Matter,S> sheet{},exchange88{};
float humidity=.62f,air=24,feedback=0,evap=0;
static float unit(float a){return std::clamp(a,0.f,1.f);}
void setup88(const float* map){
    humidity=.62f;air=24;feedback=evap=0;
    strand.clear(); sheet.fill({25,37.3f,0,0});fluid.fill({});bedChange.fill(0);flood.fill(0);energy.fill(0);breaking.fill(0);crest.fill(0);runup.fill(0);
    for(int j=0;j<S;j++){
        int x=j%N,z=j/N;
        auto read=[&](int a){return Basin::sample(map+a*9216,x*3+1,z*3+1);};
        beach[j]=read(0);
        depth[j]=std::max(.04f,read(1));
        coastRock[j]=unit(read(2));
        // A graded beach on the originally flat platform, shared with terrain rendering.
        float ramp=unit(-beach[j]*.76f)*unit((2.65f+beach[j])*.82f);
        float berm=.083f*ramp*ramp*unit(1.f-read(3)*3.f);
        elev[j]=std::max(.004f,read(3))+berm;
        if(!layers[j])out[12*S+j*4]=berm;
        if(!layers[j]&&beach[j]>-3.6f&&beach[j]<=.025f&&x>0&&z>0&&z<N-1&&x<N-1)
            strand.push_back(j);
        float south=z*.5f+.25f;
        float axis=67.4f+2.25f*std::cos((south-5)*.42f)+.47f*std::sin(.87f*south);
        float river=unit((29-south)/7)*unit(4-std::abs(x*.5f+.25f-axis));
        for(int d=1;d<=layers[j];d++){
            float t=(d-1.f)/(L-1);
            fluid[j+S*d]={25-6*t-3*river,(37.3f+.8f*t)*(1-.985f*river),0,0};
        }
    }
}
// Pairwise fluxes across positive faces only. Closed walls exchange nothing.
void transfer88(int i,int b,float speed,float mix,float fall){
    if(!inv[b])return;
    Matter a=fluid[i],c=fluid[b];
    Matter flux=(speed>0?a:c)*(k*speed)+(a-c)*mix;
    flux.sand+=fall*a.sand;flux.silt+=fall*.13f*a.silt;
    increment[i]=increment[i]-flux;increment[b]=increment[b]+flux;
    // Correct the advected intensive variables for the residual divergence
    // of the finite iteration projection, keeping uniform heat and salt uniform.
    increment[i].heat+=k*speed*a.heat;increment[b].heat-=k*speed*c.heat;
    increment[i].salt+=k*speed*a.salt;increment[b].salt-=k*speed*c.salt;
}
float buoyancy88(int i) const{
    auto a=fluid[i];
    return .00014f*(a.salt-37.5f)-.000046f*(a.heat-23)+.006f*(a.silt+a.sand);
}
void weather88(const Force& f){
    float speed=std::sqrt(f.x*f.x+f.z*f.z);
    float storm=unit((f.amp-1.25f)*1.55f);
    float flux=0,mean=0,loss=0;
    delta.fill(0);exchange88.fill({});
    for(int i:wet)increment[i]={};
    for(int i:wet){
        float diffusion=.0018f+.009f*v[i].c;
        transfer88(i,i+1,v[i].x,diffusion,0);
        transfer88(i,i+N,v[i].z,diffusion,0);
        transfer88(i,i+S,v[i].y,diffusion+.009f*breaking[i%S],.036f);
    }
    for(int i:wet)fluid[i]=fluid[i]+increment[i];
    for(int j:water){
        int i=j+S,b=j+layers[j]*S;
        Matter &a=fluid[i];
        float vapor=unit(.72f+.036f*(a.heat-22)-humidity)*(.12f+speed);
        float solar=.005f*f.sun*(1-.85f*f.rain);
        a.heat+=solar-.012f*vapor+.002f*(air-a.heat)+.026f*spring[j]*(20-a.heat);
        a.salt+=a.salt*(.00018f*vapor-.000072f*f.rain-.038f*spring[j]);
        a.salt=std::clamp(a.salt,0.f,41.f);
        a.silt+=spring[j]*(.00012f+.00033f*f.rain);
        a.heat+=.024f*edge[j]*(25-a.heat);
        a.salt+=.024f*edge[j]*(37.3f-a.salt);
        flux+=vapor;mean+=a.heat;
        // Propagate short wave energy downwind, including opposing current steepening.
        float ax=std::abs(f.x),az=std::abs(f.z);
        int X=j+(f.x>0?-1:1),Z=j+(f.z>0?-N:N);
        float incoming=ax*(energy[X]-energy[j])+az*(energy[Z]-energy[j]);
        float D=std::max(.04f,depth[j]-bedChange[j]+height[j]);
        float opposing=std::max(0.f,-f.x*v[i].x-f.z*v[i].z);
        float grad=std::hypot(height[j+1]-height[j-1],height[j+N]-height[j-N]);
        float target=f.amp*f.amp*(.028f+.013f*edge[j]);
        float E=std::max(0.f,energy[j]+.14f*incoming+.055f*(target-energy[j]));
        float H=std::sqrt(E)+.64f*grad+.7f*std::abs(f.wake[j].y);
        float excess=unit((H*(1+opposing)-std::min(.78f*D,.40f)) * 5);
        float duty=.5f+.5f*std::cos(.92f*((j%N)*f.x+(j/N)*f.z)-f.time*3.1f);
        breaking[j]=.8f*breaking[j]+.2f*excess*(.3f+.7f*duty);
        float diss=.21f*breaking[j];
        crest[j]=E*(1-diss);loss+=E*diss;
        v[i].x*=1-diss;v[i].z*=1-diss;
        v[i].y+=.016f*breaking[j];v[i].c=std::max(v[i].c,breaking[j]);
        foam[j]=std::max(foam[j],breaking[j]);
        height[j]*=1-.24f*diss;
        // Abrasion and resuspension convert bed material to suspended mass.
        float shear=std::hypot(v[b].x,v[b].z)+(.29f*breaking[j]+.085f*speed)/(1+D);
        float lift=std::min(std::max(0.f,.16f+bedChange[j]),.0028f*std::max(0.f,shear-.065f)*(1-.9f*stone[j]));
        auto &bottom=fluid[b];
        float sand=.036f*bottom.sand,silt=.00468f*bottom.silt;
        bottom.sand+=lift*.68f-sand;bottom.silt+=lift*.32f-silt;
        bedChange[j]+=sand+silt-lift;
        runup[j]=height[j]+unit((j/N-43.f)*.105f+std::abs(j%N-135.f)*.1f)*storm*(.085f+.11f*breaking[j])+.085f*breaking[j];
    }
    energy.swap(crest);
    float count=std::max(1.f,float(water.size()));
    evap=flux/count;
    air+=.002f*(mean/count-air)+.003f*(21+6*f.sun-5*f.rain-air);
    humidity=unit(humidity+.009f*evap+.005f*(.49f+.45f*f.rain-humidity));
    feedback=.91f*feedback+.09f*std::clamp(.012f*(mean/count-air)-.028f*speed,-.055f,.055f);
    // Diffusive shallow sheet connected only through wet faces. Flood water
    // returns to the sea when the head drops. Drainage has a slower timescale.
    for(int j:strand){
        float terrain=elev[j]+bedChange[j];
        for(int n:{j-1,j+1,j-N,j+N}){
            if(layers[n]){
                float head=runup[n]-terrain;
                float q=.11f*(std::max(0.f,head)-flood[j]);
                delta[j]+=q;delta[n]-=q;
                if(q>0)exchange88[j]=exchange88[j]+(fluid[n+S]-sheet[j])*q;
                if(q<0)exchange88[n]=exchange88[n]+(sheet[j]-fluid[n+S])*(-q);
                float abrasion=(breaking[n]+storm*.16f)*unit(1+beach[j]*1.9f);
                float cut=std::min(std::max(0.f,.115f+bedChange[j]),abrasion*(.000115f-.0001f*coastRock[j]));
                bedChange[j]-=cut;
                fluid[n+S].silt+=cut;
            }else if(n>j&&beach[n]>-3.6f&&beach[n]<=.025f&&n%N<N-1&&n/S<N-1){
                float q=.13f*std::clamp(terrain+flood[j]-elev[n]-bedChange[n]-flood[n],-flood[n],flood[j]);
                delta[j]-=q;delta[n]+=q;
                if(q>0)exchange88[n]=exchange88[n]+(sheet[j]-sheet[n])*q;
                if(q<0)exchange88[j]=exchange88[j]+(sheet[n]-sheet[j])*(-q);
            }
        }
    }
    float flooded=0,erosion=0,suspended=0,rockLoss=0;
    for(int j:strand){
        float volume=flood[j]+delta[j];
        if(volume>1e-7f)sheet[j]=sheet[j]+exchange88[j]*(1/volume);
        flood[j]=std::max(0.f,volume*.998f);
        if(flood[j]>.012f)flooded+=.25f;
        erosion+=-bedChange[j];rockLoss-=coastRock[j]*bedChange[j];
        int u=8*S+4*j;
        out[u]=sheet[j].heat;out[u+1]=sheet[j].salt;
        out[u+4*S+3]=unit((sheet[j].sand+sheet[j].silt)*13);
        out[u+2]=flood[j];out[u+3]=bedChange[j];
        out[u+4*S+2]=elev[j]+bedChange[j]+flood[j];
    }
    for(int j:water){
        height[j]=std::clamp(height[j]+delta[j],-.38f,.38f);
        int u=8*S+4*j;
        fluid[j+S]=fluid[j+S]+exchange88[j]*(1.f/(h+std::max(.0f,delta[j])));
        auto a=fluid[j+S],b=fluid[j+layers[j]*S];
        float mud=0;
        for(int d=1;d<=layers[j];d++){
            auto m=fluid[j+d*S];
            mud+=m.silt+m.sand;
        }
        suspended+=mud;
        out[u]=a.heat;out[u+1]=a.salt;out[u+2]=0;out[u+3]=bedChange[j];
        out[u+4*S]=b.heat;out[u+4*S+1]=b.salt;out[u+4*S+2]=height[j];out[u+4*S+3]=unit(mud*13);
    }
    out[META+6]=feedback;out[META+7]=humidity;out[META+8]=evap;
    out[META+9]=flooded;out[META+10]=erosion;out[META+11]=suspended;out[META+12]=loss;out[META+13]=rockLoss;
}
