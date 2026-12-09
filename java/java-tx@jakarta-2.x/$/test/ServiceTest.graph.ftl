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
  <#assign fromAttr = edgeVertexAttrs[0] />
  <#assign toAttr = edgeVertexAttrs[1] />
  <#assign objType = java.nameType(obj.name) />
  <#assign vertexType = java.nameType(vertexObj.name) />
  <#assign vertexVar = vertexType?uncap_first />
  <#assign edgeType = java.nameType(edgeObj.name) />
  <#assign edgeVar = edgeType?uncap_first />

  @Test
  public void test_31_graph_find_and_traverse() throws Exception {
    clearData();
    ${objType}Service service = getContext().getBean(${objType}Service.class);
    ${vertexType}Service ${vertexVar}Service = getContext().getBean(${vertexType}Service.class);
    ${edgeType}Service ${edgeVar}Service = getContext().getBean(${edgeType}Service.class);

    // 1. 保存图 root
    ${objType}Query toSaveRoot = test${objType}();
    ${objType}Query savedRoot = service.save${objType}(toSaveRoot);
    Assert.assertNotNull(savedRoot);
    Assert.assertNotNull(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());

    // 2. 保存 3 个顶点：v0, v1, v2
    ${vertexType}Query v0 = testGraph${vertexType}_0();
    ${vertexType}Query v1 = testGraph${vertexType}_1();
    ${vertexType}Query v2 = testGraph${vertexType}_2();
  <#if vertexGraphAttr?is_hash || vertexGraphAttr?is_hash_ex>
    v0.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v1.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v2.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
  </#if>
    v0 = ${vertexVar}Service.save${vertexType}(v0);
    v1 = ${vertexVar}Service.save${vertexType}(v1);
    v2 = ${vertexVar}Service.save${vertexType}(v2);
    Assert.assertNotNull(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v2.${modelbase4java.name_getter(vertexIdAttr)}());

    // 3. 保存 2 条边：v0 -> v1 -> v2
    ${edgeType}Query e01 = testGraph${edgeType}_0();
    e01.set${java.nameType(fromAttr.name)}(v0);
    e01.set${java.nameType(toAttr.name)}(v1);
    e01.${modelbase4java.name_setter(fromAttr)}(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    e01.${modelbase4java.name_setter(toAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
  <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e01.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
  </#if>
    ${edgeVar}Service.save${edgeType}(e01);

    ${edgeType}Query e12 = testGraph${edgeType}_1();
    e12.set${java.nameType(fromAttr.name)}(v1);
    e12.set${java.nameType(toAttr.name)}(v2);
    e12.${modelbase4java.name_setter(fromAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    e12.${modelbase4java.name_setter(toAttr)}(v2.${modelbase4java.name_getter(vertexIdAttr)}());
  <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e12.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
  </#if>
    ${edgeVar}Service.save${edgeType}(e12);

    // 4. 查询并验证 Graph 结构与判断能力
    Graph<${objType}Query, ${vertexType}Query, ${edgeType}Query> graph =
        service.findTopological${objType}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());

    Assert.assertNotNull(graph);
    Assert.assertNotNull(graph.getRoot());
    Assert.assertEquals(savedRoot.${modelbase4java.name_getter(idAttrs[0])}(), graph.getRoot().${modelbase4java.name_getter(idAttrs[0])}());
    Assert.assertTrue(graph.getVertices().size() >= 3);
    Assert.assertTrue(graph.getEdges().size() >= 2);

    // 环检测、直接边、可达性、根/叶节点判断
    Assert.assertFalse(graph.isEmpty());
    Assert.assertFalse(graph.hasCycle());
    Assert.assertTrue(graph.containsVertex(v0));
    Assert.assertTrue(graph.containsVertex(v1));
    Assert.assertTrue(graph.containsVertex(v2));
    Assert.assertTrue(graph.hasEdge(v0, v1));
    Assert.assertFalse(graph.hasEdge(v0, v2));
    Assert.assertTrue(graph.isReachable(v0, v2));
    Assert.assertFalse(graph.isReachable(v2, v0));
    Assert.assertTrue(graph.isRootVertex(v0));
    Assert.assertTrue(graph.isLeafVertex(v2));

    // 直接前置/后续 & 全部前置/后续查询
    Assert.assertEquals(1, graph.getSuccessors(v0).size());
    Assert.assertEquals(2, graph.getAllSuccessors(v0).size());
    Assert.assertEquals(1, graph.getPredecessors(v2).size());
    Assert.assertEquals(2, graph.getAllPredecessors(v2).size());
    Assert.assertEquals(graph.getVertices().size(), graph.topologicalSort().size());
  }

  <#if obj.getLabelledOption("graph","instance")??>
    <#assign instObjType = java.nameType(instObj.name) />
    <#assign instObjVar = instObjType?uncap_first />
    <#assign instVertexType = java.nameType(instVertexObj.name) />
    <#assign instEdgeType = java.nameType(instEdgeObj.name) />

  @Test
  public void test_32_graph_create_instance() throws Exception {
    clearData();
    ${objType}Service service = getContext().getBean(${objType}Service.class);
    ${vertexType}Service ${vertexVar}Service = getContext().getBean(${vertexType}Service.class);
    ${edgeType}Service ${edgeVar}Service = getContext().getBean(${edgeType}Service.class);
    <#if instObj.name != obj.name>
    ${instObjType}Service ${instObjVar}Service = getContext().getBean(${instObjType}Service.class);
    </#if>

    // 1. 准备模板图（v0 -> v1 -> v2）
    ${objType}Query toSaveRoot = test${objType}();
    ${objType}Query savedRoot = service.save${objType}(toSaveRoot);
    Assert.assertNotNull(savedRoot);
    Assert.assertNotNull(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());

    ${vertexType}Query v0 = testGraph${vertexType}_0();
    ${vertexType}Query v1 = testGraph${vertexType}_1();
    ${vertexType}Query v2 = testGraph${vertexType}_2();
    <#if vertexGraphAttr?is_hash || vertexGraphAttr?is_hash_ex>
    v0.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v1.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    v2.${modelbase4java.name_setter(vertexGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    </#if>
    v0 = ${vertexVar}Service.save${vertexType}(v0);
    v1 = ${vertexVar}Service.save${vertexType}(v1);
    v2 = ${vertexVar}Service.save${vertexType}(v2);
    Assert.assertNotNull(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    Assert.assertNotNull(v2.${modelbase4java.name_getter(vertexIdAttr)}());

    ${edgeType}Query e01 = testGraph${edgeType}_0();
    e01.set${java.nameType(fromAttr.name)}(v0);
    e01.set${java.nameType(toAttr.name)}(v1);
    e01.${modelbase4java.name_setter(fromAttr)}(v0.${modelbase4java.name_getter(vertexIdAttr)}());
    e01.${modelbase4java.name_setter(toAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e01.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    </#if>
    ${edgeVar}Service.save${edgeType}(e01);

    ${edgeType}Query e12 = testGraph${edgeType}_1();
    e12.set${java.nameType(fromAttr.name)}(v1);
    e12.set${java.nameType(toAttr.name)}(v2);
    e12.${modelbase4java.name_setter(fromAttr)}(v1.${modelbase4java.name_getter(vertexIdAttr)}());
    e12.${modelbase4java.name_setter(toAttr)}(v2.${modelbase4java.name_getter(vertexIdAttr)}());
    <#if edgeGraphAttr?is_hash || edgeGraphAttr?is_hash_ex>
    e12.${modelbase4java.name_setter(edgeGraphAttr)}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    </#if>
    ${edgeVar}Service.save${edgeType}(e12);

    // 2. 由模板图实例化生成目标 Graph
    Graph<${instObjType}Query, ${instVertexType}Query, ${instEdgeType}Query> instGraph =
        service.createTopological${instObjType}(savedRoot.${modelbase4java.name_getter(idAttrs[0])}());
    Assert.assertNotNull(instGraph);
    Assert.assertNotNull(instGraph.getRoot());
    Assert.assertTrue(instGraph.getVertices().size() >= 3);
    Assert.assertTrue(instGraph.getEdges().size() >= 2);
    Assert.assertFalse(instGraph.hasCycle());

    // 3. 重新从数据库查出实例 Graph，验证持久化与边 ID 重映射结果
    <#if instObj.name != obj.name>
    Graph<${instObjType}Query, ${instVertexType}Query, ${instEdgeType}Query> reloadedGraph =
        ${instObjVar}Service.findTopological${instObjType}(instGraph.getRoot().${modelbase4java.name_getter(instIdAttr)}());
    <#else>
    Graph<${instObjType}Query, ${instVertexType}Query, ${instEdgeType}Query> reloadedGraph =
        service.findTopological${instObjType}(instGraph.getRoot().${modelbase4java.name_getter(instIdAttr)}());
    </#if>
    Assert.assertNotNull(reloadedGraph);
    Assert.assertEquals(instGraph.getVertices().size(), reloadedGraph.getVertices().size());
    Assert.assertEquals(instGraph.getEdges().size(), reloadedGraph.getEdges().size());
    Assert.assertFalse(reloadedGraph.getRootVertices().isEmpty());
  }
  </#if>

<#-- 为 Graph 测试生成独立的 vertex(0/1/2) 与 edge(0/1) 测试数据构造器，避免与集合方法重名 -->
<@modelbase4java.print_test_obj attr={"name": "graph_" + vertexObj.name} obj=vertexObj index="0" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + vertexObj.name} obj=vertexObj index="1" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + vertexObj.name} obj=vertexObj index="2" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + edgeObj.name} obj=edgeObj index="0" />

<@modelbase4java.print_test_obj attr={"name": "graph_" + edgeObj.name} obj=edgeObj index="1" />
</#if>