<#import '/$/modelbase.ftl' as modelbase>
<#import '/$/modelbase4java.ftl' as modelbase4java>
<#if license??>
${java.license(license)}
</#if>
<#assign typename = java.nameType(obj.name)>
<#assign varname = java.nameVariable(obj.name)>
<#assign idAttrs = modelbase.get_id_attributes(obj)>
<#assign uniqueGroups = modelbase.group_unique_attributes(obj)>
package <#if namespace??>${namespace}.</#if>${app.name}.service;

import java.util.List;
import java.util.ArrayList;
import java.util.Map;
import java.util.HashMap;
import java.math.BigDecimal;
import java.io.Serializable;
import java.sql.Date;
import java.sql.Timestamp;

import <#if namespace??>${namespace}.</#if>${app.name}.poco.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dto.payload.*;
<#if obj.isLabelled("graph")>
import <#if namespace??>${namespace}.</#if>${java.nameNamespace(app.name)}.dsa.Graph;
</#if>

/**
 * 【${modelbase.get_object_label(obj)}】存储事务化的服务规范。
 *
 * @since ${version}
 */
public interface ${typename}Service {

  /**
   * 批处理（插入、更新、删除）【${modelbase.get_object_label(obj)}】对象。
   *
   * @param existingQuery
   *        用于获取已经存在的数据集合的查询对象
   *
   * @param compareFields
   *        用于比较已经持久化的集合和用户编辑传入的集合相互比较的字段名称
   *
   * @param queries
   *        多个【${modelbase.get_object_label(obj)}】查询对象，待持久化数据，包括已经存在的更新和新增的插入
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  // void save${inflector.pluralize(typename)}(${typename}Query existingQuery, List<String> compareFields, List<${typename}Query> queries) throws ServiceException;

  /**
   * 保存多个【${modelbase.get_object_label(obj)}】对象。
   *
   * @param queries
   *        多个【${modelbase.get_object_label(obj)}】查询对象
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  void save${java.nameType(modelbase.get_object_plural(obj))}(List<${typename}Query> queries) throws ServiceException;
  
  /**
   * 保存【${modelbase.get_object_label(obj)}】对象。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 被赋予对象标识的【${modelbase.get_object_label(obj)}】对象
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  ${typename}Query save${typename}(${typename}Query query) throws ServiceException;
<#if obj.persistenceName??>  

  /**
   * 单纯地创建【${modelbase.get_object_label(obj)}】对象。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 被赋予对象标识的【${modelbase.get_object_label(obj)}】对象
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  // ${typename}Query create${typename}(${typename}Query query) throws ServiceException;
  
  /**
   * 单纯地更新【${modelbase.get_object_label(obj)}】对象。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 被赋予对象标识的【${modelbase.get_object_label(obj)}】对象
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  // ${typename}Query update${typename}(${typename}Query query) throws ServiceException;
</#if>  

  /**
   * 修改【${modelbase.get_object_label(obj)}】详细对象的部分信息。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象 
   *
   * @return ${typename}Query 查询到的唯一【${modelbase.get_object_label(obj)}】对象 
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  // ${typename}Query modify${typename}(${typename}Query query) throws ServiceException;

  /**
   * 查询【${modelbase.get_object_label(obj)}】列表对象。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 查询满足条件【${modelbase.get_object_label(obj)}】对象集合
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常  
   */
  default Pagination<${typename}Query> find${inflector.pluralize(typename)}(${typename}Query query) throws ServiceException {
    return find${inflector.pluralize(typename)}(query, true);
  }

  Pagination<${typename}Query> find${inflector.pluralize(typename)}(${typename}Query query, boolean findingReference) throws ServiceException;
  
  /**
   * 查询【${modelbase.get_object_label(obj)}】列表对象，但只取第一个，也就是唯一
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 查询满足条件且唯一【${modelbase.get_object_label(obj)}】对象集合
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常  
   */
  ${typename}Query get${typename}(${typename}Query query) throws ServiceException;
  
