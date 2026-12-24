<#import '/$/modelbase.ftl' as modelbase>
<#import '/$/modelbase4java.ftl' as modelbase4java>
<#assign typeDef = objectConstructor("com.doublegsoft.jcommons.metacode.TypeDefinition", aggregate, model)>
<#assign flow = typeDef.flow>
<#assign idAttrs = typeDef.getIdentifiableAttributes()>
<?xml version="1.0" encoding="UTF-8" ?>
<!DOCTYPE mapper PUBLIC 
  "-//mybatis.org//DTD Mapper 3.0//EN"
  "http://mybatis.org/dtd/mybatis-3-mapper.dtd">
<mapper namespace="${namespace}.${app.name}.dao.${java.nameType(aggregate.name)}DataAccess">
  <sql id="join${java.nameType(aggregate.name)}">
<#list flow.types as typeObj>
  <#assign origObj = model.findObjectByName(typeObj.name)>
  <#if typeObj.reference??>
    <#assign predicate = typeObj.reference.joinPredicates[0]>
    <#assign leftObj = predicate.leftObject>
    <#assign rightObj = predicate.rightObject>
    <#if !rightObj.persistenceName??><#continue></#if><#-- composite对象没有persistence -->
    left join ${rightObj.persistenceName} ${modelbase.get_object_sql_alias(rightObj)}
    <#list typeObj.reference.joinPredicates as pred>
      <#assign leftAttr = pred.leftAttribute>
      <#assign rightAttr = pred.rightAttribute>
      <#assign sqlConj = "and">
      <#if pred?index == 0>
        <#assign sqlConj = " on">
      </#if>
      <#if rightAttr.constantValue>
        <#if rightAttr.type.name == "string">
          ${sqlConj} ${modelbase.get_object_sql_alias(leftObj)}.${leftAttr.persistenceName} = "${rightAttr.value}"
        <#elseif rightAttr.type.name == "integer">
           on ${modelbase.get_object_sql_alias(leftObj)}.${leftAttr.persistenceName} = ${rightAttr.value}
        </#if>
      <#elseif leftAttr.constantValue>
        <#if leftAttr.type.name == "string">
          ${sqlConj} ${modelbase.get_object_sql_alias(leftObj)}.${rightAttr.persistenceName} = "${leftAttr.value}"
        <#elseif leftAttr.type.name == "integer">
          ${sqlConj} ${modelbase.get_object_sql_alias(leftObj)}.${rightAttr.persistenceName} = ${leftAttr.value}
        </#if>
      <#else>
          ${sqlConj} ${modelbase.get_object_sql_alias(leftObj)}.${leftAttr.persistenceName} = ${modelbase.get_object_sql_alias(rightObj)}.${rightAttr.persistenceName}
      </#if>
    </#list> 
  </#if>
</#list>
  </sql>

<#assign columnedAttrs = []>
<#assign existingAttrs = {}>  
<#list flow.types as typeObj>
  <#assign origObj = model.findObjectByName(typeObj.name)>
  <#list origObj.attributes as attr>
    <#if !attr.isLabelled("persistence")><#continue></#if>
    <#assign attrSqlName = modelbase.get_attribute_sql_name(attr)>
    <#if existingAttrs[attrSqlName]??><#continue></#if>
    <#assign existingAttrs += {attrSqlName: attr}>
    <#assign columnedAttrs += [attr]>
  </#list>
</#list>    
  <sql id="column${java.nameType(aggregate.name)}">
<#list columnedAttrs as attr>
  <#assign origObjAlias = modelbase.get_object_sql_alias(attr.parent)>
  <#assign attrSqlName = modelbase.get_attribute_sql_name(attr)>
    ${origObjAlias}.${attr.persistenceName} ${attrSqlName}<#if attr?index != columnedAttrs?size - 1>,</#if>
</#list>
  </sql>
  
  <sql id="where${java.nameType(aggregate.name)}">
