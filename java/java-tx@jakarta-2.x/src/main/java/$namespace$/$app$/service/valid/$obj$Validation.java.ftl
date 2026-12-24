<#import '/$/modelbase.ftl' as modelbase>
<#import '/$/modelbase4java.ftl' as modelbase4java>
<#if license??>
${java.license(license)}
</#if>
package <#if namespace??>${namespace}.</#if>${app.name}.service.valid;

import java.util.List;
import java.util.ArrayList;
import java.util.Map;
import java.util.HashMap;
import java.math.BigDecimal;
import java.io.Serializable;
import java.sql.Date;
import java.sql.Timestamp;
import jakarta.inject.*;

import <#if namespace??>${namespace}.</#if>${app.name}.poco.*;
import <#if namespace??>${namespace}.</#if>${app.name}.orm.assembler.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dto.assembler.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dto.payload.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dao.*;
import <#if namespace??>${namespace}.</#if>${app.name}.service.*;
import <#if namespace??>${namespace}.</#if>${app.name}.util.*;

<#assign typename = java.nameType(obj.name)>
<#assign varname = java.nameVariable(obj.name)>
<#assign idAttrs = modelbase.get_id_attributes(obj)![]>
<#assign extObjs = modelbase.get_extension_objects(obj)>
<#assign existingVars = {}>
<#assign existings = {}>
<#assign typeDef = objectConstructor("com.doublegsoft.jcommons.metacode.TypeDefinition", obj, model)>
<#assign flow = typeDef.flow>
<#-- 收集单字段唯一与联合唯一 @unique(group='...') -->
<#assign singleUniqueAttrs = []>
<#assign uniqueGroupNames = []>
<#assign uniqueGroupMap = {}>
<#list obj.attributes as attr>
  <#if attr.isLabelled("unique")>
    <#assign uGroup = (attr.getLabelledOption("unique", "group")!"")?trim>
    <#if uGroup != "">
      <#if !uniqueGroupMap[uGroup]??>
        <#assign uniqueGroupNames = uniqueGroupNames + [uGroup]>
        <#assign uniqueGroupMap = uniqueGroupMap + {uGroup: [attr]}>
      <#else>
        <#assign uniqueGroupMap = uniqueGroupMap + {uGroup: uniqueGroupMap[uGroup] + [attr]}>
      </#if>
    <#else>
      <#assign singleUniqueAttrs = singleUniqueAttrs + [attr]>
    </#if>
  <#elseif attr.constraint.unique>
    <#assign singleUniqueAttrs = singleUniqueAttrs + [attr]>
  </#if>
</#list>
/**
 * 【${modelbase.get_object_label(obj)}】存储事务化的服务规范。
 */
@Named 
public class ${typename}Validation {
<#list flow.types as typeObj>
  <#if existings[typeObj.name]??><#continue></#if>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#if typeRefType == "SREF" && typeDef.definition.isLabelled("persistence")>

  @Inject
  private ${java.nameType(typeDef.name)}DataAccess ${java.nameVariable(typeDef.name)}DataAccess;
  <#else>

  @Inject
  private ${java.nameType(typeObj.name)}Service ${java.nameVariable(typeObj.name)}Service;
  </#if>
  <#assign existings += {typeObj.name: typeObj}>
</#list>   

  public ValidationResult validate(${typename}Query query) {
    return validate(query, true);
  }

