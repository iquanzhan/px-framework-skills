# px-security-spring-boot-starter 开发者指南

> **模块职责**：基于网关下发的用户信息 Header，在微服务端实现登录校验、角色/权限鉴权及内部接口保护。所有需要身份认证的业务模块必须引入。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-security-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、配置项（`px.security.*`）

```yaml
px:
  security:
    must-login: false         # 默认值：false。true=默认所有接口都需登录（推荐生产）；false=默认不需登录，需保护的接口手动加 `@RequiresLogin`
    door-token: 123456789     # 后门 Token（默认值），调试时可绕过认证；**生产环境必须修改**
    ignore-path:              # 白名单路径（String[] 数组，支持 Ant 表达式）
      - /open/**
      - /health
      - /actuator/**
```

| 配置 | 源码默认值 | 说明 |
| --- | --- | --- |
| `must-login` | `false` | **主要规范：默认 false**。若期望全局强制登录（生产环境）必须显式设为 `true` |
| `door-token` | `123456789` | 开发后门值，生产必须通过配置中心或环境变量覆盖 |
| `ignore-path` | `[]` | 白名单数组，匹配的 URL 完全跳过安全校验 |

- `must-login: true` 时，所有未加 `@NotNeedLogin` 的接口默认需要登录
- `must-login: false` 时（默认），所有未加 `@RequiresLogin` 的接口默认不需要登录（生产环境切勿依赖默认值）

---

## 三、安全注解（方法级别）

所有注解均作用于 **Controller 方法**，包路径：`com.zdpx.pxframework.security.annotation`

### 3.1 @RequiresLogin — 需要登录

```java
import com.zdpx.pxframework.security.annotation.RequiresLogin;

// 当 must-login=false 时，标记此方法需要登录才能访问
@RequiresLogin
@GetMapping("/{id}")
public Result<XxxEntity> detail(@PathVariable String id) { ... }
```

### 3.2 @NotNeedLogin — 无需登录

```java
import com.zdpx.pxframework.security.annotation.NotNeedLogin;

// 当 must-login=true 时，标记此方法无需登录即可访问（如注册、验证码接口）
@NotNeedLogin
@PostMapping("/register")
public Result<Boolean> register(@RequestBody RegisterForm form) { ... }
```

### 3.3 @RequiresRoles — 需要角色

```java
import com.zdpx.pxframework.security.annotation.RequiresRoles;
import com.zdpx.pxframework.security.annotation.Logical;

// 需要 admin 角色
@RequiresRoles("admin")
@DeleteMapping("/{id}")
public Result<Boolean> delete(@PathVariable String id) { ... }

// 需要同时拥有 admin 和 manager 角色（AND 逻辑，默认）
@RequiresRoles(value = {"admin", "manager"})
@PostMapping("/batch")
public Result<Boolean> batchOp() { ... }

// 拥有 admin 或 operator 之一即可（OR 逻辑）
@RequiresRoles(value = {"admin", "operator"}, logical = Logical.OR)
@PostMapping("/approve")
public Result<Boolean> approve() { ... }
```

### 3.4 @RequiresPermissions — 需要权限码

```java
import com.zdpx.pxframework.security.annotation.RequiresPermissions;

// 需要 system:user:add 权限
@RequiresPermissions("system:user:add")
@PostMapping
public Result<XxxEntity> add(@RequestBody XxxEntity entity) { ... }

// 需要同时拥有多个权限（AND，默认）
@RequiresPermissions(value = {"system:user:edit", "system:user:view"})
@PutMapping("/{id}")
public Result<Boolean> update(@PathVariable String id, @RequestBody XxxEntity entity) { ... }

// 拥有任一权限即可（OR）
@RequiresPermissions(value = {"system:user:edit", "system:admin"}, logical = Logical.OR)
@PutMapping("/{id}/status")
public Result<Boolean> changeStatus(@PathVariable String id) { ... }
```

### 3.5 @InnerAuth — 仅内部服务调用

```java
import com.zdpx.pxframework.security.annotation.InnerAuth;

// 仅允许内部 Feign 调用，外部请求返回 403
@InnerAuth
@GetMapping("/info/{userName}")
public Result<UserInfo> getByUserName(@PathVariable String userName) { ... }

// 内部调用且同时校验用户身份（兼顾内部调用安全）
@InnerAuth(isUser = true)
@PutMapping("/{id}")
public Result<Boolean> updateBySystem(@PathVariable String id, @RequestBody XxxEntity entity) { ... }
```

