  @Test(expected = ServiceException.class)
  public void test_98_read_and_throw() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class);
    ${java.nameType(obj.name)}Query toFindQuery = new ${java.nameType(obj.name)}Query();
<#if (obj.isLabelled("composite") && idAttrs?size > 0) || obj.isLabelled("persistence")>
  <#list idAttrs as idAttr>
    <#if idAttr.type.name == "datetime"><#continue></#if>
    <#assign idJavaType = modelbase4java.type_attribute_primitive(idAttr)>
    <#if idJavaType == "String">
    toFindQuery.${modelbase4java.name_setter(idAttr)}("0");
    <#elseif idJavaType == "Integer">
    toFindQuery.${modelbase4java.name_setter(idAttr)}(999999);
    <#else>
    toFindQuery.${modelbase4java.name_setter(idAttr)}(999999999L);
    </#if>
  </#list>
    service.read${java.nameType(obj.name)}(toFindQuery);
    Assert.fail("never be here");
<#elseif modelbase.is_aggregate_like(obj)>
  <#assign attrRoot = obj.attributes[0]>
  <#assign rootObj = model.findObjectByName(attrRoot.type.name)>
  <#assign rootObjIdAttr = modelbase.get_id_attributes(rootObj)?first>
  <#assign idJavaType = modelbase4java.type_attribute_primitive(rootObjIdAttr)>
  <#if idJavaType == "String">
    toFindQuery.set${java.nameType(attrRoot.name)}Id("0");
  <#elseif idJavaType == "Integer">
    toFindQuery.set${java.nameType(attrRoot.name)}Id(999999);
  <#else>
    toFindQuery.set${java.nameType(attrRoot.name)}Id(999999999L);
  </#if>
    service.read${java.nameType(obj.name)}(toFindQuery);
    Assert.fail("never be here");
<#else>
    throw new ServiceException(404, "test_98_read_throw_error");
</#if>
  }

  @Test(expected = ServiceException.class)
  public void test_99_save_and_throw() throws Exception {
    clearData();
    ${java.nameType(obj.name)}Service service = getContext().getBean(${java.nameType(obj.name)}Service.class);
    ${java.nameType(obj.name)}Query toSaveQuery = test${java.nameType(obj.name)}();
<#-- 利用【非空属性】置空来测试 -->
<#assign foundRequiredAttr = false>
<#if modelbase.is_aggregate_like(obj)>
  <#list obj.attributes as attr>
    <#if attr.type.custom>
      <#assign refObj = model.findObjectByName(attr.type.name)>
      <#list refObj.attributes as refObjAttr>
        <#if !refObjAttr.constraint.nullable && !refObjAttr.constraint.defaultValue?? && !refObjAttr.identifiable && !refObjAttr.type.custom>
          <#assign foundRequiredAttr = true>
    toSaveQuery.get${java.nameType(attr.name)}().${modelbase4java.name_setter(refObjAttr)}(null);
        </#if>
      </#list>
    </#if>
  </#list>
<#else>
  <#list obj.attributes as attr>
    <#if !attr.constraint.nullable && !attr.constraint.defaultValue?? && !attr.identifiable>
      <#assign foundRequiredAttr = true>
    toSaveQuery.${modelbase4java.name_setter(attr)}(null);
    </#if>
  </#list>
</#if>
<#if foundRequiredAttr>
    ${java.nameType(obj.name)}Query savedQuery = service.save${java.nameType(obj.name)}(toSaveQuery);
    Assert.fail("never be here");
<#else>
    throw new ServiceException(500, "test_99_save_throw_error");
</#if>
  }