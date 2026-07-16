# px-common-core 开发者指南

> **模块职责**：框架的基础核心包，提供所有业务模块共用的实体基类、统一响应结构、异常体系、错误码、登录用户上下文及常用常量。所有业务模块均需引入。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-common-core</artifactId>
</dependency>
```

> 本模块通常由其他 starter 传递引入，无需单独显式声明。若模块中无任何其他 starter 依赖，才需单独引入。

---

## 二、统一响应结构

### Result\<T\>

所有 REST 接口的返回值类型，包路径：`com.zdpx.pxframework.core.vo.Result`

```java
// 有数据返回
return Result.success(data);

// 无数据操作成功（Controller 层统一使用）
return Result.success(true);

// 错误响应（通常无需手动调用，由 GlobalExceptionHandler 自动处理）
return Result.error(CodeMsg.XXX);
```

**Response JSON 结构：**

```json
{
  "code": "0",
  "msg": "操作成功",
  "data": { }
}
```

| 字段 | 说明 |
|------|------|
| `code` | `"0"` 表示成功，其他值表示异常码 |
| `msg` | 操作提示信息 |
| `data` | 响应数据，操作类接口为 `true` |

### PageResult\<T\>

分页查询专用返回体，包路径：`com.zdpx.pxframework.core.vo.PageResult`

```java
PageResult<XxxVo> pageResult = new PageResult<>(
    pageParam.getTotal(),   // 总记录数
    pageParam.getSize(),    // 每页大小
    pageParam.getCurrent(), // 当前页
    records                 // 数据列表
);
return Result.success(pageResult);
```

---

## 三、错误码体系

### CodeMsg

内置错误码类，包路径：`com.zdpx.pxframework.core.vo.CodeMsg`

**常用内置错误码：**

| 常量 | 错误码 | 说明 |
|------|--------|------|
| `CodeMsg.UPDATE_NOT_EXIST` | A00003 | 操作的数据不存在 |
| `CodeMsg.USER_NOT_LOGIN_ERROR` | A00102 | 用户未登录 |
| `CodeMsg.USER_NOT_EXIST` | A00103 | 用户不存在 |
| `CodeMsg.USER_LOCKED` | A00104 | 账户已冻结 |
| `CodeMsg.USER_NAME_EXIST` | A00106 | 用户名已存在 |
| `CodeMsg.OLD_PASSWORD_INCORRENT` | A00107 | 原密码不正确 |
| `CodeMsg.FILE_INFO_NOT_EXIST` | B00201 | 文件不存在 |
| `CodeMsg.FILE_FORMAT_ERROR` | B00202 | 文件格式错误 |
| `CodeMsg.LOCK_ACQUIRE_TIMEOUT` | B00301 | 分布式锁获取超时 |

**带参数的错误码——自动识别三种占位符格式：**

`fillArgs(...)` 会自动检测 `msg` 中的占位符类型，支持以下 3 种：

| 格式 | 示例 msg | fillArgs 示例 |
| --- | --- | --- |
| **MessageFormat** | `订单{0}已于{1}过期` | `fillArgs("ORD1", "2026-01-01")` |
| **String.format** | `用户[%s]密码错误` | `fillArgs("tom")` |
| **Hutool** | `字段{}格式错误` | `fillArgs("age")` |

```java
// %s 占位符（String.format）
throw new GlobalException(CodeMsg.BIND_ERROR.fillArgs("姓名不能为空"));

// {} 占位符（Hutool 风格）
public static final CodeMsg MY_ERROR = new CodeMsg("A0101", "数据[{}]不存在");
throw new GlobalException(MyCodeMsg.MY_ERROR.fillArgs("xxx"));

// {0}/{1} 占位符（MessageFormat，支持多参数与数字/日期格式化）
public static final CodeMsg ORDER_EXPIRED = new CodeMsg("A0102", "订单{0}已于{1}过期");
throw new GlobalException(ORDER_EXPIRED.fillArgs("ORD001", "2026-01-01"));
```

> 检测优先级：MessageFormat → String.format → Hutool。**禁止在同一 msg 中混用多种格式**，避免误匹配。

### 定义模块错误码

每个业务模块在 `vo/codemsg/` 包下创建独立错误码类：

```java
import com.zdpx.pxframework.core.vo.CodeMsg;

