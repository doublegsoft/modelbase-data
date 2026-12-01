<#-- ================= Graph 元数据预解析 ================= -->
<#assign hasGraphMeta = false />
<#assign hasInstanceMeta = false />
<#if obj.isLabelled("graph")>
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

  <#if hasGraphMeta && graphOpts["instance"]?? && (model.findObjectByName(graphOpts["instance"])??)>
    <#assign instObj = model.findObjectByName(graphOpts["instance"]) />
    <#if instObj.isLabelled("graph")>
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
  </#if>
</#if>