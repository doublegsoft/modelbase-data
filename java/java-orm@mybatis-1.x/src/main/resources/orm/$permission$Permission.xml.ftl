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
  <#-- 自身粒度权限（最小 scope，例如 scope == 'EMPLOYEE'） -->
      <when test="scope == '${obj.name?upper_case}'">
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
    <#-- 正向属性关联的权限（主实体自身带 @permission 的外键/引用属性，如 org、dept）-->
      <when test="scope == '${refObj.name?upper_case}'">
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
  <#--  where ${modelbase.get_object_sql_alias(obj)}.${attr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}${r"}"}  -->
    </#if>
)
        </if>
      </when>
  </#list>
  <#-- 第三方关联表反向推导出的权限（例如通过中间成员表 tn_oms_mbr 推导出 TEAM 权限）
       规则：其他对象（如 member）同时引用了当前主实体（employee），且自身另有标记了 
       @permission 的自定义属性（如 team）-->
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
      <when test="scope == '${permObjAttr.type.name?upper_case}'">
in (
  select ${foundAttr.persistenceName}
  from ${permObj.persistenceName}
  where ${permObjAttr.persistenceName} in (
    select ${permObjAttr.persistenceName}
    from ${permObj.persistenceName}
    where ${foundAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(modelbase.get_id_attributes(obj)?first)}${r"}"}
      <#-- 嵌入设计模式，inception和expiry标记的属性 -->
      <#list permObj.attributes as permObjAttr>
        <#if permObjAttr.isLabelled("inception")>
      and ${permObjAttr.persistenceName} &lt;= current_timestamp
        </#if>
        <#if permObjAttr.isLabelled("expiry")>
      and ${permObjAttr.persistenceName} >= current_timestamp
        </#if>
      </#list>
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