public class XxxCodeMsg extends CodeMsg {
    // 错误码规则：A + 模块号 + 序号（业务异常前缀 A）
    // 系统/基础异常前缀 B，第三方调用前缀 C
    public static final CodeMsg XXX_NOT_EXIST   = new CodeMsg("A0101", "xxx不存在");
    public static final CodeMsg XXX_NAME_EXIST  = new CodeMsg("A0102", "xxx名称[%s]已存在");
    public static final CodeMsg XXX_IN_USE      = new CodeMsg("A0103", "xxx正在使用中，无法删除");
}
```

---

## 四、统一异常规范

### GlobalException

包路径：`com.zdpx.pxframework.core.exception.GlobalException`

```java
// 抛出异常（Service 层直接 throw，无需 try-catch）
throw new GlobalException(CodeMsg.UPDATE_NOT_EXIST);
throw new GlobalException(XxxCodeMsg.XXX_NOT_EXIST);
throw new GlobalException(XxxCodeMsg.XXX_NAME_EXIST.fillArgs("测试名称"));
```

### GlobalExceptionHandler（框架自动装配）

框架已内置全局异常处理器，自动捕获以下异常并返回标准 `Result` 响应：

| 异常类型 | 处理结果 |
|----------|---------|
| `GlobalException` | 返回对应 `CodeMsg` 的 code/msg |
| `BindException` | 返回 JSR-303 校验失败的第一条消息 |
| `MethodArgumentNotValidException` | 返回 JSR-303 校验失败的第一条消息 |
| `NotLoginException` | 返回用户未登录错误 |
| `NotPermissionException` | 返回无权限错误 |
| `NotRoleException` | 返回无角色错误 |
| `InnerAuthException` | 返回内部接口无权限错误 |
| `Exception`（兜底） | 返回系统异常信息 |

> **业务代码中不要捕获 `GlobalException`**，直接 throw 即可，框架统一处理。

---

## 五、实体基类

### BaseEntity

包路径：`com.zdpx.pxframework.core.entity.BaseEntity`，所有数据库实体必须继承：

```java
@Data
@EqualsAndHashCode(callSuper = false)
@Accessors(chain = true)
public class XxxEntity extends BaseEntity {
    // 业务字段
}
```

**自动内置字段（无需在建表之外关注）：**

| Java 字段 | 数据库字段 | 填充时机 | 说明 |
|-----------|-----------|---------|------|
| `id` | `id` | - | 主键，`@TableId` |
| `creator` | `creator` | INSERT | 创建人用户ID |
| `createTime` | `create_time` | INSERT | 创建时间 |
| `editor` | `editor` | INSERT/UPDATE | 最后修改人 |
| `updateTime` | `update_time` | INSERT/UPDATE | 最后修改时间 |
| `deleteStatus` | `delete_status` | INSERT | 逻辑删除（0正常/1已删除），类型 `Integer` |

> - **`deleteStatus` 字段类型为 `Integer`**（0/1）；`px.database.global-config.logic-delete-value: "1"` 写成字符串是 YAML 解析的宽容写法，与 Java 侧 `Integer` 自动适配
> - `@TableLogic` 声明逻辑删除字段，MyBatis Plus 自动在查询时追加 `WHERE delete_status = 0`；业务层调用 `removeById` / `remove` 触发的是**逻辑删除**
> - **物理删除或查询已删除数据**属于受限运维能力，必须声明语义明确的自定义 Mapper SQL，并在调用层增加权限与审计；常规 `BaseMapper.delete*` / `IService.remove*` 仍遵循逻辑删除规则

### 校验分组

```java
import com.zdpx.pxframework.core.validator.group.AddGroup;
import com.zdpx.pxframework.core.validator.group.UpdateGroup;

// 实体字段上声明分组
@NotBlank(message = "名称不能为空", groups = {AddGroup.class, UpdateGroup.class})
private String name;

@NotBlank(message = "ID不能为空", groups = {UpdateGroup.class})
// 仅修改时校验（新增由框架自动生成 ID）
private String id;

