<#import '/$/modelbase.ftl' as modelbase>
<#import "/$/modelbase4java.ftl" as modelbase4java>
<#if license??>
${java.license(license)}
</#if>
<#assign pktype = "Long">
<#list model.objects as obj>
  <#assign idAttrs = modelbase.get_id_attributes(obj)>
  <#if (idAttrs?size > 0)>
    <#assign candidate = modelbase4java.type_attribute_primitive(idAttrs[0])!"">
    <#if candidate != "">
      <#assign pktype = candidate>
      <#break>
    </#if>
  </#if>
</#list>
package ${namespace}.${app.name}.util;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.util.List;
import java.util.ArrayList;
import java.util.UUID;

public class IdGenerator {

  private static final Snowflake SNOWFLAKE = new Snowflake(1);

  public static ${pktype} id() {
    <#if pktype == 'String'>
    return UUID.randomUUID().toString();
    <#elseif pktype == 'Long' || pktype == 'long'>
    return SNOWFLAKE.nextId();
    <#else>
    return SNOWFLAKE.nextId();
    </#if>
  }

  /**
   * 根据 Class 类型参数生成 ID（支持 String / Long / long）
   */
  @SuppressWarnings("unchecked")
  public static <T> T id(Class<T> type) {
    if (type == String.class) {
      // 若数据库字段长度为32位，可改为 UUID.randomUUID().toString().replace("-", "")
      return (T) UUID.randomUUID().toString();
    }
    if (type == Long.class || type == long.class) {
      return (T) Long.valueOf(SNOWFLAKE.nextId());
    }
    throw new IllegalArgumentException("Unsupported id type: " + type);
  }

  /**
   * 根据类型名称参数生成 ID（支持 "string" / "long"，忽略大小写）
   */
  public static Object id(String type) {
    if ("string".equalsIgnoreCase(type)) {
      return UUID.randomUUID().toString();
    }
    if ("long".equalsIgnoreCase(type)) {
      return SNOWFLAKE.nextId();
    }
    throw new IllegalArgumentException("Unsupported id type: " + type);
  }

}