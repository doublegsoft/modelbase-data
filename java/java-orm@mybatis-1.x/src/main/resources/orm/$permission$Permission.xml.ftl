<#import "/$/modelbase.ftl" as modelbase>
<#assign obj = permission>
<#assign existingScopes = {}>
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE mapper PUBLIC "-//mybatis.org//DTD Mapper 3.0//EN"
  "http://mybatis.org/dtd/mybatis-3-mapper.dtd">
<mapper namespace="${namespace}.${java.nameNamespace(app.name)}.dao.${java.nameType(obj.name)}Mapper">
  <sql id="${java.nameType(obj.name)}Permission">
    <choose>
<#list model.objects as permObj>
  <#if !permObj.isLabelled("permission") || permObj.name != obj.name><#continue></#if>
  <#assign existingScopes += {obj.name: obj}>
      <when test="scope == '${obj.name}'">
= ${r"#{"}${modelbase.get_attribute_sql_name(modelbase.get_id_attributes(obj)?first)}${r"}"}
      </when>
  <#list obj.attributes as attr>
    <#if !attr.isLabelled("permission")><#continue></#if>
    <#if attr.type.custom>
      <#assign refObj = model.findObjectByName(attr.type.name)>
    <#elseif attr.getLabelledOption("permission", "object")??>
      <#assign refObj = model.findObjectByName(attr.getLabelledOption("permission", "object"))>
    <#else>
      <#stop "【" + obj.name + "】的permission中没有说明object的对象">
    </#if>
    <#if existingScopes[refObj.name]??><#continue></#if>
    <#assign existingScopes += {refObj.name: refObj}>
    <#assign refObjIdAttr = modelbase.get_id_attributes(refObj)?first>
      <when test="scope == '${refObj.name}'">
        <if test="${modelbase.get_attribute_sql_name(attr)} != null">
in (
  select ${modelbase.get_id_attributes(obj)?first.persistenceName}
  from ${obj.persistenceName}
  where ${attr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}${r"}"}
)
        </if>
        <if test="${modelbase.get_attribute_sql_name(attr)} == null">
in (
  select ${modelbase.get_id_attributes(obj)?first.persistenceName}
  from ${obj.persistenceName} ${modelbase.get_object_sql_alias(obj)}
  inner join ${refObj.persistenceName} ${modelbase.get_object_sql_alias(refObj)} 
          on ${modelbase.get_object_sql_alias(obj)}.${attr.persistenceName} = ${modelbase.get_object_sql_alias(refObj)}.${refObjIdAttr.name}
    <#-- 找到主键关联这两个对象（obj和refObj）的对象，必须是conj或者value对象 -->
    <#if modelbase.get_conjunction_between(obj, refObj)??>
      <#assign conjObj = modelbase.get_conjunction_between(obj, refObj)>
  where ${modelbase.get_object_sql_alias(obj)}.${attr.persistenceName} in (
    select ${modelbase.get_conjunction_attribute(conjObj, refObj).persistenceName}
    from ${conjObj.persistenceName} 
    where ${modelbase.get_conjunction_attribute(conjObj, obj).persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(modelbase.get_id_attributes(obj)?first)}${r"}"}
  )
    <#else>          
  where ${modelbase.get_object_sql_alias(obj)}.${attr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}${r"}"}
    </#if>
)
        </if>
      </when>
  </#list>
  <#-- 对象被别的对象的属性引用，并且属性标记了permission，该对象该有其他属性也被标记了permission，该对象也要作为scope -->
  <#list model.objects as permObj>
    <#if permObj.name == obj.name><#continue></#if>
    <#assign isObjFound = false>
    
    <#list permObj.attributes as permObjAttr>
      <#if permObjAttr.type.name == obj.name>
        <#assign isObjFound = true>
        <#assign foundAttr = permObjAttr>
        <#break>
      </#if>
    </#list>
    <#if !isObjFound><#continue></#if>
    <#list permObj.attributes as permObjAttr>
      <#if !permObjAttr.isLabelled("permission") || !permObjAttr.type.custom><#continue></#if>
      <#if existingScopes[permObjAttr.type.name]??><#continue></#if>
      <#assign existingScopes += {permObjAttr.type.name: permObjAttr}>
      <when test="scope == '${permObjAttr.type.name}'">
in (
  select ${foundAttr.persistenceName}
  from ${permObj.persistenceName}
  where ${permObjAttr.persistenceName} in (
    select ${permObjAttr.persistenceName}
    from ${permObj.persistenceName}
    where ${foundAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(modelbase.get_id_attributes(obj)?first)}${r"}"}
  )
)
      </when>
    </#list>
  </#list>
</#list>
      <otherwise>
and 1 = 0
      </otherwise>
    </choose>
  </sql>

</mapper>