// Controller 方法上指定分组
@PostMapping
public Result<XxxVo> add(@RequestBody @Validated(AddGroup.class) XxxForm form) { ... }

@PutMapping("/{id}")
public Result<Boolean> update(@RequestBody @Validated(UpdateGroup.class) XxxForm form) { ... }
```

---

## 六、登录用户上下文

### LoginUser

包路径：`com.zdpx.pxframework.core.pojo.LoginUser`

**在 Controller 方法参数中直接声明，框架自动注入：**

```java
@DeleteMapping("/{id}")
public Result<Boolean> delete(@PathVariable String id, LoginUser loginUser) {
    xxxService.delete(id, loginUser);
    return Result.success(true);
}
```

**完整属性：**

| 属性 | 类型 | 说明 |
| --- | --- | --- |
| `getId()` | `String` | 当前用户 ID |
| `getUserName()` | `String` | 用户名（登录名） |
| `getNickName()` | `String` | 用户昵称（显示名） |
| `getRedisKey()` | `String` | 用户 Redis 缓存 Key（用于强制下线、Token 失效等场景） |
| `getToken()` | `String` | 原始 Access Token |
| `getRefreshToken()` | `String` | 刷新 Token（用于过期后交换新 Token） |
| `getDepartmentId()` | `String` | 所在部门 ID（数据权限按部门过滤时使用） |
| `getExpireTime()` | `Long` | Token 过期时间戳（毫秒） |
| `getLoginTime()` | `Long` | 登录时间戳（毫秒） |
| `getIp()` | `String` | 登录 IP 地址 |
| `getRoles()` | `Set<String>` | 角色标识集合（用于 `@RequiresRoles` 校验） |
| `getPermissions()` | `Set<String>` | 权限标识集合（用于 `@RequiresPermissions` 校验） |

### SecurityContextHolder

在非 Controller 层（如 Service、异步线程）中获取/操作当前用户，基于 `TransmittableThreadLocal` 实现：

```java
import com.zdpx.pxframework.core.context.SecurityContextHolder;

// 读取 - 获取当前用户对象（未登录返回 null）
LoginUser user = SecurityContextHolder.getUser();

// 读取 - 获取当前用户 ID（未登录抛出 USER_NOT_LOGIN_ERROR）
String userId = SecurityContextHolder.getUserId();

// 读取 - 获取当前用户 Token
String token = SecurityContextHolder.getToken();

// 读取 - 获取用户 Redis Key（用于强制下线等场景，未登录抛出 USER_NOT_LOGIN_ERROR）
String userKey = SecurityContextHolder.getUserKey();

// 写入 - 手动设置用户（多线程/手动创建线程时使用，下文具体举例）
SecurityContextHolder.setUser(loginUser);

// 清理 - 移除当前线程的用户绑定（**手动 setUser 后必须在 finally 中执行**）
SecurityContextHolder.remove();
```

### 异步 / 线程池场景

| 场景 | 是否需要手动处理 |
| --- | --- |
| `@Async` + 框架已包装 TTL 的执行器 | **无需手动**（上下文随任务传播） |
| 未经 TTL 包装的 Spring 线程池 | **需手动**设置并清理，或先统一包装执行器 |
| 手动 `new Thread()` / 默认 `CompletableFuture.runAsync()` | **需手动**：在子线程起始处 `setUser(外层获取的 user)`，执行结束在 `finally` 中 `remove()` |

手动传递示例：

```java
LoginUser currentUser = SecurityContextHolder.getUser();   // 主线程读取

CompletableFuture.runAsync(() -> {
    SecurityContextHolder.setUser(currentUser);    // 写入子线程上下文
    try {
        // 子线程业务代码，Feign 调用会自动传递 Token
        remoteXxxService.doSomething();
    } finally {
        SecurityContextHolder.remove();            // 必须清理，防止内存泄漏
    }
});
```

---

## 七、常用常量

### RedisKeyConstant

```java
import com.zdpx.pxframework.core.constant.RedisKeyConstant;

// 默认超时：30 分钟
long timeout = RedisKeyConstant.TIMEOUT;

// 缓存有效期：720 分钟（12小时）
long expiration = RedisKeyConstant.EXPIRATION;

