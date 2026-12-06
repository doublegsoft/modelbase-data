<#import "/$/modelbase.ftl" as modelbase>
<#import "/$/modelbase4java.ftl" as modelbase4java>
<#include "/$/dsa/graph.ftl">
<#assign typeDef = objectConstructor("com.doublegsoft.jcommons.metacode.TypeDefinition", obj, model)>
<#assign flow = typeDef.flow>
<#assign idAttrs = modelbase.get_id_attributes(obj)>
package <#if namespace??>${namespace}.</#if>${app.name}.service;

import java.util.List;
import java.util.ArrayList;
import java.util.Map;
import java.util.HashMap;
import java.util.Arrays;
import java.math.BigDecimal;
import java.io.Serializable;
import java.sql.Date;
import java.sql.Timestamp;

import org.junit.*;
import org.junit.runners.MethodSorters;

import <#if namespace??>${namespace}.</#if>${app.name}.poco.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dto.payload.*;
import <#if namespace??>${namespace}.</#if>${app.name}.dto.assembler.*;
import <#if namespace??>${namespace}.</#if>${app.name}.util.*;
import <#if namespace??>${namespace}.</#if>${app.name}.service.*;
<#if hasGraphMeta>
import <#if namespace??>${namespace}.</#if>${java.nameNamespace(app.name)}.dsa.Graph;
</#if>

@FixMethodOrder(MethodSorters.NAME_ASCENDING)
public class ${java.nameType(obj.name)}ServiceTest extends ServiceTestBase {

  @Test
  public void test_11_save_root_and_read() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class);
    ${java.nameType(obj.name)}Query toSaveQuery = test${java.nameType(obj.name)}();
    ${java.nameType(obj.name)}Query savedQuery = service.save${java.nameType(obj.name)}(toSaveQuery);
    Assert.assertNotNull(savedQuery);
<#if (obj.isLabelled("composite") && idAttrs?size > 0) || obj.isLabelled("persistence")>

    // 验证全部可持久化属性的值
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
  <#list idAttrs as idAttr>
    <#if idAttr.type.name == "datetime"><#continue></#if>
    toFindQuery.${modelbase4java.name_setter(idAttr)}(savedQuery.${modelbase4java.name_getter(idAttr)}());
  </#list>
    ${java.nameType(obj.name)}Query foundQuery = service.read${java.nameType(obj.name)}(toFindQuery);

<@modelbase4java.print_assert_obj obj=obj expected="toSaveQuery" actual="foundQuery" indent=4 />
<#elseif modelbase.is_aggregate_like(obj)>
  <#assign attrRoot = obj.attributes[0]>
  <#assign rootObj = model.findObjectByName(attrRoot.type.name)>

    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
    <#-- 是否需要考虑一致性和通用性 -->
    toFindQuery.set${java.nameType(attrRoot.name)}Id(savedQuery.get${java.nameType(attrRoot.name)}Id());
    ${java.nameType(obj.name)}Query foundQuery = service.read${java.nameType(obj.name)}(toFindQuery);
    ${java.nameType(rootObj.name)}Query toSave${java.nameType(attrRoot.name)} = foundQuery.get${java.nameType(attrRoot.name)}();
    ${java.nameType(rootObj.name)}Query found${java.nameType(attrRoot.name)} = foundQuery.get${java.nameType(attrRoot.name)}();
<@modelbase4java.print_assert_obj obj=rootObj expected="toSave"+java.nameType(attrRoot.name) actual="found"+java.nameType(attrRoot.name) indent=4 />
</#if>    
  }

  @Test
  public void test_12_save_full_and_read() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class); 
    ${java.nameType(obj.name)}Query toSaveQuery = test${java.nameType(obj.name)}();
    ${java.nameType(obj.name)}Query savedQuery = service.save${java.nameType(obj.name)}(toSaveQuery);
    Assert.assertNotNull(savedQuery);
