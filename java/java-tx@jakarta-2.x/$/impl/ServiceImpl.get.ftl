<#-- 收集 @unique 与 @unique(group='...') 约束 -->
<#assign srefIdAttrs = modelbase.get_id_attributes(obj)![] />
<#assign singleUniqueAttrs = [] />
<#assign uniqueGroupNames = [] />
<#assign uniqueGroupMap = {} />
<#assign hasSref = false />
<#if obj?? && obj.attributes??>
  <#list obj.attributes as uAttr>
    <#if uAttr.isLabelled("unique")>
      <#assign uGroup = (uAttr.getLabelledOption("unique", "group")!"")?trim />
      <#if uGroup != "">
        <#if !uniqueGroupMap[uGroup]??>
          <#assign uniqueGroupNames = uniqueGroupNames + [uGroup] />
          <#assign uniqueGroupMap = uniqueGroupMap + {uGroup: [uAttr]} />
        <#else>
          <#assign uniqueGroupMap = uniqueGroupMap + {uGroup: uniqueGroupMap[uGroup] + [uAttr]} />
        </#if>
      <#else>
        <#assign singleUniqueAttrs = singleUniqueAttrs + [uAttr] />
      </#if>
    </#if>
  </#list>
</#if>

  /**
   * 获取【${typeDef.label!""}】对象实例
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
    <#assign hasSref = true />
    <#assign hasUniqueDef = (singleUniqueAttrs?size > 0) || (uniqueGroupNames?size > 0) />
    <#if hasUniqueDef>
    // 按 主键 -> 单字段 @unique -> 联合 @unique(group) 优先级构造查询条件
    ${java.nameType(obj.name)}Query lookupQuery = null;
      <#assign hasPriorBranch = false />
      <#if (srefIdAttrs?size > 0)>
        <#assign hasPriorBranch = true />
    if (<#list srefIdAttrs as idAttr><#if modelbase4java.type_attribute_primitive(idAttr) == "String">(query.${modelbase4java.name_getter(idAttr)}() != null && !query.${modelbase4java.name_getter(idAttr)}().trim().isEmpty())<#else>query.${modelbase4java.name_getter(idAttr)}() != null</#if><#if idAttr_has_next> && </#if></#list>) {
      lookupQuery = new ${java.nameType(obj.name)}Query();
        <#list srefIdAttrs as idAttr>
      lookupQuery.${modelbase4java.name_setter(idAttr)}(query.${modelbase4java.name_getter(idAttr)}());
        </#list>
    }
      </#if>
      <#list singleUniqueAttrs as uAttr>
    <#if hasPriorBranch>else </#if>if (<#if modelbase4java.type_attribute_primitive(uAttr) == "String">query.${modelbase4java.name_getter(uAttr)}() != null && !query.${modelbase4java.name_getter(uAttr)}().trim().isEmpty()<#else>query.${modelbase4java.name_getter(uAttr)}() != null</#if>) {
      lookupQuery = new ${java.nameType(obj.name)}Query();
      lookupQuery.${modelbase4java.name_setter(uAttr)}(query.${modelbase4java.name_getter(uAttr)}());
    }
        <#assign hasPriorBranch = true />
      </#list>
      <#list uniqueGroupNames as gName>
        <#assign gAttrs = uniqueGroupMap[gName] />
        <#if (gAttrs?size >= 2)>
    <#if hasPriorBranch>else </#if>if (<#list gAttrs as gAttr><#if modelbase4java.type_attribute_primitive(gAttr) == "String">(query.${modelbase4java.name_getter(gAttr)}() != null && !query.${modelbase4java.name_getter(gAttr)}().trim().isEmpty())<#else>query.${modelbase4java.name_getter(gAttr)}() != null</#if><#if gAttr_has_next> && </#if></#list>) {
      lookupQuery = new ${java.nameType(obj.name)}Query();
          <#list gAttrs as gAttr>
      lookupQuery.${modelbase4java.name_setter(gAttr)}(query.${modelbase4java.name_getter(gAttr)}());
          </#list>
    }
          <#assign hasPriorBranch = true />
        </#if>
      </#list>
    if (lookupQuery == null) {
      lookupQuery = query;
    }
    </#if>
    try {
      results = ${java.nameVariable(obj.name)}DataAccess.select${java.nameType(obj.name)}(<#if hasUniqueDef>lookupQuery<#else>query</#if>);  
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
<#if hasSref>
  <#-- 单字段 @unique 便捷查询方法 -->
  <#list singleUniqueAttrs as uAttr>

  /**
   * 根据唯一字段【${uAttr.name}】获取【${typeDef.label!""}】对象实例
   */
  public ${java.nameType(typeDef.name)}Query get${java.nameType(typeDef.name)}By${java.nameType(uAttr.name)}(${modelbase4java.type_attribute_primitive(uAttr)} ${java.nameVariable(uAttr.name)}) throws ServiceException {
    if (${java.nameVariable(uAttr.name)} == null<#if modelbase4java.type_attribute_primitive(uAttr) == "String"> || ${java.nameVariable(uAttr.name)}.trim().isEmpty()</#if>) {
      return null;
    }
    ${java.nameType(typeDef.name)}Query query = new ${java.nameType(typeDef.name)}Query();
    query.${modelbase4java.name_setter(uAttr)}(${java.nameVariable(uAttr.name)});
    return get${java.nameType(typeDef.name)}(query);
  }
  </#list>
  <#-- 联合 @unique(group='...') 便捷查询方法 -->
  <#list uniqueGroupNames as gName>
    <#assign gAttrs = uniqueGroupMap[gName] />
    <#if (gAttrs?size >= 2)>
      <#assign gMethodSuffix = "" />
      <#list gAttrs as gAttr>
        <#assign gMethodSuffix = gMethodSuffix + java.nameType(gAttr.name) />
        <#if gAttr_has_next><#assign gMethodSuffix = gMethodSuffix + "And" /></#if>
      </#list>

  /**
   * 根据联合唯一约束【${gName}】获取【${typeDef.label!""}】对象实例
   */
  public ${java.nameType(typeDef.name)}Query get${java.nameType(typeDef.name)}By${gMethodSuffix}(<#list gAttrs as gAttr>${modelbase4java.type_attribute_primitive(gAttr)} ${java.nameVariable(gAttr.name)}<#if gAttr_has_next>, </#if></#list>) throws ServiceException {
    if (<#list gAttrs as gAttr><#if modelbase4java.type_attribute_primitive(gAttr) == "String">(${java.nameVariable(gAttr.name)} == null || ${java.nameVariable(gAttr.name)}.trim().isEmpty())<#else>${java.nameVariable(gAttr.name)} == null</#if><#if gAttr_has_next> || </#if></#list>) {
      return null;
    }
    ${java.nameType(typeDef.name)}Query query = new ${java.nameType(typeDef.name)}Query();
      <#list gAttrs as gAttr>
    query.${modelbase4java.name_setter(gAttr)}(${java.nameVariable(gAttr.name)});
      </#list>
    return get${java.nameType(typeDef.name)}(query);
  }
    </#if>
  </#list>
</#if>