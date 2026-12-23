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
<#assign hasRootLookup = rootObj.isLabelled("composite")>
<#list flow.sortTypes() as _typeObj>
  <#assign _typeRefType = typeDef.getReferenceType(_typeObj)>
  <#if _typeRefType == "SREF" || _typeRefType == "AREF">
    <#assign hasRootLookup = true>
  </#if>
</#list>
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
    if (${java.nameVariable(typeObj.variable)}Query == null) {
      throw new ServiceException(404, "没有找到【${modelbase.get_object_label(obj)}】对象实例。");
    }
    ${java.nameVariable(typeObj.definition.name)}Query = ${java.nameVariable(typeObj.variable)}Query;
    retVal.from${java.nameType(typeObj.name)}Query(${java.nameVariable(typeObj.variable)}Query);
  <#elseif typeRefType == "PREF">
    <#if typeObj.reference??>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr)}());
    ${java.nameVariable(typeObj.variable)}Query = ${java.nameVariable(typeObj.variable)}Service.get${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
      <#if !hasRootLookup>
    if (${java.nameVariable(typeObj.variable)}Query == null) {
      throw new ServiceException(404, "没有找到【${modelbase.get_object_label(obj)}】对象实例。");
    }
      </#if>
    retVal.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
    query.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
    <#else>
      <#assign idAttr = modelbase.get_id_attributes(model.findObjectByName(typeObj.name))?first>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    ${java.nameVariable(typeObj.variable)}Query.${modelbase4java.name_setter(idAttr)}(query.get${java.nameType(typeObj.variable)}Id());
    ${java.nameVariable(typeObj.variable)}Query = ${java.nameVariable(typeObj.variable)}Service.get${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
      <#if !hasRootLookup>
    if (${java.nameVariable(typeObj.variable)}Query == null) {
      throw new ServiceException(404, "没有找到【${modelbase.get_object_label(obj)}】对象实例。");
    }
      </#if>
    retVal.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
    query.set${java.nameType(typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query);
    </#if>
  <#elseif typeRefType == "CREF">
    <#if modelbase.is_attribute_conjunction(obj, typeObj.variable)>
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
      <#--  <#if !modelbase.get_aggregate_attribute(obj, leftAttr.parent.name)??><#continue></#if>  -->
      <#assign aggregateAttr = obj.getAttribute(typeObj.variable)> 
      <#if aggregateAttr.isLabelled("conjunction") &&
           aggregateAttr.getLabelledOption("conjunction","source_object")??><#-- conj对象关联 -->
        <#assign sourceObj = model.findObjectByName(aggregateAttr.getLabelledOption("conjunction","source_object"))>
        <#assign sourceAttr = sourceObj.getAttribute(aggregateAttr.getLabelledOption("conjunction","source_attribute"))>
        <#assign conjObj = model.findObjectByName(aggregateAttr.getLabelledOption("conjunction","target_object"))>
        <#assign conjAttr = conjObj.getAttribute(aggregateAttr.getLabelledOption("conjunction","target_attribute"))>
        <#if conjObj.name == aggregateAttr.type.componentType.name>
          <#assign targetObj = conjObj>
          <#assign targetAttr = conjAttr>
        <#else>
          <#assign targetObj = model.findObjectByName(aggregateAttr.type.componentType.name)>
          <#assign targetAttr = targetObj.getIdentifiableAttribute()>
        </#if>
        <#if modelbase.get_aggregate_attribute(obj, sourceObj.name)??>
          <#assign aggRefAttr = modelbase.get_aggregate_attribute(obj, sourceObj.name)>
          <#if aggRefAttr.type.collection>
            <#assign collObj = model.findObjectByName(aggRefAttr.type.componentType.name)>
            <#assign collObjIdAttr = collObj.identifiableAttribute>
            <#assign conjObjCollAttr = modelbase.get_attribute_by_type(conjObj, collObj.name)>
    if (retVal.${modelbase4java.name_getter(aggRefAttr)}() != null && !retVal.${modelbase4java.name_getter(aggRefAttr)}().isEmpty()) {
      ${java.nameVariable(conjObj.name)}Query = new ${java.nameType(conjObj.name)}Query();
      for (${java.nameType(collObj.name)}Query row : retVal.${modelbase4java.name_getter(aggRefAttr)}()) {
        ${java.nameVariable(conjObj.name)}Query.add${java.nameType(modelbase.get_attribute_sql_name(conjObjCollAttr))}(row.${modelbase4java.name_getter(collObjIdAttr)}());
      }
      ${java.nameVariable(conjObj.name)}Query.setLimit(-1);
      ${java.nameVariable(conjObj.name)}Queries = ${java.nameVariable(conjObj.name)}Service.find${java.nameType(inflector.pluralize(conjObj.name))}(${java.nameVariable(conjObj.name)}Query).getData();
      for (${java.nameType(conjObj.name)}Query row : ${java.nameVariable(conjObj.name)}Queries) {
        ${java.nameType(targetObj.name)}Query item = new ${java.nameType(targetObj.name)}Query();
        item.${modelbase4java.name_setter(targetAttr)}(row.${modelbase4java.name_getter(conjObjCollAttr)}());
        query.get${java.nameType(typeObj.variable)}().add(item);
      }
    }
          <#elseif aggRefAttr.type.custom> 
            <#assign refObj = model.findObjectByName(aggRefAttr.type.name)>
            <#assign refObjIdAttr = refObj.getIdentifiableAttribute()>
    if (${java.nameVariable(refObj.name)}Query != null && ${java.nameVariable(refObj.name)}Query.${modelbase4java.name_getter(refObjIdAttr)}() != null) {
      ${java.nameVariable(conjObj.name)}Query = new ${java.nameType(conjObj.name)}Query();
      ${java.nameVariable(conjObj.name)}Query.${modelbase4java.name_setter(aggRefAttr)}(${java.nameVariable(refObj.name)}Query.${modelbase4java.name_getter(refObjIdAttr)}());
      ${java.nameVariable(conjObj.name)}Query.setLimit(-1);
      ${java.nameVariable(conjObj.name)}Queries = ${java.nameVariable(conjObj.name)}Service.find${java.nameType(inflector.pluralize(conjObj.name))}(${java.nameVariable(conjObj.name)}Query).getData();
      for (${java.nameType(conjObj.name)}Query row : ${java.nameVariable(conjObj.name)}Queries) {
        ${java.nameType(targetObj.name)}Query item = new ${java.nameType(targetObj.name)}Query();
        item.${modelbase4java.name_setter(targetAttr)}(row.${modelbase4java.name_getter(conjAttr)}());
        query.get${java.nameType(typeObj.variable)}().add(item);
      }
    }
          </#if>
        </#if>
      </#if>
      <#if aggregateAttr.type.collection>
        <#assign collObj = model.findObjectByName(aggregateAttr.type.componentType.name)>
        <#assign collObjIdAttr = collObj.getIdentifiableAttribute()>
    // 获取【${modelbase.get_attribute_label(aggregateAttr)}】属性的集合数据
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    if (query.get${java.nameType(aggregateAttr.name)}() != null && !query.get${java.nameType(aggregateAttr.name)}().isEmpty()) {
      for (${java.nameType(aggregateAttr.type.componentType.name)}Query row : query.get${java.nameType(aggregateAttr.name)}()) {
        ${java.nameVariable(typeObj.variable)}Query.add${java.nameType(modelbase.get_attribute_sql_name(collObjIdAttr))}(row.${modelbase4java.name_getter(collObjIdAttr)}());
      }
      ${java.nameVariable(typeObj.variable)}Query.setLimit(-1);
      ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${java.nameType(inflector.pluralize(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query).getData();
      retVal.from${java.nameType(typeObj.name)}Queries(${java.nameVariable(typeObj.variable)}Queries);
    }
      <#else>
    // 获取【${modelbase.get_attribute_label(aggregateAttr)}】属性的集合数据
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    if (query.get${java.nameType(aggregateAttr.name)}() != null && query.get${java.nameType(aggregateAttr.name)}().${modelbase4java.name_getter(leftAttr)}() != null) {
      ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.get${java.nameType(aggregateAttr.name)}().${modelbase4java.name_getter(leftAttr)}());
      ${java.nameVariable(typeObj.variable)}Query.setLimit(-1);
      ${java.nameVariable(typeObj.variable)}Queries = ${java.nameVariable(typeObj.variable)}Service.find${java.nameType(inflector.pluralize(typeObj.name))}(${java.nameVariable(typeObj.variable)}Query).getData();
      retVal.from${java.nameType(typeObj.name)}Queries(${java.nameVariable(typeObj.variable)}Queries);
    }
      </#if>
    <#else><#-- 非conjunciton的集合 -->
      <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
      <#assign rightAttr = typeObj.getRightAttributeFromReference()>
      <#-- 注意此处这个补丁 -->
      <#if leftAttr.parent.name != typeDef.definition.name && modelbase.match_aggregate_attribute(typeDef.definition, leftAttr)??>
        <#assign leftAttr = modelbase.match_aggregate_attribute(typeDef.definition, leftAttr)>
      </#if>
    ${java.nameVariable(typeObj.variable)}Query = new ${java.nameType(typeObj.name)}Query();
    ${java.nameVariable(typeObj.variable)}Query.set${java.nameType(modelbase.get_attribute_sql_name(rightAttr))}(query.${modelbase4java.name_getter(leftAttr)}());
    ${java.nameVariable(typeObj.variable)}Query.setLimit(-1);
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