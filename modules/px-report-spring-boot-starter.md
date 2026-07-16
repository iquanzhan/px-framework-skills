# px-report-spring-boot-starter 开发者指南

> **模块职责**：提供 Word 文档生成（基于 FreeMarker 模板）和 Word 转 PDF 能力，适用于需要导出结构化报告的业务场景。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-report-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、WordUtil — 基于模板生成 Word

使用 FreeMarker 模板（`.ftl` 文件）填充数据生成 Word 文档。

### 2.1 准备模板文件

将 Word 文档（`.doc` 格式）另存为 XML，重命名为 `.ftl`，放在 `src/main/resources/templates/` 下，使用 FreeMarker 语法标记动态内容：

```text
<!-- Word 模板中的动态占位符（FreeMarker 语法） -->
${title}
${reportDate}
${content}
<#list items as item>
  ${item.name}  ${item.value}
</#list>
```

### 2.2 生成 Word 文件

```java
import com.zdpx.pxframework.report.WordUtil;

// 准备数据
Map<String, Object> dataMap = new HashMap<>();
dataMap.put("title", "xxx报告");
dataMap.put("reportDate", "2025-04-22");
dataMap.put("content", "报告正文内容...");

List<Map<String, Object>> items = new ArrayList<>();
Map<String, Object> item = new HashMap<>();
item.put("name", "项目A");
item.put("value", "100");
items.add(item);
dataMap.put("items", items);

// 模板路径（绝对路径或临时目录路径）
String templatePath = "/tmp/templates/xxx-report.ftl";
// 输出 Word 路径
String wordPath = "/tmp/output/xxx-report-" + System.currentTimeMillis() + ".doc";

WordUtil.generateWord(templatePath, wordPath, dataMap);
```

---

## 三、WordPdfUtil — Word 转 PDF

底层基于 **Aspose.Words**（商业库，通过模块内 `license.xml` 激活），无需安装 LibreOffice 或其他外部程序。

### 3.1 Word 转 PDF

```java
import com.zdpx.pxframework.report.WordPdfUtil;

String wordPath = "/tmp/output/xxx-report.doc";
String pdfPath = "/tmp/output/xxx-report.pdf";

// 方法名为 doc2pdf
WordPdfUtil.doc2pdf(wordPath, pdfPath);
```

### 3.2 通用格式转换

```java
import com.aspose.words.SaveFormat;

// 支持 DOC/DOCX/OOXML/RTF/HTML/OpenDocument/PDF/EPUB/XPS/SWF 互转
WordPdfUtil.docConverter(wordPath, outputPath, SaveFormat.HTML);
WordPdfUtil.docConverter(wordPath, outputPath, SaveFormat.DOCX);
```

### 3.3 Linux 中文字体配置

> **重要**：Linux 服务器通常缺失中文字体，导致生成的 PDF 中文乱码。按以下任一方式配置中文字体即可：

```bash
# 方式一：服务部署目录同级放置 font/ 文件夹（默认路径）
ls /opt/xxx-service/
# xxx-service.jar
# font/simsun.ttc   ← 放入宋体等中文字体

# 方式二：通过系统属性 FONT_PATH 指定字体目录
export FONT_PATH=/usr/share/fonts/chinese
# 或在 JVM 参数中：-DFONT_PATH=/usr/share/fonts/chinese
```

框架自动检测操作系统，Linux 下会读取字体目录并注入到 Aspose.Words 的 `FontSettings` 中。

---

## 四、ImageUtil — 图片转 Base64

当前 `ImageUtil` 只提供读取图片文件并转换为 Base64 字符串的能力：

```java
import com.zdpx.pxframework.report.ImageUtil;

String imageBase64 = ImageUtil.getImageBase64Str(sourceImagePath);
```

当前版本**不提供**图片压缩、裁剪或格式转换 API；不要根据类名推断并调用 `ImageUtil.compress(...)`。需要图片处理时由业务模块显式选择并封装对应实现。

---

## 五、Controller 中的完整导出流程

```java
@OperateLog(type = OperateTypeEnum.EXPORT, logResultData = false)
@Operation(summary = "导出xxx报告")
@PostMapping("/export")
public void export(@RequestBody XxxQuery query, HttpServletResponse response) throws IOException {
    // 1. 查询数据
    List<XxxEntity> dataList = xxxService.list(query);

    // 2. 构建模板数据
    Map<String, Object> dataMap = buildReportData(dataList);

    // 3. 获取模板路径（从 classpath 提取到临时目录）
    String templatePath = extractTemplate("templates/xxx-report.ftl");

    // 4. 生成 Word 临时文件
    String wordPath = System.getProperty("java.io.tmpdir") + "/xxx-report-" +
                      System.currentTimeMillis() + ".doc";
    WordUtil.generateWord(templatePath, wordPath, dataMap);

    // 5. 返回文件下载流
    File wordFile = new File(wordPath);
    response.setContentType("application/msword");
    response.setHeader("Content-Disposition",
        "attachment;filename=" + URLEncoder.encode("xxx报告.doc", "UTF-8"));
    try (InputStream in = new FileInputStream(wordFile);
         OutputStream out = response.getOutputStream()) {
        IOUtils.copy(in, out);
    } finally {
        wordFile.delete();  // 清理临时文件
    }
}
```

---

## 六、注意事项

- **模板格式**：Word 模板需保存为 Word XML（`.doc` 另存 XML 格式）后改为 `.ftl` 后缀，不支持 `.docx`（OOXML 格式）
- **特殊字符转义**：FreeMarker 模板中若数据包含 `<`、`>`、`&` 等 XML 特殊字符，需使用 `?xml_string` 过滤器转义：`${content?xml_string}`
- **临时文件清理**：生成的临时 Word/PDF 文件需在下载完成后及时删除，避免磁盘占用
- **Aspose 证书强依赖**：模块启动时读取 `license.xml` 激活证书，若证书不存在或无效，`doc2pdf` 会静默返回（不报错但转换不生效），请检查日志 `[WordPdf]: License验证失败...`
- **Linux 中文字体**：未配置 `./font` 目录或 `FONT_PATH` 时，生成的 PDF 中文会显示为方块/乱码，参见 3.3 配置
- **Excel 导出使用 EasyExcel**：本模块仅支持 Word/PDF，Excel 导入导出请引入 `easyexcel` 依赖、自行实现