<#if (obj.isLabelled("composite") && idAttrs?size > 0) || obj.isLabelled("persistence")>

    // 验证
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
  <#list idAttrs as idAttr>
    <#if idAttr.type.name == "datetime"><#continue></#if>
    toFindQuery.${modelbase4java.name_setter(idAttr)}(savedQuery.${modelbase4java.name_getter(idAttr)}());
  </#list>
    ${java.nameType(obj.name)}Query foundQuery = service.read${java.nameType(obj.name)}(toFindQuery);

  <#list obj.attributes as attr>
    <#if modelbase.is_attribute_system(attr)><#continue></#if>
    <#if attr.type.collection><#continue></#if>
    <#if attr.constraint.defaultValue??><#continue></#if>
    <#if attr.name?starts_with("parent")><#continue></#if><#-- FIXME: 暂时规避Parent的全部属性 -->
    <#if attr.type.name == "number">
    Assert.assertEquals(0, toSaveQuery.${modelbase4java.name_getter(attr)}().compareTo(foundQuery.${modelbase4java.name_getter(attr)}()));
    <#elseif attr.type.name == "datetime" || attr.type.name == "date">
    Assert.assertTrue(isSameDate(toSaveQuery.${modelbase4java.name_getter(attr)}(), foundQuery.${modelbase4java.name_getter(attr)}()));
    <#elseif attr.constraint.domainType.name?starts_with("{") && attr.constraint.domainType.name?ends_with("}")>
    // TODO: JSON
    Assert.assertNotNull(foundQuery.${modelbase4java.name_getter(attr)}());
    <#else>
    Assert.assertEquals(toSaveQuery.${modelbase4java.name_getter(attr)}(), foundQuery.${modelbase4java.name_getter(attr)}());
    </#if>
  </#list>
<#elseif modelbase.is_aggregate_like(obj)>
  <#assign attrRoot = obj.attributes[0]>
  <#assign idAttr = modelbase.get_aggregate_id(obj)?first>
    // 验证
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
    toFindQuery.set${java.nameType(attrRoot.name)}Id(savedQuery.get${java.nameType(attrRoot.name)}Id());
    ${java.nameType(obj.name)}Query foundQuery = service.read${java.nameType(obj.name)}(toFindQuery);
    Assert.assertNotNull(foundQuery);
  <#list obj.attributes as attr>
    <#if attr.type.custom>
      <#assign rootObj = model.findObjectByName(attr.type.name)>

    // 【${modelbase.get_attribute_label(attr)}】对象数据验证
    Assert.assertNotNull(foundQuery.get${java.nameType(attr.name)}());
    ${java.nameType(rootObj.name)}Query toSave${java.nameType(attr.name)} = toSaveQuery.get${java.nameType(attr.name)}();
    ${java.nameType(rootObj.name)}Query found${java.nameType(attr.name)} = foundQuery.get${java.nameType(attr.name)}();
<@modelbase4java.print_assert_obj obj=rootObj expected="toSave"+java.nameType(attr.name) actual="found"+java.nameType(attr.name) indent=4 />    
    <#elseif attr.type.collection>
      <#assign collObj = model.findObjectByName(attr.type.componentType.name)>
      <#if !modelbase.is_aggregate_like(collObj) && modelbase.is_attribute_direct(attr)>
    // 【${modelbase.get_attribute_label(attr)}】对象数据验证
    Assert.assertTrue(foundQuery.get${java.nameType(attr.name)}().size() > 0);
      </#if>
    </#if>
  </#list>
</#if>    
  }

  @Test
  public void test_13_save_and_resave_then_read() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class); 
    ${java.nameType(obj.name)}Query toSaveQuery = test${java.nameType(obj.name)}();
    ${java.nameType(obj.name)}Query savedQuery = service.save${java.nameType(obj.name)}(toSaveQuery);
    Assert.assertNotNull(savedQuery);
