<#import '/$/modelbase.ftl' as modelbase>
<#import "/$/modelbase4java.ftl" as modelbase4java>
<#if license??>
${java.license(license)}
</#if>
<#assign obj = docx>
package ${namespace}.${java.nameNamespace(app.name)}.support.document;

import freemarker.cache.ClassTemplateLoader;
import freemarker.cache.FileTemplateLoader;
import freemarker.cache.StringTemplateLoader;
import freemarker.core.XMLOutputFormat;
import freemarker.template.Configuration;
import freemarker.template.Template;
import freemarker.template.TemplateException;
import freemarker.template.TemplateExceptionHandler;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.io.OutputStreamWriter;
import java.io.Writer;
import java.net.JarURLConnection;
import java.net.URISyntaxException;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Enumeration;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.jar.JarEntry;
import java.util.jar.JarFile;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/**
 * 基于 FreeMarker 渲染 OpenXML 模板并打包为 DOCX 的工具类。
 * <p>
 * 不内置任何硬编码 XML；所有模板与静态 OpenXML 资源均来自：
 * <ol>
 *   <li>外部模板目录（{@link #write(Path, Object, OutputStream)} 等）</li>
 *   <li>Classpath resources（{@link #writeFromResources(String, Object, OutputStream)} 等）</li>
 *   <li>内存数据（{@link #writeFromData(Map, Map, Object, OutputStream)} 等）</li>
 * </ol>
 * 约定：所有以 {@code .ftl} 结尾的条目经 FreeMarker 渲染后去掉 {@code .ftl} 后缀写入压缩包；
 * 其余条目按原始字节原样打包。
 */
public class ${java.nameType(obj.name)}DocxWriter {

  private static final String FTL_SUFFIX = ".ftl";

  private ${java.nameType(obj.name)}DocxWriter() {
  }

  // ---------------------------------------------------------------------------
  // 1. 外部模板目录
  // ---------------------------------------------------------------------------

  public static void write(Path templateDir, Object dataModel, Path outputDocx)
      throws IOException, TemplateException {
    write(templateDir, dataModel, Collections.<String, byte[]>emptyMap(), outputDocx);
  }

  public static void write(
      Path templateDir,
      Object dataModel,
      Map<String, byte[]> extraEntries,
      Path outputDocx) throws IOException, TemplateException {
    ensureParentDir(outputDocx);
    try (OutputStream out = Files.newOutputStream(outputDocx)) {
      write(templateDir, dataModel, extraEntries, out);
    }
  }

  public static void write(Path templateDir, Object dataModel, OutputStream outputStream)
      throws IOException, TemplateException {
    write(templateDir, dataModel, Collections.<String, byte[]>emptyMap(), outputStream);
  }

  /**
   * 从磁盘上的 DOCX 模板目录渲染并打包。
   *
   * @param templateDir  模板根目录
   * @param dataModel    FreeMarker 数据模型
   * @param extraEntries 额外写入或覆盖的静态条目（key 为包内相对路径，如 {@code word/media/logo.png}）
   * @param outputStream 输出流（不会关闭调用方传入的流）
   */
  public static void write(
      Path templateDir,
      Object dataModel,
      Map<String, byte[]> extraEntries,
      OutputStream outputStream) throws IOException, TemplateException {
    File rootDir = templateDir.toFile();
    if (!rootDir.isDirectory()) {
      throw new IllegalArgumentException("DOCX 模板目录不存在: " + templateDir);
    }

    Configuration cfg = createBaseConfiguration();
    cfg.setTemplateLoader(new FileTemplateLoader(rootDir));

    List<Path> files;
    try (Stream<Path> stream = Files.walk(templateDir)) {
      files = stream
          .filter(Files::isRegularFile)
          .filter(path -> !isIgnoredFile(path))
          .sorted()
          .collect(Collectors.toList());
    }

    Map<String, byte[]> packageEntries = new LinkedHashMap<String, byte[]>();
    for (Path file : files) {
      String entryName = normalizeEntryName(templateDir, file);
      if (entryName.endsWith(FTL_SUFFIX)) {
        String targetEntry = stripFtlSuffix(entryName);
        packageEntries.put(targetEntry, renderTemplate(cfg, entryName, dataModel));
      } else {
        packageEntries.put(entryName, Files.readAllBytes(file));
      }
    }
    mergeEntries(packageEntries, extraEntries);
    writeZip(outputStream, packageEntries);
  }

