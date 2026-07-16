# px-swagger-spring-boot-starter 开发者指南

> **模块职责**：集成 Knife4j（基于 SpringDoc OpenAPI 3），自动扫描 Controller 生成在线 API 文档，并在文档页面提供 Token 认证输入框，方便开发调试。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-swagger-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、配置项（`px.swagger.*`）

在 Nacos 或 `bootstrap.yml` 中配置：

```yaml
px:
  swagger:
    enabled: true                                          # 是否开启 Swagger（生产建议 false）
    title: "xxx 服务接口文档"                              # 文档标题
    description: "xxx 服务的 REST API 文档"               # 文档描述
    version: "1.0.0"                                      # 版本号
    base-package: "com.zdpx.xxx.controller"               # 扫描的 Controller 包路径（必填）
    enabled-auth: true                                     # 是否显示 Token 认证输入框（默认 true）
    exclude-path:                                          # 排除的接口路径
      - /error
      - /actuator/**
    contact:
      name: "中电普信（北京）科技发展有限公司"
      url: ""
      email: ""
```

> `base-package` 为必填项，否则 Swagger 扫描不到接口。

---

## 三、Controller 注解规范

### 接口对象字段注解

```java
import io.swagger.v3.oas.annotations.media.Schema;

@Data
public class XxxForm {

    @Schema(description = "名称", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotBlank(message = "名称不能为空", groups = {AddGroup.class, UpdateGroup.class})
    private String name;

    @Schema(description = "状态（0正常 1禁用）")
    private Integer status;

    @Schema(description = "备注", nullable = true)
    private String remark;
}

@Data
public class XxxVo {
    @Schema(description = "ID")
    private String id;

    @Schema(description = "名称")
    private String name;
}
```

---

## 四、ControllerApi 接口规范

框架推荐将 Swagger 注解全部写在 `ControllerApi` 接口（API 定义层）上，Controller 实现类保持干净：

```java
// api/XxxControllerApi.java — 仅写 Swagger 注解
@Tag(name = "xxx管理")
public interface XxxControllerApi {

    @Operation(summary = "分页查询xxx")
    Result<PageResult<XxxVo>> search(Long size, Long page, XxxQuery query);

    @Operation(summary = "新增xxx")
    Result<XxxVo> add(XxxForm form);
}

// controller/XxxController.java — 仅写路由和业务逻辑
@RestController
@RequestMapping("/xxx")
public class XxxController implements XxxControllerApi {

    @GetMapping("/{size}/{page}")
    @Override
    public Result<PageResult<XxxVo>> search(
            @PathVariable Long size,
            @PathVariable Long page,
            XxxQuery query) { ... }
}
```

---

## 五、访问地址

启动服务后访问 Knife4j 文档页面：

```text
http://localhost:{port}/doc.html
```

在文档页面右上角认证输入框中填写框架返回的 Token。当前源码默认使用 `Authentication` Header，并只识别框架的 `pxadmin-` 前缀；**不要填写 `Bearer {token}`，也不要擅自改成 `Authorization` Header**。

---

## 六、注意事项

- **生产环境关闭 Swagger**：`px.swagger.enabled: false`，避免接口信息暴露
- **`base-package` 精确到 controller 包**：避免扫描范围过大导致不必要的接口出现在文档中
- **`@Tag.name` 保持与操作日志模块一致**：`@OperateLog` 的 `module` 字段默认读取 `@Tag(name)`，命名要统一
- **`@Operation(summary)` 保持简洁**：作为操作日志的 `name` 字段，建议 4~10 个字，如"新增用户""分页查询"
- **接口模型显式声明字段**：Form/Vo 只包含契约需要的字段，持久化 Entity 不进入 Swagger 接口签名