  public ValidationResult validate(${typename}Query query, boolean checkNull) {
<#-- 必填 -->  
<#list obj.attributes as attr> 
  <#if !attr.constraint.nullable>  
    if (query.${modelbase4java.name_getter(attr)}() == null && checkNull) {
      return new ValidationResult(false, 404, "${modelbase.get_attribute_label(attr)}为空");
    }
  </#if>
</#list>
<#-- 长度 -->
<#list obj.attributes as attr> 
  <#if attr.type.primitive && modelbase4java.type_attribute_primitive(attr) == "String">
    <#if attr.constraint.domainType.name?starts_with("strings")>
    if (query.get${java.nameType(attr.name)}() != null) {
      StringBuilder ${java.nameVariable(attr.name)}AsString = new StringBuilder();
      for (String row : query.get${java.nameType(attr.name)}()) {
        if (!${java.nameVariable(attr.name)}AsString.isEmpty()) {
          ${java.nameVariable(attr.name)}AsString.append("${attr.type.separator}");
        }
        if (!Strings.isBlank(row)) {
          ${java.nameVariable(attr.name)}AsString.append(row);
        }
      }
      if (${java.nameVariable(attr.name)}AsString.length() > ${(attr.type.length!200)?string("#")}) {
        return new ValidationResult(false, 413, "${modelbase.get_attribute_label(attr)}长度过长（>${(attr.type.length!200)?string("#")}）");
      }
    }
    <#elseif (attr.type.length > 0)>
    if (query.${modelbase4java.name_getter(attr)}() != null && query.${modelbase4java.name_getter(attr)}()/*.getBytes()*/.length() > ${attr.type.length?string("#")}) {
      return new ValidationResult(false, 413, "${modelbase.get_attribute_label(attr)}长度过长（>${attr.type.length?string("#")}）");
    }
    </#if>
  </#if>
</#list>
<#-- 唯一（仅持久化实体执行） -->
<#if obj.isLabelled("persistence") && (idAttrs?size > 0)>
  <#-- 单字段唯一：constraint.unique 或无参 @unique -->
  <#list singleUniqueAttrs as attr>
    if (<#if modelbase4java.type_attribute_primitive(attr) == "String">!Strings.isBlank(query.${modelbase4java.name_getter(attr)}())<#else>query.${modelbase4java.name_getter(attr)}() != null</#if>) {
      ${typename}Query existingQuery = new ${typename}Query();
      existingQuery.${modelbase4java.name_setter(attr)}(query.${modelbase4java.name_getter(attr)}());
      List<Map<String,Object>> results = ${java.nameVariable(obj.name)}DataAccess.select${typename}(existingQuery);
      if (results != null && !results.isEmpty()) {
        if (<#list idAttrs as idAttr>!java.util.Objects.equals(results.get(0).get("${modelbase.get_attribute_sql_name(idAttr)}"), query.${modelbase4java.name_getter(idAttr)}())<#if idAttr_has_next> || </#if></#list>) {
          return new ValidationResult(false, 409, "${modelbase.get_attribute_label(attr)}已经存在");
        }
      }
    }
  </#list>
  <#-- 联合唯一：@unique(group='...') -->
  <#list uniqueGroupNames as gName>
    <#if (uniqueGroupMap[gName]?size >= 2)>
      <#assign uniqueGroupLabels = "">
      <#list uniqueGroupMap[gName] as gAttr>
        <#assign uniqueGroupLabels = uniqueGroupLabels + modelbase.get_attribute_label(gAttr)>
        <#if gAttr_has_next><#assign uniqueGroupLabels = uniqueGroupLabels + "、"></#if>
      </#list>
    if (<#list uniqueGroupMap[gName] as gAttr><#if modelbase4java.type_attribute_primitive(gAttr) == "String">!Strings.isBlank(query.${modelbase4java.name_getter(gAttr)}())<#else>query.${modelbase4java.name_getter(gAttr)}() != null</#if><#if gAttr_has_next> && </#if></#list>) {
      ${typename}Query existingQuery = new ${typename}Query();
      <#list uniqueGroupMap[gName] as gAttr>
      existingQuery.${modelbase4java.name_setter(gAttr)}(query.${modelbase4java.name_getter(gAttr)}());
      </#list>
      List<Map<String,Object>> results = ${java.nameVariable(obj.name)}DataAccess.select${typename}(existingQuery);
      if (results != null && !results.isEmpty()) {
        if (<#list idAttrs as idAttr>!java.util.Objects.equals(results.get(0).get("${modelbase.get_attribute_sql_name(idAttr)}"), query.${modelbase4java.name_getter(idAttr)}())<#if idAttr_has_next> || </#if></#list>) {
          return new ValidationResult(false, 409, "${uniqueGroupLabels}组合已经存在");
        }
      }
    }
    </#if>
  </#list>
</#if>
    return ValidationResult.SUCCESS;
  }
  
}