  // ---------------------------------------------------------------------------
  // 2. Classpath resources
  // ---------------------------------------------------------------------------

  public static void writeFromResources(String baseResourcePath, Object dataModel, Path outputDocx)
      throws IOException, TemplateException {
    ensureParentDir(outputDocx);
    try (OutputStream out = Files.newOutputStream(outputDocx)) {
      writeFromResources(baseResourcePath, dataModel, out);
    }
  }

  /**
   * 自动扫描 Classpath resources 下的模板目录并渲染打包（支持 {@code file:} 与普通 {@code jar:}）。
   * 若运行在 Spring Boot 3.2+ {@code nested:} fat jar 中，请改用带 {@code relativeEntries} 的重载。
   */
  public static void writeFromResources(String baseResourcePath, Object dataModel, OutputStream outputStream)
      throws IOException, TemplateException {
    ClassLoader classLoader = ${java.nameType(obj.name)}DocxWriter.class.getClassLoader();
    List<String> entries = scanResourceEntries(classLoader, baseResourcePath);
    writeFromResources(
        classLoader,
        baseResourcePath,
        entries,
        dataModel,
        Collections.<String, byte[]>emptyMap(),
        outputStream);
  }

  public static void writeFromResources(
      String baseResourcePath,
      List<String> relativeEntries,
      Object dataModel,
      Path outputDocx) throws IOException, TemplateException {
    ensureParentDir(outputDocx);
    try (OutputStream out = Files.newOutputStream(outputDocx)) {
      writeFromResources(baseResourcePath, relativeEntries, dataModel, out);
    }
  }

  public static void writeFromResources(
      String baseResourcePath,
      List<String> relativeEntries,
      Object dataModel,
      OutputStream outputStream) throws IOException, TemplateException {
    writeFromResources(
        ${java.nameType(obj.name)}DocxWriter.class.getClassLoader(),
        baseResourcePath,
        relativeEntries,
        dataModel,
        Collections.<String, byte[]>emptyMap(),
        outputStream);
  }

  /**
   * 从指定 ClassLoader 与条目清单加载 OpenXML 资源/模板并渲染打包。
   *
   * @param classLoader      类加载器
   * @param baseResourcePath resources 下的根目录，如 {@code docx/report}
   * @param relativeEntries  相对路径清单（{@code .ftl} 渲染后去掉后缀，其余原样拷贝）
   * @param dataModel        FreeMarker 数据模型
   * @param extraEntries     额外写入或覆盖的静态条目
   * @param outputStream     输出流
   */
  public static void writeFromResources(
      ClassLoader classLoader,
      String baseResourcePath,
      List<String> relativeEntries,
      Object dataModel,
      Map<String, byte[]> extraEntries,
      OutputStream outputStream) throws IOException, TemplateException {
    String base = trimSlashes(baseResourcePath);
    String loaderPrefix = base.isEmpty() ? "" : "/" + base;

    Configuration cfg = createBaseConfiguration();
    cfg.setTemplateLoader(new ClassTemplateLoader(classLoader, loaderPrefix));

    Map<String, byte[]> packageEntries = new LinkedHashMap<String, byte[]>();
    for (String rawEntry : relativeEntries) {
      String entryName = trimLeadingSlashes(rawEntry.replace('\\', '/'));
      if (isIgnoredName(entryName)) {
        continue;
      }
      if (entryName.endsWith(FTL_SUFFIX)) {
        String targetEntry = stripFtlSuffix(entryName);
        packageEntries.put(targetEntry, renderTemplate(cfg, entryName, dataModel));
      } else {
        String resourcePath = base.isEmpty() ? entryName : base + "/" + entryName;
        try (InputStream is = classLoader.getResourceAsStream(resourcePath)) {
          if (is == null) {
            throw new IOException("未找到 Classpath 资源: " + resourcePath);
          }
          packageEntries.put(entryName, readAllBytes(is));
        }
      }
    }
    mergeEntries(packageEntries, extraEntries);
    writeZip(outputStream, packageEntries);
  }

