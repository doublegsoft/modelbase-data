<#import '/$/modelbase.ftl' as modelbase>
<#import '/$/modelbase4java.ftl' as modelbase4java>
<#include "/$/dsa/graph.ftl">
<#if license??>
${java.license(license)}
</#if>
<#assign uniqueGroups = modelbase.group_unique_attributes(obj)>
<#assign typeDef = objectConstructor("com.doublegsoft.jcommons.metacode.TypeDefinition", obj, model)>
<#assign rootObj = typeDef.definition>
<#assign flow = typeDef.flow>
<#assign idAttrs = typeDef.getIdentifiableAttributes()>
<#assign existings = {}>
<#-- 打印方法体需要的变量 -->
<#macro print_variables flow>
  <#-- 查询条件变量 -->
  <#local existings = {}>
  <#list flow.types as typeObj>
    <#assign typeRefType = typeDef.getReferenceType(typeObj)>
    <#if typeRefType == "XREF">
    ${java.nameType(typeObj.name)}Query ${java.nameVariable(typeObj.name)}Query = null;
      <#continue>
    </#if>
    <#if existings[typeObj.variable]??><#continue></#if>
    ${java.nameType(typeObj.name)}Query ${java.nameVariable(typeObj.variable)}Query = null;
    <#local existings = {typeObj.variable: typeObj}>
  </#list>
  <#-- 单个对象数据变量 -->
  <#local existings = {}>
  <#list flow.types as typeObj>
    <#assign typeRefType = typeDef.getReferenceType(typeObj)>
    <#if typeRefType == "XREF">
    ${java.nameType(typeObj.name)}Query ${java.nameVariable(typeObj.name)} = null;
      <#continue>
    </#if>
    <#if existings[typeObj.variable]??><#continue></#if>
    ${java.nameType(typeObj.name)} ${java.nameVariable(typeObj.variable)} = null;
    <#local existings = {typeObj.variable: typeObj}>
  </#list>
  <#-- 集合对象数据变量 -->
  <#local existings = {}>
  <#list flow.types as typeObj>
    <#assign typeRefType = typeDef.getReferenceType(typeObj)>
    <#if typeRefType == "XREF">
    List<${java.nameType(typeObj.name)}Query> ${java.nameVariable(typeObj.name)}Queries = null;
      <#continue>
    </#if>
    <#if existings[typeObj.variable]??><#continue></#if>
    List<${java.nameType(typeObj.name)}Query> ${java.nameVariable(typeObj.variable)}Queries = null;
    <#local existings = {typeObj.variable: typeObj}>
  </#list>
  <#local existings = {}>
  <#list idAttrs as idAttr>
    <#if existings[modelbase.get_attribute_sql_name(idAttr)]??><#continue></#if>
    ${modelbase4java.type_attribute_primitive(idAttr)} ${modelbase.get_attribute_sql_name(idAttr)} = null;
    <#local existings = {modelbase.get_attribute_sql_name(idAttr): idAttr}>
  </#list>
</#macro>
package <#if namespace??>${namespace}.</#if>${app.name}.service.impl;

import java.math.BigDecimal;
import java.io.Serializable;
import java.util.*;
import java.sql.Timestamp;
import jakarta.inject.*;
import jakarta.transaction.*;

import org.apache.ibatis.session.RowBounds;

import <#if namespace??>${namespace}.</#if>${app.name}.poco.*;
import <#if namespace??>${namespace}.</#if>${app.name}.orm.assembler.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dto.assembler.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dto.payload.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dao.*;
import <#if namespace??>${namespace}.</#if>${app.name}.service.*;
import <#if namespace??>${namespace}.</#if>${app.name}.service.valid.*;
<#if hasGraphMeta>
import <#if namespace??>${namespace}.</#if>${java.nameNamespace(app.name)}.dsa.Graph;
</#if>
import <#if namespace??>${namespace}.</#if>${app.name}.util.*;

/**
 * 【${typeDef.label!""}】存储事务化的服务实现。
 */
@Named("<#if namespace??>${namespace}.</#if>${app.name}.service.${java.nameType(typeDef.name)}Service") 
public class ${java.nameType(typeDef.name)}ServiceImpl extends QueryHandlerService implements ${java.nameType(typeDef.name)}Service {
<#------------->
<#-- 特殊型态 -->    
<#------------->
<#if obj.isLabelled("tree")>

  private static final List<${java.nameType(obj.name)}Query> hierarchical${java.nameType(inflector.pluralize(obj.name))} = new ArrayList<>();

