# 接口层规范

> **所属**：px-framework 开发规范分卷（对应原 `SKILL.md` 第三章）
> **加载时机**：编写 Controller / ControllerApi、RESTful 路径设计、安全注解、参数校验、内部 Feign 接口
> **相关分卷**：[项目结构](./project-structure.md) · [命名与代码](./naming-and-code.md) · [数据层](./data-layer.md) · [配置基础设施](./infrastructure.md) · [团队协作](./team-collaboration.md)
> **组件详情**：[`../modules/px-security-spring-boot-starter.md`](../modules/px-security-spring-boot-starter.md) · [`../modules/px-swagger-spring-boot-starter.md`](../modules/px-swagger-spring-boot-starter.md) · [`../modules/px-log-spring-boot-starter.md`](../modules/px-log-spring-boot-starter.md)

---

## 3.1 强制规则

1. **Controller / ControllerApi 分离**：Swagger 注解（`@Tag`/`@Operation`）全部写在 `ControllerApi` 接口，Controller 只写路由、校验、鉴权与 Service 委托
2. **接口对象分层**：写操作接收 `XxxForm`，查询接收 `XxxQuery`，返回 `XxxVo`；HTTP 与 Feign 契约不直接暴露 Entity
3. **操作接口必须加 `@RequiresPermissions`**（增删改/导入导出/敏感查询）
4. **`@OperateLog` 只加在 Controller 方法上**，普通查询接口不加（除需审计的敏感查询）
5. **`@Tag(name)` 与 `@OperateLog(module)` 语义一致**，不写 `module` 时自动读取 `@Tag(name)`
6. **无数据返回统一** `Result<Boolean>` + `return Result.success(true);`
7. OpenAPI 3 描述业务语义；对外接口说明关键状态变化、权限、幂等性和失败语义，上传/下载/批量操作说明输入限制
8. Feign 请求使用 Form/DTO，响应使用 VO/DTO；API 模块不包含数据库、缓存或事务实现
9. Fallback 只表达降级，保留服务名、接口名、业务主键和异常摘要；不得返回“成功但数据不完整”的结果
10. Controller 不直接拼装复杂查询或处理业务状态转换，统一下沉 Service

## 3.2 RESTful 路径规范

- URL 只用**名词**，禁止出现动词（`/xxx-info` 而非 `/getXxx`）
- 路径中**禁止大写字母**，多词用**中划线**连接（`/base-info` 而非 `/baseInfo`）
- `@PathVariable`、`@RequestParam` **必须显式写 `value`**，如 `@PathVariable("id") String id`
- GET 用 query 参数（`?name=xx`）；POST/PUT 用 body JSON；DELETE/PUT 单参用 path

## 3.3 ControllerApi 接口模板

```java
@Tag(name = "xxx管理")
public interface XxxControllerApi {
    @Operation(summary = "分页查询xxx")
    Result<PageResult<XxxVo>> search(Long size, Long page, XxxQuery query);

    @Operation(summary = "xxx详情")
    Result<XxxVo> detail(@Parameter(description = "ID") String id);

    @Operation(summary = "新增xxx")
    Result<XxxVo> add(XxxForm form);

    @Operation(summary = "修改xxx")
    Result<Boolean> updateById(String id, XxxForm form);

    @Operation(summary = "删除xxx")
    Result<Boolean> deleteById(String id);
}
```

## 3.4 Controller 实现模板