  // ---------------------------------------------------------------------------
  // 3. 内存数据（模板文本 + 静态字节均来自数据）
  // ---------------------------------------------------------------------------

  public static void writeFromData(
      Map<String, String> templates,
      Map<String, byte[]> staticEntries,
      Object dataModel,
      Path outputDocx) throws IOException, TemplateException {
    ensureParentDir(outputDocx);
    try (OutputStream out = Files.newOutputStream(outputDocx)) {
      writeFromData(templates, staticEntries, dataModel, out);
    }
  }

  /**
   * 完全基于内存数据渲染 FreeMarker 模板并打包为 DOCX。
   *
   * @param templates     FreeMarker 模板映射（key 为包内路径，如 {@code word/document.xml.ftl} 或 {@code word/document.xml}；value 为模板内容）
   * @param staticEntries 静态条目映射（key 为包内路径，如 {@code [Content_Types].xml}、{@code word/media/logo.png}；value 为原始字节）
   * @param dataModel     FreeMarker 数据模型
   * @param outputStream  输出流
   */
  public static void writeFromData(
      Map<String, String> templates,
      Map<String, byte[]> staticEntries,
      Object dataModel,
      OutputStream outputStream) throws IOException, TemplateException {
    StringTemplateLoader loader = new StringTemplateLoader();
    Map<String, String> normalizedTemplates = new LinkedHashMap<String, String>();
    if (templates != null) {
      for (Map.Entry<String, String> entry : templates.entrySet()) {
        String key = trimLeadingSlashes(entry.getKey().replace('\\', '/'));
        normalizedTemplates.put(key, entry.getValue());
        loader.putTemplate(key, entry.getValue());
      }
    }

    Configuration cfg = createBaseConfiguration();
    cfg.setTemplateLoader(loader);

    Map<String, byte[]> packageEntries = new LinkedHashMap<String, byte[]>();
    for (String entryName : normalizedTemplates.keySet()) {
      String targetEntry = stripFtlSuffix(entryName);
      packageEntries.put(targetEntry, renderTemplate(cfg, entryName, dataModel));
    }
    mergeEntries(packageEntries, staticEntries);
    writeZip(outputStream, packageEntries);
  }

  // ---------------------------------------------------------------------------
  // 内部辅助方法
  // ---------------------------------------------------------------------------

  private static Configuration createBaseConfiguration() {
    Configuration cfg = new Configuration(Configuration.DEFAULT_INCOMPATIBLE_IMPROVEMENTS);
    cfg.setDefaultEncoding(StandardCharsets.UTF_8.name());
    cfg.setOutputFormat(XMLOutputFormat.INSTANCE);
    cfg.setRecognizeStandardFileExtensions(false);
    cfg.setTemplateExceptionHandler(TemplateExceptionHandler.RETHROW_HANDLER);
    cfg.setLogTemplateExceptions(false);
    return cfg;
  }

  private static byte[] renderTemplate(Configuration cfg, String templateName, Object dataModel)
      throws IOException, TemplateException {
    Template template = cfg.getTemplate(templateName, StandardCharsets.UTF_8.name());
    ByteArrayOutputStream baos = new ByteArrayOutputStream();
    try (Writer writer = new OutputStreamWriter(baos, StandardCharsets.UTF_8)) {
      template.process(dataModel, writer);
      writer.flush();
    }
    return baos.toByteArray();
  }