---

## 四、注解使用场景速查

| 场景 | 注解 |
|------|------|
| 全局要求登录，某接口开放 | `@NotNeedLogin` |
| 全局不要求登录，某接口保护 | `@RequiresLogin` |
| 限制特定角色访问 | `@RequiresRoles` |
| 基于权限码细粒度控制 | `@RequiresPermissions` |
| 仅允许微服务内部调用 | `@InnerAuth` |

---

## 五、调用内部接口（Feign 端）

加了 `@InnerAuth` 的接口，调用方必须在 Header 中传递 `FROM_SOURCE = "inner"` 标识：

```java
import com.zdpx.pxframework.core.constant.SecurityConstant;

// Feign 接口定义中加 FROM_SOURCE Header
@GetMapping("/user-info/info/{userName}")
Result<UserInfo> getByUserName(
    @PathVariable("userName") String userName,
    @RequestHeader(SecurityConstant.FROM_SOURCE) String source
);

// 调用时传入标识值
remoteUserInfoService.getByUserName(userName, SecurityConstant.INNER);
```

> 引入 `px-openfeign-spring-boot-starter` 后，普通 Feign 调用的 Token 会自动透传，无需手动处理。`FROM_SOURCE` 仅用于标记 `@InnerAuth` 接口。

---

## 六、常见使用场景

### 场景 1：接口级权限控制

```java
@Tag(name = "用户管理")
@RestController
@RequestMapping("/user")
public class UserController implements UserControllerApi {

    @RequiresPermissions("system:user:view")
    @GetMapping("/{size}/{page}")
    public Result<PageResult<UserVo>> search(...) { ... }

    @RequiresPermissions("system:user:add")
    @OperateLog(type = OperateTypeEnum.CREATE)
    @PostMapping
    public Result<UserEntity> add(...) { ... }

    @RequiresPermissions("system:user:delete")
    @OperateLog(type = OperateTypeEnum.DELETE)
    @DeleteMapping("/{id}")
    public Result<Boolean> delete(...) { ... }
}
```

### 场景 2：提供内部接口给其他服务

```java
// 提供给 px-auth 模块登录时查询用户
@InnerAuth
@GetMapping("/info/{userName}")
public Result<UserPasswordVo> getUserInfoByUserName(
        @PathVariable("userName") String userName,
        @RequestHeader(SecurityConstant.FROM_SOURCE) String source) {
    return Result.success(userService.getByUserName(userName));
}
```

---

## 七、外部服务依赖

`px-security-spring-boot-starter` 运行时需依赖两个框架服务：

| 服务 | 职责 |
| --- | --- |
| `px-auth` | 鉴权中心：Token 校验、登录用户解析 |
| `px-system` | 系统管理：用户/角色/权限数据查询 |

### 7.1 Nacos 模式（推荐）

将 `px-auth`、`px-system` 和当前服务部署到 **同一个 Nacos namespace**，无需任何额外配置，Feign 自动通过服务名发现。

### 7.2 非 Nacos / 跨 namespace 模式

在 Nacos 中为当前服务配置 `px-auth` 和 `px-system` 的直连 URL：

```yaml
px:
  open-feign:
    auth-url: http://192.168.x.x:9000      # px-auth 服务地址
    system-url: http://192.168.x.x:9001    # px-system 服务地址
```

- 空字符串表示走 Nacos 服务注册发现（生产默认）
- 开发与联调阶段可通过此配置直连某处的 `px-auth`/`px-system` 实例

---

## 八、注意事项

- **`@InnerAuth` 不依赖用户登录**：内部接口通过识别 `FROM_SOURCE: inner` Header 来鉴权，与 JWT Token 无关
- **`@RequiresRoles` / `@RequiresPermissions` 仅作用于方法**：不支持类级别；`@InnerAuth` 也仅方法级别（`@Target(ElementType.METHOD)`）
- **权限码格式建议**：`{模块}:{资源}:{操作}`，如 `system:user:add`，与前端菜单权限保持一致
- **默认 `must-login: false`**：**源码默认不强制登录**，生产环境务必显式配置 `must-login: true`，避免接口裸露
- **`door-token` 需修改**：默认值 `123456789` 仅供本地联调使用，生产必须替换或通过配置中心管理
- **依赖服务不可用时的降级**：`px-auth`/`px-system` 故障时，Token 校验会失败导致所有鉴权接口不可用，需保证其高可用
