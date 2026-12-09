<#------------------------------------------------------->
<#-- 辅助宏：拷贝源对象与目标对象之间同名、同类型的普通字段 -->
<#-- 跳过主键(id)与实体关联字段，避免覆盖新实例的主键/外键  -->
<#------------------------------------------------------->
<#macro copyScalarFields srcObj srcVar dstObj dstVar indent="    ">
  <#list srcObj.attributes as sAttr>
    <#list dstObj.attributes as dAttr>
      <#if sAttr.name == dAttr.name
          && sAttr.type.name == dAttr.type.name
          && !(dAttr.identifiable!false) && !(dAttr.primary!false) && dAttr.name != "id"
          && !(model.findObjectByName(dAttr.type.name)??)
          && !dAttr.type.collection>
${indent}${dstVar}.${modelbase4java.name_setter(dAttr)}(${srcVar}.${modelbase4java.name_getter(sAttr)}());
      </#if>
    </#list>
  </#list>
</#macro>
<#------------->
<#-- 图状型态 -->
<#------------->
<#if obj.isLabelled("graph")>
  <#assign hasGraphMeta = false />
  <#assign hasInstanceMeta = false />
  <#assign graphOpts = obj.getLabelledOptions("graph") />
  <#if graphOpts["vertex"]?? && graphOpts["edge"]??
      && (model.findObjectByName(graphOpts["vertex"])??)
      && (model.findObjectByName(graphOpts["edge"])??)>
    <#assign vertexObj = model.findObjectByName(graphOpts["vertex"]) />
    <#assign edgeObj = model.findObjectByName(graphOpts["edge"]) />
    <#assign edgeVertexAttrs = [] />
    <#assign edgeGraphAttr = "" />
    <#list edgeObj.attributes as eAttr>
      <#if eAttr.type.name == vertexObj.name><#assign edgeVertexAttrs = edgeVertexAttrs + [eAttr] /></#if>
      <#if eAttr.type.name == obj.name><#assign edgeGraphAttr = eAttr /></#if>
    </#list>
    <#assign vertexIdAttrs = modelbase.get_id_attributes(vertexObj) />
    <#assign vertexGraphAttr = "" />
    <#list vertexObj.attributes as vAttr>
      <#if vAttr.type.name == obj.name>
        <#assign vertexGraphAttr = vAttr />
        <#break>
      </#if>
    </#list>
    <#if (vertexIdAttrs?size >= 1)>
      <#assign vertexIdAttr = vertexIdAttrs?first />
      <#assign hasGraphMeta = (edgeVertexAttrs?size >= 2) />
    </#if>
  </#if>
  <#if graphOpts["instance"]?? && (model.findObjectByName(graphOpts["instance"])??)>
    <#assign instObj = model.findObjectByName(graphOpts["instance"]) />
    <#assign instGraphOpts = instObj.getLabelledOptions("graph") />
    <#if instGraphOpts["vertex"]?? && instGraphOpts["edge"]??
        && (model.findObjectByName(instGraphOpts["vertex"])??)
        && (model.findObjectByName(instGraphOpts["edge"])??)>
      <#assign instIdAttrs = modelbase.get_id_attributes(instObj) />
      <#assign instVertexObj = model.findObjectByName(instGraphOpts["vertex"]) />
      <#assign instEdgeObj = model.findObjectByName(instGraphOpts["edge"]) />
      <#assign instVertexIdAttrs = modelbase.get_id_attributes(instVertexObj) />
      <#assign instEdgeVertexAttrs = [] />
      <#list instEdgeObj.attributes as ieAttr>
        <#if ieAttr.type.name == instVertexObj.name><#assign instEdgeVertexAttrs = instEdgeVertexAttrs + [ieAttr] /></#if>
      </#list>
      <#if (instIdAttrs?size >= 1) && (instVertexIdAttrs?size >= 1) && (instEdgeVertexAttrs?size >= 2)>
        <#assign instIdAttr = instIdAttrs?first />
        <#assign hasInstanceMeta = true />
      </#if>
    </#if>
  </#if>
  <#-- ================= 1. 解析当前 @graph 元数据 ================= -->
  <#assign graphOpts = obj.getLabelledOptions("graph") />
  <#assign vertexObj = model.findObjectByName(graphOpts["vertex"]) />
  <#assign edgeObj = model.findObjectByName(graphOpts["edge"]) />

  <#-- 找出 edge 中类型为 vertex 的属性（约定第1个为起点 from，第2个为终点 to） -->
  <#assign edgeVertexAttrs = [] />
  <#assign edgeGraphAttr = "" />
  <#list edgeObj.attributes as eAttr>
    <#if eAttr.type.name == vertexObj.name><#assign edgeVertexAttrs = edgeVertexAttrs + [eAttr] /></#if>
    <#if eAttr.type.name == obj.name><#assign edgeGraphAttr = eAttr /></#if>
  </#list>

  <#-- 找出 vertex 的主键属性，以及 vertex 归属到当前 graph(obj) 的外键属性 -->
  <#assign vertexIdAttr = "" />
  <#assign vertexGraphAttr = "" />
  <#list vertexObj.attributes as vAttr>
    <#if (vAttr.identifiable!false) || (vAttr.primary!false) || vAttr.name == "id"><#assign vertexIdAttr = vAttr /></#if>
    <#if vAttr.type.name == obj.name><#assign vertexGraphAttr = vAttr /></#if>
  </#list>

  <#-- 标记当前图元数据是否完整（至少有 from/to 两个顶点属性 + 顶点主键） -->
  <#assign hasGraphMeta = (edgeVertexAttrs?size >= 2) && (vertexIdAttr?is_hash || vertexIdAttr?is_hash_ex) />

  <#-- ================= 2. 提前解析 instance 目标图元数据（若配置了 instance） ================= -->
  <#assign hasInstanceMeta = false />
  <#if hasGraphMeta && graphOpts["instance"]?? && (model.findObjectByName(graphOpts["instance"])??)>
    <#assign instObj = model.findObjectByName(graphOpts["instance"]) />
    <#if instObj.isLabelled("graph")>
      <#assign instGraphOpts = instObj.getLabelledOptions("graph") />
      <#assign instVertexObj = model.findObjectByName(instGraphOpts["vertex"]) />
      <#assign instEdgeObj = model.findObjectByName(instGraphOpts["edge"]) />

      <#-- 解析实例 edge：起点/终点属性、归属实例图外键、关联源模板边外键 -->
      <#assign instEdgeVertexAttrs = [] />
      <#assign instEdgeGraphAttr = "" />
      <#assign instEdgeTplAttr = "" />
      <#list instEdgeObj.attributes as ieAttr>
        <#if ieAttr.type.name == instVertexObj.name><#assign instEdgeVertexAttrs = instEdgeVertexAttrs + [ieAttr] /></#if>
        <#if ieAttr.type.name == instObj.name><#assign instEdgeGraphAttr = ieAttr /></#if>
        <#if ieAttr.type.name == edgeObj.name><#assign instEdgeTplAttr = ieAttr /></#if>
      </#list>

      <#-- 解析实例 vertex：主键、归属实例图外键、关联源模板顶点外键 -->
      <#assign instVertexIdAttr = "" />
      <#assign instVertexGraphAttr = "" />
      <#assign instVertexTplAttr = "" />
      <#list instVertexObj.attributes as ivAttr>
        <#if (ivAttr.identifiable!false) || (ivAttr.primary!false) || ivAttr.name == "id"><#assign instVertexIdAttr = ivAttr /></#if>
        <#if ivAttr.type.name == instObj.name><#assign instVertexGraphAttr = ivAttr /></#if>
        <#if ivAttr.type.name == vertexObj.name><#assign instVertexTplAttr = ivAttr /></#if>
      </#list>

      <#-- 解析实例 root：主键、关联源模板图外键 -->
      <#assign instIdAttr = "" />
      <#assign instRootTplAttr = "" />
      <#list instObj.attributes as irAttr>
        <#if (irAttr.identifiable!false) || (irAttr.primary!false) || irAttr.name == "id"><#assign instIdAttr = irAttr /></#if>
        <#if irAttr.type.name == obj.name><#assign instRootTplAttr = irAttr /></#if>
      </#list>

      <#assign hasInstanceMeta = (instEdgeVertexAttrs?size >= 2)
          && (instVertexIdAttr?is_hash || instVertexIdAttr?is_hash_ex)
          && (instIdAttr?is_hash || instIdAttr?is_hash_ex) />
    </#if>
  </#if>

  <#-- ================= 3. 生成当前 Graph 的查询与构建方法 ================= -->
  <#if hasGraphMeta>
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
   * 根据图标识实时查询并构建拓扑 Graph 对象（含 root、vertices 和已关联顶点的 edges）
   */
  public Graph<${objType}Query, ${vertexType}Query, ${edgeType}Query> findTopological${objType}(${objIdType} ${objIdParam}) throws ServiceException {
    if (${objIdParam} == null) {
      return null;
    }

    // 1) 查找当前图的基本信息 root 对象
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

    // 2) 查询顶点，建立 ID -> 顶点对象索引，并过滤出属于当前图的顶点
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

    // 3) 查询边，过滤出属于当前图的边，并通过 from/to 属性挂载顶点对象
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

    // 4) 组装并返回泛型 Graph 对象
    return new Graph<>(
        root,
        gVertices,
        gEdges,
        ${vertexType}Query::${modelbase4java.name_getter(vertexIdAttr)},
        ${edgeType}Query::${modelbase4java.name_getter(fromAttr)},
        ${edgeType}Query::${modelbase4java.name_getter(toAttr)}
    );
  }
  </#if> <#-- end hasGraphMeta -->

  <#-- ================= 4. 生成模板实例化创建与保存方法（若配置了 instance） ================= -->
  <#if hasInstanceMeta>
    <#assign instFromAttr = instEdgeVertexAttrs[0] />
    <#assign instToAttr = instEdgeVertexAttrs[1] />

    <#assign instObjType = java.nameType(instObj.name) />
    <#assign instObjVar = instObjType?uncap_first />
    <#assign instVertexType = java.nameType(instVertexObj.name) />
    <#assign instVertexVar = instVertexType?uncap_first />
    <#assign instEdgeType = java.nameType(instEdgeObj.name) />
    <#assign instEdgeVar = instEdgeType?uncap_first />

    <#-- 按需注入实例侧 Service，避免与模板侧同一个 Service 时重复声明 -->
    <#if instObj.name != obj.name>
  @Inject
  private ${instObjType}Service ${instObjVar}Service;
    </#if>
    <#if instVertexObj.name != vertexObj.name>
  @Inject
  private ${instVertexType}Service ${instVertexVar}Service;
    </#if>
    <#if instEdgeObj.name != edgeObj.name>
  @Inject
  private ${instEdgeType}Service ${instEdgeVar}Service;
    </#if>

  /**
   * 根据模板图标识，实例化生成并持久化目标拓扑 Graph（完成 root、vertex、edge 拷贝及边 ID 重映射）
   */
  public Graph<${instObjType}Query, ${instVertexType}Query, ${instEdgeType}Query> createTopological${instObjType}(${objIdType} ${objIdParam}) throws ServiceException {
    Graph<${objType}Query, ${vertexType}Query, ${edgeType}Query> templateGraph = findTopological${objType}(${objIdParam});
    if (templateGraph == null) {
      return null;
    }

    // 1) 创建并保存实例 root
    ${objType}Query tplRoot = templateGraph.getRoot();
    ${instObjType}Query instRoot = new ${instObjType}Query();
    <@copyScalarFields srcObj=obj srcVar="tplRoot" dstObj=instObj dstVar="instRoot" indent="    " />
    <#if instRootTplAttr?is_hash || instRootTplAttr?is_hash_ex>
    instRoot.${modelbase4java.name_setter(instRootTplAttr)}(tplRoot.${modelbase4java.name_getter(idAttrs[0])}());
    <#--  instRoot.set${java.nameType(instRootTplAttr.name)}(tplRoot);  -->
    </#if>
    <#if instObj.name != obj.name>
    instRoot = ${instObjVar}Service.save${instObjType}(instRoot);
    <#else>
    instRoot = save${instObjType}(instRoot);
    </#if>

    // 2) 拷贝并保存模板顶点，建立“模板顶点ID -> 新实例顶点”映射（供后续边重映射使用）
    Map<${vertexIdType}, ${instVertexType}Query> vertexMapping = new LinkedHashMap<>();
    List<${instVertexType}Query> instVertices = new ArrayList<>();
    for (${vertexType}Query tplV : templateGraph.getVertices()) {
      ${instVertexType}Query instV = new ${instVertexType}Query();
      <@copyScalarFields srcObj=vertexObj srcVar="tplV" dstObj=instVertexObj dstVar="instV" indent="      " />
      <#if instVertexGraphAttr?is_hash || instVertexGraphAttr?is_hash_ex>
      instV.${modelbase4java.name_setter(instVertexGraphAttr)}(instRoot.${modelbase4java.name_getter(instIdAttr)}());
      <#--  instV.set${java.nameType(instVertexGraphAttr.name)}(instRoot);  -->
      </#if>
      <#if instVertexTplAttr?is_hash || instVertexTplAttr?is_hash_ex>
      instV.${modelbase4java.name_setter(instVertexTplAttr)}(tplV.${modelbase4java.name_getter(vertexIdAttr)}());
      <#--  instV.set${java.nameType(instVertexTplAttr.name)}(tplV);  -->
      </#if>
      instV = ${instVertexVar}Service.save${instVertexType}(instV);
      vertexMapping.put(tplV.${modelbase4java.name_getter(vertexIdAttr)}(), instV);
      instVertices.add(instV);
    }

    // 3) 拷贝并保存模板边，将原模板起点/终点替换为映射后的新实例顶点
    List<${instEdgeType}Query> instEdges = new ArrayList<>();
    for (${edgeType}Query tplE : templateGraph.getEdges()) {
      ${instEdgeType}Query instE = new ${instEdgeType}Query();
      <@copyScalarFields srcObj=edgeObj srcVar="tplE" dstObj=instEdgeObj dstVar="instE" indent="      " />
      ${instVertexType}Query instFrom = vertexMapping.get(tplE.${modelbase4java.name_getter(fromAttr)}());
      ${instVertexType}Query instTo = vertexMapping.get(tplE.${modelbase4java.name_getter(toAttr)}());
      if (instFrom != null) {
        instE.${modelbase4java.name_setter(instFromAttr)}(instFrom.${modelbase4java.name_getter(instVertexIdAttr)}());
        <#--  instE.set${java.nameType(instFromAttr.name)}(instFrom);  -->
      }
      if (instTo != null) {
        instE.${modelbase4java.name_setter(instToAttr)}(instTo.${modelbase4java.name_getter(instVertexIdAttr)}());
        <#--  instE.set${java.nameType(instToAttr.name)}(instTo);  -->
      }
      <#if instEdgeGraphAttr?is_hash || instEdgeGraphAttr?is_hash_ex>
      instE.${modelbase4java.name_setter(instEdgeGraphAttr)}(instRoot.${modelbase4java.name_getter(instIdAttr)}());
      <#--  instE.set${java.nameType(instEdgeGraphAttr.name)}(instRoot);  -->
      </#if>
      <#if instEdgeTplAttr?is_hash || instEdgeTplAttr?is_hash_ex>
      instE.set${java.nameType(instEdgeTplAttr.name)}(tplE);
      </#if>
      instE = ${instEdgeVar}Service.save${instEdgeType}(instE);
      instEdges.add(instE);
    }

    // 4) 返回新创建的实例 Graph 对象
    return new Graph<>(
        instRoot,
        instVertices,
        instEdges,
        ${instVertexType}Query::${modelbase4java.name_getter(instVertexIdAttr)},
        ${instEdgeType}Query::${modelbase4java.name_getter(instFromAttr)},
        ${instEdgeType}Query::${modelbase4java.name_getter(instToAttr)}
    );
  }
  </#if> <#-- end hasInstanceMeta -->
</#if> <#-- end @graph -->