<#list columnedAttrs as attr> 
  <#assign origObj = attr.parent>
  <#assign origAttr = attr>
  <#if origAttr.type.custom>
    <!-- 【${modelbase.get_attribute_label(attr)}】 -->
    <if test = "${modelbase.get_attribute_sql_name(attr)} != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}}
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}0 != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} like concat(${r"#{"}${modelbase.get_attribute_sql_name(attr)}0}, '%')
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}1 != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} like concat('%', ${r"#{"}${modelbase.get_attribute_sql_name(attr)}1})
    </if>
  <#elseif origAttr.type.collection>
  <#elseif origAttr.name == "state">
    <!-- 【${modelbase.get_attribute_label(attr)}】 -->
    <if test = "${modelbase.get_attribute_sql_name(attr)} != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}}
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)} == null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} = 'E'
    </if>
  <#elseif origAttr.type.name == "code">
  <#elseif origAttr.name == "status">
  <#elseif origAttr.constraint.domainType.name?index_of("enum") == 0>
  <#elseif origAttr.type.name == "date" || origAttr.type.name == "datetime">
    <!-- 【${modelbase.get_attribute_label(attr)}】 -->
    <if test = "${modelbase.get_attribute_sql_name(attr)} != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}}
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}0 != null">
    <![CDATA[
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} >= ${r"#{"}${modelbase.get_attribute_sql_name(attr)}0}
    ]]>
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}1 != null">
    <![CDATA[
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} <= ${r"#{"}${modelbase.get_attribute_sql_name(attr)}1}
    ]]>
    </if>
    <#elseif origAttr.type.name == "int" || origAttr.type.name == "integer">
    <!-- 【${modelbase.get_attribute_label(attr)}】 -->
    <if test = "${modelbase.get_attribute_sql_name(attr)} != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}}
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}0 != null">
    <![CDATA[
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} >= ${r"#{"}${modelbase.get_attribute_sql_name(attr)}0}
    ]]>
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}1 != null">
    <![CDATA[
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} <= ${r"#{"}${modelbase.get_attribute_sql_name(attr)}1}
    ]]>
    </if>
  <#elseif origAttr.type.name == "number">
    <!-- 【${modelbase.get_attribute_label(attr)}】 -->
    <if test = "${modelbase.get_attribute_sql_name(attr)} != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}}
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}0 != null">
    <![CDATA[
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} >= ${r"#{"}${modelbase.get_attribute_sql_name(attr)}0}
    ]]>
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}1 != null">
    <![CDATA[
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} <= ${r"#{"}${modelbase.get_attribute_sql_name(attr)}1}
    ]]>
    </if>
    <#else>
    <!-- 【${modelbase.get_attribute_label(attr)}】 -->
    <if test = "${modelbase.get_attribute_sql_name(attr)} != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} = ${r"#{"}${modelbase.get_attribute_sql_name(attr)}}
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}0 != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} like concat(${r"#{"}${modelbase.get_attribute_sql_name(attr)}0}, '%')
    </if>
    <if test = "${modelbase.get_attribute_sql_name(attr)}1 != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} like concat('%', ${r"#{"}${modelbase.get_attribute_sql_name(attr)}1})
    </if>
  </#if> 
  <#if origAttr.type.name == "string" && !origAttr.identifiable && !origAttr.constraint.domainType.name?starts_with("enum")>
    <if test = "${modelbase.get_attribute_sql_name(attr)}2 != null">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} like concat('%', ${r"#{"}${modelbase.get_attribute_sql_name(attr)}2}, '%')
    </if>
  </#if> 
  <#if origAttr.identifiable || origAttr.type.custom ||
       modelbase.is_masterless_detail_reference_attribute(attr)>
    <if test = "${inflector.pluralize(modelbase.get_attribute_sql_name(attr))} != null and ${inflector.pluralize(modelbase.get_attribute_sql_name(attr))}.size() > 0">
    and "${modelbase.get_object_sql_alias(origObj)}".${origAttr.persistenceName} in
      <foreach collection="${inflector.pluralize(modelbase.get_attribute_sql_name(attr))}" item="${origAttr.persistenceName}" open="(" separator="," close=")">
      ${r"#{"}${origAttr.persistenceName}}
      </foreach>
    </if>
  </#if>
</#list>
  </sql>
  
  <sql id="orderBy${java.nameType(aggregate.name)}">
  </sql>
  
  <select id="select${java.nameType(aggregate.name)}" parameterType="${namespace}.${app.name}.dto.payload.${java.nameType(aggregate.name)}Query" 
          resultType="${namespace}.${app.name}.dto.payload.${java.nameType(aggregate.name)}Query">
    select <include refid="column${java.nameType(aggregate.name)}"/>
  <#assign origObj = model.findObjectByName(flow.types[0].name)>
    from <#if databaseName??>${databaseName}.</#if>${origObj.persistenceName} "${modelbase.get_object_sql_alias(origObj)}"
    <include refid="join${java.nameType(aggregate.name)}"/>
    where 1 = 1
    <include refid="where${java.nameType(aggregate.name)}"/>          
  </select>
</mapper>