  private static List<String> scanResourceEntries(ClassLoader classLoader, String baseResourcePath)
      throws IOException {
    String base = trimSlashes(baseResourcePath);
    URL url = classLoader.getResource(base);
    if (url == null) {
      throw new IOException("未找到 Classpath 模板目录: " + baseResourcePath);
    }

    String protocol = url.getProtocol();
    if ("file".equals(protocol)) {
      try {
        Path root = Paths.get(url.toURI());
        try (Stream<Path> stream = Files.walk(root)) {
          return stream
              .filter(Files::isRegularFile)
              .filter(path -> !isIgnoredFile(path))
              .map(path -> normalizeEntryName(root, path))
              .sorted()
              .collect(Collectors.toList());
        }
      } catch (URISyntaxException ex) {
        throw new IOException("无法解析模板目录路径: " + url, ex);
      }
    }

    if ("jar".equals(protocol)) {
      JarURLConnection connection = (JarURLConnection) url.openConnection();
      connection.setUseCaches(false);
      String prefix = base.isEmpty() ? "" : base + "/";
      List<String> result = new ArrayList<String>();
      try (JarFile jarFile = connection.getJarFile()) {
        Enumeration<JarEntry> entries = jarFile.entries();
        while (entries.hasMoreElements()) {
          JarEntry entry = entries.nextElement();
          if (entry.isDirectory()) {
            continue;
          }
          String name = entry.getName();
          if (name.startsWith(prefix)) {
            String rel = name.substring(prefix.length());
            if (!rel.isEmpty() && !isIgnoredName(rel)) {
              result.add(rel);
            }
          }
        }
      }
      Collections.sort(result);
      return result;
    }

    throw new UnsupportedOperationException(
        "当前协议不支持自动扫描资源目录: " + protocol + "，请使用带 relativeEntries 参数的 writeFromResources 重载。");
  }

  private static void mergeEntries(Map<String, byte[]> target, Map<String, byte[]> additions) {
    if (additions == null || additions.isEmpty()) {
      return;
    }
    for (Map.Entry<String, byte[]> entry : additions.entrySet()) {
      String name = trimLeadingSlashes(entry.getKey().replace('\\', '/'));
      target.put(name, entry.getValue());
    }
  }

  private static void writeZip(OutputStream outputStream, Map<String, byte[]> entries)
      throws IOException {
    try (ZipOutputStream zos = new ZipOutputStream(outputStream, StandardCharsets.UTF_8)) {
      for (Map.Entry<String, byte[]> entry : entries.entrySet()) {
        ZipEntry zipEntry = new ZipEntry(entry.getKey());
        zos.putNextEntry(zipEntry);
        zos.write(entry.getValue());
        zos.closeEntry();
      }
      zos.finish();
    }
  }

  private static void ensureParentDir(Path outputDocx) throws IOException {
    Path parent = outputDocx.toAbsolutePath().getParent();
    if (parent != null && !Files.exists(parent)) {
      Files.createDirectories(parent);
    }
  }

  private static String stripFtlSuffix(String entryName) {
    return entryName.endsWith(FTL_SUFFIX)
        ? entryName.substring(0, entryName.length() - FTL_SUFFIX.length())
        : entryName;
  }

  private static boolean isIgnoredFile(Path path) {
    Path fileName = path.getFileName();
    return fileName == null || isIgnoredName(fileName.toString());
  }

  private static boolean isIgnoredName(String path) {
    int idx = Math.max(path.lastIndexOf('/'), path.lastIndexOf('\\'));
    String name = idx >= 0 ? path.substring(idx + 1) : path;
    return ".DS_Store".equals(name) || "Thumbs.db".equals(name);
  }

  private static String normalizeEntryName(Path baseDir, Path file) {
    return trimLeadingSlashes(baseDir.relativize(file).toString().replace('\\', '/'));
  }

  private static String trimLeadingSlashes(String path) {
    String result = path;
    while (result.startsWith("/")) {
      result = result.substring(1);
    }
    return result;
  }

  private static String trimSlashes(String path) {
    String result = trimLeadingSlashes(path.replace('\\', '/'));
    while (result.endsWith("/")) {
      result = result.substring(0, result.length() - 1);
    }
    return result;
  }

  private static byte[] readAllBytes(InputStream is) throws IOException {
    ByteArrayOutputStream baos = new ByteArrayOutputStream();
    byte[] buffer = new byte[4096];
    int n;
    while ((n = is.read(buffer)) != -1) {
      baos.write(buffer, 0, n);
    }
    return baos.toByteArray();
  }
}