```java
@RestController
@RequestMapping("/xxx")
public class XxxController implements XxxControllerApi {

    @Resource
    private XxxService xxxService;

    @RequiresPermissions("xxx:view")
    @GetMapping("/{size}/{page}")
    @Override
    public Result<PageResult<XxxVo>> search(@PathVariable("size") Long size,
                                            @PathVariable("page") Long page,
                                            XxxQuery query) {
        return Result.success(xxxService.search(size, page, query));
    }

    @RequiresPermissions("xxx:view")
    @GetMapping("/{id}")
    @Override
    public Result<XxxVo> detail(@PathVariable("id") String id) {
        return Result.success(xxxService.detail(id));
    }

    @RequiresPermissions("xxx:add")
    @OperateLog(type = OperateTypeEnum.CREATE)
    @PostMapping
    @Override
    public Result<XxxVo> add(@RequestBody @Validated(AddGroup.class) XxxForm form) {
        return Result.success(xxxService.add(form));
    }

    @RequiresPermissions("xxx:edit")
    @OperateLog(type = OperateTypeEnum.UPDATE)
    @PutMapping("/{id}")
    @Override
    public Result<Boolean> updateById(@PathVariable("id") String id,
                                      @RequestBody @Validated(UpdateGroup.class) XxxForm form) {
        xxxService.updateXxx(id, form);
        return Result.success(true);
    }

    @RequiresPermissions("xxx:delete")
    @OperateLog(type = OperateTypeEnum.DELETE)
    @DeleteMapping("/{id}")
    @Override
    public Result<Boolean> deleteById(@PathVariable("id") String id) {
        xxxService.deleteById(id);
        return Result.success(true);
    }

    @OperateLog(type = OperateTypeEnum.EXPORT, logResultData = false)
    @PostMapping("/export")
    public void export(@RequestBody XxxQuery query, HttpServletResponse response) throws Exception {
        // 具体实现参见 ../modules/px-report-spring-boot-starter.md
    }
}
```

## 3.5 安全注解速查

| 注解 | 场景 | 示例 |
| --- | --- | --- |
| `@RequiresPermissions` | 权限码控制（推荐） | `@RequiresPermissions("xxx:add")` |
| `@RequiresRoles` | 角色控制 | `@RequiresRoles("admin")` |
| `@NotNeedLogin` | 全局需登录时开放此接口 | `@NotNeedLogin` |
| `@RequiresLogin` | 全局不需登录时保护此接口 | `@RequiresLogin` |
| `@InnerAuth` | 仅允许内部 Feign 调用 | `@InnerAuth` |

- 权限码格式：`{模块}:{资源}:{操作}` → `system:user:add`
- 多值 OR 逻辑：`@RequiresPermissions(value = {"a","b"}, logical = Logical.OR)`

## 3.6 内部接口（@InnerAuth）使用

```java
// 提供方
@InnerAuth
@GetMapping("/info/{id}")
public Result<XxxVo> getById(@PathVariable("id") String id,
        @RequestHeader(SecurityConstant.FROM_SOURCE) String source) { ... }

// 调用方 Feign 接口声明
@GetMapping("/xxx/info/{id}")
Result<XxxVo> getById(@PathVariable("id") String id,
        @RequestHeader(SecurityConstant.FROM_SOURCE) String source);

// 调用时传 INNER 常量
remoteXxxService.getById(id, SecurityConstant.INNER);
```

## 3.7 获取登录用户

```java
// Controller 参数注入（推荐）
public Result<Boolean> op(@PathVariable("id") String id, LoginUser loginUser) { ... }

// Service / 非 Controller 层（基于 ThreadLocal）
String userId = SecurityContextHolder.getUserId();
LoginUser user = SecurityContextHolder.getUser();
```

## 3.8 参数校验规范

**校验分组定义**（置于 `vo/group/` 目录）：

```java
public interface AddGroup extends jakarta.validation.groups.Default {}
public interface UpdateGroup extends jakarta.validation.groups.Default {}
```

**Form 字段加校验**：

```java
@Data
public class XxxForm {
    @NotBlank(message = "名称不能为空", groups = {AddGroup.class, UpdateGroup.class})
    private String name;
}
```

- `groups = {AddGroup.class}` → 仅新增时校验
- `groups = {UpdateGroup.class}` → 仅修改时校验
- 不写 `groups` → 两种场景均生效

**Controller 启用校验**：

