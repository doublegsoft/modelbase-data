<#--------------------->
<#-- 树状型态单元测试 -->
<#--------------------->
<#if obj.isLabelled("tree")>
  <#list obj.attributes as attr>
    <#if attr.type.name == obj.name>
      <#assign typeName = java.nameType(obj.name)>
      <#assign pluralTypeName = java.nameType(inflector.pluralize(obj.name))>
      <#assign serviceVar = java.nameVariable(obj.name) + "Service">
      <#assign idGetter = modelbase4java.name_getter(idAttrs[0])>
      <#assign idParam = modelbase.get_attribute_sql_name(idAttrs[0])>
      <#assign idType = modelbase4java.type_attribute_primitive(idAttrs[0])>
      <#assign parentIdGetter = modelbase4java.name_getter(attr)>
      <#assign parentIdSetter = modelbase4java.name_setter(attr)>
      <#assign parentObjGetter = "get" + java.nameType(attr.name)>
      <#assign parentObjSetter = "set" + java.nameType(attr.name)>
      <#if idType == "String">
        <#assign notExistId = "\"__not_exist_tree_id__\"">
      <#elseif idType == "Long" || idType == "long">
        <#assign notExistId = "-999999L">
      <#else>
        <#assign notExistId = "-999999">
      </#if>

  @Test
  public void test_41_tree_find_hierarchical_structure() throws Exception {
    clearData();
    ${typeName}Service ${serviceVar} = getContext().getBean(${typeName}Service.class);

    // 准备两棵树：root1 -> child -> grandChild，以及独立的 root2
    // 显式清空 parent 对象，避免 save 的 PREF 级联逻辑覆盖 parentId 或触发额外保存
    ${typeName}Query root1 = testTree${typeName}_0();
    root1.${parentObjSetter}((${typeName}Query) null);
    root1.${parentIdSetter}(null);
    root1 = ${serviceVar}.save${typeName}(root1);
    Assert.assertNotNull(root1);
    Assert.assertNotNull(root1.${idGetter}());

    ${typeName}Query root2 = testTree${typeName}_1();
    root2.${parentObjSetter}((${typeName}Query) null);
    root2.${parentIdSetter}(null);
    root2 = ${serviceVar}.save${typeName}(root2);
    Assert.assertNotNull(root2);
    Assert.assertNotNull(root2.${idGetter}());

    ${typeName}Query child = testTree${typeName}_2();
    child.${parentObjSetter}((${typeName}Query) null);
    child.${parentIdSetter}(root1.${idGetter}());
    child = ${serviceVar}.save${typeName}(child);
    Assert.assertNotNull(child);
    Assert.assertNotNull(child.${idGetter}());

    ${typeName}Query grandChild = testTree${typeName}_3();
    grandChild.${parentObjSetter}((${typeName}Query) null);
    grandChild.${parentIdSetter}(child.${idGetter}());
    grandChild = ${serviceVar}.save${typeName}(grandChild);
    Assert.assertNotNull(grandChild);
    Assert.assertNotNull(grandChild.${idGetter}());

    // 1. 验证根节点列表：包含 root1、root2，且不包含 child、grandChild
    List<${typeName}Query> roots = ${serviceVar}.findHierarchical${pluralTypeName}();
    Assert.assertNotNull(roots);
    Assert.assertTrue("根节点应包含 root1", containsTreeNode(roots, root1.${idGetter}()));
    Assert.assertTrue("根节点应包含 root2", containsTreeNode(roots, root2.${idGetter}()));
    Assert.assertFalse("子节点 child 不应出现在根节点列表", containsTreeNode(roots, child.${idGetter}()));
    Assert.assertFalse("孙节点 grandChild 不应出现在根节点列表", containsTreeNode(roots, grandChild.${idGetter}()));

    // 2. 验证按 ID 查找：能定位到每一层节点，且父引用链完整
    ${typeName}Query foundRoot = ${serviceVar}.findHierarchical${typeName}(root1.${idGetter}());
    Assert.assertNotNull(foundRoot);
    Assert.assertNull("根节点 parentId 应为 null", foundRoot.${parentIdGetter}());
    Assert.assertNull("根节点 parent 对象应为 null", foundRoot.${parentObjGetter}());

    ${typeName}Query foundChild = ${serviceVar}.findHierarchical${typeName}(child.${idGetter}());
    Assert.assertNotNull(foundChild);
    Assert.assertEquals(root1.${idGetter}(), foundChild.${parentIdGetter}());
    Assert.assertNotNull("child 的 parent 对象应已挂载", foundChild.${parentObjGetter}());
    Assert.assertEquals(root1.${idGetter}(), foundChild.${parentObjGetter}().${idGetter}());

    ${typeName}Query foundGrandChild = ${serviceVar}.findHierarchical${typeName}(grandChild.${idGetter}());
    Assert.assertNotNull(foundGrandChild);
    Assert.assertEquals(child.${idGetter}(), foundGrandChild.${parentIdGetter}());
    Assert.assertNotNull("grandChild 的 parent 对象应已挂载", foundGrandChild.${parentObjGetter}());
    Assert.assertEquals(child.${idGetter}(), foundGrandChild.${parentObjGetter}().${idGetter}());
    Assert.assertNotNull("grandChild 的祖父节点应已挂载", foundGrandChild.${parentObjGetter}().${parentObjGetter}());
    Assert.assertEquals(root1.${idGetter}(), foundGrandChild.${parentObjGetter}().${parentObjGetter}().${idGetter}());

    // 3. 验证重复调用幂等（不会重复往列表 add）
    int firstSize = roots.size();
    List<${typeName}Query> rootsAgain = ${serviceVar}.findHierarchical${pluralTypeName}();
    Assert.assertEquals("重复调用根节点数量不应变化", firstSize, rootsAgain.size());
  }

  @Test
  public void test_42_tree_find_hierarchical_not_found() throws Exception {
    clearData();
    ${typeName}Service ${serviceVar} = getContext().getBean(${typeName}Service.class);

    ${typeName}Query notExist = ${serviceVar}.findHierarchical${typeName}(${notExistId});
    Assert.assertNull("不存在的节点 ID 应返回 null", notExist);

      <#if idType == "String" || idType == "Long" || idType == "Integer">
    ${typeName}Query nullResult = ${serviceVar}.findHierarchical${typeName}(null);
    Assert.assertNull("传入 null ID 应返回 null", nullResult);
      </#if>
  }

  private boolean containsTreeNode(List<${typeName}Query> nodes, ${idType} ${idParam}) {
    for (${typeName}Query node : nodes) {
      if (java.util.Objects.equals(${idParam}, node.${idGetter}())) {
        return true;
      }
    }
    return false;
  }

<#-- 为 Tree 测试生成独立的测试数据构造器，避免与集合方法重名 -->
<@modelbase4java.print_test_obj attr={"name": "tree_" + obj.name} obj=obj index="0" />

<@modelbase4java.print_test_obj attr={"name": "tree_" + obj.name} obj=obj index="1" />

<@modelbase4java.print_test_obj attr={"name": "tree_" + obj.name} obj=obj index="2" />

<@modelbase4java.print_test_obj attr={"name": "tree_" + obj.name} obj=obj index="3" />
      <#break>
    </#if>
  </#list>
</#if>