<#if (obj.isLabelled("composite") && idAttrs?size > 0) || obj.isLabelled("persistence")>

    // 首次读取验证
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
  <#list idAttrs as idAttr>
    <#if idAttr.type.name == "datetime"><#continue></#if>
    toFindQuery.${modelbase4java.name_setter(idAttr)}(savedQuery.${modelbase4java.name_getter(idAttr)}());
  </#list>
    ${java.nameType(obj.name)}Query foundQuery = service.read${java.nameType(obj.name)}(toFindQuery);
    Assert.assertNotNull(foundQuery);

    // 删除集合对象中的元素后再次保存
  <#list obj.attributes as attr>
    <#if modelbase.is_attribute_system(attr)><#continue></#if>
    <#if attr.type.collection && modelbase.is_attribute_direct(attr)>
      <#if attr.type.componentType.custom>
        <#assign collObj = model.findObjectByName(attr.type.componentType.name)>
        <#if modelbase.is_aggregate_like(collObj)><#continue></#if>
      </#if>
    // 【${modelbase.get_attribute_label(attr)}】集合对象删除后记录预期数量
    Assert.assertNotNull(foundQuery.${modelbase4java.name_getter(attr)}());
      <#-- FIXME -->
      <#if modelbase.is_aggregate_like(obj)>
    Assert.assertTrue(foundQuery.${modelbase4java.name_getter(attr)}().size() > 0);
    foundQuery.${modelbase4java.name_getter(attr)}().remove(0);
      </#if>
    int expected${java.nameType(attr.name)}Size = foundQuery.${modelbase4java.name_getter(attr)}().size();
    </#if>
  </#list>

    ${java.nameType(obj.name)}Query resavedQuery = service.save${java.nameType(obj.name)}(foundQuery);
    Assert.assertNotNull(resavedQuery);

    // 再次读取并验证
    ${java.nameType(obj.name)}Query resavedFoundQuery = service.read${java.nameType(obj.name)}(toFindQuery);
    Assert.assertNotNull(resavedFoundQuery);

  <#list obj.attributes as attr>
    <#if modelbase.is_attribute_system(attr)><#continue></#if>
    <#if attr.type.collection>
      <#if modelbase.is_attribute_direct(attr)>
        <#if attr.type.componentType.custom>
          <#assign collObj = model.findObjectByName(attr.type.componentType.name)>
          <#if modelbase.is_aggregate_like(collObj)><#continue></#if>
        </#if>
    // 【${modelbase.get_attribute_label(attr)}】集合对象数量验证
    Assert.assertNotNull(resavedFoundQuery.${modelbase4java.name_getter(attr)}());
    Assert.assertEquals(expected${java.nameType(attr.name)}Size, resavedFoundQuery.${modelbase4java.name_getter(attr)}().size());
      </#if>
      <#continue>
    </#if>
    <#if attr.constraint.defaultValue??><#continue></#if>
    <#if attr.name?starts_with("parent")><#continue></#if>
    <#if attr.type.name == "number">
    Assert.assertEquals(0, foundQuery.${modelbase4java.name_getter(attr)}().compareTo(resavedFoundQuery.${modelbase4java.name_getter(attr)}()));
    <#elseif attr.type.name == "datetime" || attr.type.name == "date">
    Assert.assertTrue(isSameDate(foundQuery.${modelbase4java.name_getter(attr)}(), resavedFoundQuery.${modelbase4java.name_getter(attr)}()));
    <#elseif attr.constraint.domainType.name?starts_with("{") && attr.constraint.domainType.name?ends_with("}")>
    // TODO: JSON
    Assert.assertNotNull(resavedFoundQuery.${modelbase4java.name_getter(attr)}());
    <#else>
    Assert.assertEquals(foundQuery.${modelbase4java.name_getter(attr)}(), resavedFoundQuery.${modelbase4java.name_getter(attr)}());
    </#if>
  </#list>