  private static final List<${java.nameType(obj.name)}Query> plain${java.nameType(inflector.pluralize(obj.name))} = new ArrayList<>();
</#if>
<#if obj.isLabelled("composite")><#-- FIXME: 是不是最好的设计 -->

  @Inject
  private ${java.nameType(obj.name)}DataAccess ${java.nameVariable(obj.name)}DataAccess;
</#if>
<#list flow.types as typeObj>
  <#if existings[typeObj.variable]??><#continue></#if>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#------------------------------------------->
  <#-- 说明当前的类型定义就是数据对象，这个非常重要 -->
  <#------------------------------------------->
  <#if typeRefType == "SREF">

  @Inject
  private ${java.nameType(typeDef.name)}DataAccess ${java.nameVariable(typeDef.name)}DataAccess;

  @Inject
  private ${java.nameType(typeDef.name)}Validation ${java.nameVariable(typeDef.name)}Validation;
  <#elseif typeRefType == "XREF">

  @Inject
  private ${java.nameType(typeObj.name)}Service ${java.nameVariable(typeObj.name)}Service;
    <#continue>
  <#else>
    <#if typeRefType == "CREF" && modelbase.is_aggregate_like(obj)>
      <#assign aggregateAttr = obj.getAttribute(typeObj.variable)>
      <#if aggregateAttr.isLabelled("conjunction")>
        <#assign sourceObj = model.findObjectByName(aggregateAttr.getLabelledOption("conjunction","source_object"))>
  
  @Inject
  private ${java.nameType(sourceObj.name)}Service ${java.nameVariable(sourceObj.name)}Service;
      </#if>
    </#if>

