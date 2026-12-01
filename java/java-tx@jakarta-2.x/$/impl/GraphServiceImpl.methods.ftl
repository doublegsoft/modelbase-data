<#------------->
<#-- 图状型态 -->
<#------------->
<#if obj.isLabelled("graph")>
  <#-- 1. 从 @graph(vertex='xxx', edge='yyy') 中获取 vertex 和 edge 对象 -->
  <#assign graphOpts = obj.getLabelledOptions("graph") />
  <#assign vertexObj = model.findObjectByName(graphOpts["vertex"]) />
  <#assign edgeObj = model.findObjectByName(graphOpts["edge"]) />

  <#-- 2. 在 edge 中找到自身属性类型为 vertex 的属性（起点与终点） -->
  <#assign edgeVertexAttrs = [] />
  <#list edgeObj.attributes as eAttr>
    <#if eAttr.type.name == vertexObj.name>
      <#assign edgeVertexAttrs = edgeVertexAttrs + [eAttr] />
    </#if>
  </#list>

  <#-- 3. 找到 vertex 主键属性，以及 vertex / edge 归属到当前 graph(obj) 的外键属性 -->
  <#assign vertexIdAttr = "" />
  <#assign vertexGraphAttr = "" />
  <#list vertexObj.attributes as vAttr>
    <#if (vAttr.identifiable!false) || (vAttr.primary!false) || vAttr.name == "id">
      <#assign vertexIdAttr = vAttr />
    </#if>
    <#if vAttr.type.name == obj.name>
      <#assign vertexGraphAttr = vAttr />
    </#if>
  </#list>

  <#assign edgeGraphAttr = "" />
  <#list edgeObj.attributes as eAttr>
    <#if eAttr.type.name == obj.name>
      <#assign edgeGraphAttr = eAttr />
      <#break>
    </#if>
  </#list>

  <#if (edgeVertexAttrs?size >= 2) && (vertexIdAttr?is_hash || vertexIdAttr?is_hash_ex)>
    <#assign fromAttr = edgeVertexAttrs[0] />
    <#assign toAttr = edgeVertexAttrs[1] />

    <#assign objType = java.nameType(obj.name) />
    <#assign objPlural = java.nameType(inflector.pluralize(obj.name)) />
    <#assign objIdType = modelbase4java.type_attribute_primitive(idAttrs[0]) />
    <#assign objIdParam = modelbase.get_attribute_sql_name(idAttrs[0]) />

    <#assign vertexType = java.nameType(vertexObj.name) />
    <#assign vertexVar = vertexType?uncap_first />
    <#assign vertexPlural = java.nameType(inflector.pluralize(vertexObj.name)) />
    <#assign vertexIdType = modelbase4java.type_attribute_primitive(vertexIdAttr) />

    <#assign edgeType = java.nameType(edgeObj.name) />
    <#assign edgeVar = edgeType?uncap_first />
    <#assign edgePlural = java.nameType(inflector.pluralize(edgeObj.name)) />

  @Inject
  private ${vertexType}Service ${vertexVar}Service;

  @Inject
  private ${edgeType}Service ${edgeVar}Service;

  /**
   * 根据标识获取具体的一个 Graph 对象
   */
  public Graph<${objType}Query, ${vertexType}Query, ${edgeType}Query> findGraph${objType}(${objIdType} ${objIdParam}) throws ServiceException {
    if (${objIdParam} == null) {
      return null;
    }

    ${objType}Query graphQuery = new ${objType}Query();
    graphQuery.setLimit(-1);
    ${objType}Query root = null;
    for (${objType}Query row : find${objPlural}(graphQuery).getData()) {
      if (${objIdParam}.equals(row.${modelbase4java.name_getter(idAttrs[0])}())) {
        root = row;
        break;
      }
    }
    if (root == null) {
      return null;
    }

    ${vertexType}Query vertexQuery = new ${vertexType}Query();
    vertexQuery.setLimit(-1);
    List<${vertexType}Query> allVertices = ${vertexVar}Service.find${vertexPlural}(vertexQuery).getData();

    Map<${vertexIdType}, ${vertexType}Query> vertexIndex = new LinkedHashMap<>();
    List<${vertexType}Query> gVertices = new ArrayList<>();
    for (${vertexType}Query v : allVertices) {
      vertexIndex.put(v.${modelbase4java.name_getter(vertexIdAttr)}(), v);
      <#if vertexGraphAttr?is_hash || vertexGraphAttr?is_hash_ex>
      if (${objIdParam}.equals(v.${modelbase4java.name_getter(vertexGraphAttr)}())) {
        v.set${java.nameType(vertexGraphAttr.name)}(root);
        gVertices.add(v);
      }
      <#else>
      gVertices.add(v);
      </#if>
    }

    ${edgeType}Query edgeQuery = new ${edgeType}Query();
    edgeQuery.setLimit(-1);
    List<${edgeType}Query> allEdges = ${edgeVar}Service.find${edgePlural}(edgeQuery).getData();

    List<${edgeType}Query> gEdges = new ArrayList<>();
    for (${edgeType}Query e : allEdges) {
      ${vertexType}Query fromVertex = vertexIndex.get(e.${modelbase4java.name_getter(fromAttr)}());
      ${vertexType}Query toVertex = vertexIndex.get(e.${modelbase4java.name_getter(toAttr)}());

      <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
      if (!${objIdParam}.equals(e.${modelbase4java.name_getter(edgeGraphAttr)}())) {
        continue;
      }
      e.set${java.nameType(edgeGraphAttr.name)}(root);
      <#elseif vertexGraphAttr?is_hash || vertexGraphAttr?is_hash_ex>
      if (fromVertex == null || !${objIdParam}.equals(fromVertex.${modelbase4java.name_getter(vertexGraphAttr)}())) {
        continue;
      }
      </#if>

      if (fromVertex != null) {
        e.set${java.nameType(fromAttr.name)}(fromVertex);
      }
      if (toVertex != null) {
        e.set${java.nameType(toAttr.name)}(toVertex);
      }
      gEdges.add(e);
    }

    return new Graph<>(
        root,
        gVertices,
        gEdges,
        ${vertexType}Query::${modelbase4java.name_getter(vertexIdAttr)},
        ${edgeType}Query::${modelbase4java.name_getter(fromAttr)},
        ${edgeType}Query::${modelbase4java.name_getter(toAttr)}
    );
  }
  </#if>
</#if>