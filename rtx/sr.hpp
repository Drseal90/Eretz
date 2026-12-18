#include <nvsdk_ngx_helpers_vk.h>
#include <filesystem>
#include <atomic>
static atomic_bool confirmedM(false);
struct ImageNG {
 VkImage image{};VkDeviceMemory memory{};VkImageView view{};
 VkImageSubresourceRange range{VK_IMAGE_ASPECT_COLOR_BIT,0,1,0,1};
 VkImageLayout layout=VK_IMAGE_LAYOUT_UNDEFINED;
 NVSDK_NGX_Resource_VK resource{};
 void make(VkFormat format,bool output=false){
  U w=output?1920:960,h=output?1080:540;
  VkImageCreateInfo ci{VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO};
  ci.imageType=VK_IMAGE_TYPE_2D;ci.extent={w,h,1};ci.format=format;
  ci.arrayLayers=ci.mipLevels=1;ci.samples=VK_SAMPLE_COUNT_1_BIT;
  ci.usage=VK_IMAGE_USAGE_STORAGE_BIT|VK_IMAGE_USAGE_SAMPLED_BIT|VK_IMAGE_USAGE_TRANSFER_SRC_BIT|VK_IMAGE_USAGE_TRANSFER_DST_BIT;
  VK(vkCreateImage(dev,&ci,nullptr,&image));
  VkMemoryRequirements req;vkGetImageMemoryRequirements(dev,image,&req);
  VkPhysicalDeviceMemoryProperties props;vkGetPhysicalDeviceMemoryProperties(gpu,&props);
  U i=0;while(i<props.memoryTypeCount&&(!(req.memoryTypeBits&(1u<<i))||!(props.memoryTypes[i].propertyFlags&VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT)))i++;
  if(i==props.memoryTypeCount)throw runtime_error("DLSS memory");
  VkMemoryAllocateInfo alloc{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO};alloc.allocationSize=req.size;alloc.memoryTypeIndex=i;
  VK(vkAllocateMemory(dev,&alloc,nullptr,&memory));VK(vkBindImageMemory(dev,image,memory,0));
  VkImageViewCreateInfo vi{VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO};
  vi.image=image;vi.viewType=VK_IMAGE_VIEW_TYPE_2D;vi.format=format;vi.subresourceRange=range;
  VK(vkCreateImageView(dev,&vi,nullptr,&view));
  resource=NVSDK_NGX_Create_ImageView_Resource_VK(view,image,range,format,w,h,output);
 }
 void transition(VkCommandBuffer cmd,VkImageLayout next){
  VkImageMemoryBarrier b{VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
  b.image=image;b.subresourceRange=range;b.srcQueueFamilyIndex=b.dstQueueFamilyIndex=VK_QUEUE_FAMILY_IGNORED;
  b.oldLayout=layout;b.newLayout=next;
  b.srcAccessMask=layout==VK_IMAGE_LAYOUT_UNDEFINED?0:VK_ACCESS_MEMORY_WRITE_BIT|VK_ACCESS_MEMORY_READ_BIT;
  b.dstAccessMask=VK_ACCESS_MEMORY_READ_BIT|VK_ACCESS_MEMORY_WRITE_BIT;
  vkCmdPipelineBarrier(cmd,VK_PIPELINE_STAGE_ALL_COMMANDS_BIT,VK_PIPELINE_STAGE_ALL_COMMANDS_BIT,0,0,nullptr,0,nullptr,1,&b);
  layout=next;
 }
 void upload(VkCommandBuffer cmd,VkBuffer src,U offset){
  transition(cmd,VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL);
  VkBufferImageCopy region{};region.bufferOffset=offset;region.imageSubresource={VK_IMAGE_ASPECT_COLOR_BIT,0,0,1};region.imageExtent={960,540,1};
  vkCmdCopyBufferToImage(cmd,src,image,layout,1,&region);
  transition(cmd,VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL);
 }
 ~ImageNG(){vkDestroyImageView(dev,view,nullptr);vkDestroyImage(dev,image,nullptr);vkFreeMemory(dev,memory,nullptr);}
};
struct SuperResolution {
 NVSDK_NGX_Handle* handle=nullptr;
 NVSDK_NGX_Parameter* params=nullptr;
 bool initialized=false,ready=false;
 ImageNG color,depth,velocity,target;
 bool ok(NVSDK_NGX_Result r,ostream& log,const char* label){
  if(NVSDK_NGX_SUCCEED(r))return true;
  log<<"NGX "<<label<<" failed 0x"<<hex<<unsigned(r)<<dec<<endl;return false;
 }
 void init(const char* scene,ostream& log){
  auto path=filesystem::absolute(scene).parent_path().wstring();
  NVSDK_NGX_FeatureCommonInfo cfg{};
  cfg.LoggingInfo={[](const char* msg,NVSDK_NGX_Logging_Level,NVSDK_NGX_Feature){if(strstr(msg,"Using App hint Preset M"))confirmedM=true;},NVSDK_NGX_LOGGING_LEVEL_VERBOSE,true};
  initialized=ok(NVSDK_NGX_VULKAN_Init_with_ProjectID("937ba029-f792-47b8-94cd-0559857ed39b",NVSDK_NGX_ENGINE_TYPE_CUSTOM,"31",path.c_str(),runtime,gpu,dev,vkGetInstanceProcAddr,vkGetDeviceProcAddr,&cfg),log,"init");
  if(!initialized)return;
  if(!ok(NVSDK_NGX_VULKAN_GetCapabilityParameters(&params),log,"caps"))return;
  int available=0;
  if(!ok(NVSDK_NGX_Parameter_GetI(params,NVSDK_NGX_Parameter_SuperSampling_Available,&available),log,"availability")||!available){int code=0,minDriver=0;NVSDK_NGX_Parameter_GetI(params,NVSDK_NGX_Parameter_SuperSampling_FeatureInitResult,&code);NVSDK_NGX_Parameter_GetI(params,NVSDK_NGX_Parameter_SuperSampling_MinDriverVersionMajor,&minDriver);log<<"NGX unavailable "<<hex<<code<<dec<<" driver "<<minDriver<<endl;return;}
  NVSDK_NGX_Parameter_SetUI(params,NVSDK_NGX_Parameter_DLSS_Hint_Render_Preset_Performance,NVSDK_NGX_DLSS_Hint_Render_Preset_M);
  NVSDK_NGX_DLSS_Create_Params c{};
  c.Feature.InWidth=960;c.Feature.InHeight=540;c.Feature.InTargetWidth=1920;c.Feature.InTargetHeight=1080;
  c.Feature.InPerfQualityValue=NVSDK_NGX_PerfQuality_Value_MaxPerf;
  c.InFeatureCreateFlags=NVSDK_NGX_DLSS_Feature_Flags_MVLowRes;
  submit([&](auto cmd){ready=ok(NGX_VULKAN_CREATE_DLSS_EXT1(dev,cmd,1,1,&handle,params,&c),log,"create");});
  if(!ready)return;
  color.make(VK_FORMAT_R8G8B8A8_UNORM);depth.make(VK_FORMAT_R32_SFLOAT);
  velocity.make(VK_FORMAT_R32G32_SFLOAT);target.make(VK_FORMAT_R8G8B8A8_UNORM,true);
  log<<"NGX Super Resolution created 960x540 -> 1920x1080 preset M requested"<<endl;
  if(confirmedM)log<<"NGX confirmed: Using App hint Preset M"<<endl;
 }
 void eval(VkCommandBuffer cmd,VkBuffer src,VkBuffer dst,float x,float y,bool reset,ostream& log){
  const U plane=960*540*4;
  color.upload(cmd,src,0);depth.upload(cmd,src,plane);velocity.upload(cmd,src,plane*2);
  target.transition(cmd,VK_IMAGE_LAYOUT_GENERAL);
  NVSDK_NGX_VK_DLSS_Eval_Params e{};
  e.Feature.pInColor=&color.resource;e.Feature.pInOutput=&target.resource;
  e.pInDepth=&depth.resource;e.pInMotionVectors=&velocity.resource;
  e.InRenderSubrectDimensions={960,540};e.InJitterOffsetX=x;e.InJitterOffsetY=y;
  e.InReset=reset;e.InMVScaleX=e.InMVScaleY=1.f;e.InPreExposure=1.f;
  ready=ok(NGX_VULKAN_EVALUATE_DLSS_EXT(cmd,handle,params,&e),log,"evaluate");
  if(!ready)return;
  target.transition(cmd,VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL);
  VkBufferImageCopy region{};region.imageSubresource={VK_IMAGE_ASPECT_COLOR_BIT,0,0,1};region.imageExtent={1920,1080,1};
  vkCmdCopyImageToBuffer(cmd,target.image,target.layout,dst,1,&region);
 }
 ~SuperResolution(){
  if(handle)NVSDK_NGX_VULKAN_ReleaseFeature(handle);
  if(params)NVSDK_NGX_VULKAN_DestroyParameters(params);
  if(initialized)NVSDK_NGX_VULKAN_Shutdown1(dev);
 }
};