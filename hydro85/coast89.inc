// 2x2 hydrodynamic columns per gameplay tile. Keep the immutable reference
// elevation separate, so that reset/load never applies a bed displacement twice.
static constexpr int D=96,A=D*D,MAP=META+32,PACK=MAP+5*A;
static constexpr int SAVE=6000000;
std::array<float,PACK> out{},published{};
std::array<float,A> baseShore{},baseDepth{},draft{},distance89{};
void shore89(){
    int changed=0,drowned=0,shoals=0;
    for(int i=0;i<A;i++){
        int p=2*(i%D)+2*N*(i/D);
        float land=0,sheetWater=0,sediment=0;
        int count=0,submerged=0;
        for(int j:{p,p+1,p+N,p+N+1}){
            land+=std::clamp(bedChange[j],-.115f,.09f)+(layers[j]?0:out[12*S+4*j]);
            if(layers[j]){
                sediment+=bedChange[j];++count;
            }else{
                sheetWater=std::max(sheetWater,flood[j]);
                if(beach[j]>-3.6f&&elev[j]+bedChange[j]<-.002f&&flood[j]>.002f)++submerged;
            }
        }
        bool initial=baseShore[i]>.025f;
        float d=initial?baseDepth[i]+draft[i]-(count?sediment/count:0):sheetWater;
        bool underwater=initial?d>.012f:submerged>=2||sheetWater>.012f;
        // Prevent wave troughs exposing the permanent river in shallow areas.
        if(initial&&baseDepth[i]<.08f&&sediment<=.01f)underwater=true;
        distance89[i]=underwater?200.f:-200.f;
        out[MAP+i]=land*.25f;
        out[MAP+A+i]=underwater?std::max(0.f,d):0;
        out[MAP+3*A+i]=!initial&&underwater?(submerged>=2?2:1):(initial&&!underwater?-1:0);
        changed+=underwater!=initial;
        drowned+=!initial&&underwater;
        shoals+=initial&&baseDepth[i]>=1.4f&&d<1.4f;
    }
    auto link=[&](int i,int b,float step){
        float &a=distance89[i],v=distance89[b];
        float r=a*v<0?step-.5f:std::abs(v)+step;
        if(r<std::abs(a))a=std::copysign(r,a);
    };
    for(int i=0;i<A;i++){
        int x=i%D;
        if(x)link(i,i-1,1);
        if(i>=D){link(i,i-D,1);if(x)link(i,i-D-1,1.414214f);if(x<D-1)link(i,i-D+1,1.414214f);}
    }
    for(int i=A-1;i>=0;i--){
        int x=i%D;
        if(x<D-1)link(i,i+1,1);
        if(i<A-D){link(i,i+D,1);if(x)link(i,i+D-1,1.414214f);if(x<D-1)link(i,i+D+1,1.414214f);}
        out[MAP+2*A+i]=distance89[i];
        out[MAP+4*A+i]=(distance89[i]>=1.65f&&out[MAP+A+i]>=1.4f)?1.f:0.f;
    }
    out[META+14]=changed;out[META+15]=drowned;out[META+16]=shoals;
}
void advance89(){
    // Mean head governs the fairway, not an individual short crest.
    for(int i=0;i<A;i++){
        int j=2*(i%D)+2*N*(i/D);
        float target=.25f*(height[j]+height[j+1]+height[j+N]+height[j+N+1]);
        draft[i]+=.065f*(target-draft[i]);
    }
    shore89();
}
// Save and restore at a solver boundary. Static masks are rebuilt from the
// original map; only dynamic values are stored. No worker touches the arrays
// while they are copied. Version and dimensions precede all variable records.
void state89(Basin& b,float* a,bool load){
    if(load&&(a[1]!=89||a[2]!=wet.size()||a[3]!=strand.size())){a[0]=-1;return;}
    stop();
    size_t pos=8;
    auto one=[&](float& x){if(load)x=a[pos++];else a[pos++]=x;};
    auto range=[&](auto& ar){for(float& x:ar)one(x);};
    auto matter=[&](Matter& m){one(m.heat);one(m.salt);one(m.sand);one(m.silt);};
    if(load)steps=int(a[4]);
    a[1]=89;a[2]=wet.size();a[3]=strand.size();a[4]=float(steps);
    one(air);one(humidity);one(feedback);one(evap);range(draft);
    for(auto p:{&height,&foam,&bedChange,&flood,&energy,&breaking})range(*p);
    for(int j:strand)matter(sheet[j]);
    for(int j:water)one(v[j].y);
    for(int i:wet){
        auto &u=v[i];one(u.x);one(u.z);one(u.y);one(u.c);one(pressure[i]);matter(fluid[i]);
    }
    range(b.eta);range(b.u);range(b.v);
    for(int i=0;i<MAP;i++)one(out[i]);
    if(load){
        shore89();published=out;
        std::copy(out.begin(),out.end(),a);
    }else{a[0]=89;a[5]=float(pos);}
    closing=false;pending=0;start89();
}
