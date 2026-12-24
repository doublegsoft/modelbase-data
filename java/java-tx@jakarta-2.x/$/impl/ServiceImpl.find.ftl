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