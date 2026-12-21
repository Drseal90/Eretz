// Eretz 31 | Shared Vulkan 1.2 ray-query device and command submission.
// Input: grid dimensions, world size, water level, three sun directions,
// terrain heights and mesh batches (indexed geometry + affine transforms).
#include <vulkan_core.h>
#include <vector>
#include <cmath>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <cstring>
#include <algorithm>
#include <cstdint>
#include <memory>
using namespace std;
#define VK(call) do { VkResult r=(call); if(r!=VK_SUCCESS) throw runtime_error(string(#call)+" code "+to_string(r)); }while(0)
using U=uint32_t;
struct V{float x,y,z;};
struct Face{U i,j,k;};
struct Xform{V x,y,z,o; V map(V v)const{return {o.x+x.x*v.x+y.x*v.y+z.x*v.z,o.y+x.y*v.x+y.y*v.y+z.y*v.z,o.z+x.z*v.x+y.z*v.y+z.z*v.z};}};
template<class T> T read1(istream& f){T a; if(!f.read((char*)&a,sizeof a))throw runtime_error("truncated file");return a;}
template<class T> vector<T> readN(istream& f,size_t n){if(n>30000000)throw runtime_error("oversize");vector<T> a(n);if(!f.read((char*)a.data(),n*sizeof(T)))throw runtime_error("array");return a;}
VkDevice dev;VkPhysicalDevice gpu;VkQueue q;VkCommandPool pool;
struct Buffer{
 VkBuffer b{};VkDeviceMemory m{};void* p=nullptr;VkDeviceSize bytes;VkDeviceAddress addr{};
 Buffer(VkDeviceSize size,VkBufferUsageFlags flags,const void* src=nullptr,bool host=false):bytes(size){
  VkBufferCreateInfo c{VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO};c.size=size;c.usage=flags|VK_BUFFER_USAGE_SHADER_DEVICE_ADDRESS_BIT;VK(vkCreateBuffer(dev,&c,nullptr,&b));
  VkMemoryRequirements req;vkGetBufferMemoryRequirements(dev,b,&req);
  VkPhysicalDeviceMemoryProperties props;vkGetPhysicalDeviceMemoryProperties(gpu,&props);
  U mask=host||src?VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT|VK_MEMORY_PROPERTY_HOST_COHERENT_BIT:VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT;
  if(host && (flags&VK_BUFFER_USAGE_TRANSFER_DST_BIT)){
   U preferred=mask|VK_MEMORY_PROPERTY_HOST_CACHED_BIT;
   for(U k=0;k<props.memoryTypeCount;k++)if((req.memoryTypeBits&(1u<<k))&&(props.memoryTypes[k].propertyFlags&preferred)==preferred)mask=preferred;
  }
  U i=0;for(;i<props.memoryTypeCount;i++)if((req.memoryTypeBits&(1u<<i))&&(props.memoryTypes[i].propertyFlags&mask)==mask)break;
  if(i==props.memoryTypeCount)throw runtime_error("no compatible memory");
  VkMemoryAllocateFlagsInfo af{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_FLAGS_INFO};af.flags=VK_MEMORY_ALLOCATE_DEVICE_ADDRESS_BIT;
  VkMemoryAllocateInfo a{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO,&af};a.allocationSize=req.size;a.memoryTypeIndex=i;
  VK(vkAllocateMemory(dev,&a,nullptr,&m));VK(vkBindBufferMemory(dev,b,m,0));
  if(host||src){VK(vkMapMemory(dev,m,0,size,0,&p));if(src)memcpy(p,src,size);}
  VkBufferDeviceAddressInfo ai{VK_STRUCTURE_TYPE_BUFFER_DEVICE_ADDRESS_INFO};ai.buffer=b;addr=vkGetBufferDeviceAddress(dev,&ai);
 }
 ~Buffer(){if(p)vkUnmapMemory(dev,m);vkDestroyBuffer(dev,b,nullptr);vkFreeMemory(dev,m,nullptr);}
};
template<typename F> void submit(F fn){
 VkCommandBufferAllocateInfo c{VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO};c.commandPool=pool;c.commandBufferCount=1;
 VkCommandBuffer cmd;VK(vkAllocateCommandBuffers(dev,&c,&cmd));
 VkCommandBufferBeginInfo start{VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};VK(vkBeginCommandBuffer(cmd,&start));fn(cmd);
 VkMemoryBarrier mb{VK_STRUCTURE_TYPE_MEMORY_BARRIER};mb.srcAccessMask=VK_ACCESS_MEMORY_WRITE_BIT;mb.dstAccessMask=VK_ACCESS_MEMORY_READ_BIT|VK_ACCESS_HOST_READ_BIT;
 vkCmdPipelineBarrier(cmd,VK_PIPELINE_STAGE_ALL_COMMANDS_BIT,VK_PIPELINE_STAGE_ALL_COMMANDS_BIT|VK_PIPELINE_STAGE_HOST_BIT,0,1,&mb,0,nullptr,0,nullptr);
 VK(vkEndCommandBuffer(cmd));VkSubmitInfo s{VK_STRUCTURE_TYPE_SUBMIT_INFO};s.commandBufferCount=1;s.pCommandBuffers=&cmd;
 VK(vkQueueSubmit(q,1,&s,VK_NULL_HANDLE));VK(vkQueueWaitIdle(q));vkFreeCommandBuffers(dev,pool,1,&cmd);
}
#define LOAD(f) auto f=(PFN_##f)vkGetDeviceProcAddr(dev,#f);if(!f)throw runtime_error(#f)
void dispatch(const char*,const char*,const char*,ostream&);
static VkInstance runtime;
int main(int argc,char** argv){
 if(argc!=5)return 2;
 ofstream log(argv[4]);
 try{
 VkApplicationInfo app{VK_STRUCTURE_TYPE_APPLICATION_INFO};app.apiVersion=VK_API_VERSION_1_2;app.pApplicationName="Eretz hardware lighting";
 VkInstanceCreateInfo ci{VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO};ci.pApplicationInfo=&app;
 VkInstance inst;VK(vkCreateInstance(&ci,nullptr,&inst));U n=0;VK(vkEnumeratePhysicalDevices(inst,&n,nullptr));vector<VkPhysicalDevice> devices(n);VK(vkEnumeratePhysicalDevices(inst,&n,devices.data()));
 for(auto d:devices){
  VkPhysicalDeviceProperties props;vkGetPhysicalDeviceProperties(d,&props);
  if(props.vendorID==0x10de && strstr(props.deviceName,"RTX")){gpu=d;log<<props.deviceName<<endl;if(strstr(props.deviceName,"5070 Ti"))break;}
 }
 if(!gpu)throw runtime_error("no NVIDIA RTX");
 vkGetPhysicalDeviceQueueFamilyProperties(gpu,&n,nullptr);vector<VkQueueFamilyProperties> fam(n);vkGetPhysicalDeviceQueueFamilyProperties(gpu,&n,fam.data());
 U idx=0;while(idx<n&&!(fam[idx].queueFlags&VK_QUEUE_COMPUTE_BIT))idx++;if(idx==n)throw runtime_error("no compute");
 float priority=.6f;VkDeviceQueueCreateInfo qi{VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO};qi.queueFamilyIndex=idx;qi.queueCount=1;qi.pQueuePriorities=&priority;
 VkPhysicalDeviceRayQueryFeaturesKHR rq{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_RAY_QUERY_FEATURES_KHR};rq.rayQuery=VK_TRUE;
 VkPhysicalDeviceAccelerationStructureFeaturesKHR as{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ACCELERATION_STRUCTURE_FEATURES_KHR,&rq};as.accelerationStructure=VK_TRUE;
 VkPhysicalDeviceBufferDeviceAddressFeatures ba{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_BUFFER_DEVICE_ADDRESS_FEATURES,&as};ba.bufferDeviceAddress=VK_TRUE;
 vector<const char*> exts={"VK_KHR_ray_query","VK_KHR_acceleration_structure","VK_KHR_deferred_host_operations"};
 U capCount=0;vkEnumerateDeviceExtensionProperties(gpu,nullptr,&capCount,nullptr);
 vector<VkExtensionProperties> caps(capCount);vkEnumerateDeviceExtensionProperties(gpu,nullptr,&capCount,caps.data());
 for(auto ext:{"VK_NVX_binary_import","VK_NVX_image_view_handle","VK_KHR_push_descriptor"})
  for(auto& cap:caps)if(!strcmp(ext,cap.extensionName))exts.push_back(ext);
 VkDeviceCreateInfo info{VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO,&ba};info.enabledExtensionCount=U(exts.size());info.ppEnabledExtensionNames=exts.data();VkPhysicalDeviceFeatures baseFeatures{};vkGetPhysicalDeviceFeatures(gpu,&baseFeatures);
 info.pEnabledFeatures=&baseFeatures;
 info.queueCreateInfoCount=1;info.pQueueCreateInfos=&qi;
 VK(vkCreateDevice(gpu,&info,nullptr,&dev));vkGetDeviceQueue(dev,idx,0,&q);
 VkCommandPoolCreateInfo poolinfo{VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO};poolinfo.queueFamilyIndex=idx;VK(vkCreateCommandPool(dev,&poolinfo,nullptr,&pool));
 runtime=inst;
 dispatch(argv[1],argv[2],argv[3],log);
 vkDestroyCommandPool(dev,pool,nullptr);vkDestroyDevice(dev,nullptr);vkDestroyInstance(inst,nullptr);
 log<<"OK"<<endl;return 0;
 }catch(exception& e){log<<"ERROR "<<e.what()<<endl;return 1;}
}