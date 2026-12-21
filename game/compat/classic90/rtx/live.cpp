#include "device.hpp"
#include "sr.hpp"
#include <fcntl.h>
#include <io.h>
#include <chrono>
struct Local{V pos;float bend,head;U object;};
void dispatch(const char* input,const char* spv,const char*,ostream& log){
 ifstream f(input,ios::binary);
 U nx=read1<U>(f),ny=read1<U>(f);
 if(nx<2||ny<2||nx>2048||ny>2048)throw runtime_error("grid");
 auto heights=readN<float>(f,nx*ny);
 U sx=read1<U>(f),sy=read1<U>(f);
 if(!sx||!sy||sx>4096||sy>4096)throw runtime_error("coast");
 auto sea=readN<float>(f,3*sx*sy);
 heights.insert(heights.end(),sea.begin(),sea.end());
 auto art=readN<float>(f,5*512*512);
 heights.insert(heights.end(),art.begin(),art.end());
 vector<Local> points; vector<Face> faces;
 struct Batch{U first,n,object,kind; vector<Xform> poses;};
 Xform identity{{1,0,0},{0,1,0},{0,0,1},{0,0,0}};
 vector<Batch> batches{{0,0,0,0,{identity}}};
 U numInstances=1;
 uint64_t expanded=0;
 U count=0;
 U byKind[16]{};
 vector<U> materials;
 while(f.peek()!=EOF){
  U kind=read1<U>(f),n=read1<U>(f),ni=read1<U>(f);
  if(!n||ni%3||(!ni&&n%3)||points.size()+n>10000000)throw runtime_error("mesh");
  auto v=readN<V>(f,n);auto uv=readN<float>(f,n*2);
  auto colors=readN<float>(f,n*4);
  auto idx=readN<U>(f,ni);U base=points.size();
  if(kind>=16)throw runtime_error("material");
  if(kind==10||kind==1){
   U num=read1<U>(f);
   if(!num||num>20000||numInstances+num>100000)throw runtime_error("plant batch");
   batches.push_back({U(faces.size()),(ni?ni:n)/3,count,kind,readN<Xform>(f,num)});
   numInstances+=num;
   expanded+=uint64_t(num-1)*n;
   byKind[kind]+=num;
  }else{
   if(batches.size()>1)throw runtime_error("plant batch order");
   byKind[kind]++;
  }
  if(kind==7||kind==8){
   auto normals=readN<V>(f,n);
   for(U j=0;j<n;j++)points.push_back({v[j],normals[j].x,normals[j].z,count});
  }else for(U j=0;j<n;j++)points.push_back({v[j],uv[2*j],kind==10||kind>=12?uv[2*j+1]:1-colors[4*j+3],count});
  for(U j=0;j<(ni?ni:n);j+=3){
   U a=ni?idx[j]:j,b=ni?idx[j+1]:j+1,c=ni?idx[j+2]:j+2;
   if(max({a,b,c})>=n)throw runtime_error("index");
   faces.push_back({a+base,b+base,c+base});
   U tint=0;
   if(kind==1||kind==2||kind==3||kind==6||kind==7||kind==8){
    for(U k=0;k<3;k++)tint|=U(clamp(colors[4*a+k],0.f,1.f)*255)<<(8*k);
   }
   materials.push_back(kind|(tint<<8));
  }
  count++;
 }
 f.close();
 batches[0].n=batches.size()>1?batches[1].first:faces.size();
 if(!batches[0].n||faces.size()>=1u<<24)throw runtime_error("scene range");
 uint64_t total=0;
 for(auto& b:batches)total+=b.n*b.poses.size();
 log<<"BLAS "<<batches.size()<<" instances "<<numInstances<<" full vertices "<<expanded+points.size()<<" triangles "<<total<<endl;
 for(U k=0;k<16;k++)if(byKind[k])log<<"geometry "<<k<<" count "<<byKind[k]<<endl;
 log<<"Objects "<<count<<" vertices "<<points.size()<<" triangles "<<faces.size()<<endl;
 if(!count||count>50000)throw runtime_error("object count");
 LOAD(vkCreateAccelerationStructureKHR);LOAD(vkDestroyAccelerationStructureKHR);LOAD(vkGetAccelerationStructureBuildSizesKHR);LOAD(vkCmdBuildAccelerationStructuresKHR);LOAD(vkGetAccelerationStructureDeviceAddressKHR);
 VkPhysicalDeviceAccelerationStructurePropertiesKHR props{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ACCELERATION_STRUCTURE_PROPERTIES_KHR};
 VkPhysicalDeviceProperties2 properties{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_PROPERTIES_2,&props};vkGetPhysicalDeviceProperties2(gpu,&properties);
 auto inputFlags=VK_BUFFER_USAGE_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT_KHR;
 Buffer vertices(points.size()*sizeof(V)*2,inputFlags|VK_BUFFER_USAGE_STORAGE_BUFFER_BIT),indices(faces.size()*sizeof(Face),inputFlags,faces.data());
 vector<unique_ptr<Buffer>> storage;
 vector<VkAccelerationStructureBuildGeometryInfoKHR> builds(batches.size()+1);
 vector<VkAccelerationStructureGeometryKHR> geometry(batches.size());
 vector<VkAccelerationStructureBuildRangeInfoKHR> ranges(builds.size());
 U slots=0;
 auto build=[&](VkAccelerationStructureGeometryKHR& geo,U n,VkAccelerationStructureTypeKHR type){
  VkAccelerationStructureBuildGeometryInfoKHR info{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_BUILD_GEOMETRY_INFO_KHR};info.type=type;info.geometryCount=1;info.pGeometries=&geo;info.flags=VK_BUILD_ACCELERATION_STRUCTURE_PREFER_FAST_BUILD_BIT_KHR;
  VkAccelerationStructureBuildSizesInfoKHR sz{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_BUILD_SIZES_INFO_KHR};
  vkGetAccelerationStructureBuildSizesKHR(dev,VK_ACCELERATION_STRUCTURE_BUILD_TYPE_DEVICE_KHR,&info,&n,&sz);
  storage.emplace_back(new Buffer(sz.accelerationStructureSize,VK_BUFFER_USAGE_ACCELERATION_STRUCTURE_STORAGE_BIT_KHR));
  VkAccelerationStructureCreateInfoKHR ci{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_CREATE_INFO_KHR};ci.type=type;ci.buffer=storage.back()->b;ci.size=sz.accelerationStructureSize;
  VK(vkCreateAccelerationStructureKHR(dev,&ci,nullptr,&info.dstAccelerationStructure));
  VkDeviceSize align=props.minAccelerationStructureScratchOffsetAlignment;
  storage.emplace_back(new Buffer(sz.buildScratchSize+align,VK_BUFFER_USAGE_STORAGE_BUFFER_BIT)); auto& scratch=*storage.back();
  info.scratchData.deviceAddress=(scratch.addr+align-1)&~(align-1);
  VkAccelerationStructureBuildRangeInfoKHR range{n,0,0,0};const auto* ptr=&range;
  builds[slots++]=info;
  return info.dstAccelerationStructure;
 };
 VkAccelerationStructureGeometryKHR geo{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_KHR};geo.geometryType=VK_GEOMETRY_TYPE_TRIANGLES_KHR;geo.flags=VK_GEOMETRY_OPAQUE_BIT_KHR;
 auto& tri=geo.geometry.triangles;tri.sType=VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_TRIANGLES_DATA_KHR;tri.vertexFormat=VK_FORMAT_R32G32B32_SFLOAT;tri.vertexStride=12;tri.maxVertex=points.size()-1;tri.vertexData.deviceAddress=vertices.addr;tri.indexType=VK_INDEX_TYPE_UINT32;tri.indexData.deviceAddress=indices.addr;
 Buffer instance(numInstances*sizeof(VkAccelerationStructureInstanceKHR),inputFlags,nullptr,true);
 auto instances=(VkAccelerationStructureInstanceKHR*)instance.p;
 U cursor=0;
 for(U i=0;i<batches.size();i++){
  auto& b=batches[i];
  geometry[i]=geo;
  geometry[i].geometry.triangles.indexData.deviceAddress+=b.first*sizeof(Face);
  VkAccelerationStructureDeviceAddressInfoKHR addr{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_DEVICE_ADDRESS_INFO_KHR};
  addr.accelerationStructure=build(geometry[i],b.n,VK_ACCELERATION_STRUCTURE_TYPE_BOTTOM_LEVEL_KHR);
  ranges[i].primitiveCount=b.n;
  auto ref=vkGetAccelerationStructureDeviceAddressKHR(dev,&addr);
  for(auto& pose:b.poses){
   auto& inst=instances[cursor++];inst={};
   inst.instanceCustomIndex=b.first;
   inst.flags=VK_GEOMETRY_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT_KHR;
   inst.accelerationStructureReference=ref;
  }
 }
 VkAccelerationStructureGeometryKHR top{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_KHR};top.geometryType=VK_GEOMETRY_TYPE_INSTANCES_KHR;top.geometry.instances.sType=VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_INSTANCES_DATA_KHR;top.geometry.instances.data.deviceAddress=instance.addr;
 auto tlas=build(top,numInstances,VK_ACCELERATION_STRUCTURE_TYPE_TOP_LEVEL_KHR);
 const U w=640,h=640;
 // The leading block changes with each submitted pose. Static local coordinates follow.
 U frame=64+16*count, vert=frame+U(heights.size()), mats=vert+points.size()*6+1;
 U prevOffset=mats+materials.size()*4;
 Buffer upload((prevOffset+numInstances*12)*4,VK_BUFFER_USAGE_TRANSFER_SRC_BIT,nullptr,true);
 Buffer grid(upload.bytes,VK_BUFFER_USAGE_STORAGE_BUFFER_BIT|VK_BUFFER_USAGE_TRANSFER_DST_BIT),out(1920*1080*52,VK_BUFFER_USAGE_STORAGE_BUFFER_BIT|VK_BUFFER_USAGE_TRANSFER_SRC_BIT);
 Buffer finalImage((1920*1080+960*540)*4,VK_BUFFER_USAGE_TRANSFER_DST_BIT,nullptr,true);
 SuperResolution sr;
 bool attempted=false;
 float previous[64]{};
 auto halton=[](U n,U base){float val=0,factor=1.f;while(n){factor/=base;val+=(n%base)*factor;n/=base;}return val-.5f;};
 auto data=(float*)upload.p;
 memcpy(data+frame,heights.data(),heights.size()*4);
 memcpy(data+vert,points.data(),points.size()*sizeof(Local));
 data[mats-1]=float(faces.size());
 memcpy(data+mats,materials.data(),materials.size()*4);
 memcpy(data+mats+faces.size(),faces.data(),faces.size()*12);
 VkDescriptorSetLayoutBinding bindings[4]{};
 for(U i=0;i<4;i++)bindings[i]={i,i?VK_DESCRIPTOR_TYPE_STORAGE_BUFFER:VK_DESCRIPTOR_TYPE_ACCELERATION_STRUCTURE_KHR,1,VK_SHADER_STAGE_COMPUTE_BIT,nullptr};
 VkDescriptorSetLayoutCreateInfo dci{VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO};dci.bindingCount=4;dci.pBindings=bindings;
 VkDescriptorSetLayout layout;VK(vkCreateDescriptorSetLayout(dev,&dci,nullptr,&layout));
 VkDescriptorPoolSize ps[]={{VK_DESCRIPTOR_TYPE_ACCELERATION_STRUCTURE_KHR,1},{VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,3}};
 VkDescriptorPoolCreateInfo pci{VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO};pci.maxSets=1;pci.poolSizeCount=2;pci.pPoolSizes=ps;
 VkDescriptorPool dp;VK(vkCreateDescriptorPool(dev,&pci,nullptr,&dp));
 VkDescriptorSetAllocateInfo alloc{VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO};alloc.descriptorPool=dp;alloc.descriptorSetCount=1;alloc.pSetLayouts=&layout;
 VkDescriptorSet set;VK(vkAllocateDescriptorSets(dev,&alloc,&set));
 VkWriteDescriptorSetAccelerationStructureKHR acc{VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET_ACCELERATION_STRUCTURE_KHR};acc.accelerationStructureCount=1;acc.pAccelerationStructures=&tlas;
 VkDescriptorBufferInfo bufs[]={{grid.b,0,grid.bytes},{out.b,0,out.bytes},{vertices.b,0,vertices.bytes}};
 VkWriteDescriptorSet writes[4]{};
 for(U i=0;i<4;i++){
  auto& m=writes[i];m.sType=VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET;m.descriptorCount=1;m.descriptorType=bindings[i].descriptorType;m.dstSet=set;m.dstBinding=i;
  if(i)m.pBufferInfo=&bufs[i-1];else m.pNext=&acc;
 }
 vkUpdateDescriptorSets(dev,4,writes,0,nullptr);
 ifstream bin(spv,ios::binary|ios::ate);auto size=bin.tellg();if(size<=0||size%4)throw runtime_error("SPIR-V");bin.seekg(0);auto code=readN<U>(bin,size/4);
 VkShaderModuleCreateInfo module{VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO};module.codeSize=size;module.pCode=code.data();
 VkShaderModule shader;VK(vkCreateShaderModule(dev,&module,nullptr,&shader));
 VkPipelineLayoutCreateInfo pl{VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO};pl.setLayoutCount=1;pl.pSetLayouts=&layout;
 VkPushConstantRange region{VK_SHADER_STAGE_COMPUTE_BIT,0,4};pl.pushConstantRangeCount=1;pl.pPushConstantRanges=&region;
 VkPipelineLayout pipelineLayout;VK(vkCreatePipelineLayout(dev,&pl,nullptr,&pipelineLayout));
 VkComputePipelineCreateInfo cp{VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO};cp.layout=pipelineLayout;cp.stage.sType=VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO;cp.stage.stage=VK_SHADER_STAGE_COMPUTE_BIT;cp.stage.module=shader;cp.stage.pName="main";
 VkPipeline pipeline;VK(vkCreateComputePipelines(dev,VK_NULL_HANDLE,1,&cp,nullptr,&pipeline));
 _setmode(_fileno(stdin),_O_BINARY);_setmode(_fileno(stdout),_O_BINARY);
 ranges.back().primitiveCount=numInstances;
 vector<const VkAccelerationStructureBuildRangeInfoKHR*> ptrs;
 for(auto& r:ranges)ptrs.push_back(&r);
 U tick=0;
 auto start=chrono::steady_clock::now();
 while(fread(data,4,frame,stdin)==frame){
  if(data[19]<0)break;
  data[11]=float(nx);data[12]=float(ny);data[13]=float(frame);data[14]=float(vert);
  memcpy(data+15,&mats,4);data[16]=float(points.size());
  const bool camera=data[35]>.5f,full=data[35]>2.5f,request=!full&&data[35]>1.5f;
  if(request&&!attempted){attempted=true;sr.init(input,log);}
  bool reset=!tick||previous[35]!=data[35]||previous[19]!=data[19];
  for(int k=0;k<3;k++){
   if(abs(data[20+k]-previous[20+k])>2.f||abs(data[29+k]-previous[29+k])>.19f||abs(data[3+k]-previous[3+k])>.2f)reset=true;
   if(!camera&&abs(data[6+k]-previous[6+k])>.002f)reset=true;
  }
  data[53]=float(sx);data[54]=float(sy);data[36]=data[55]>.5f&&!camera?0.f:float(tick);data[39]=float(reset);
  data[37]=(full||(request&&sr.ready))?halton(tick%32+1,2):0;data[38]=(full||(request&&sr.ready))?halton(tick%32+1,3):0;
  memcpy(data+40,previous+20,13*4);memcpy(previous,data,64*4);
  memcpy(data+61,&prevOffset,4);
  cursor=0;
  for(auto& b:batches)for(auto p:b.poses){
   auto& inst=instances[cursor];
   float* old=data+prevOffset+12*cursor++;
   if(tick)memcpy(old,&inst.transform,48);
   inst.mask=255;
   if(b.kind){
    const float* obj=data+64+16*b.object;
    if(obj[0]==0&&obj[1]==0&&obj[2]==0)inst.mask=0;
    float wave=sinf(1.92f*p.o.x+1.33f*p.o.z-2.4f*data[59]);
    float lean=(b.kind==10?.37f:obj[13]*.45f)*data[63]*(.87f+.4f*wave)*p.y.y;
    p.y.x+=lean*data[9];p.y.z+=lean*data[10];
   }
   inst.transform={{{p.x.x,p.y.x,p.z.x,p.o.x},{p.x.y,p.y.y,p.z.y,p.o.y},{p.x.z,p.y.z,p.z.z,p.o.z}}};
   if(!tick)memcpy(old,&inst.transform,48);
  }
  auto begin=chrono::steady_clock::now();
  submit([&](auto cmd){
   // Upload the immutable scene once. Subsequent frames change only poses and time.
   VkDeviceSize tail=VkDeviceSize(prevOffset)*4;
   VkBufferCopy changes[]={{0,0,tick?VkDeviceSize(frame)*4:grid.bytes},{tail,tail,grid.bytes-tail}};
   vkCmdCopyBuffer(cmd,upload.b,grid.b,tick?2:1,changes);
   VkMemoryBarrier ready{VK_STRUCTURE_TYPE_MEMORY_BARRIER};
   ready.srcAccessMask=VK_ACCESS_TRANSFER_WRITE_BIT;
   ready.dstAccessMask=VK_ACCESS_SHADER_READ_BIT;
   vkCmdPipelineBarrier(cmd,VK_PIPELINE_STAGE_TRANSFER_BIT,VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT,0,1,&ready,0,nullptr,0,nullptr);
   vkCmdBindPipeline(cmd,VK_PIPELINE_BIND_POINT_COMPUTE,pipeline);
   vkCmdBindDescriptorSets(cmd,VK_PIPELINE_BIND_POINT_COMPUTE,pipelineLayout,0,1,&set,0,nullptr);
   U mode=0;
   vkCmdPushConstants(cmd,pipelineLayout,VK_SHADER_STAGE_COMPUTE_BIT,0,4,&mode);
   vkCmdDispatch(cmd,256,(points.size()+16383)/16384,1);
   auto barrier=[&](){
    VkMemoryBarrier m{VK_STRUCTURE_TYPE_MEMORY_BARRIER};
    m.srcAccessMask=VK_ACCESS_MEMORY_WRITE_BIT;
    m.dstAccessMask=VK_ACCESS_MEMORY_READ_BIT|VK_ACCESS_MEMORY_WRITE_BIT;
    vkCmdPipelineBarrier(cmd,VK_PIPELINE_STAGE_ALL_COMMANDS_BIT,VK_PIPELINE_STAGE_ALL_COMMANDS_BIT,0,1,&m,0,nullptr,0,nullptr);
   };
   barrier();
   vkCmdBuildAccelerationStructuresKHR(cmd,U(batches.size()),builds.data(),ptrs.data());
   barrier();
   vkCmdBuildAccelerationStructuresKHR(cmd,1,&builds.back(),&ptrs.back());
   barrier();mode=camera?2:1;
   vkCmdPushConstants(cmd,pipelineLayout,VK_SHADER_STAGE_COMPUTE_BIT,0,4,&mode);
   if(!camera)vkCmdDispatch(cmd,w/8,h/8,1);
   else{
    vkCmdDispatch(cmd,full?240:120,full?135:68,1);
    barrier();mode=3;
    vkCmdPushConstants(cmd,pipelineLayout,VK_SHADER_STAGE_COMPUTE_BIT,0,4,&mode);
    vkCmdDispatch(cmd,full?240:120,full?135:68,1);
    barrier();
    if(request&&sr.ready)sr.eval(cmd,out.b,finalImage.b,data[37],data[38],reset,log);
   }
   if(camera&&!full){
    barrier();
    const U plane=960u*540u*4;
    VkBufferCopy guide{5*plane,request&&sr.ready?4*plane:plane,plane};
    vkCmdCopyBuffer(cmd,out.b,finalImage.b,1,&guide);
   }
   if(!camera||!request||!sr.ready){
    barrier();
    VkBufferCopy copy{0,0,full?1920u*1080u*4u:camera?960u*540u*4u:640u*640u*5u};
    vkCmdCopyBuffer(cmd,out.b,finalImage.b,1,&copy);
   }
  });
  auto end=chrono::steady_clock::now();
  U modeOut=full?3:camera?(request&&sr.ready?2:1):0;
  U bytes=modeOut>=2?1920*1080*4:modeOut==1?960*540*4:640*640*5;
  if(camera&&!full)bytes+=960*540*4;
  auto ptr=finalImage.p;
  if(reset||!(tick%30)){
   auto px=(U*)ptr;
   U lit=0;for(U i=0;i<bytes/4;i+=31)lit+=px[i]&255;
   log<<"VK_KHR_ray_query "<<(full?"Path 1920x1080 direct":modeOut==2?"Path DLSS evaluated":modeOut==1?"Path native":"World GI")<<" frame "<<tick<<" sample "<<lit<<" submit_ms "<<chrono::duration<double,milli>(end-begin).count()<<endl;
  }
  tick++;
  if(fwrite(&modeOut,4,1,stdout)!=1||fwrite(ptr,1,bytes,stdout)!=bytes||fflush(stdout))break;
  if(tick%30==1)log<<"readback_ms "<<chrono::duration<double,milli>(chrono::steady_clock::now()-end).count()<<endl;

 }
 log<<"frames "<<tick<<" seconds "<<chrono::duration<double>(chrono::steady_clock::now()-start).count()<<endl;
 vkDestroyPipeline(dev,pipeline,nullptr);vkDestroyShaderModule(dev,shader,nullptr);vkDestroyPipelineLayout(dev,pipelineLayout,nullptr);vkDestroyDescriptorPool(dev,dp,nullptr);vkDestroyDescriptorSetLayout(dev,layout,nullptr);
 for(auto& b:builds)vkDestroyAccelerationStructureKHR(dev,b.dstAccelerationStructure,nullptr);
}