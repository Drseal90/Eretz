#include "device.hpp"
#include "sr.hpp"
void dispatch(const char* input,const char*,const char*,ostream& log){
 SuperResolution sr;
 sr.init(input,log);
 Buffer img(960*540*16,VK_BUFFER_USAGE_TRANSFER_SRC_BIT,nullptr,true);
 Buffer out(1920*1080*4,VK_BUFFER_USAGE_TRANSFER_DST_BIT,nullptr,true);
 memset(img.p,0,img.bytes);memset(img.p,137,960*540*4);
 if(sr.ready)submit([&](auto cmd){sr.eval(cmd,img.b,out.b,0,0,true,log);});
 if(sr.ready)log<<"Evaluated "<<int(((unsigned char*)out.p)[64000])<<endl;
}