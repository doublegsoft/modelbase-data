<#import "/$/modelbase.ftl" as modelbase>
<#import "/$/modelbase4java.ftl" as modelbase4java>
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
<#if obj.isLabelled("graph")>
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
    // TODO: JSON 类型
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

    // 保存前要重置对象，规则如下：
    // 1. 引用的对象有值，是会参与保存的
    // 2. 引用关系要用基本类型的属性去处理
    <#if modelbase.is_aggregate_like(obj)>
      <#list obj.attributes as attr>
        <#if attr.type.collection>
          <#assign collObj = model.findObjectByName(attr.type.componentType.name)>
    for (${java.nameType(collObj.name)}Query row : foundQuery.get${java.nameType(attr.name)}()) {
          <#list collObj.attributes as collAttr>
            <#if collAttr.type.custom>
      row.set${java.nameType(collAttr.name)}(null);
            </#if>
          </#list>
    }
        </#if>
      </#list>
    </#if>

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
  public void test_22_save_full_and_find() throws Exception {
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

  @Test
  public void test_23_save_without_id_and_find() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class);
    ${java.nameType(obj.name)}Query toSaveQuery = test${java.nameType(obj.name)}();
<#if idAttrs?size == 1 && !idAttrs[0].type.custom && obj.isLabelled("persistence")>
  <#list idAttrs as idAttr>
    toSaveQuery.${modelbase4java.name_setter(idAttr)}(null);
  </#list>
<#elseif modelbase.is_aggregate_like(obj)>
  <#-- 根对象主键不能被一对一引用 -->
  <#assign attrRoot = obj.attributes[0]>
  <#assign rootObj = model.findObjectByName(attrRoot.type.name)>
  <#assign rootObjIdAttr = rootObj.getIdentifiableAttribute()>
  <#assign existingOne2One = false>
  <#assign existingMeta = false>
  <#list obj.attributes as attr>
    <#if attr?index == 0><#continue></#if>
    <#if !attr.type.custom><#continue></#if>
    <#assign refObj = model.findObjectByName(attr.type.name)>
    <#list refObj.attributes as refObjAttr>
      <#if refObjAttr.identifiable && refObjAttr.type.name == rootObj.name>
        <#assign existingOne2One = true>
        <#break>
      </#if>
    </#list>
    <#if refObj.isLabelled("meta")>
      <#assign existingMeta = true>
      <#break>
    </#if>
  </#list>
  <#if !existingOne2One && !existingMeta>
    toSaveQuery.set${java.nameType(attrRoot.name)}Id(null);
    <#list modelbase.get_id_attributes(rootObj) as idAttr>
    toSaveQuery.get${java.nameType(attrRoot.name)}().${modelbase4java.name_setter(idAttr)}(null);
    </#list>
  </#if>
</#if>

    ${java.nameType(obj.name)}Query savedQuery = service.save${java.nameType(obj.name)}(toSaveQuery);
    Assert.assertNotNull(savedQuery);
<#if (obj.isLabelled("composite") && idAttrs?size > 0) || obj.isLabelled("persistence")>

    // 验证全部非主键可持久化属性的值
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
  <#list idAttrs as idAttr>
    <#if idAttr.type.name == "datetime"><#continue></#if>
    toFindQuery.${modelbase4java.name_setter(idAttr)}(savedQuery.${modelbase4java.name_getter(idAttr)}());
  </#list>
    Pagination<${java.nameType(obj.name)}Query> page = service.find${java.nameType(inflector.pluralize(obj.name))}(toFindQuery);
    ${java.nameType(obj.name)}Query foundQuery = page.getData().get(0);

  <#list obj.attributes as attr>
    <#if modelbase.is_attribute_system(attr)><#continue></#if>
    <#if attr.type.collection><#continue></#if>
    <#if attr.constraint.defaultValue??><#continue></#if>
    <#if attr.name?starts_with("parent")><#continue></#if>
    <#if idAttrs?map(x -> x.name)?seq_contains(attr.name)><#continue></#if>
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
  <#assign rootObj = model.findObjectByName(attrRoot.type.name)>
  <#assign rootIdAttrs = modelbase.get_id_attributes(rootObj)>
  <#assign rootObjIdAttr = rootIdAttrs?first>

    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
    ${java.nameType(rootObj.name)}Query toFind${java.nameType(attrRoot.name)} = new ${java.nameType(rootObj.name)}Query();
    toFindQuery.set${java.nameType(attrRoot.name)}(toFind${java.nameType(attrRoot.name)});
    toFind${java.nameType(attrRoot.name)}.${modelbase4java.name_setter(rootObjIdAttr)}(savedQuery.get${java.nameType(attrRoot.name)}Id());
    Pagination<${java.nameType(obj.name)}Query> page = service.find${java.nameType(inflector.pluralize(obj.name))}(toFindQuery);
    ${java.nameType(obj.name)}Query foundQuery = page.getData().get(0);

    ${java.nameType(rootObj.name)}Query toSave${java.nameType(attrRoot.name)} = toSaveQuery.get${java.nameType(attrRoot.name)}();
    ${java.nameType(rootObj.name)}Query found${java.nameType(attrRoot.name)} = foundQuery.get${java.nameType(attrRoot.name)}();
  <#list rootObj.attributes as attr>
    <#if modelbase.is_attribute_system(attr)><#continue></#if>
    <#if attr.type.collection><#continue></#if>
    <#if attr.constraint.defaultValue??><#continue></#if>
    <#if attr.name?starts_with("parent")><#continue></#if>
    <#if rootIdAttrs?map(x -> x.name)?seq_contains(attr.name)><#continue></#if>
    <#if attr.type.name == "number">
    Assert.assertEquals(0, toSave${java.nameType(attrRoot.name)}.${modelbase4java.name_getter(attr)}().compareTo(found${java.nameType(attrRoot.name)}.${modelbase4java.name_getter(attr)}()));
    <#elseif attr.type.name == "datetime" || attr.type.name == "date">
    Assert.assertTrue(isSameDate(toSave${java.nameType(attrRoot.name)}.${modelbase4java.name_getter(attr)}(), found${java.nameType(attrRoot.name)}.${modelbase4java.name_getter(attr)}()));
    <#elseif attr.constraint.domainType.name?starts_with("{") && attr.constraint.domainType.name?ends_with("}")>
    // TODO: JSON
    Assert.assertNotNull(found${java.nameType(attrRoot.name)}.${modelbase4java.name_getter(attr)}());
    <#else>
    Assert.assertEquals(toSave${java.nameType(attrRoot.name)}.${modelbase4java.name_getter(attr)}(), found${java.nameType(attrRoot.name)}.${modelbase4java.name_getter(attr)}());
    </#if>
  </#list>
  <#if !modelbase.is_aggregate_like(obj)>
    <#list obj.attributes as attr>
      <#if attr?index == 0><#continue></#if>
      <#if attr.type.custom>
    Assert.assertNotNull(foundQuery.get${java.nameType(attr.name)}());
      </#if>
    </#list>
  </#if>
</#if>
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

<#include "/$/test/ServiceTest.tree.ftl">
<#include "/$/test/ServiceTest.graph.ftl">
<#include "/$/test/ServiceTest.throw.ftl">
}