// 用户 Token Key 前缀
String tokenKey = RedisKeyConstant.USER_TOKEN + userId;

// 部门子节点 ID 缓存 Key 前缀
String deptKey = RedisKeyConstant.DEPT_CHILDREN_IDS_KEY + deptId;
```

### ServiceNameConstant

```java
import com.zdpx.pxframework.core.constant.ServiceNameConstant;

// 微服务注册名
ServiceNameConstant.SYSTEM_SERVICE  // "px-system"
ServiceNameConstant.AUTH_SERVICE    // "px-auth"
ServiceNameConstant.FILE_SERVICE    // "px-file"

// Feign 直连 URL 配置占位符（配合 @FeignClient 使用）
ServiceNameConstant.SYSTEM_SERVICE_URL  // "${px.open-feign.system-url:}"
```

### SecurityConstant

```java
import com.zdpx.pxframework.core.constant.SecurityConstant;

// Header Key：当前框架认证 Token（常量名沿用 AUTHORIZATION，实际 Header 名不是 Authorization）
SecurityConstant.AUTHORIZATION   // "Authentication"

// Header Key：内部来源标识
SecurityConstant.FROM_SOURCE     // "from-source"

// 内部调用标记值（传入 FROM_SOURCE Header）
SecurityConstant.INNER           // "inner"

// 用户上下文 Header Key
SecurityConstant.USER_ID         // "user_id"
SecurityConstant.USER_KEY        // "user_key"
SecurityConstant.USER_NAME       // "user_name"
SecurityConstant.LOGIN_USER      // "login_user"

// 鉴权白名单路径（登录/注册/Swagger 等），框架已内置，业务无需重复配置
SecurityConstant.EXCLUDE_URLS    // String[]，含 /user/login / /doc.html / /v3/** 等
```

### TokenConstant

```java
import com.zdpx.pxframework.core.constant.TokenConstant;

TokenConstant.PREFIX                 // "pxadmin-" Token 前缀
TokenConstant.SECRET                 // 当前源码中的编译期 HMAC-SHA256 签名键
TokenConstant.EXPIRE_TIME            // 86400（秒 = 24 小时），Refresh Token 为此值 × 7
TokenConstant.ISSUER                 // "px-admin" 签发者
TokenConstant.SUBJECT                // "security"
TokenConstant.REFRESH_TOKEN_SUBJECT  // "refresh-token"
```

> **当前版本边界**：`JwtUtil` 直接读取 `TokenConstant.SECRET`，当前源码没有 `@ConfigurationProperties` 或环境变量覆盖链路。文档和业务配置不得声称声明 `secret` 即可换密钥；若部署要求各环境使用独立密钥，必须先改造框架源码。Skill 不复制或展示内置密钥值。

### Constant

```java
import com.zdpx.pxframework.core.constant.Constant;

Constant.UTF8                                 // "UTF-8"
Constant.GBK                                  // "GBK"
Constant.CODE_SUCCESS                         // "0"（Result 成功码）
Constant.SORT_METHOD_ASC                      // "ASC"
Constant.SORT_METHOD_DESC                     // "DESC"
Constant.DEFAULT_CREATE_TIME_FIELD_NAME       // "createTime"
Constant.DEFAULT_CREATE_TIME_TABLE_FIELD_NAME // "CREATE_TIME"（DM 大写）
```

---

## 八、工具类清单

所有工具类位于 `com.zdpx.pxframework.core.util.*`，业务编码**首选**使用，避免引入同类型的第三方等价库。

### 8.1 PxBeanUtil — Bean/List 拷贝

继承自 Hutool `BeanUtil`，额外提供 List 拷贝方法：

```java
import com.zdpx.pxframework.core.util.PxBeanUtil;

// 单对象拷贝
XxxVo vo = new XxxVo();
PxBeanUtil.copyProperties(entity, vo);

// 集合拷贝
List<XxxVo> voList = PxBeanUtil.copyListProperties(entityList, XxxVo::new);

// 集合拷贝 + 回调补充字段
List<XxxVo> voList = PxBeanUtil.copyListProperties(entityList, XxxVo::new,
    (entity, vo) -> vo.setExtra(computeExtra(entity)));
