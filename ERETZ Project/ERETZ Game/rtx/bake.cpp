#include "device.hpp"
void dispatch(const char* input,const char* spv,const char* output,ostream& log){
 ifstream f(input,ios::binary);U nx=read1<U>(f),ny=read1<U>(f);
 if(nx<2||ny<2||nx>2048||ny>2048)throw runtime_error("grid");
 auto params=readN<float>(f,12); // world w,h,level, three xyz
 auto heights=readN<float>(f,nx*ny);
 vector<V> points;vector<Face> faces;
 for(U y=0;y<ny;y++)for(U x=0;x<nx;x++){
   U i=y*nx+x;points.push_back({params[0]*x/(nx-1),heights[i],params[1]*y/(ny-1)});
   if(x&&y){faces.push_back({i-nx-1,i-1,i-nx});faces.push_back({i-nx,i-1,i});}
 }
 U instances=0;
 for(;;){
  U n=read1<U>(f);if(!n)break;
  U count=read1<U>(f),copies=read1<U>(f);
  auto mesh=readN<V>(f,n);auto indices=readN<U>(f,count);auto placements=readN<Xform>(f,copies);
  if(count%3||(!count&&n%3)||copies>100000||points.size()+uint64_t(n)*copies>20000000)throw runtime_error("invalid geometry");
  for(U index:indices)if(index>=n)throw runtime_error("index");
  for(auto& x:placements){
   U off=points.size();instances++;
   for(auto v:mesh)points.push_back(x.map(v));
   if(count)for(U k=0;k<count;k+=3)faces.push_back({off+indices[k],off+indices[k+1],off+indices[k+2]});
   else for(U k=0;k<n;k+=3)faces.push_back({off+k,off+k+1,off+k+2});
  }
 }
 log<<"Grid "<<nx<<" x "<<ny<<" instances "<<instances<<" triangles "<<faces.size()<<endl;
 LOAD(vkCreateAccelerationStructureKHR);LOAD(vkDestroyAccelerationStructureKHR);LOAD(vkGetAccelerationStructureBuildSizesKHR);LOAD(vkCmdBuildAccelerationStructuresKHR);LOAD(vkGetAccelerationStructureDeviceAddressKHR);
 VkPhysicalDeviceAccelerationStructurePropertiesKHR props{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ACCELERATION_STRUCTURE_PROPERTIES_KHR};
 VkPhysicalDeviceProperties2 properties{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_PROPERTIES_2,&props};vkGetPhysicalDeviceProperties2(gpu,&properties);
 auto inputFlags=VK_BUFFER_USAGE_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT_KHR;
 Buffer vertices(points.size()*sizeof(V),inputFlags,points.data()),indices(faces.size()*sizeof(Face),inputFlags,faces.data());
 vector<unique_ptr<Buffer>> storage;
 auto build=[&](VkAccelerationStructureGeometryKHR& geo,U n,VkAccelerationStructureTypeKHR type){
  VkAccelerationStructureBuildGeometryInfoKHR info{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_BUILD_GEOMETRY_INFO_KHR};info.type=type;info.geometryCount=1;info.pGeometries=&geo;info.flags=VK_BUILD_ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT_KHR;
  VkAccelerationStructureBuildSizesInfoKHR sz{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_BUILD_SIZES_INFO_KHR};
  vkGetAccelerationStructureBuildSizesKHR(dev,VK_ACCELERATION_STRUCTURE_BUILD_TYPE_DEVICE_KHR,&info,&n,&sz);
  storage.emplace_back(new Buffer(sz.accelerationStructureSize,VK_BUFFER_USAGE_ACCELERATION_STRUCTURE_STORAGE_BIT_KHR));
  VkAccelerationStructureCreateInfoKHR ci{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_CREATE_INFO_KHR};ci.type=type;ci.buffer=storage.back()->b;ci.size=sz.accelerationStructureSize;
  VK(vkCreateAccelerationStructureKHR(dev,&ci,nullptr,&info.dstAccelerationStructure));
  VkDeviceSize align=props.minAccelerationStructureScratchOffsetAlignment;
  Buffer scratch(sz.buildScratchSize+align,VK_BUFFER_USAGE_STORAGE_BUFFER_BIT);
  info.scratchData.deviceAddress=(scratch.addr+align-1)&~(align-1);
  VkAccelerationStructureBuildRangeInfoKHR range{n,0,0,0};const auto* ptr=&range;
  submit([&](auto cmd){vkCmdBuildAccelerationStructuresKHR(cmd,1,&info,&ptr);});
  return info.dstAccelerationStructure;
 };
 VkAccelerationStructureGeometryKHR geo{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_KHR};geo.geometryType=VK_GEOMETRY_TYPE_TRIANGLES_KHR;geo.flags=VK_GEOMETRY_OPAQUE_BIT_KHR;
 auto& tri=geo.geometry.triangles;tri.sType=VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_TRIANGLES_DATA_KHR;tri.vertexFormat=VK_FORMAT_R32G32B32_SFLOAT;tri.vertexStride=12;tri.maxVertex=points.size()-1;tri.vertexData.deviceAddress=vertices.addr;tri.indexType=VK_INDEX_TYPE_UINT32;tri.indexData.deviceAddress=indices.addr;
 auto blas=build(geo,faces.size(),VK_ACCELERATION_STRUCTURE_TYPE_BOTTOM_LEVEL_KHR);
 VkAccelerationStructureDeviceAddressInfoKHR address{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_DEVICE_ADDRESS_INFO_KHR};address.accelerationStructure=blas;
 VkAccelerationStructureInstanceKHR inst{};inst.mask=255;inst.flags=VK_GEOMETRY_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT_KHR;
 for(int i=0;i<3;i++)inst.transform.matrix[i][i]=1;
 inst.accelerationStructureReference=vkGetAccelerationStructureDeviceAddressKHR(dev,&address);
 Buffer instance(sizeof inst,inputFlags,&inst);
 VkAccelerationStructureGeometryKHR top{VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_KHR};top.geometryType=VK_GEOMETRY_TYPE_INSTANCES_KHR;top.geometry.instances.sType=VK_STRUCTURE_TYPE_ACCELERATION_STRUCTURE_GEOMETRY_INSTANCES_DATA_KHR;top.geometry.instances.data.deviceAddress=instance.addr;
 auto tlas=build(top,1,VK_ACCELERATION_STRUCTURE_TYPE_TOP_LEVEL_KHR);
 U w=(nx-1)*3,h=(ny-1)*3;
 params.insert(params.begin(),{float(nx),float(ny),float(w),float(h)});
 params.insert(params.end(),heights.begin(),heights.end());
 for(auto face:faces){
  auto a=points[face.i],b=points[face.j],c=points[face.k];
  b={b.x-a.x,b.y-a.y,b.z-a.z};c={c.x-a.x,c.y-a.y,c.z-a.z};
  V n={b.y*c.z-b.z*c.y,b.z*c.x-b.x*c.z,b.x*c.y-b.y*c.x};
  float l=std::max(1.e-9f,sqrtf(n.x*n.x+n.y*n.y+n.z*n.z));
  params.push_back(n.x/l);params.push_back(n.y/l);params.push_back(n.z/l);
 }
 Buffer grid(params.size()*4,VK_BUFFER_USAGE_STORAGE_BUFFER_BIT,params.data()),out(w*h*8,VK_BUFFER_USAGE_STORAGE_BUFFER_BIT,nullptr,true);
 VkDescriptorSetLayoutBinding bindings[3]{};
 for(U i=0;i<3;i++)bindings[i]={i,i?VK_DESCRIPTOR_TYPE_STORAGE_BUFFER:VK_DESCRIPTOR_TYPE_ACCELERATION_STRUCTURE_KHR,1,VK_SHADER_STAGE_COMPUTE_BIT,nullptr};
 VkDescriptorSetLayoutCreateInfo dci{VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO};dci.bindingCount=3;dci.pBindings=bindings;
 VkDescriptorSetLayout layout;VK(vkCreateDescriptorSetLayout(dev,&dci,nullptr,&layout));
 VkDescriptorPoolSize ps[]={{VK_DESCRIPTOR_TYPE_ACCELERATION_STRUCTURE_KHR,1},{VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,2}};
 VkDescriptorPoolCreateInfo pci{VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO};pci.maxSets=1;pci.poolSizeCount=2;pci.pPoolSizes=ps;
 VkDescriptorPool dp;VK(vkCreateDescriptorPool(dev,&pci,nullptr,&dp));
 VkDescriptorSetAllocateInfo alloc{VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO};alloc.descriptorPool=dp;alloc.descriptorSetCount=1;alloc.pSetLayouts=&layout;
 VkDescriptorSet set;VK(vkAllocateDescriptorSets(dev,&alloc,&set));
 VkWriteDescriptorSetAccelerationStructureKHR acc{VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET_ACCELERATION_STRUCTURE_KHR};acc.accelerationStructureCount=1;acc.pAccelerationStructures=&tlas;
 VkDescriptorBufferInfo bufs[]={{grid.b,0,grid.bytes},{out.b,0,out.bytes}};
 VkWriteDescriptorSet writes[3]{};
 for(U i=0;i<3;i++){
  auto& m=writes[i];m.sType=VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET;m.descriptorCount=1;m.descriptorType=bindings[i].descriptorType;m.dstSet=set;m.dstBinding=i;
  if(i)m.pBufferInfo=&bufs[i-1];else m.pNext=&acc;
 }
 vkUpdateDescriptorSets(dev,3,writes,0,nullptr);
 ifstream bin(spv,ios::binary|ios::ate);auto size=bin.tellg();if(size<=0||size%4)throw runtime_error("SPIR-V");bin.seekg(0);auto code=readN<U>(bin,size/4);
 VkShaderModuleCreateInfo module{VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO};module.codeSize=size;module.pCode=code.data();
 VkShaderModule shader;VK(vkCreateShaderModule(dev,&module,nullptr,&shader));
 VkPipelineLayoutCreateInfo pl{VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO};pl.setLayoutCount=1;pl.pSetLayouts=&layout;
 VkPushConstantRange region{VK_SHADER_STAGE_COMPUTE_BIT,0,4};pl.pushConstantRangeCount=1;pl.pPushConstantRanges=&region;
 VkPipelineLayout pipelineLayout;VK(vkCreatePipelineLayout(dev,&pl,nullptr,&pipelineLayout));
 VkComputePipelineCreateInfo cp{VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO};cp.layout=pipelineLayout;cp.stage.sType=VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO;cp.stage.stage=VK_SHADER_STAGE_COMPUTE_BIT;cp.stage.module=shader;cp.stage.pName="main";
 VkPipeline pipeline;VK(vkCreateComputePipelines(dev,VK_NULL_HANDLE,1,&cp,nullptr,&pipeline));
 for(U y=0;y<h;y+=64)submit([&](auto cmd){
  vkCmdBindPipeline(cmd,VK_PIPELINE_BIND_POINT_COMPUTE,pipeline);
  vkCmdBindDescriptorSets(cmd,VK_PIPELINE_BIND_POINT_COMPUTE,pipelineLayout,0,1,&set,0,nullptr);
  vkCmdPushConstants(cmd,pipelineLayout,VK_SHADER_STAGE_COMPUTE_BIT,0,4,&y);
  vkCmdDispatch(cmd,(w+7)/8,8,1);
 });
 auto bytes=(unsigned char*)out.p;uint64_t dark=0,lit=0,sky=0;
 for(U i=0;i<w*h;i++){dark+=bytes[i*4]<128;lit+=bytes[i*4]>224;sky+=bytes[i*4+3];}
 log<<"VK_KHR_ray_query "<<w<<"x"<<h<<" shaded "<<dark<<" lit "<<lit<<" sky "<<double(sky)/(255.*w*h)<<endl;
 if(!dark||!lit||!sky)throw runtime_error("empty ray query result");
 ofstream o(output,ios::binary);o.write((char*)out.p,out.bytes);o.close();if(!o)throw runtime_error("write output");
 vkDestroyPipeline(dev,pipeline,nullptr);vkDestroyShaderModule(dev,shader,nullptr);vkDestroyPipelineLayout(dev,pipelineLayout,nullptr);vkDestroyDescriptorPool(dev,dp,nullptr);vkDestroyDescriptorSetLayout(dev,layout,nullptr);
 vkDestroyAccelerationStructureKHR(dev,tlas,nullptr);vkDestroyAccelerationStructureKHR(dev,blas,nullptr);
}