  /**
   * 读取【${modelbase.get_object_label(obj)}】详细对象。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象 
   *
   * @return ${typename}Query 查询到的唯一【${modelbase.get_object_label(obj)}】对象 
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  ${typename}Query read${typename}(${typename}Query query) throws ServiceException;
  
  /**
   * 聚合统计【${modelbase.get_object_label(obj)}】对象。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象 
   *
   * @return ${typename}Query 查询到的唯一【${modelbase.get_object_label(obj)}】对象 
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  // List<Map<String,Object>> aggregate${typename}(${typename}Query query) throws ServiceException;
  
  /**
   * 删除（物理删除）【${modelbase.get_object_label(obj)}】对象。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象 
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  void delete${typename}(${typename}Query query) throws ServiceException;
<#list obj.attributes as attr>
  <#if attr.name == "state">
  
  // void enable${typename}(${typename}Query query) throws ServiceException;
  
  // void disable${typename}(${typename}Query query) throws ServiceException;
  </#if>
</#list>    
<#-------------------->
<#-- 业务唯一对象属性 -->    
<#-------------------->  
<#list uniqueGroups as uniqueAttrs>
  
  /**
   * 通过业务唯一字段查询【${modelbase.get_object_label(obj)}】对象。
  <#list uniqueAttrs as uniqueAttr>  
   *   
   * @param ${modelbase.get_attribute_sql_name(uniqueAttr)}
   *        【${modelbase.get_attribute_label(uniqueAttr)}】
  </#list> 
   *
   * @return ${typename}Query 业务唯一【${modelbase.get_object_label(obj)}】对象 
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常   
   */
  ${typename}Query find${typename}By<@modelbase4java.print_find_by_unique_name attrs=uniqueAttrs />(<@modelbase4java.print_find_by_unique_parameters attrs=uniqueAttrs />) throws ServiceException;
</#list>
<#------------->
<#-- 特殊型态 -->    
<#------------->   
<#if obj.isLabelled("tree")>

  List<${java.nameType(obj.name)}Query> findHierarchical${java.nameType(inflector.pluralize(obj.name))}() throws ServiceException;

  ${java.nameType(obj.name)}Query findHierarchical${java.nameType(obj.name)}(${modelbase4java.type_attribute_primitive(idAttrs[0])} ${modelbase.get_attribute_sql_name(idAttrs[0])}) throws ServiceException;
</#if>
<#if obj.isLabelled("graph")>

  /**
   * 根据标识查询并组装【${modelbase.get_object_label(obj)}】的 Graph 对象。
   *
   * @param ${modelbase.get_attribute_sql_name(idAttrs[0])}
   *        【${modelbase.get_attribute_label(idAttrs[0])}】
   *
   * @return Graph<${typename}Query, ${java.nameType(obj.getLabelledOption("graph", "vertex"))}Query, ${java.nameType(obj.getLabelledOption("graph", "edge"))}Query> 图对象
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常
   */
  Graph<${typename}Query, ${java.nameType(obj.getLabelledOption("graph", "vertex"))}Query, ${java.nameType(obj.getLabelledOption("graph", "edge"))}Query> findTopological${typename}(${modelbase4java.type_attribute_primitive(idAttrs[0])} ${modelbase.get_attribute_sql_name(idAttrs[0])}) throws ServiceException;
</#if>
<#if obj.getLabelledOption("graph", "instance")??>
  <#assign instObj = model.findObjectByName(obj.getLabelledOption("graph", "instance"))>

  /**
   * 根据当前模板图标识，实例化生成并保存【${modelbase.get_object_label(instObj)}】的 Graph 对象。
   *
   * @param ${modelbase.get_attribute_sql_name(idAttrs[0])}
   *        【${modelbase.get_attribute_label(idAttrs[0])}】
   *
   * @return Graph<${java.nameType(instObj.name)}Query, ${java.nameType(instObj.getLabelledOption("graph", "vertex"))}Query, ${java.nameType(instObj.getLabelledOption("graph", "edge"))}Query> 新建的实例图对象
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常
   */
  Graph<${java.nameType(instObj.name)}Query, ${java.nameType(instObj.getLabelledOption("graph", "vertex"))}Query, ${java.nameType(instObj.getLabelledOption("graph", "edge"))}Query> createTopological${java.nameType(obj.getLabelledOption("graph", "instance"))}(${modelbase4java.type_attribute_primitive(idAttrs[0])} ${modelbase.get_attribute_sql_name(idAttrs[0])}) throws ServiceException;
</#if>
<#if obj.isLabelled("composite")>

  /**
   * 查询【${modelbase.get_object_label(obj)}】合成对象的装配器。
   *
   * @param query
   *        【${modelbase.get_object_label(obj)}】查询对象
   *
   * @return 查询满足条件【${modelbase.get_object_label(obj)}】合成对象的装配器
   *
   * @throws ServiceException
   *        发生任何错误，都抛出此类型异常  
   */
  List<${java.nameType(obj.name)}Query> aggregate${java.nameType(inflector.pluralize(obj.name))}(${java.nameType(obj.name)}Query query) throws ServiceException;
</#if>
}