```java
@PostMapping
public Result<XxxVo> add(@RequestBody @Validated(AddGroup.class) XxxForm form) { ... }

@PutMapping("/{id}")
public Result<Boolean> updateById(@PathVariable("id") String id,
                                  @RequestBody @Validated(UpdateGroup.class) XxxForm form) { ... }
```

**常用校验注解速查**（`jakarta.validation.constraints.*` + 框架自定义）：

| 注解 | 说明 |
| --- | --- |
| `@NotNull` | 不允许 null（对象、Integer 等） |
| `@NotBlank` | 字符串非 null 且长度 > 0（常用于 String） |
| `@NotEmpty` | 不允许 null 且不允许空（字符串/集合） |
| `@Size(min,max)` | 字符串/集合元素数在指定范围内 |
| `@Length(min,max)` | 字符串长度范围（Hibernate Validator） |
| `@Min(value)` / `@Max(value)` | 数值 ≥ / ≤ value |
| `@Range(min,max)` | 数值在 [min, max] 范围内 |
| `@DecimalMin` / `@DecimalMax` | 小数范围 |
| `@Pattern(regex)` | 正则匹配 |
| `@Email` | 邮箱格式 |
| `@Past` / `@Future` | 过去/未来日期 |
| `@AssertTrue` / `@AssertFalse` | Boolean 断言 |
| **`@Phone`**（框架） | 中国大陆手机号校验（11 位数字） |
| **`@ListValue(value={0,1,2})`**（框架） | Integer 值必须在指定数组内 |

框架自定义注解位于 `com.zdpx.pxframework.core.validator.annotation.*`，使用方式与 Jakarta 注解一致：

```java
import com.zdpx.pxframework.core.validator.annotation.Phone;
import com.zdpx.pxframework.core.validator.annotation.ListValue;

@Phone(message = "请输入正确的手机号")
private String mobile;

@ListValue(value = {0, 1}, message = "性别只能是 0(男) 或 1(女)")
private Integer gender;
```

**直接校验 List 入参**（`@RequestBody List<Long> ids` 原生无法 `@Valid`，使用 `ValidateList` 包装）：

```java
import com.zdpx.pxframework.core.validator.ValidateList;

// Controller
@PostMapping("/batch-delete")
public Result<Boolean> batchDelete(@RequestBody @Valid ValidateList<String> ids) {
    xxxService.batchDelete(ids);   // ValidateList<E> implements List<E>，直接当 List 用
    return Result.success(true);
}
```

`ValidateList` 内置 `@NotEmpty(message="请求的数据不能为空")`，空集合会自动触发校验失败。

## 3.9 Feign 契约与 Fallback

- `px-api-*` 只放 `@FeignClient`、Form/DTO/VO、共享枚举和 Fallback；业务编排、数据库访问、缓存和事务留在服务实现模块。
- `contextId` 全局唯一，路径表达稳定业务能力，不绑定 Mapper 方法或表名。
- 调用当前框架安全链路时遵守 `Authentication` Header 与 `SecurityConstant.FROM_SOURCE` 约定，详细规则加载 OpenFeign 与 Security 组件文档。
- Fallback 记录可定位上下文并返回明确失败/降级语义；不能吞掉关键异常，也不能构造“成功但缺字段”的业务对象。
- 上传、下载和大对象调用明确 `consumes`、大小限制、超时与失败处理，不在 Fallback 中返回空文件冒充成功。

## 3.10 接口层检查清单

- [ ] 操作接口是否加了 `@RequiresPermissions`
- [ ] 操作接口（增删改/导出/导入）是否加了 `@OperateLog`
- [ ] 无数据返回是否用 `Result<Boolean>` + `Result.success(true)`
- [ ] Swagger 注解是否全部在 `ControllerApi` 接口上，Controller 上无 `@Tag`/`@Operation`
- [ ] `@PathVariable`/`@RequestParam` 是否显式写了 `value`
- [ ] Service 中是否存在 `return Result.error(...)` 或 `return false` 的错误写法（应改为 throw）
- [ ] 导出接口是否设置 `logResultData = false`