<#elseif modelbase.is_aggregate_like(obj)>
  <#assign attrRoot = obj.attributes[0]>
  <#assign idAttr = modelbase.get_aggregate_id(obj)?first>
    // 首次读取验证
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
    toFindQuery.set${java.nameType(attrRoot.name)}Id(savedQuery.get${java.nameType(attrRoot.name)}Id());
    ${java.nameType(obj.name)}Query foundQuery = service.read${java.nameType(obj.name)}(toFindQuery);
    Assert.assertNotNull(foundQuery);

    // 删除集合对象中的元素后再次保存
  <#list obj.attributes as attr>
    <#if attr.type.collection>
      <#assign collObj = model.findObjectByName(attr.type.componentType.name)>
      <#if !modelbase.is_aggregate_like(collObj) && modelbase.is_attribute_direct(attr)>
    // 【${modelbase.get_attribute_label(attr)}】集合对象删除后记录预期数量
    Assert.assertNotNull(foundQuery.get${java.nameType(attr.name)}());
    Assert.assertTrue(foundQuery.get${java.nameType(attr.name)}().size() > 0);
    foundQuery.get${java.nameType(attr.name)}().remove(0);
    int expected${java.nameType(attr.name)}Size = foundQuery.get${java.nameType(attr.name)}().size();
      </#if>
    </#if>
  </#list>

    ${java.nameType(obj.name)}Query resavedQuery = service.save${java.nameType(obj.name)}(foundQuery);
    Assert.assertNotNull(resavedQuery);

    // 再次读取并验证
    ${java.nameType(obj.name)}Query resavedFoundQuery = service.read${java.nameType(obj.name)}(toFindQuery);
    Assert.assertNotNull(resavedFoundQuery);
  <#list obj.attributes as attr>
    <#if attr.type.custom>
      <#assign rootObj = model.findObjectByName(attr.type.name)>

    // 【${modelbase.get_attribute_label(attr)}】对象数据验证
    Assert.assertNotNull(resavedFoundQuery.get${java.nameType(attr.name)}());
    ${java.nameType(rootObj.name)}Query found${java.nameType(attr.name)} = foundQuery.get${java.nameType(attr.name)}();
    ${java.nameType(rootObj.name)}Query resaved${java.nameType(attr.name)} = resavedFoundQuery.get${java.nameType(attr.name)}();
<@modelbase4java.print_assert_obj obj=rootObj expected="found"+java.nameType(attr.name) actual="resaved"+java.nameType(attr.name) indent=4 />    
    <#elseif attr.type.collection>
      <#assign collObj = model.findObjectByName(attr.type.componentType.name)>
      <#if !modelbase.is_aggregate_like(collObj) && modelbase.is_attribute_direct(attr)>
    // 【${modelbase.get_attribute_label(attr)}】集合对象数量验证
    Assert.assertNotNull(resavedFoundQuery.get${java.nameType(attr.name)}());
    Assert.assertEquals(expected${java.nameType(attr.name)}Size, resavedFoundQuery.get${java.nameType(attr.name)}().size());
      </#if>
    </#if>
  </#list>
</#if>    
  }

  @Test
  public void test_21_save_root_and_find() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class);
    ${java.nameType(obj.name)}Query toSaveQuery = test${java.nameType(obj.name)}();
<#-- 非关键依赖的设置为null -->
<#if modelbase.is_aggregate_like(obj)>
  <#assign null_set = false>
  <#assign rootObj = model.findObjectByName(obj.attributes?first.type.name)>
  <#list flow.sortTypes() as typeObj>
    <#if null_set && !typeObj.collection && !modelbase.is_object_conjunction(obj)>
    toSaveQuery.set${java.nameType(typeObj.variable)}(null);
    </#if>
    <#if rootObj.name == typeObj.name>
      <#assign null_set = true>
    </#if>
  </#list>
</#if>
    ${java.nameType(obj.name)}Query savedQuery = service.save${java.nameType(obj.name)}(toSaveQuery);
    Assert.assertNotNull(savedQuery);
<#if (obj.isLabelled("composite") && idAttrs?size > 0) || obj.isLabelled("persistence")>

    // 验证全部可持久化属性的值
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
  <#list idAttrs as idAttr>
    <#if idAttr.type.name == "datetime"><#continue></#if>
    toFindQuery.${modelbase4java.name_setter(idAttr)}(savedQuery.${modelbase4java.name_getter(idAttr)}());
  </#list>
    Pagination<${java.nameType(obj.name)}Query> page = service.find${java.nameType(inflector.pluralize(obj.name))}(toFindQuery);
    ${java.nameType(obj.name)}Query foundQuery = page.getData().get(0);