  @Inject
  private ${java.nameType(typeObj.name)}Service ${java.nameVariable(typeObj.variable)}Service;
  </#if>
  <#assign existings += {typeObj.variable: typeObj}>
</#list>

<#----------->
<#-- 批保存 -->
<#-----------> 
  @Transactional(rollbackOn = Exception.class)
  public void save${java.nameType(modelbase.get_object_plural(obj))}(List<${java.nameType(obj.name)}Query> queries) throws ServiceException {
    if (queries == null || queries.isEmpty()) {
      return;
    }
    for (${java.nameType(obj.name)}Query query : queries) {
      save${java.nameType(obj.name)}(query);
    }
  }

<#---------->
<#-- 保存 -->
<#----------> 
<#include "/$/impl/ServiceImpl.save.ftl">

<#---------->
<#-- 读取 -->
<#---------->   
  /**
   * 读取【${typeDef.label!""}】对象实例
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 【${typeDef.label!""}】对象实例
   */
  public ${java.nameType(typeDef.name)}Query read${java.nameType(typeDef.name)}(${java.nameType(typeDef.name)}Query query) throws ServiceException { 
    ${java.nameType(typeDef.name)}Query retVal = new ${java.nameType(typeDef.name)}Query();
    List<Map<String, Object>> results = null;
<@print_variables flow />
<#if rootObj.isLabelled("composite")>
    RowBounds rowBounds = new RowBounds(query.getStart(), 1);
    List<${java.nameType(rootObj.name)}Query> data = ${java.nameVariable(rootObj.name)}DataAccess.select${java.nameType(rootObj.name)}Query(query, rowBounds);
    if (data.isEmpty()) {
      throw new ServiceException(404, "没有找到满足条件的${modelbase.get_object_label(rootObj)}数据");
    }
    retVal = data.get(0);
</#if>
<#list flow.sortTypes() as typeObj>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#if typeRefType == "SREF">
    boolean areAllIdsEmpty = true;
    <#list idAttrs as idAttr>
    if (!Strings.isBlank(query.get${java.nameType(modelbase.get_attribute_sql_name(idAttr))}())) {
      areAllIdsEmpty = false;
    }
    </#list>
    if (areAllIdsEmpty) {
      throw new ServiceException(400, "缺少必要的参数：${idAttrs?map(att->modelbase.get_attribute_sql_name(att))?join(",")}");
    }
    try {
      results = ${java.nameVariable(obj.name)}DataAccess.select${java.nameType(obj.name)}(query);
    } catch (Throwable cause) {
      throw new ServiceException(500, "查询${typeDef.label!""}失败", cause);
    }
    if (results == null || results.size() == 0) {
      throw new ServiceException(404, "没有找到【${modelbase.get_object_label(obj)}】对象实例。");
    }
    if (results.size() > 1) {
      throw new ServiceException(400, "找到多个【${modelbase.get_object_label(obj)}】对象实例，请检查查询条件。");
    }
    retVal = ${java.nameType(obj.name)}QueryAssembler.assemble${java.nameType(obj.name)}Query(results.get(0));
  <#elseif typeRefType == "AREF">
    <#-- FIXME: 这个是直接引用可以这么处理，如果间接引用该怎么办 -->
    <#if flow.types[0].definition.name == typeObj.name>
      <#assign idAttrs = modelbase.get_id_attributes(model.findObjectByName(typeObj.name))>
      <#assign leftAttr = idAttrs?first>
      <#assign rightAttr = idAttrs?first>
    <#else>
      <#assign idAttrs = modelbase.get_id_attributes(model.findObjectByName(typeObj.name))>
      <#assign predicate = typeObj.reference>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
    </#if>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    <#if predicate??>
    ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr, predicate.leftObjectAlias)}());
    <#else>
    ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr, typeObj.variable)}());
    </#if>
    ${java.nameVariable(typeObj.variable)}Query = ${java.nameVariable(typeObj.variable)}Service.get${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
    retVal.from${java.nameType(typeObj.name)}Query(${java.nameVariable(typeObj.variable)}Query);
  <#elseif typeRefType == "PREF">
    <#if typeObj.reference??>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr)}());
    ${java.nameVariable(typeObj.variable)}Query = ${java.nameVariable(typeObj.variable)}Service.get${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
    retVal.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
    <#else>
      <#assign idAttr = modelbase.get_id_attributes(model.findObjectByName(typeObj.name))?first>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    // FIXME: IMPROVEMENT
    ${java.nameVariable(typeObj.variable)}Query.${modelbase4java.name_setter(idAttr)}(query.get${java.nameType(typeObj.variable)}Id());
    ${java.nameVariable(typeObj.variable)}Query = ${java.nameVariable(typeObj.variable)}Service.get${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
    retVal.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
    query.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
    </#if>
  <#elseif typeRefType == "CREF">
    <#if modelbase.is_attribute_conjunction(obj, typeObj.variable)>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
      <#--  <#if !modelbase.get_aggregate_attribute(obj, leftAttr.parent.name)??><#continue></#if>  -->
      <#assign aggregateAttr = obj.getAttribute(typeObj.variable)> 
      <#if aggregateAttr.isLabelled("conjunction")><#-- conj对象关联 -->
        <#assign sourceObj = model.findObjectByName(aggregateAttr.getLabelledOption("conjunction","source_object"))>
        <#assign sourceAttr = sourceObj.getAttribute(aggregateAttr.getLabelledOption("conjunction","source_attribute"))>
        <#assign targetObj = model.findObjectByName(aggregateAttr.getLabelledOption("conjunction","target_object"))>
        <#assign targetAttr = targetObj.getAttribute(aggregateAttr.getLabelledOption("conjunction","target_attribute"))>
        <#list sourceObj.attributes as attr>
          <#if modelbase.get_aggregate_attribute(obj, attr.type.name)??>
            <#assign aggRefAttr = modelbase.get_aggregate_attribute(obj, attr.type.name)>
            <#if aggRefAttr.type.collection>
              <#assign collObj = model.findObjectByName(aggRefAttr.type.componentType.name)>
              <#assign collObjIdAttr = collObj.getIdentifiableAttribute()>
    ${java.nameType(sourceObj.name)}Query ${java.nameVariable(sourceObj.name)}Query = new ${java.nameType(sourceObj.name)}Query();
    retVal.${modelbase4java.name_getter(aggRefAttr)}().forEach(row -> ${java.nameVariable(sourceObj.name)}Query.add${java.nameType(modelbase.get_attribute_sql_name(collObjIdAttr))}(row.${modelbase4java.name_getter(collObjIdAttr)}()));
    ${java.nameVariable(sourceObj.name)}Query.setLimit(-1);
    List<${java.nameType(sourceObj.name)}Query> ${java.nameVariable(sourceObj.name)}Queries = ${java.nameVariable(sourceObj.name)}Service.find${java.nameType(inflector.pluralize(sourceObj.name))}(${java.nameVariable(sourceObj.name)}Query).getData();
    for (${java.nameType(sourceObj.name)}Query row : ${java.nameVariable(sourceObj.name)}Queries) {
      ${java.nameType(targetObj.name)}Query ${java.nameVariable(targetObj.name)}Query = new ${java.nameType(targetObj.name)}Query();
      ${java.nameVariable(targetObj.name)}Query.${modelbase4java.name_setter(targetAttr)}(row.${modelbase4java.name_getter(sourceAttr)}());
      query.get${java.nameType(typeObj.variable)}().add(${java.nameVariable(targetObj.name)}Query);
    }
            <#elseif aggRefAttr.type.custom> 
              <#assign refObj = model.findObjectByName(aggRefAttr.type.name)>
              <#assign refObjIdAttr = refObj.getIdentifiableAttribute()>
    ${java.nameType(sourceObj.name)}Query ${java.nameVariable(sourceObj.name)}Query = new ${java.nameType(sourceObj.name)}Query();
    ${java.nameVariable(sourceObj.name)}Query.${modelbase4java.name_setter(refObjIdAttr)}(${java.nameVariable(refObj.name)}Query.${modelbase4java.name_getter(refObjIdAttr)}());
    ${java.nameVariable(sourceObj.name)}Query.setLimit(-1);
    List<${java.nameType(sourceObj.name)}Query> ${java.nameVariable(sourceObj.name)}Queries = ${java.nameVariable(sourceObj.name)}Service.find${java.nameType(inflector.pluralize(sourceObj.name))}(${java.nameVariable(sourceObj.name)}Query).getData();
    for (${java.nameType(sourceObj.name)}Query row : ${java.nameVariable(sourceObj.name)}Queries) {
      ${java.nameType(targetObj.name)}Query ${java.nameVariable(targetObj.name)}Query = new ${java.nameType(targetObj.name)}Query();
      ${java.nameVariable(targetObj.name)}Query.${modelbase4java.name_setter(targetAttr)}(row.${modelbase4java.name_getter(sourceAttr)}());
      query.get${java.nameType(typeObj.variable)}().add(${java.nameVariable(targetObj.name)}Query);
    }
            </#if>
            <#break>
          </#if>
        </#list>
      </#if>
      <#if aggregateAttr.type.collection>
    // 获取【${modelbase.get_attribute_label(aggregateAttr)}】属性的集合数据
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    if (query.get${java.nameType(aggregateAttr.name)}() != null && !query.get${java.nameType(aggregateAttr.name)}().isEmpty()) {
      for (${java.nameType(aggregateAttr.type.componentType.name)}Query row : query.get${java.nameType(aggregateAttr.name)}()) {
        ${java.nameVariable(typeObj.variable)}Query.add${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(row.${modelbase4java.name_getter(rightAttr.parent.getIdentifiableAttribute())}());
      }
      ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${java.nameType(inflector.pluralize(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query).getData();
      retVal.from${java.nameType(typeObj.name)}Queries(${java.nameVariable(typeObj.variable)}Queries);
    }
      <#else>
    // 获取【${modelbase.get_attribute_label(aggregateAttr)}】属性的集合数据
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    if (query.get${java.nameType(aggregateAttr.name)}() != null && query.get${java.nameType(aggregateAttr.name)}().${modelbase4java.name_getter(leftAttr)}() != null) {
      ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.get${java.nameType(aggregateAttr.name)}().${modelbase4java.name_getter(leftAttr)}());
      ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${java.nameType(inflector.pluralize(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query).getData();
      retVal.from${java.nameType(typeObj.name)}Queries(${java.nameVariable(typeObj.variable)}Queries);
    }
      </#if>
    <#else>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
      <#-- 注意此处这个补丁 -->
      <#if modelbase.match_aggregate_attribute(typeDef.definition, leftAttr)??>
        <#assign leftAttr = modelbase.match_aggregate_attribute(typeDef.definition, leftAttr)>
      </#if>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr)}());
    ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${java.nameType(inflector.pluralize(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query).getData();
    retVal.from${java.nameType(typeObj.name)}Queries(${java.nameVariable(typeObj.variable)}Queries);
    </#if>
  <#elseif typeRefType == "XREF">
    <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
    <#assign rightAttr = typeObj.getRightAttributeFromReference()>
    ${java.nameVariable(typeObj.name)}Query = new ${java.nameType(typeObj.name)}Query();
    ${java.nameVariable(typeObj.name)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr)}());
    <#-- TODO: 实现查询集合数据 -->
    // TODO
  </#if>
</#list>
    return retVal;
  }

<#---------->
<#-- 获取 -->
<#---------->  
  /**
   * 读取【${typeDef.label!""}】对象实例
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 【${typeDef.label!""}】对象实例
   */
  public ${java.nameType(typeDef.name)}Query get${java.nameType(typeDef.name)}(${java.nameType(typeDef.name)}Query query) throws ServiceException {
    ${java.nameType(typeDef.name)}Query retVal = new ${java.nameType(typeDef.name)}Query();
    List<Map<String, Object>> results = null;
<@print_variables flow />
<#if rootObj.isLabelled("composite")>
    RowBounds rowBounds = new RowBounds(query.getStart(), 1);
    List<${java.nameType(rootObj.name)}Query> data = ${java.nameVariable(rootObj.name)}DataAccess.select${java.nameType(rootObj.name)}Query(query, rowBounds);
    if (data.isEmpty()) {
      return null;
    }
    retVal = data.get(0);
</#if>
<#list flow.types as typeObj>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#if typeRefType == "SREF">
    try {
      results = ${java.nameVariable(obj.name)}DataAccess.select${java.nameType(obj.name)}(query);  
    } catch (Throwable cause) {
      throw new ServiceException(500, "查询${typeDef.label!""}失败", cause);
    }
    if (results == null || results.size() == 0) {
      return null;
    }
    retVal = ${java.nameType(obj.name)}QueryAssembler.assemble${java.nameType(obj.name)}Query(results.get(0));
  <#elseif typeRefType == "AREF">
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    <#if typeObj.reference??>
      <#assign predicate = typeObj.reference>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
    ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr, predicate.leftObjectAlias)}());
    <#else>
    ${java.nameVariable(typeObj.variable)}Query = query.to${java.nameType(typeObj.name)}Query();
    </#if>
    ${java.nameVariable(typeObj.variable)}Query = ${java.nameVariable(typeObj.variable)}Service.get${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
    retVal.from${java.nameType(typeObj.name)}Query(${java.nameVariable(typeObj.variable)}Query);
    <#if flow.types[0].name == typeObj.name>
    if (${java.nameVariable(typeObj.variable)}Query == null) {
      return null;
    }
    </#if>  
  <#elseif typeRefType == "PREF">
    <#assign idAttr = modelbase.get_id_attributes(model.findObjectByName(typeObj.name))?first>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    ${java.nameVariable(typeObj.variable)}Query.${modelbase4java.name_setter(idAttr)}(query.${modelbase4java.name_getter(idAttr, typeObj.variable)}());
    ${java.nameVariable(typeObj.variable)}Query = ${java.nameVariable(typeObj.variable)}Service.get${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
    retVal.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
  <#elseif typeRefType == "CREF">  
    // TODO: CREF
  </#if>
</#list>
    return retVal;
  }

<#---------->
<#-- 查询 -->
<#---------->  
  /**
   * 查询符合条件的【${typeDef.label!""}】对象实例列表
   *
   * @param query
   *        查询条件
   * @return 符合条件的【${typeDef.label!""}】对象实例列表
   */
  public Pagination<${java.nameType(typeDef.name)}Query> find${java.nameType(inflector.pluralize(typeDef.name))}(${java.nameType(typeDef.name)}Query query, boolean findingReference) throws ServiceException {
    <#------------------->    
    <#-- 涉及到的变量定义 -->
    <#------------------->
    Pagination<${java.nameType(typeDef.name)}Query> retVal = new Pagination<>();
    List<Map<String, Object>> results = null;
<@print_variables flow />
<#-- FIXME：为什么会这样 -->
<#if rootObj.isLabelled("composite")>
    RowBounds rowBounds = new RowBounds(query.getStart(), query.getLimit() <= 0 ? Integer.MAX_VALUE : query.getLimit());
    List<${java.nameType(rootObj.name)}Query> data = ${java.nameVariable(rootObj.name)}DataAccess.select${java.nameType(rootObj.name)}Query(query, rowBounds);
    long total = ${java.nameVariable(rootObj.name)}DataAccess.selectCountOf${java.nameType(rootObj.name)}Query(query);
    retVal.setTotal(total);
    retVal.getData().addAll(data);
</#if>
<#list flow.types as typeObj>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#if typeRefType == "OREF">
    <#--  RowBounds rowBounds = new RowBounds(query.getStart(), query.getLimit() <= 0 ? Integer.MAX_VALUE : query.getLimit());
    List<${java.nameType(rootObj.name)}Query> data = ${java.nameVariable(rootObj.name)}DataAccess.select${java.nameType(rootObj.name)}Query(query, rowBounds);
    long total = ${java.nameVariable(rootObj.name)}DataAccess.selectCountOf${java.nameType(rootObj.name)}Query(query);
    retVal.setTotal(total);
    retVal.getData().addAll(data);
    <#break>  -->
  <#elseif typeRefType == "SREF">
    long total = 0;
    RowBounds rowBounds = new RowBounds(query.getStart(), query.getLimit() <= 0 ? Integer.MAX_VALUE : query.getLimit());
    try {
      results = ${java.nameVariable(obj.name)}DataAccess.select${java.nameType(obj.name)}(query, rowBounds);  
      total = ${java.nameVariable(obj.name)}DataAccess.selectCountOf${java.nameType(obj.name)}(query);
    } catch (Throwable cause) {
      throw new ServiceException(500, "查询${typeDef.label!""}失败", cause);
    }
    if (results == null || results.size() == 0) {
      return retVal;
    }
    for (Map<String, Object> row : results) {
      retVal.getData().add(${java.nameType(obj.name)}QueryAssembler.assemble${java.nameType(obj.name)}Query(row));   
    }
    retVal.setTotal(total);
  <#elseif typeRefType == "AREF">
    ${java.nameVariable(typeObj.variable)}Query = query.to${java.nameType(typeObj.name)}Query();
    <#if typeObj.reference??>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
    <#else>
      <#assign idAttr = modelbase.get_id_attributes(model.findObjectByName(typeObj.name))?first>
    </#if>
    <#if typeObj?index != 0><#-- 非根对象 -->
      <#list flow.getParentsAndSiblings(typeObj) as childTypeObj>
        <#assign refDirection = modelbase.check_reference_direction(typeObj.name, childTypeObj.name)>
        <#if refDirection == "REFERENCING">
          <#assign refObj = model.findObjectByName(childTypeObj.name)>
          <#assign refObjIdAttr = modelbase.get_id_attributes(refObj)?first>
        <#elseif refDirection == "REFERENCED">
          <#assign refObj = model.findObjectByName(typeObj.name)>
          <#assign refObjIdAttr = modelbase.get_id_attributes(refObj)?first>
        </#if>
    if (${java.nameVariable(childTypeObj.variable)}Queries != null) {
      for (${java.nameType(childTypeObj.name)}Query q : ${java.nameVariable(childTypeObj.variable)}Queries) {
        ${java.nameVariable(typeObj.variable)}Query.add${java.nameType(modelbase.get_attribute_sql_name(refObjIdAttr))}(q.${modelbase4java.name_getter(refObjIdAttr)}());
      }
    }
      </#list>
    </#if>
    ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${java.nameType(typeObj.definition.plural)}(${java.nameVariable(typeObj.variable)}Query).getData();
    <#-- 聚合对象的处理方式 -->
    <#if modelbase.is_aggregate_like(obj)>
      <#if typeObj?index == 0><#-- 根对象才这样处理 -->
    for (${java.nameType(typeObj.name)}Query q : ${java.nameVariable(typeObj.variable)}Queries) {
      ${java.nameType(obj.name)}Query row = new ${java.nameType(obj.name)}Query();
      row.set${java.nameType(typeObj.variable)}(q);
      retVal.getData().add(row);
    }
      <#elseif typeObj.reference??>
        <#assign leftObj = typeObj.reference.joinPredicates[0].leftObject>
        <#assign rightObj = typeObj.reference.joinPredicates[0].rightObject>
        <#assign leftAttr = typeObj.reference.joinPredicates[0].leftAttribute>
        <#assign rightAttr = typeObj.reference.joinPredicates[0].rightAttribute>
    // 处理这里
    for (${java.nameType(obj.name)}Query row : retVal.getData()) {
      ${java.nameType(leftObj.name)}Query base = row.get${java.nameType(typeObj.reference.joinPredicates[0].leftObjectAlias)}();
      if (base == null) {
        continue;
      }
      for (${java.nameType(typeObj.name)}Query child : ${java.nameVariable(typeObj.variable)}Queries) {
        if (base.${modelbase4java.name_getter(leftAttr)}().equals(child.${modelbase4java.name_getter(rightAttr)}())
        <#list typeObj.reference.joinPredicates as pred>
          <#if pred?index == 0><#continue></#if>
          <#assign leftAttr = pred.leftAttribute>
          <#assign rightAttr = pred.rightAttribute>
          <#if leftAttr.constantValue && leftAttr.type.name == "string">
            && child.${modelbase4java.name_getter(rightAttr)}().equals("${leftAttr.value}")
          <#elseif leftAttr.constantValue && leftAttr.type.name == "integer">
            && child.${modelbase4java.name_getter(rightAttr)}().equals(${leftAttr.value})
          <#else>
            && child.${modelbase4java.name_getter(rightAttr)}().equals(child.${modelbase4java.name_getter(leftAttr)}())
          </#if>
        </#list>
        ) {
          row.set${java.nameType(typeObj.variable)}(child);
          break;
        }
      }
    }
      <#else>
        <#list flow.getParentsAndSiblings(typeObj) as childTypeObj>
          <#assign refObj = model.findObjectByName(childTypeObj.name)>
          <#assign refObjIdAttr = modelbase.get_id_attributes(refObj)?first>
          <#assign rightAttr = typeObj.getRightAttributeFromReference()>
          <#assign refDirection = modelbase.check_reference_direction(typeObj.name, childTypeObj.name)>
          <#if refDirection == "REFERENCING">
            <#assign refObj = model.findObjectByName(childTypeObj.name)>
            <#assign refObjIdAttr = modelbase.get_id_attributes(refObj)?first>
          <#elseif refDirection == "REFERENCED">
            <#assign refObj = model.findObjectByName(typeObj.name)>
            <#assign refObjIdAttr = modelbase.get_id_attributes(refObj)?first>
          </#if>
    for (${java.nameType(obj.name)}Query row : retVal.getData()) {
      ${java.nameType(childTypeObj.name)}Query base = row.get${java.nameType(childTypeObj.variable)}();
      if (base == null) {
        continue;
      }
      for (${java.nameType(typeObj.name)}Query child : ${java.nameVariable(typeObj.variable)}Queries) {
        if (base.${modelbase4java.name_getter(refObjIdAttr)}().equals(child.${modelbase4java.name_getter(rightAttr)}())) {
          row.set${java.nameType(typeObj.variable)}(child);
          break;
        }
      }
    }
        </#list>
      </#if>
    </#if>
    <#--  <#list flow.getParentsAndSiblings(typeObj) as childTypeObj>
    ${java.nameVariable(childTypeObj.variable)}Query = new ${java.nameType(childTypeObj.name)}Query();
    </#list>
    <#if flow.getParentsAndSiblings(typeObj)?size != 0>
    for (${java.nameType(typeObj.name)}Query row : ${java.nameVariable(typeObj.variable)}Queries) {
      <#list flow.getParentsAndSiblings(typeObj) as childTypeObj>
        <#assign childTypeObjIdAttr = modelbase.get_id_attributes(model.findObjectByName(childTypeObj.name))?first>
      ${java.nameVariable(childTypeObj.variable)}Query.add${java.nameType(modelbase.get_attribute_sql_name(childTypeObjIdAttr))}(row.${modelbase4java.name_getter(childTypeObjIdAttr)}());
      </#list>
    }
    </#if>  -->
  <#elseif typeRefType == "PREF">
    <#if typeObj.getLeftAttributeFromReference()??>
    if (findingReference) {
      ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
      for (${java.nameType(typeDef.name)}Query retRow : retVal.getData()) {
        <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
        <#assign rightAttr = typeObj.getRightAttributeFromReference()>
        ${java.nameVariable(typeObj.variable)}Query.add${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(retRow.${modelbase4java.name_getter(leftAttr)}());
      }
      ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${inflector.pluralize(java.nameType(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query).getData();
      for (${java.nameType(typeObj.name)}Query row : ${java.nameVariable(typeObj.variable)}Queries) {
        for (${java.nameType(typeDef.name)}Query retRow : retVal.getData()) {
          <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
          <#assign rightAttr = typeObj.getRightAttributeFromReference()>
          if (row.${modelbase4java.name_getter(rightAttr)}().equals(retRow.${modelbase4java.name_getter(leftAttr)}())) {
            retRow.set${java.nameType(typeObj.variable)}(row);
            break;
          }
        }
      }
    }
    <#else><#-- FIXME: 聚合对象引用了可持久化的聚合根对象会走到此处 -->
    ${java.nameVariable(typeObj.variable)}Query = query.get${java.nameType(typeObj.variable)}();
    if (${java.nameVariable(typeObj.variable)}Query == null) {
      ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    } 
    ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${inflector.pluralize(java.nameType(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query).getData();
    for (${java.nameType(typeObj.name)}Query row : ${java.nameVariable(typeObj.variable)}Queries) {
      ${java.nameType(obj.name)}Query q = new ${java.nameType(obj.name)}Query();
      q.set${java.nameType(typeObj.variable)}(row);
      retVal.getData().add(q);
    }
    </#if>
  <#elseif typeRefType == "CREF">
    <#if typeDef.definition.isLabelled("meta")>
    <#-- 聚合对象不允许对集合属性进行查询 -->
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    for (${java.nameType(typeDef.name)}Query retRow : retVal.getData()) {
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
      ${java.nameVariable(typeObj.variable)}Query.add${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(retRow.${modelbase4java.name_getter(leftAttr)}());
    }
    ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${java.nameType(inflector.pluralize(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query, false).getData();
    for (${java.nameType(typeObj.name)}Query row : ${java.nameVariable(typeObj.variable)}Queries) {
      for (${java.nameType(typeDef.name)}Query retRow : retVal.getData()) {
        <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
        <#assign rightAttr = typeObj.getRightAttributeFromReference()>
        if (row.${modelbase4java.name_getter(rightAttr)}().equals(retRow.${modelbase4java.name_getter(leftAttr)}())) {
          retRow.from${java.nameType(typeObj.name)}Query(row);
          break;
        }
      }
    }
    </#if> <#-- meta -->
  </#if>  
</#list>
    return retVal;
  }

<#---------->
<#-- 删除 -->
<#---------->  
  /**
   * 删除【${typeDef.label!""}】对象实例
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   */
  @Transactional(rollbackOn = Exception.class)
  public void delete${java.nameType(typeDef.name)}(${java.nameType(typeDef.name)}Query query) throws ServiceException {
<#list flow.types as typeObj>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#if typeRefType == "SREF">
    <#------------->
    <#-- 参数校验 -->
    <#------------->
    boolean areAllIdsEmpty = true;
    <#list idAttrs as idAttr>
    if (!Strings.isBlank(query.get${java.nameType(modelbase.get_attribute_sql_name(idAttr))}())) {
      areAllIdsEmpty = false;
    }
    </#list>
    if (areAllIdsEmpty) {
      throw new ServiceException(400, "缺少必要的参数：${idAttrs?map(att->modelbase.get_attribute_sql_name(att))?join(",")}");
    }
    try {
      ${java.nameVariable(typeDef.name)}DataAccess.delete${java.nameType(typeDef.name)}(${java.nameType(typeDef.name)}Assembler.assemble${java.nameType(typeDef.name)}FromQuery(query));  
    } catch (Throwable cause) {
      throw new ServiceException(500, "删除${typeDef.label!""}失败", cause);
    }
  <#-- FIXME: 需要改进 -->
  <#--  <#elseif typeRefType == "AREF">
    ${java.nameVariable(typeObj.variable)}Service.delete${java.nameType(typeObj.name)}(query.to${java.nameType(typeObj.name)}Query());
  <#elseif typeRefType == "PREF">
    <#assign idAttr = modelbase.get_id_attributes(model.findObjectByName(typeObj.name))?first>
    ${java.nameType(typeObj.name)}Query ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    <#if typeObj.reference??>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
    if (query.${modelbase4java.name_getter(leftAttr)}() != null) {
      ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr)}());
      ${java.nameVariable(typeObj.variable)}Service.delete${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);  
    }  
    <#else>
    ${java.nameVariable(typeObj.variable)}Query.${modelbase4java.name_setter(idAttr)}(query.${modelbase4java.name_getter(idAttr, typeObj.variable)}());
    </#if>
  <#elseif typeRefType == "CREF">
    <#assign dataObj = model.findObjectByName(typeObj.name)>
    List<${java.nameType(typeObj.name)}Query> ${java.nameVariable(typeObj.variable)}Queries = query.to${java.nameType(typeObj.name)}Queries();
    for (${java.nameType(typeObj.name)}Query ${java.nameVariable(typeObj.variable)}Query : ${java.nameVariable(typeObj.variable)}Queries) {
      ${java.nameVariable(typeObj.variable)}Service.delete${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
    }  -->
  </#if>
</#list>  
  }
<#-------------------->
<#-- 业务唯一对象属性 -->
<#-------------------->  
<#list uniqueGroups as uniqueAttrs>
  
  public ${java.nameType(obj.name)}Query find${java.nameType(obj.name)}By<@modelbase4java.print_find_by_unique_name attrs=uniqueAttrs />(<@modelbase4java.print_find_by_unique_parameters attrs=uniqueAttrs />) throws ServiceException {
    Pagination<${java.nameType(obj.name)}Query> retVal = new Pagination<>();
    ${java.nameType(obj.name)}Query query = new ${java.nameType(obj.name)}Query();
  <#list uniqueAttrs as uniqueAttr>
    query.${modelbase4java.name_setter(uniqueAttr)}(${modelbase.get_attribute_sql_name(uniqueAttr)});
  </#list>  
    retVal = find${java.nameType(inflector.pluralize(obj.name))}(query, false);
    if (retVal.getData().size() == 0) {
      return null;
    }
    return retVal.getData().get(0);
  }
</#list>  
<#include "/$/impl/TreeServiceImpl.methods.ftl">
<#include "/$/impl/GraphServiceImpl.methods.ftl">
}