```

### 8.2 IpUtil — IP 工具

```java
import com.zdpx.pxframework.core.util.IpUtil;

// 获取客户端 IP（自动读取 x-forwarded-for / Proxy-Client-IP / X-Real-IP 等多种 Header）
String clientIp = IpUtil.getIpAddr(request);

// 判断是否内网 IP（支持 10/8、172.16/12、192.168/16）
boolean isInternal = IpUtil.internalIp(ip);

// 当前主机信息
String hostIp   = IpUtil.getHostIp();
String hostName = IpUtil.getHostName();
```

### 8.3 RequestUtil — 脱离控制层拿 Request/Response

```java
import com.zdpx.pxframework.core.util.RequestUtil;

// Service / 工具方法中获取当前请求
HttpServletRequest  request  = RequestUtil.getRequest();
HttpServletResponse response = RequestUtil.getResponse();

// 一次性拿所有 Header
Map<String, String> headers = RequestUtil.getHeaders(request);
```

### 8.4 MultipartUtil — File/Stream ↔ MultipartFile

```java
import com.zdpx.pxframework.core.util.MultipartUtil;

// File 转 MultipartFile
MultipartFile mf = MultipartUtil.file2MultipartFile(new File("/tmp/a.png"));

// InputStream 转 MultipartFile（需指定文件名）
MultipartFile mf = MultipartUtil.inputStream2MultipartFile("report.pdf", inputStream);
```

> 适用场景：后端生成文件后调用 `px-api-file` 的 Feign 上传接口（上传接口签名均接收 `MultipartFile`）。

### 8.5 SpringContextHolderUtil — 静态获取 Bean

```java
import com.zdpx.pxframework.core.util.SpringContextHolderUtil;

// 非 Spring 管理的类中拿 Bean（如 MQ 回调、自定义工具类）
XxxService service = SpringContextHolderUtil.getBean(XxxService.class);
XxxService service = SpringContextHolderUtil.getBean("xxxService");

// 发布 Spring 事件
SpringContextHolderUtil.publishEvent(new MyCustomEvent(data));
```

### 8.6 ExportFileUtil — JSON 文件导出

```java
import com.zdpx.pxframework.core.util.ExportFileUtil;

// 生成 ./temp/{uuid}/report.json（data 为 Serializable 对象）
File file = ExportFileUtil.createJsonFile("report", ".json", dataObject);

// 非格式化（紧凑模式）
File file = ExportFileUtil.createJsonFile("report", ".json", dataObject, false);

// 临时目录根路径（绝对路径 + 末尾斜杠）
String tempRoot = ExportFileUtil.BASE_PATH;
```

> 临时文件使用完后需显式删除（框架不做清理）。

### 8.7 PxFileUtil / ReflectUtil / JwtUtil（低频使用）

- `PxFileUtil` — 对象序列化到文件/流（`writeObjJson2File` / `convertObjJson2InputStream`）
- `ReflectUtil` — AOP 切点获取注解（`getMethodAnnotation` / `getClassAnnotation`）、多级属性 Getter/Setter 调用
- `JwtUtil` — Token 生成/解析（**业务代码几乎不用**，`px-auth` 内部使用；业务场景获取用户用 `SecurityContextHolder`）

### 8.8 ResultUtil — HTTP 响应输出（内部使用）

`ResultUtil.responseJson(response, result)` 直接写 JSON 到响应流。**业务层不建议直接调用**（依赖 `core.trust` 度量层），正常接口直接 `return Result.success(...)` 即可。

---

## 九、校验工具

### 9.1 框架自定义校验注解

位于 `com.zdpx.pxframework.core.validator.annotation.*`：

```java
import com.zdpx.pxframework.core.validator.annotation.Phone;
import com.zdpx.pxframework.core.validator.annotation.ListValue;

public class UserForm {
    @Phone(message = "请输入正确的手机号")
    private String mobile;