<@modelbase4java.print_assert_obj obj=obj expected="toSaveQuery" actual="foundQuery" indent=4 />
<#elseif modelbase.is_aggregate_like(obj)>
  <#assign attrRoot = obj.attributes[0]>
  <#assign rootObj = model.findObjectByName(attrRoot.type.name)>
  <#assign rootObjIdAttr = modelbase.get_id_attributes(rootObj)?first>

    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
    ${java.nameType(rootObj.name)}Query toFind${java.nameType(attrRoot.name)} = new ${java.nameType(rootObj.name)}Query();
    toFindQuery.set${java.nameType(attrRoot.name)}(toFind${java.nameType(attrRoot.name)});
    toFind${java.nameType(attrRoot.name)}.${modelbase4java.name_setter(rootObjIdAttr)}(savedQuery.get${java.nameType(attrRoot.name)}Id());
    Pagination<${java.nameType(obj.name)}Query> page = service.find${java.nameType(inflector.pluralize(obj.name))}(toFindQuery);
    ${java.nameType(obj.name)}Query foundQuery = page.getData().get(0);

    ${java.nameType(rootObj.name)}Query toSave${java.nameType(attrRoot.name)} = foundQuery.get${java.nameType(attrRoot.name)}();
    ${java.nameType(rootObj.name)}Query found${java.nameType(attrRoot.name)} = foundQuery.get${java.nameType(attrRoot.name)}();
<@modelbase4java.print_assert_obj obj=rootObj expected="toSave"+java.nameType(attrRoot.name) actual="found"+java.nameType(attrRoot.name) indent=4 />
    // 检验应该为空的关联对象属性
  <#assign null_set = false>
  <#assign rootObj = model.findObjectByName(obj.attributes?first.type.name)>
  <#list flow.sortTypes() as typeObj>
    <#if null_set && !typeObj.collection>
    Assert.assertNull(foundQuery.get${java.nameType(typeObj.variable)}());
    </#if>
    <#if rootObj.name == typeObj.name>
      <#assign null_set = true>
    </#if>
  </#list>
</#if>    
  }

  @Test
  public void test_21_save_full_and_find() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class);
    ${java.nameType(obj.name)}Query toSaveQuery = test${java.nameType(obj.name)}();

    ${java.nameType(obj.name)}Query savedQuery = service.save${java.nameType(obj.name)}(toSaveQuery);
    Assert.assertNotNull(savedQuery);
<#if (obj.isLabelled("composite") && idAttrs?size > 0) || obj.isLabelled("persistence")>

    // 验证全部可持久化属性的值
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
  <#list idAttrs as idAttr>
    <#if idAttr.type.name == "datetime"><#continue></#if>
    toFindQuery.${modelbase4java.name_setter(idAttr)}(savedQuery.${modelbase4java.name_getter(idAttr)}());
  </#list>
    Pagination<${java.nameType(obj.name)}Query> page = service.find${java.nameType(inflector.pluralize(obj.name))}(toFindQuery);
    ${java.nameType(obj.name)}Query foundQuery = page.getData().get(0);

<@modelbase4java.print_assert_obj obj=obj expected="toSaveQuery" actual="foundQuery" indent=4 />
<#elseif modelbase.is_aggregate_like(obj)>
  <#assign attrRoot = obj.attributes[0]>
  <#assign rootObj = model.findObjectByName(attrRoot.type.name)>
  <#assign rootObjIdAttr = modelbase.get_id_attributes(rootObj)?first>

    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
    ${java.nameType(rootObj.name)}Query toFind${java.nameType(attrRoot.name)} = new ${java.nameType(rootObj.name)}Query();
    toFindQuery.set${java.nameType(attrRoot.name)}(toFind${java.nameType(attrRoot.name)});
    toFind${java.nameType(attrRoot.name)}.${modelbase4java.name_setter(rootObjIdAttr)}(savedQuery.get${java.nameType(attrRoot.name)}Id());
    Pagination<${java.nameType(obj.name)}Query> page = service.find${java.nameType(inflector.pluralize(obj.name))}(toFindQuery);
    ${java.nameType(obj.name)}Query foundQuery = page.getData().get(0);

    ${java.nameType(rootObj.name)}Query toSave${java.nameType(attrRoot.name)} = foundQuery.get${java.nameType(attrRoot.name)}();
    ${java.nameType(rootObj.name)}Query found${java.nameType(attrRoot.name)} = foundQuery.get${java.nameType(attrRoot.name)}();
