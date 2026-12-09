<#------------->
<#-- 树状型态 -->    
<#------------->
<#if obj.isLabelled("tree")>
  <#list obj.attributes as attr>
    <#if attr.type.name == obj.name>

  private void build${java.nameType(inflector.pluralize(obj.name))}() throws ServiceException {
    ${java.nameType(obj.name)}Query query = new ${java.nameType(obj.name)}Query();
    query.setLimit(-1);
    List<${java.nameType(obj.name)}Query> results = find${java.nameType(inflector.pluralize(obj.name))}(query).getData();
    for (${java.nameType(obj.name)}Query result : results) {
      if (result.${modelbase4java.name_getter(attr)}() == null) {
        hierarchical${java.nameType(inflector.pluralize(obj.name))}.add(result);
      }
      plain${java.nameType(inflector.pluralize(obj.name))}.add(result);
    }
    for (${java.nameType(obj.name)}Query result : results) {
      for (${java.nameType(obj.name)}Query inner : results) {
        if (result.${modelbase4java.name_getter(idAttrs[0])}().equals(inner.${modelbase4java.name_getter(attr)}())) {
          inner.set${java.nameType(attr.name)}(result);
        }
      }
    }
  }

  public List<${java.nameType(obj.name)}Query> findHierarchical${java.nameType(inflector.pluralize(obj.name))}()  throws ServiceException {
    if (hierarchical${java.nameType(inflector.pluralize(obj.name))}.isEmpty()) {
      build${java.nameType(inflector.pluralize(obj.name))}();
    }
    return hierarchical${java.nameType(inflector.pluralize(obj.name))};
  }

  public ${java.nameType(obj.name)}Query findHierarchical${java.nameType(obj.name)}(${modelbase4java.type_attribute_primitive(idAttrs[0])} ${modelbase.get_attribute_sql_name(idAttrs[0])})  throws ServiceException {
    if (plain${java.nameType(inflector.pluralize(obj.name))}.isEmpty()) {
      build${java.nameType(inflector.pluralize(obj.name))}();
    }
    for (${java.nameType(obj.name)}Query row : plain${java.nameType(inflector.pluralize(obj.name))}) {
      if (row.${modelbase4java.name_getter(idAttrs[0])}().equals(${modelbase.get_attribute_sql_name(idAttrs[0])})) {
        return row;
      }
    }
    return null;
  }
    </#if>
  </#list>
</#if>