    @ListValue(value = {0, 1}, message = "性别只能是 0(男) 或 1(女)")
    private Integer gender;
}
```

- `@Phone` — 中国大陆 11 位手机号校验
- `@ListValue(value={...})` — Integer 值必须在指定数组内

两者均可配合 `groups = {AddGroup.class}` 使用分组校验。

### 9.2 ValidateList — 直接校验 List 入参

原生 Spring 无法对 `@RequestBody List<Long>` 直接 `@Valid`，框架提供 `ValidateList<E>` 包装：

```java
import com.zdpx.pxframework.core.validator.ValidateList;

// Controller
@PostMapping("/batch-delete")
public Result<Boolean> batchDelete(@RequestBody @Valid ValidateList<String> ids) {
    xxxService.batchDelete(ids);    // ValidateList<E> implements List<E>，直接当 List 用
    return Result.success(true);
}
```

- `ValidateList` 内置 `@NotEmpty(message="请求的数据不能为空")`，空数组自动触发校验失败
- 前端请求体仍然是普通 JSON 数组：`["id1","id2","id3"]`

---

## 十、枚举规范

### 10.1 基础接口

| 接口 | 包路径 | 说明 |
| --- | --- | --- |
| `BaseEnum<V>` | `core.enums.BaseEnum` | 枚举通用契约：`getValue()` + `getName()` |
| `BaseIntegerEnum` | `core.enums.BaseIntegerEnum` | `BaseEnum<Integer>` 的简写，业务最常用 |
| `CommonEnum<T>` | `core.enums.CommonEnum` | 提供 `array()` 方法的枚举接口（较老接口，新枚举推荐 `BaseEnum`） |

### 10.2 标准业务枚举写法

```java
import com.zdpx.pxframework.core.enums.BaseIntegerEnum;
import com.baomidou.mybatisplus.annotation.EnumValue;

public enum StatusEnum implements BaseIntegerEnum {

    NORMAL(0, "正常"),
    DISABLED(1, "禁用");

    @EnumValue              // MyBatis Plus 持久化此字段到数据库
    private final Integer value;
    private final String name;

    StatusEnum(Integer value, String name) {
        this.value = value;
        this.name = name;
    }

    @Override public Integer getValue() { return value; }
    @Override public String  getName()  { return name; }
}
```

### 10.3 EnumUtil — 根据 value 查找枚举

```java
import com.zdpx.pxframework.core.enums.EnumUtil;

// 未找到返回 null
StatusEnum status = EnumUtil.ofValue(StatusEnum.class, 1);

// 未找到抛 IllegalArgumentException
StatusEnum status = EnumUtil.ofValueOrThrow(StatusEnum.class, 1);
```

**禁止**在每个枚举内重复写 `ofCode` / `fromInt` 等查找方法，统一使用 `EnumUtil`。

---

## 十一、框架异常类

`core.exception.*` 下共 5 个异常，均被 `GlobalExceptionHandler` 统一处理：

| 异常 | 使用场景 | 抛出方 |
| --- | --- | --- |
| `GlobalException` | **所有业务异常的首选**（带 `CodeMsg`） | 业务代码 |
| `NotLoginException` | Token 缺失/失效 | 框架 `px-security` |
| `NotRoleException` | 用户无 `@RequiresRoles` 要求的角色 | 框架 `px-security` |
| `NotPermissionException` | 用户无 `@RequiresPermissions` 要求的权限 | 框架 `px-security` |
| `InnerAuthException` | 非 `@InnerAuth` 来源调用标记为内部的接口 | 框架 `px-security` |

```java
// 业务代码中只抛这一种
throw new GlobalException(XxxCodeMsg.XXX_NOT_EXIST);

// 以下 4 种由框架抛出，业务不要手动抛，也不要 catch
// throw new NotLoginException();       ← 不要写
// throw new NotPermissionException();  ← 不要写
```

---

## 十二、注意事项

- **不要手动处理 `GlobalException`**：框架 `GlobalExceptionHandler` 统一处理，Service 只需 `throw`
- **错误码 code 全局唯一**：不同模块的错误码不能重复，建议按模块分段分配
- **异步线程获取用户**：使用 `SecurityContextHolder`，由 `TransmittableThreadLocal` 自动传递，但需确保使用框架的线程池（`@Async` + `px-job-spring-boot-starter`）
- **`BaseEntity.id` 为 String 类型**：底层为雪花算法生成的字符串 ID，禁止使用自增 Long 类型替代
