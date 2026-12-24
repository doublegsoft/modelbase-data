/**
   * 保存【${typeDef.label!""}】对象实例
   *
   * @param query
   *        【${typeDef.label!""}】对象查询条件
   *
   * @return 保存后的【${typeDef.label!""}】对象查询条件，包含了标识属性等默认值
   */
  @Transactional(rollbackOn = Exception.class)
  public ${java.nameType(typeDef.name)}Query save${java.nameType(typeDef.name)}(${java.nameType(typeDef.name)}Query query) throws ServiceException {   
    boolean existing = true;
<@print_variables flow />    
<#list flow.sortTypes() as typeObj>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#if typeRefType == "SREF">
    <#------------------------------------------------------------------------------------------------>
    <#-- 这个意味着是妥妥的数据对象，或者直接继承的数据对象（下划线结尾，比如：meta_），就是这个服务类的主要操作对象 -->
    <#------------------------------------------------------------------------------------------------>
    <#------------------------------------------------------------------------------------>
    <#-- 1. 验证标识属性是否有值，如果没有则认为是新数据需要生成标识值，如果有则认为是已有数据需要更新 -->
    <#------------------------------------------------------------------------------------>
    <#list idAttrs as idAttr>    
    ${modelbase.get_attribute_sql_name(idAttr)} = query.get${java.nameType(modelbase.get_attribute_sql_name(idAttr))}();
      <#if modelbase.type_attribute_primitive(idAttr) != "Long"><#continue></#if>
    if (Strings.isBlank(${modelbase.get_attribute_sql_name(idAttr)})) {
      <#if idAttr.type.name == "long" || idAttr.type.name == "string">    
      ${modelbase.get_attribute_sql_name(idAttr)} = IdGenerator.id(${modelbase4java.type_attribute_primitive(idAttr)}.class);
      query.${modelbase4java.name_setter(idAttr)}(${modelbase.get_attribute_sql_name(idAttr)});
      </#if>     
      existing = false;
    }
    </#list>
    <#----------------------------------------------------------------------------->
    <#-- 2. 即使标识属性存在值也要验证是否真的存在，避免前端传入一个不存在的标识值导致保存失败 -->
    <#----------------------------------------------------------------------------->
    if (existing) {
      ${java.nameType(typeDef.name)}Query existingQuery = new ${java.nameType(typeDef.name)}Query();
    <#list idAttrs as idAttr>
      existingQuery.set${java.nameType(modelbase.get_attribute_sql_name(idAttr))}(query.get${java.nameType(modelbase.get_attribute_sql_name(idAttr))}());
    </#list>
      existing = ${java.nameVariable(typeDef.name)}DataAccess.isExisting${java.nameType(typeDef.name)}(existingQuery);
    }
    <#------------------------------------------------->
    <#-- 3. 根据数据模型定义，设置默认值并且校验数据的合法性 --> 
    <#------------------------------------------------->
    ${java.nameType(typeObj.name)}Query.setDefaultValues(query, !existing); 
    ValidationResult res = ${java.nameVariable(typeObj.name)}Validation.validate(query, !existing);
    if (!res.isValid()) {
      throw new ServiceException(res.getCode(), res.getMessage());
    }
  <#else>
    <#assign refTypeName = typeDef.getReferenceType(typeObj)>
    <#---------------------------------------------------------------------------------------->
    <#-- 类型对象是非持久化的，说明这个对象可能是聚合对象（aggregate root）、合成对象（composite row） -->
    <#-- 或者是非持久化的数据对象 （data object），最后一个也是重点对象。                            -->
    <#---------------------------------------------------------------------------------------->
    <#-- 次对象和主对象的关系来确定，采用什么方式处理 -->
    <#if refTypeName == "PREF">
      <#assign refObj = model.findObjectByName(typeObj.name)>
      <#assign refObjIdAttr = refObj.getIdentifiableAttribute()>
    ${java.nameVariable(typeObj.variable)}Query = query.get${java.nameType(typeObj.variable)}();
    if (${java.nameVariable(typeObj.variable)}Query != null) {
      ${java.nameVariable(typeObj.variable)}Service.save${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
      query.${modelbase4java.name_setter(refObjIdAttr, typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query.${modelbase4java.name_getter(refObjIdAttr)}());
    }
    <#elseif refTypeName == "AREF">
      <#assign refObj = model.findObjectByName(typeObj.name)>
      <#assign refObjIdAttr = refObj.getIdentifiableAttribute()>
    <#if modelbase.is_aggregate_like(obj)>
    if (query.get${java.nameType(typeObj.variable)}() != null) {
      ${java.nameVariable(typeObj.variable)}Query = query.to${java.nameType(typeObj.name)}Query();
    }
    <#else>
    ${java.nameVariable(typeObj.variable)}Query = query.to${java.nameType(typeObj.name)}Query();
    </#if>
    if (${java.nameVariable(typeObj.variable)}Query != null) {
      ${java.nameVariable(typeObj.variable)}Service.save${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
      query.${modelbase4java.name_setter(refObjIdAttr, typeObj.variable)}(${java.nameVariable(typeObj.variable)}Query.${modelbase4java.name_getter(refObjIdAttr)}());
    }
    </#if>  
  </#if>
</#list>
<#---------------------------------------->
<#-- FIXME: 此处逻辑可以设计得更好          -->
<#-- 特殊处理OREF，倒序处理，此处的设计不够好 -->
<#---------------------------------------->
<#if typeDef.definition.attributes[0].isLabelled("original")>
  <#list (flow.types?size-1)..0 as idx>
    <#assign typeObj = flow.types[idx]>
    <#assign refTypeName = typeDef.getReferenceType(typeObj)>
    <#if refTypeName != "OREF"><#continue></#if>
    <#if modelbase.is_aggregate_like(obj)>
    if (query.get${java.nameType(typeObj.variable)}() != null) {
      ${java.nameVariable(typeObj.variable)}Query = query.to${java.nameType(typeObj.name)}Query();
    }
    <#else>
    ${java.nameVariable(typeObj.variable)}Query = query.to${java.nameType(typeObj.name)}Query();
    </#if>
    ${java.nameVariable(typeObj.variable)}Service.save${java.nameType(typeObj.name)}(${java.nameVariable(typeObj.variable)}Query);
    query.from${java.nameType(typeObj.name)}Query(${java.nameVariable(typeObj.variable)}Query);
  </#list>
</#if>
<#if typeDef.persistence>
  <#assign typeDefObj = typeDef.definition>
  <#------------------------------------------------------>
  <#-- 4. 插入或者更新主要对象的数据，方法末尾才调用对自身的保存 -->
  <#------------------------------------------------------>
    ${java.nameVariable(typeDef.name)} = ${java.nameType(typeDef.name)}Assembler.assemble${java.nameType(typeDef.name)}FromQuery(query);
    if (!existing) {
  <#list typeDefObj.attributes as attr>
    <#if attr.constraint.domainType.name?starts_with("sequence")>
      if (query.${modelbase4java.name_getter(attr)}() == null) {
        Integer maxSeq = ${java.nameVariable(typeDef.name)}DataAccess.selectMax${java.nameType(attr.name)}Of${java.nameType(typeDef.name)}(query);
        maxSeq = maxSeq == null ? 0 : maxSeq;
        maxSeq += 1;
        ${java.nameVariable(typeDef.name)}.${modelbase4java.name_setter(attr)}(maxSeq);
      }
    </#if>
  </#list>
  <#if idAttrs?size == 1 && !idAttrs[0].type.custom><#-- FIXME -->
      if (${java.nameVariable(typeDef.name)}.get${java.nameType(idAttrs[0].name)}() == null) {
        ${java.nameVariable(typeDef.name)}.set${java.nameType(idAttrs[0].name)}(IdGenerator.id(${modelbase4java.type_attribute_primitive(idAttrs[0])}.class));
        query.${modelbase4java.name_setter(idAttrs[0])}(${java.nameVariable(typeDef.name)}.get${java.nameType(idAttrs[0].name)}());
      }
  </#if>
      ${java.nameVariable(typeDef.name)}DataAccess.insert${java.nameType(typeDef.name)}(${java.nameVariable(typeDef.name)});
    } else {
      ${java.nameVariable(typeDef.name)}DataAccess.updatePartial${java.nameType(typeDef.name)}(${java.nameVariable(typeDef.name)});      
    }
</#if>
<#if typeDef.definition.attributes[0].isLabelled("original")>
  <#list (flow.types?size-1)..0 as idx>
    <#assign typeObj = flow.types[idx]>
    <#assign refTypeName = typeDef.getReferenceType(typeObj)>
    <#if refTypeName != "CREF"><#continue></#if>
    ${java.nameVariable(typeObj.variable)}Queries = query.to${java.nameType(typeObj.name)}Queries();
    ${java.nameVariable(typeObj.variable)}Service.save${java.nameType(inflector.pluralize(typeObj.name))}(${java.nameVariable(typeObj.variable)}Queries);
  </#list>
</#if>
<#-------------------------->
<#-- 永远都是最后处理集合属性 -->
<#-------------------------->
<#list flow.types as typeObj>
  <#assign typeRefType = typeDef.getReferenceType(typeObj)>
  <#if typeRefType != "CREF"><#continue></#if>
  <#assign leftAttr = typeObj.getLeftAttributeFromReference()>
  <#assign rightAttr = typeObj.getRightAttributeFromReference()>
  <#if obj.getAttribute(typeObj.variable)?? && 
       obj.getAttribute(typeObj.variable).isLabelled("conjunction") &&
       obj.getAttribute(typeObj.variable).getLabelledOption("conjunction","source_object")??>
    <#-- conjunction关联走这里 -->
    <#assign aggregateAttr = obj.getAttribute(typeObj.variable)> 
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
    <#if modelbase.get_aggregate_attribute(obj, sourceObj.name)??><#-- 源头属性 -->
      <#assign aggRefAttr = modelbase.get_aggregate_attribute(obj, sourceObj.name)>
      <#if aggRefAttr.type.collection>
        <#assign collObj = model.findObjectByName(aggRefAttr.type.componentType.name)>
    ${java.nameVariable(typeObj.variable)}Queries = query.to${java.nameType(typeObj.name)}Queries();
    for (${java.nameType(typeObj.name)}Query row : ${java.nameVariable(typeObj.variable)}Queries) {
        <#-- 本身就是value，所以不产生conj -->
        <#--  <#if conjObj.name == targetObj.name>
      ${java.nameVariable(conjObj.name)}Service.save${java.nameType(conjObj.name)}(row);
        <#else>  -->
      for (${java.nameType(collObj.name)}Query item : query.get${java.nameType(aggRefAttr.name)}()) {
        <#if conjObj.name == targetObj.name>
        ${java.nameVariable(conjObj.name)}Query = row;
        ${java.nameVariable(conjObj.name)}Query.${modelbase4java.name_setter(modelbase.get_attribute_by_type(conjObj,collObj.name))}(item.${modelbase4java.name_getter(collObj.getIdentifiableAttribute())}());
        <#else>
        ${java.nameVariable(conjObj.name)}Query = new ${java.nameType(conjObj.name)}Query();
        ${java.nameVariable(conjObj.name)}Query.setDefaultValues(${java.nameVariable(conjObj.name)}Query, true);
        ${java.nameVariable(conjObj.name)}Query.${modelbase4java.name_setter(conjAttr)}(row.${modelbase4java.name_getter(targetAttr)}());
        ${java.nameVariable(conjObj.name)}Query.${modelbase4java.name_setter(modelbase.get_attribute_by_type(conjObj,collObj.name))}(item.${modelbase4java.name_getter(collObj.getIdentifiableAttribute())}());
        </#if>
        ${java.nameVariable(conjObj.name)}Service.save${java.nameType(conjObj.name)}(${java.nameVariable(conjObj.name)}Query);
      }
        <#--  </#if>  -->
    }
      <#elseif obj.getAttribute(typeObj.variable).isLabelled("conjunction") &&
               obj.getAttribute(typeObj.variable).getLabelledOption("conjunction","object")??>
    // TODO: 什么也不做
      <#else>
        <#assign aggAttrRefObj = model.findObjectByName(aggRefAttr.type.name)>
        <#assign aggAttrRefObjIdAttr = aggAttrRefObj.getIdentifiableAttribute()>
         <#-- TODO: 这个conj不能是聚合对象的属性，conj不是单纯的conj，而是value作为conj -->
        <#if !modelbase.get_aggregate_attribute(obj, conjObj.name)??>
    ${java.nameVariable(typeObj.variable)}Queries = query.to${java.nameType(typeObj.name)}Queries();
    for (${java.nameType(typeObj.name)}Query row : ${java.nameVariable(typeObj.variable)}Queries) {
      ${java.nameVariable(conjObj.name)}Query = new ${java.nameType(conjObj.name)}Query();
      ${java.nameVariable(conjObj.name)}Query.setDefaultValues(${java.nameVariable(conjObj.name)}Query, true);
      ${java.nameVariable(conjObj.name)}Query.set${java.nameType(modelbase.get_attribute_sql_name(aggRefAttr))}(${java.nameVariable(modelbase.get_attribute_by_type(conjObj, aggRefAttr.type.name).name)}Query.${modelbase4java.name_getter(aggAttrRefObjIdAttr)}());
        <#if modelbase.get_attribute_by_type(conjObj, typeObj.definition.name)??>
      ${java.nameVariable(conjObj.name)}Query.set${java.nameType(modelbase.get_attribute_sql_name(modelbase.get_attribute_by_type(conjObj, typeObj.definition.name)))}(row.${modelbase4java.name_getter(typeObj.definition.getIdentifiableAttribute())}());
        </#if>
      ${java.nameVariable(conjObj.name)}Service.save${java.nameType(conjObj.name)}(${java.nameVariable(conjObj.name)}Query);
    }
        </#if>
      </#if> <#-- if aggRefAttr.type.collection -->
    </#if> <#-- if modelbase.get_aggregate_attribute(obj, sourceObj.name)?? -->
  <#elseif obj.getAttribute(typeObj.variable)?? && 
           obj.getAttribute(typeObj.variable).isLabelled("conjunction") &&
           obj.getAttribute(typeObj.variable).getLabelledOption("conjunction","object")??>
    // 留在这里
  </#if>
  <#--  <#else>  -->
    <#-- 直接关联走这里 -->
  <#assign collObj = model.findObjectByName(typeObj.definition.name)>
  <#if !collObj.isLabelled("composite")>
    <#assign collIdAttr = collObj.getIdentifiableAttribute()>
    <#assign collIdAttrs = modelbase.get_id_attributes(collObj)![]>
    <#assign collVar = java.nameVariable(typeObj.variable)>
    <#assign collTypeName = java.nameType(typeObj.name)>
    <#assign collPluralName = java.nameType(inflector.pluralize(typeObj.name))>
    <#-- 确定子表指向当前根对象的外键字段 fkAttr -->
    <#if modelbase.get_attribute_by_type(collObj, typeDef.name)??>
      <#assign fkAttr = modelbase.get_attribute_by_type(collObj, typeDef.name)>
    <#elseif idAttrs?? && (idAttrs?size > 0) && collObj.getAttribute(idAttrs[0].name)?? && idAttrs[0].name != collIdAttr.name>
      <#assign fkAttr = collObj.getAttribute(idAttrs[0].name)>
    <#elseif leftAttr?? && rightAttr??>
      <#if collObj.getAttribute(rightAttr.name)?? && rightAttr.name != collIdAttr.name>
        <#assign fkAttr = rightAttr>
      <#elseif collObj.getAttribute(leftAttr.name)?? && leftAttr.name != collIdAttr.name>
        <#assign fkAttr = leftAttr>
      </#if>
    </#if>
    <#-- 防止多主键子表的 collIdAttr 误取到指向父表的外键 fkAttr -->
    <#if fkAttr?? && (collIdAttrs?size gt 1) && collIdAttr.name == fkAttr.name>
      <#list collIdAttrs as candidateId>
        <#if candidateId.name != fkAttr.name>
          <#assign collIdAttr = candidateId>
          <#break>
        </#if>
      </#list>
    </#if>
    ${collVar}Queries = query.to${collTypeName}Queries();
    <#-- 已移除原未实现的空 for-break 循环（集合/ID 为 null 时会触发 NPE） -->
    <#if !obj.getAttribute(typeObj.variable)?? ||
         !obj.getAttribute(typeObj.variable).getLabelledOption("conjunction","object")??>
    if (${collVar}Queries != null) {
      <#-- 1. 查询库里现有子集合（根对象已存在时才查库） -->
      java.util.Map<${modelbase4java.type_attribute_primitive(collIdAttr)}, ${collTypeName}Query> ${collVar}ExistingMap = new java.util.LinkedHashMap<>();
      if (existing) {
        ${collTypeName}Query ${collVar}FindCond = new ${collTypeName}Query();
    <#if fkAttr?? && idAttrs?? && (idAttrs?size > 0)>
        ${collVar}FindCond.${modelbase4java.name_setter(fkAttr)}(query.get${java.nameType(modelbase.get_attribute_sql_name(idAttrs[0]))}());
    </#if>
        ${collVar}FindCond.setLimit(-1);
        java.util.List<${collTypeName}Query> ${collVar}ExistingList = ${collVar}Service.find${collPluralName}(${collVar}FindCond).getData();
        if (${collVar}ExistingList != null) {
          for (${collTypeName}Query existingItem : ${collVar}ExistingList) {
            ${collVar}ExistingMap.put(existingItem.${modelbase4java.name_getter(collIdAttr)}(), existingItem);
          }
        }
      }

      <#-- 2. Diff 分类：库里没有新集合有(INSERT) / 两边都有且字段变化(UPDATE) / 库里有新集合没有(DELETE) -->
      java.util.List<${collTypeName}Query> ${collVar}ToInsert = new java.util.ArrayList<>();
      java.util.List<${collTypeName}Query> ${collVar}ToUpdate = new java.util.ArrayList<>();

      for (${collTypeName}Query row : ${collVar}Queries) {
    <#if fkAttr?? && idAttrs?? && (idAttrs?size > 0)>
        row.${modelbase4java.name_setter(fkAttr)}(query.get${java.nameType(modelbase.get_attribute_sql_name(idAttrs[0]))}());
    </#if>
        ${modelbase4java.type_attribute_primitive(collIdAttr)} rowId = row.${modelbase4java.name_getter(collIdAttr)}();
        ${collTypeName}Query existingRow = (rowId != null) ? ${collVar}ExistingMap.remove(rowId) : null;

        if (existingRow == null) {
          ${collVar}ToInsert.add(row);
        } else {
          ${collTypeName}Query.setDefaultValues(row, false);
          if (!row.equalsWithoutId(existingRow)) {
            ${collVar}ToUpdate.add(row);
          }
        }
      }

      <#-- 3. 按 DELETE -> UPDATE -> INSERT 顺序走循环处理 -->
      for (${collTypeName}Query delRow : ${collVar}ExistingMap.values()) {
        ${collVar}Service.delete${collTypeName}(delRow);
        <#-- 若为软删除，可替换为：
        delRow.setState("D");
        ${collVar}Service.save${collTypeName}(delRow);
        -->
      }
      for (${collTypeName}Query updateRow : ${collVar}ToUpdate) {
        ${collVar}Service.save${collTypeName}(updateRow);
      }
      for (${collTypeName}Query insertRow : ${collVar}ToInsert) {
        ${collVar}Service.save${collTypeName}(insertRow);
      }
    }
    </#if>
  </#if><#-- !typeObj.isLabelled("composite") -->
</#list>
    return query;   
  }