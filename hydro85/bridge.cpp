#include "gdextension_interface.h"
#include "basin.hpp"
#include "volume86.hpp"
#include "ocean87.hpp"
static Ocean87 ocean;

static GDExtensionInterfaceGetProcAddress api;
static GDExtensionClassLibraryPtr library;
#define FN(type,name) reinterpret_cast<GDExtensionInterface##type>(api(name))
static void *cls, *base, *method, *arg, *empty, *blank;
static Basin basin;
constexpr auto floats=GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT32_ARRAY;

static void solve(void*,void*,const GDExtensionConstVariantPtr* args,GDExtensionInt n,void* out,GDExtensionCallError* err){
    auto destroy=FN(VariantDestroy,"variant_destroy");
    err->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
    if(n!=1 || FN(VariantGetType,"variant_get_type")(args[0])!=floats) return;
    alignas(16) char check[64]={}, values[64]={};
    GDExtensionBool valid=0,oob=0;
    FN(VariantGetIndexed,"variant_get_indexed")(args[0],Basin::count-1,check,&valid,&oob);
    destroy(check);
    if(!valid || oob) return;
    FN(GetVariantToTypeConstructor,"get_variant_to_type_constructor")(floats)(values,const_cast<void*>(args[0]));
    auto data=FN(PackedFloat32ArrayOperatorIndex,"packed_float32_array_operator_index")(values,0);
    if(data[0]==-86.f)surf86::update(basin,data);
    else if(data[0]==-89.f||data[0]==-90.f){
        FN(VariantGetIndexed,"variant_get_indexed")(args[0],Ocean87::SAVE-1,check,&valid,&oob);
        destroy(check);
        if(valid&&!oob)ocean.state89(basin,data,data[0]==-90.f);
    }
    else if(data[0]==-88.f){
        FN(VariantGetIndexed,"variant_get_indexed")(args[0],Ocean87::PACK-1,check,&valid,&oob);
        destroy(check);
        if(valid&&!oob)ocean.exchange(basin,data);
    }
    else {if(data[0]==-1.f)ocean.reset(data+2); basin.run(data);}
    destroy(out);
    FN(GetVariantFromTypeConstructor,"get_variant_from_type_constructor")(floats)(out,values);
    FN(VariantGetPtrDestructor,"variant_get_ptr_destructor")(floats)(values);
    err->error=GDEXTENSION_CALL_OK;
}
static void setup(void*,GDExtensionInitializationLevel level){
    if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
    auto sn=FN(StringNameNewWithLatin1Chars,"string_name_new_with_latin1_chars");
    sn(&cls,"EretzBasin85",false);sn(&base,"Object",false);sn(&method,"solve",false);sn(&arg,"data",false);sn(&empty,"",false);
    FN(StringNewWithLatin1Chars,"string_new_with_latin1_chars")(&blank,"");
    GDExtensionClassCreationInfo6 info={};
    info.is_exposed=true;
    info.is_abstract=true;
    FN(ClassdbRegisterExtensionClass6,"classdb_register_extension_class6")(library,&cls,&base,&info);
    GDExtensionPropertyInfo property={floats,&arg,&empty,0,&blank,6};
    GDExtensionClassMethodArgumentMetadata meta=GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;
    GDExtensionClassMethodInfo m={};
    m.name=&method;m.call_func=solve;m.method_flags=GDEXTENSION_METHOD_FLAG_NORMAL|GDEXTENSION_METHOD_FLAG_STATIC|GDEXTENSION_METHOD_FLAG_VARARG;
    m.has_return_value=true;m.return_value_info=&property;m.argument_count=1;m.arguments_info=&property;m.arguments_metadata=&meta;
    FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(library,&cls,&m);
}
static void finish(void*,GDExtensionInitializationLevel level){
    if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
    ocean.stop();
    FN(ClassdbUnregisterExtensionClass,"classdb_unregister_extension_class")(library,&cls);
    auto drop=FN(VariantGetPtrDestructor,"variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    drop(&cls);drop(&base);drop(&method);drop(&arg);drop(&empty);
    FN(VariantGetPtrDestructor,"variant_get_ptr_destructor")(GDEXTENSION_VARIANT_TYPE_STRING)(&blank);
}
extern "C" __declspec(dllexport) GDExtensionBool basin_init(GDExtensionInterfaceGetProcAddress get,GDExtensionClassLibraryPtr lib,GDExtensionInitialization *init){
    api=get;library=lib;
    init->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;
    init->initialize=setup;init->deinitialize=finish;
    return true;
}