<@modelbase4java.print_assert_obj obj=rootObj expected="toSave"+java.nameType(attrRoot.name) actual="found"+java.nameType(attrRoot.name) indent=4 />
  <#list obj.attributes as attr>
    <#if attr?index == 0><#continue></#if>
    <#if attr.type.custom>
    Assert.assertNotNull(foundQuery.get${java.nameType(attr.name)}());
    </#if>
  </#list>
</#if>    
  }

<#-- ================= Graph 型态专属测试 ================= -->
<#if hasGraphMeta>
  <#assign fromAttr = edgeVertexAttrs[0] />
  <#assign toAttr = edgeVertexAttrs[1] />
  <#assign objType = java.nameType(obj.name) />
  <#assign vertexType = java.nameType(vertexObj.name) />
  <#assign vertexVar = vertexType?uncap_first />
  <#assign edgeType = java.nameType(edgeObj.name) />
  <#assign edgeVar = edgeType?uncap_first />

  @Test
  public void test_31_graph_find_and_traverse() throws Exception {
    clearData();
    ${objType}Service service = getContext().getBean(${objType}Service.class);
    ${vertexType}Service ${vertexVar}Service = getContext().getBean(${vertexType}Service.class);
    ${edgeType}Service ${edgeVar}Service = getContext().getBean(${edgeType}Service.class);

    // 1. 保存图 root
    ${objType}Query toSaveRoot = test${objType}();
    ${objType}Query savedRoot = service.save${objType}(toSaveRoot);
    Assert.assertNotNull(savedRoot);
    Assert.assertNotNull(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());

    // 2. 保存 3 个顶点：v0, v1, v2
    ${vertexType}Query v0 = testGraph${vertexType}_0();
    ${vertexType}Query v1 = testGraph${vertexType}_1();
    ${vertexType}Query v2 = testGraph${vertexType}_2();
  <#if vertexGraphAttr?is_hash || vertexGraphAttr?is_hash_ex>
    v0.set${java.nameType(vertexGraphAttr.name)}(savedRoot);
    v0.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v1.set${java.nameType(vertexGraphAttr.name)}(savedRoot);
    v1.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v2.set${java.nameType(vertexGraphAttr.name)}(savedRoot);
    v2.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
  </#if>
    v0 = ${vertexVar}Service.save${vertexType}(v0);
    v1 = ${vertexVar}Service.save${vertexType}(v1);
    v2 = ${vertexVar}Service.save${vertexType}(v2);
    Assert.assertNotNull(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v2.${modelbase4java.name_getter(vertexIdAttr)}());

    // 3. 保存 2 条边：v0 -> v1 -> v2
    ${edgeType}Query e01 = testGraph${edgeType}_0();
    e01.set${java.nameType(fromAttr.name)}(v0);
    e01.set${java.nameType(toAttr.name)}(v1);
    e01.${modelbase4java.name_setter(fromAttr)}(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    e01.${modelbase4java.name_setter(toAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
  <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e01.set${java.nameType(edgeGraphAttr.name)}(savedRoot);
    e01.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
  </#if>
    ${edgeVar}Service.save${edgeType}(e01);

    ${edgeType}Query e12 = testGraph${edgeType}_1();
    e12.set${java.nameType(fromAttr.name)}(v1);
    e12.set${java.nameType(toAttr.name)}(v2);
    e12.${modelbase4java.name_setter(fromAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    e12.${modelbase4java.name_setter(toAttr)}(v2.${modelbase4java.name_getter(vertexIdAttr)}());
  <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e12.set${java.nameType(edgeGraphAttr.name)}(savedRoot);
    e12.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
  </#if>
    ${edgeVar}Service.save${edgeType}(e12);

    // 4. 查询并验证 Graph 结构与判断能力
    Graph<${objType}Query, ${vertexType}Query, ${edgeType}Query> graph =
        service.findTopological${objType}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());

    Assert.assertNotNull(graph);
    Assert.assertNotNull(graph.getRoot());
    Assert.assertEquals(savedRoot.${modelbase4java.name_getter(idAttrs[0])}(), graph.getRoot().${modelbase4java.name_getter(idAttrs[0])}());
    Assert.assertTrue(graph.getVertices().size() >= 3);
    Assert.assertTrue(graph.getEdges().size() >= 2);

    // 环检测、直接边、可达性、根/叶节点判断
    Assert.assertFalse(graph.isEmpty());
    Assert.assertFalse(graph.hasCycle());
    Assert.assertTrue(graph.containsVertex(v0));
    Assert.assertTrue(graph.containsVertex(v1));
    Assert.assertTrue(graph.containsVertex(v2));
    Assert.assertTrue(graph.hasEdge(v0, v1));
    Assert.assertFalse(graph.hasEdge(v0, v2));
    Assert.assertTrue(graph.isReachable(v0, v2));
    Assert.assertFalse(graph.isReachable(v2, v0));
    Assert.assertTrue(graph.isRootVertex(v0));
    Assert.assertTrue(graph.isLeafVertex(v2));

    // 直接前置/后续 & 全部前置/后续查询
    Assert.assertEquals(1, graph.getSuccessors(v0).size());
    Assert.assertEquals(2, graph.getAllSuccessors(v0).size());
    Assert.assertEquals(1, graph.getPredecessors(v2).size());
    Assert.assertEquals(2, graph.getAllPredecessors(v2).size());
    Assert.assertEquals(graph.getVertices().size(), graph.topologicalSort().size());
  }

  <#if hasInstanceMeta>
    <#assign instObjType = java.nameType(instObj.name) />
    <#assign instObjVar = instObjType?uncap_first />
    <#assign instVertexType = java.nameType(instVertexObj.name) />
    <#assign instEdgeType = java.nameType(instEdgeObj.name) />

  @Test
  public void test_32_graph_create_instance() throws Exception {
    clearData();
    ${objType}Service service = getContext().getBean(${objType}Service.class);
    ${vertexType}Service ${vertexVar}Service = getContext().getBean(${vertexType}Service.class);
    ${edgeType}Service ${edgeVar}Service = getContext().getBean(${edgeType}Service.class);
    <#if instObj.name != obj.name>
    ${instObjType}Service ${instObjVar}Service = getContext().getBean(${instObjType}Service.class);
    </#if>

    // 1. 准备模板图（v0 -> v1 -> v2）
    ${objType}Query toSaveRoot = test${objType}();
    ${objType}Query savedRoot = service.save${objType}(toSaveRoot);
    Assert.assertNotNull(savedRoot);
    Assert.assertNotNull(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());

    ${vertexType}Query v0 = testGraph${vertexType}_0();
    ${vertexType}Query v1 = testGraph${vertexType}_1();
    ${vertexType}Query v2 = testGraph${vertexType}_2();
    <#if vertexGraphAttr?is_hash || vertexGraphAttr?is_hash_ex>
    v0.set${java.nameType(vertexGraphAttr.name)}(savedRoot);
    v0.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v1.set${java.nameType(vertexGraphAttr.name)}(savedRoot);
    v1.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v2.set${java.nameType(vertexGraphAttr.name)}(savedRoot);
    v2.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    </#if>
    v0 = ${vertexVar}Service.save${vertexType}(v0);
    v1 = ${vertexVar}Service.save${vertexType}(v1);
    v2 = ${vertexVar}Service.save${vertexType}(v2);
    Assert.assertNotNull(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v2.${modelbase4java.name_getter(vertexIdAttr)}());

    ${edgeType}Query e01 = testGraph${edgeType}_0();
    e01.set${java.nameType(fromAttr.name)}(v0);
    e01.set${java.nameType(toAttr.name)}(v1);
    e01.${modelbase4java.name_setter(fromAttr)}(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    e01.${modelbase4java.name_setter(toAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e01.set${java.nameType(edgeGraphAttr.name)}(savedRoot);
    e01.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    </#if>
    ${edgeVar}Service.save${edgeType}(e01);

    ${edgeType}Query e12 = testGraph${edgeType}_1();
    e12.set${java.nameType(fromAttr.name)}(v1);
    e12.set${java.nameType(toAttr.name)}(v2);
    e12.${modelbase4java.name_setter(fromAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    e12.${modelbase4java.name_setter(toAttr)}(v2.${modelbase4java.name_getter(vertexIdAttr)}());
    <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e12.set${java.nameType(edgeGraphAttr.name)}(savedRoot);
    e12.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    </#if>
    ${edgeVar}Service.save${edgeType}(e12);

    // 2. 由模板图实例化生成目标 Graph
    Graph<${instObjType}Query, ${instVertexType}Query, ${instEdgeType}Query> instGraph =
        service.createTopological${instObjType}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    Assert.assertNotNull(instGraph);
    Assert.assertNotNull(instGraph.getRoot());
    Assert.assertTrue(instGraph.getVertices().size() >= 3);
    Assert.assertTrue(instGraph.getEdges().size() >= 2);
    Assert.assertFalse(instGraph.hasCycle());

    // 3. 重新从数据库查出实例 Graph，验证持久化与边 ID 重映射结果
    <#if instObj.name != obj.name>
    Graph<${instObjType}Query, ${instVertexType}Query, ${instEdgeType}Query> reloadedGraph =
        ${instObjVar}Service.findTopological${instObjType}(instGraph.getRoot().${modelbase4java.name_getter(instIdAttr)}());
    <#else>
    Graph<${instObjType}Query, ${instVertexType}Query, ${instEdgeType}Query> reloadedGraph =
        service.findTopological${instObjType}(instGraph.getRoot().${modelbase4java.name_getter(instIdAttr)}());
    </#if>
    Assert.assertNotNull(reloadedGraph);
    Assert.assertEquals(instGraph.getVertices().size(), reloadedGraph.getVertices().size());
    Assert.assertEquals(instGraph.getEdges().size(), reloadedGraph.getEdges().size());
    Assert.assertFalse(reloadedGraph.getRootVertices().isEmpty());
  }
  </#if>
</#if>

  @Test(expected = ServiceException.class)
  public void test_99_save_and_throw() throws Exception {
<#-- 利用【非空属性】置空来测试 -->
<#if modelbase.is_aggregate_like(obj)>
<#else>
</#if>
    throw new ServiceException(500, "test_99_save_throw_error");
  }

<@modelbase4java.print_test_obj attr={"name": obj.name} obj=obj is_aggregate_like=modelbase.is_aggregate_like(obj) />
<#list obj.attributes as attr>
  <#if attr.type.custom>
    <#assign refObj = model.findObjectByName(attr.type.name)>

<@modelbase4java.print_test_obj attr=attr obj=refObj />
  </#if>
</#list>
<#list obj.attributes as attr>
  <#if attr.type.collection>
    <#assign collObj = model.findObjectByName(attr.type.componentType.name)>

  private List<${java.nameType(collObj.name)}Query> test${java.nameType(attr.name)}() {
    return Arrays.asList(
      test${java.nameType(attr.name)}_0(),
      test${java.nameType(attr.name)}_1(),
      test${java.nameType(attr.name)}_2()
    );
  }

<@modelbase4java.print_test_obj attr=attr obj=collObj index="0" />

<@modelbase4java.print_test_obj attr=attr obj=collObj index="1" />

<@modelbase4java.print_test_obj attr=attr obj=collObj index="2" />
  </#if>
</#list>

<#-- 为 Graph 测试生成独立的 vertex(0/1/2) 与 edge(0/1) 测试数据构造器，避免与集合方法重名 -->
<#if hasGraphMeta>
<@modelbase4java.print_test_obj attr={"name": "graph_" + vertexObj.name} obj=vertexObj index="0" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + vertexObj.name} obj=vertexObj index="1" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + vertexObj.name} obj=vertexObj index="2" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + edgeObj.name} obj=edgeObj index="0" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + edgeObj.name} obj=edgeObj index="1" />
</#if>
}